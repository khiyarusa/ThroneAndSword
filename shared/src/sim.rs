//! Deterministic simulation core: fixed ticks, resources, timers, production
//! and march math. All arithmetic is integer-only and independent of wall time.

use crate::{Commander, CommanderView, IdempotencyKey, TnsError, PROTOCOL_VERSION};
use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;

pub const TICK_MS: u64 = 250;
pub const TICKS_PER_SECOND: u64 = 1000 / TICK_MS;
pub const MAX_BUILDING_LEVEL: u8 = 30;
pub const DEFAULT_SPEED_MILLI_TILES_PER_TICK: u32 = 500;

/// Stable player identifier.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
pub struct PlayerId(pub u64);

/// Four classic royal resources.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum ResourceKind {
    Food,
    Wood,
    Stone,
    Gold,
}

impl ResourceKind {
    pub const ALL: [Self; 4] = [Self::Food, Self::Wood, Self::Stone, Self::Gold];

    #[must_use]
    pub const fn index(self) -> usize {
        match self {
            Self::Food => 0,
            Self::Wood => 1,
            Self::Stone => 2,
            Self::Gold => 3,
        }
    }

    #[must_use]
    pub const fn key(self) -> &'static str {
        match self {
            Self::Food => "food",
            Self::Wood => "wood",
            Self::Stone => "stone",
            Self::Gold => "gold",
        }
    }
}

/// Resource stock for a city: never negative, always within caps.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct ResourcePool {
    amounts: [u64; 4],
    caps: [u64; 4],
}

impl ResourcePool {
    #[must_use]
    pub const fn new(amounts: [u64; 4], caps: [u64; 4]) -> Self {
        let mut clamped = amounts;
        let mut i = 0;
        while i < 4 {
            if clamped[i] > caps[i] {
                clamped[i] = caps[i];
            }
            i += 1;
        }
        Self {
            amounts: clamped,
            caps,
        }
    }

    #[must_use]
    pub const fn amount(&self, kind: ResourceKind) -> u64 {
        self.amounts[kind.index()]
    }

    #[must_use]
    pub const fn cap(&self, kind: ResourceKind) -> u64 {
        self.caps[kind.index()]
    }

    /// Add up to the cap. Returns how many units were actually stored.
    pub fn add_capped(&mut self, kind: ResourceKind, amount: u64) -> u64 {
        let idx = kind.index();
        let room = self.caps[idx].saturating_sub(self.amounts[idx]);
        let added = amount.min(room);
        self.amounts[idx] += added;
        added
    }

    /// Spend an amount, rejecting underflow.
    pub fn spend(&mut self, kind: ResourceKind, amount: u64) -> Result<(), TnsError> {
        let idx = kind.index();
        if amount > self.amounts[idx] {
            return Err(TnsError::InsufficientResource {
                resource: kind.key().to_owned(),
                requested: -(amount as i64),
                available: self.amounts[idx] as i64,
            });
        }
        self.amounts[idx] -= amount;
        Ok(())
    }

    #[must_use]
    pub fn can_afford(&self, cost: &[(ResourceKind, u64)]) -> bool {
        cost.iter()
            .all(|(kind, amount)| self.amounts[kind.index()] >= *amount)
    }

    /// Spend a bundle atomically: either every line succeeds or nothing changes.
    pub fn spend_many(&mut self, cost: &[(ResourceKind, u64)]) -> Result<(), TnsError> {
        if !self.can_afford(cost) {
            for (kind, amount) in cost {
                if self.amounts[kind.index()] < *amount {
                    let amt = *amount;
                    return Err(TnsError::InsufficientResource {
                        resource: kind.key().to_owned(),
                        requested: -(amt.min(i64::MAX as u64) as i64),
                        available: self.amounts[kind.index()] as i64,
                    });
                }
            }
        }
        for (kind, amount) in cost {
            self.amounts[kind.index()] -= *amount;
        }
        Ok(())
    }
}

/// Buildings available in the first slice.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum BuildingKind {
    Keep,
    Farm,
    LumberMill,
    Quarry,
    GoldMine,
    Barracks,
}

impl BuildingKind {
    pub const ALL: [Self; 6] = [
        Self::Keep,
        Self::Farm,
        Self::LumberMill,
        Self::Quarry,
        Self::GoldMine,
        Self::Barracks,
    ];

    #[must_use]
    pub const fn key(self) -> &'static str {
        match self {
            Self::Keep => "keep",
            Self::Farm => "farm",
            Self::LumberMill => "lumber_mill",
            Self::Quarry => "quarry",
            Self::GoldMine => "gold_mine",
            Self::Barracks => "barracks",
        }
    }

    /// Production per tick at a given level, before caps.
    #[must_use]
    pub const fn production(self, level: u8) -> Option<(ResourceKind, u64)> {
        let lvl = level as u64;
        match self {
            Self::Farm => Some((ResourceKind::Food, 3 * lvl)),
            Self::LumberMill => Some((ResourceKind::Wood, 3 * lvl)),
            Self::Quarry => Some((ResourceKind::Stone, 2 * lvl)),
            Self::GoldMine => Some((ResourceKind::Gold, lvl)),
            Self::Keep | Self::Barracks => None,
        }
    }

    /// Upgrade cost to reach `target_level` (>= 2).
    #[must_use]
    pub fn upgrade_cost(self, target_level: u8) -> Vec<(ResourceKind, u64)> {
        let f = u64::from(target_level.max(2));
        match self {
            Self::Keep => vec![
                (ResourceKind::Wood, 80 * f),
                (ResourceKind::Stone, 120 * f),
                (ResourceKind::Gold, 60 * f),
            ],
            Self::Farm => vec![(ResourceKind::Wood, 60 * f), (ResourceKind::Stone, 30 * f)],
            Self::LumberMill | Self::Quarry => {
                vec![(ResourceKind::Wood, 70 * f), (ResourceKind::Stone, 40 * f)]
            }
            Self::GoldMine => vec![(ResourceKind::Wood, 70 * f), (ResourceKind::Stone, 50 * f)],
            Self::Barracks => vec![
                (ResourceKind::Food, 80 * f),
                (ResourceKind::Wood, 80 * f),
                (ResourceKind::Stone, 60 * f),
            ],
        }
    }

    /// Upgrade duration in ticks to reach `target_level` (>= 2).
    #[must_use]
    pub const fn upgrade_ticks(self, target_level: u8) -> u32 {
        let base: u32 = match self {
            Self::Keep => 30,
            _ => 20,
        };
        base * target_level as u32
    }
}

/// Tick-based timer. Sim never reads wall clocks.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct Timer {
    pub started_tick: u64,
    pub duration_ticks: u32,
}

impl Timer {
    #[must_use]
    pub const fn new(started_tick: u64, duration_ticks: u32) -> Self {
        Self {
            started_tick,
            duration_ticks,
        }
    }

    #[must_use]
    pub const fn ends_at_tick(&self) -> u64 {
        self.started_tick + self.duration_ticks as u64
    }

    #[must_use]
    pub fn remaining_ticks(&self, now: u64) -> u32 {
        self.ends_at_tick()
            .saturating_sub(now)
            .min(u64::from(u32::MAX)) as u32
    }

    #[must_use]
    pub const fn is_done(&self, now: u64) -> bool {
        now >= self.ends_at_tick()
    }
}

/// A building with a level and optional upgrade timer.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Building {
    pub kind: BuildingKind,
    pub level: u8,
    pub upgrade: Option<Timer>,
}

impl Building {
    #[must_use]
    pub const fn new(kind: BuildingKind, level: u8) -> Self {
        Self {
            kind,
            level,
            upgrade: None,
        }
    }

    /// Production per tick (paused while upgrading).
    #[must_use]
    pub const fn production_per_tick(&self) -> Option<(ResourceKind, u64)> {
        if self.upgrade.is_some() {
            None
        } else {
            self.kind.production(self.level)
        }
    }
}

/// Troop counts by arm.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct TroopCounts {
    pub infantry: u32,
    pub archer: u32,
    pub cavalry: u32,
    pub siege: u32,
}

impl TroopCounts {
    #[must_use]
    pub fn total(&self) -> u64 {
        u64::from(self.infantry)
            + u64::from(self.archer)
            + u64::from(self.cavalry)
            + u64::from(self.siege)
    }

    #[must_use]
    pub const fn is_empty(&self) -> bool {
        self.infantry == 0 && self.archer == 0 && self.cavalry == 0 && self.siege == 0
    }

    pub fn subtract(&mut self, other: &Self) -> Result<(), TnsError> {
        if other.infantry > self.infantry
            || other.archer > self.archer
            || other.cavalry > self.cavalry
            || other.siege > self.siege
        {
            return Err(TnsError::InsufficientTroops {
                available: self.total(),
                requested: other.total(),
            });
        }
        self.infantry -= other.infantry;
        self.archer -= other.archer;
        self.cavalry -= other.cavalry;
        self.siege -= other.siege;
        Ok(())
    }
}

/// Map coordinates. Bounds live in `SimConfig`.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct WorldPos {
    pub x: i32,
    pub y: i32,
}

impl WorldPos {
    #[must_use]
    pub const fn new(x: i32, y: i32) -> Self {
        Self { x, y }
    }
}

/// Euclidean distance in milli-tiles, deterministic integer square root.
#[must_use]
pub fn distance_milli(from: WorldPos, to: WorldPos) -> u64 {
    let dx = i128::from(to.x) - i128::from(from.x);
    let dy = i128::from(to.y) - i128::from(from.y);
    let d2 = dx * dx + dy * dy;
    isqrt_u128((d2 * 1_000_000) as u128).min(u128::from(u64::MAX)) as u64
}

/// Deterministic floor(sqrt(n)) for u128.
fn isqrt_u128(n: u128) -> u128 {
    if n < 2 {
        return n;
    }
    let mut x = n;
    let mut y = x.div_ceil(2);
    while y < x {
        x = y;
        y = (x + n / x) / 2;
    }
    x
}

/// Travel time in ticks, rounded up, for a distance and speed.
#[must_use]
pub fn travel_ticks(distance_milli_tiles: u64, speed_milli_per_tick: u32) -> u64 {
    if distance_milli_tiles == 0 {
        return 0;
    }
    let speed = u64::from(speed_milli_per_tick.max(1));
    distance_milli_tiles.div_ceil(speed)
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum MarchState {
    Outbound,
    Arrived,
}

/// A deterministic march. Position is derived from tick, never stored.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct March {
    pub id: u64,
    pub owner: PlayerId,
    pub from: WorldPos,
    pub to: WorldPos,
    pub troops: TroopCounts,
    pub speed_milli_per_tick: u32,
    pub depart_tick: u64,
    pub arrive_tick: u64,
    pub state: MarchState,
}

impl March {
    #[must_use]
    pub const fn total_ticks(&self) -> u64 {
        self.arrive_tick.saturating_sub(self.depart_tick)
    }

    /// Progress in milli-units (0..=1000).
    #[must_use]
    pub fn progress_milli(&self, tick: u64) -> u32 {
        let total = self.total_ticks();
        if total == 0 {
            return 1000;
        }
        let elapsed = tick.saturating_sub(self.depart_tick).min(total);
        ((elapsed.saturating_mul(1000)) / total).min(1000) as u32
    }

    /// Interpolated position in milli-tiles.
    #[must_use]
    pub fn position_milli(&self, tick: u64) -> (i64, i64) {
        let total = self.total_ticks();
        if total == 0 {
            return (i64::from(self.to.x) * 1000, i64::from(self.to.y) * 1000);
        }
        let elapsed = tick.saturating_sub(self.depart_tick).min(total) as i128;
        let total_i = total as i128;
        let x = i128::from(self.from.x) * 1000
            + (i128::from(self.to.x) - i128::from(self.from.x)) * 1000 * elapsed / total_i;
        let y = i128::from(self.from.y) * 1000
            + (i128::from(self.to.y) - i128::from(self.from.y)) * 1000 * elapsed / total_i;
        (x as i64, y as i64)
    }
}

/// Server simulation event emitted when state changes on a tick.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum SimEvent {
    MarchDeparted {
        march_id: u64,
        player_id: PlayerId,
        to: WorldPos,
    },
    BuildingUpgraded {
        player_id: PlayerId,
        building: BuildingKind,
        level: u8,
    },
    MarchArrived {
        march_id: u64,
        player_id: PlayerId,
        at: WorldPos,
    },
}

/// A player's city state.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct CityState {
    pub player_id: PlayerId,
    pub resources: ResourcePool,
    pub buildings: BTreeMap<BuildingKind, Building>,
    pub troops: TroopCounts,
}

impl CityState {
    #[must_use]
    pub fn starter(player_id: PlayerId) -> Self {
        let mut buildings = BTreeMap::new();
        for kind in BuildingKind::ALL {
            buildings.insert(kind, Building::new(kind, 1));
        }
        Self {
            player_id,
            resources: ResourcePool::new([1200, 1500, 1000, 800], [5000, 5000, 5000, 5000]),
            buildings,
            troops: TroopCounts {
                infantry: 120,
                archer: 80,
                cavalry: 50,
                siege: 10,
            },
        }
    }

    #[must_use]
    pub fn building(&self, kind: BuildingKind) -> Option<&Building> {
        self.buildings.get(&kind)
    }
}

/// Simulation configuration.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct SimConfig {
    pub map_min: i32,
    pub map_max: i32,
    pub max_marches_per_player: u32,
}

impl Default for SimConfig {
    fn default() -> Self {
        Self {
            map_min: -512,
            map_max: 512,
            max_marches_per_player: 5,
        }
    }
}

/// Full deterministic simulation state.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct SimState {
    pub tick: u64,
    pub config: SimConfig,
    pub cities: BTreeMap<PlayerId, CityState>,
    pub marches: BTreeMap<u64, March>,
    next_march_id: u64,
    #[serde(default)]
    pub commanders: BTreeMap<u32, Commander>,
    #[serde(default)]
    pub active_commander: BTreeMap<PlayerId, u32>,
    #[serde(default)]
    next_commander_id: u32,
}

impl Default for SimState {
    fn default() -> Self {
        Self::new()
    }
}

impl SimState {
    /// Fresh world with the default royal player (id 1).
    #[must_use]
    pub fn new() -> Self {
        Self::with_player(PlayerId(1))
    }

    #[must_use]
    pub fn with_player(player_id: PlayerId) -> Self {
        let mut cities = BTreeMap::new();
        cities.insert(player_id, CityState::starter(player_id));
        let mut sim = Self {
            tick: 0,
            config: SimConfig::default(),
            cities,
            marches: BTreeMap::new(),
            next_march_id: 1,
            commanders: BTreeMap::new(),
            active_commander: BTreeMap::new(),
            next_commander_id: 1,
        };
        sim.seed_commanders(player_id);
        sim
    }

    fn seed_commanders(&mut self, player_id: PlayerId) {
        if self.commanders.values().any(|c| c.owner == player_id) {
            return;
        }
        let first_id = self.next_commander_id;
        for commander in Commander::starter_roster(player_id, first_id) {
            let id = commander.id;
            self.commanders.insert(id, commander);
        }
        self.next_commander_id = self
            .commanders
            .keys()
            .copied()
            .max()
            .unwrap_or(0)
            .saturating_add(1);
        self.active_commander.entry(player_id).or_insert(first_id);
    }

    #[must_use]
    pub fn player_ids(&self) -> Vec<PlayerId> {
        self.cities.keys().copied().collect()
    }

    #[must_use]
    pub fn city(&self, player: PlayerId) -> Option<&CityState> {
        self.cities.get(&player)
    }

    pub fn city_mut(&mut self, player: PlayerId) -> Option<&mut CityState> {
        self.cities.get_mut(&player)
    }

    pub fn add_player(&mut self, player_id: PlayerId) -> &mut CityState {
        let _ = self
            .cities
            .entry(player_id)
            .or_insert_with(|| CityState::starter(player_id));
        self.seed_commanders(player_id);
        self.cities
            .get_mut(&player_id)
            .expect("player city exists after insert")
    }

    fn commander_mut(
        &mut self,
        player: PlayerId,
        commander: u32,
    ) -> Result<&mut Commander, TnsError> {
        let c = self
            .commanders
            .get_mut(&commander)
            .ok_or(TnsError::UnknownCommander)?;
        if c.owner != player {
            return Err(TnsError::CommanderNotOwned);
        }
        Ok(c)
    }

    pub fn train_commander(&mut self, player: PlayerId, commander: u32) -> Result<(), TnsError> {
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        let c = self
            .commanders
            .get_mut(&commander)
            .ok_or(TnsError::UnknownCommander)?;
        if c.owner != player {
            return Err(TnsError::CommanderNotOwned);
        }
        c.train(&mut city.resources)
    }

    pub fn upgrade_commander_skill(
        &mut self,
        player: PlayerId,
        commander: u32,
        skill: u8,
    ) -> Result<(), TnsError> {
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        let c = self
            .commanders
            .get_mut(&commander)
            .ok_or(TnsError::UnknownCommander)?;
        if c.owner != player {
            return Err(TnsError::CommanderNotOwned);
        }
        c.upgrade_skill(skill, &mut city.resources)
    }

    pub fn star_upgrade_commander(
        &mut self,
        player: PlayerId,
        commander: u32,
    ) -> Result<(), TnsError> {
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        let c = self
            .commanders
            .get_mut(&commander)
            .ok_or(TnsError::UnknownCommander)?;
        if c.owner != player {
            return Err(TnsError::CommanderNotOwned);
        }
        c.star_upgrade(&mut city.resources)
    }

    pub fn unlock_commander_talent(
        &mut self,
        player: PlayerId,
        commander: u32,
        talent: u8,
    ) -> Result<(), TnsError> {
        let c = self.commander_mut(player, commander)?;
        c.unlock_talent(talent)
    }

    pub fn set_active_commander(
        &mut self,
        player: PlayerId,
        commander: u32,
    ) -> Result<(), TnsError> {
        let c = self
            .commanders
            .get(&commander)
            .ok_or(TnsError::UnknownCommander)?;
        if c.owner != player {
            return Err(TnsError::CommanderNotOwned);
        }
        self.active_commander.insert(player, commander);
        Ok(())
    }

    #[must_use]
    pub fn elapsed_ms(&self) -> u64 {
        self.tick.saturating_mul(TICK_MS)
    }

    /// Validate a map position against bounds.
    pub fn validate_position(&self, pos: WorldPos) -> Result<(), TnsError> {
        if pos.x < self.config.map_min
            || pos.x > self.config.map_max
            || pos.y < self.config.map_min
            || pos.y > self.config.map_max
        {
            Err(TnsError::InvalidMarchTarget)
        } else {
            Ok(())
        }
    }

    /// Count active (outbound) marches for a player.
    #[must_use]
    pub fn active_march_count(&self, player: PlayerId) -> usize {
        self.marches
            .values()
            .filter(|m| m.owner == player && m.state == MarchState::Outbound)
            .count()
    }

    /// Begin a building upgrade: spend resources, start timer.
    pub fn start_upgrade(&mut self, player: PlayerId, kind: BuildingKind) -> Result<(), TnsError> {
        let tick = self.tick;
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        let building = city
            .buildings
            .get_mut(&kind)
            .ok_or(TnsError::UnknownBuilding)?;
        if building.upgrade.is_some() {
            return Err(TnsError::BuildingBusy);
        }
        if building.level >= MAX_BUILDING_LEVEL {
            return Err(TnsError::MaxBuildingLevel);
        }
        let target_level = building.level + 1;
        let cost = kind.upgrade_cost(target_level);
        city.resources.spend_many(&cost)?;
        building.upgrade = Some(Timer::new(tick, kind.upgrade_ticks(target_level)));
        Ok(())
    }

    /// Dispatch troops on a march. Troops leave the city immediately.
    pub fn start_march(
        &mut self,
        player: PlayerId,
        from: WorldPos,
        to: WorldPos,
        troops: TroopCounts,
    ) -> Result<u64, TnsError> {
        self.validate_position(from)?;
        self.validate_position(to)?;
        if from == to {
            return Err(TnsError::InvalidMarchTarget);
        }
        if troops.is_empty() {
            return Err(TnsError::InvalidTroops);
        }
        if self.active_march_count(player) >= self.config.max_marches_per_player as usize {
            return Err(TnsError::MarchLimitReached);
        }
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        city.troops.subtract(&troops)?;
        let dist = distance_milli(from, to);
        let ticks = travel_ticks(dist, DEFAULT_SPEED_MILLI_TILES_PER_TICK);
        let id = self.next_march_id;
        self.next_march_id += 1;
        let march = March {
            id,
            owner: player,
            from,
            to,
            troops,
            speed_milli_per_tick: DEFAULT_SPEED_MILLI_TILES_PER_TICK,
            depart_tick: self.tick,
            arrive_tick: self.tick + ticks,
            state: MarchState::Outbound,
        };
        self.marches.insert(id, march);
        Ok(id)
    }

    /// Advance one fixed tick: production, timers, march arrivals.
    pub fn advance_tick(&mut self) -> Vec<SimEvent> {
        self.tick += 1;
        let now = self.tick;
        let mut events = Vec::new();

        // Production into caps (paused while a building is upgrading).
        for city in self.cities.values_mut() {
            for building in city.buildings.values() {
                if let Some((kind, amount)) = building.production_per_tick() {
                    city.resources.add_capped(kind, amount);
                }
            }
        }

        // Building upgrade timers.
        for city in self.cities.values_mut() {
            for building in city.buildings.values_mut() {
                let done = building
                    .upgrade
                    .as_ref()
                    .is_some_and(|timer| timer.is_done(now));
                if done {
                    building.upgrade = None;
                    building.level = building.level.saturating_add(1).min(MAX_BUILDING_LEVEL);
                    events.push(SimEvent::BuildingUpgraded {
                        player_id: city.player_id,
                        building: building.kind,
                        level: building.level,
                    });
                }
            }
        }

        // March arrivals.
        for march in self.marches.values_mut() {
            if march.state == MarchState::Outbound && now >= march.arrive_tick {
                march.state = MarchState::Arrived;
                events.push(SimEvent::MarchArrived {
                    march_id: march.id,
                    player_id: march.owner,
                    at: march.to,
                });
            }
        }
        events
    }

    /// Advance `ticks` ticks, collecting all events in order.
    pub fn advance_ticks(&mut self, ticks: u64) -> Vec<SimEvent> {
        let mut all = Vec::new();
        for _ in 0..ticks {
            all.extend(self.advance_tick());
        }
        all
    }

    /// Deterministic FNV-1a 64-bit hash of the canonical JSON state.
    #[must_use]
    pub fn state_hash(&self) -> u64 {
        let bytes = serde_json::to_vec(self).unwrap_or_default();
        let mut hash: u64 = 0xcbf2_9ce4_8422_2325;
        for byte in bytes {
            hash ^= u64::from(byte);
            hash = hash.wrapping_mul(0x0000_0100_0000_01b3);
        }
        hash
    }

    /// Client-facing snapshot for one player.
    pub fn snapshot(&self, player: PlayerId) -> Result<SimSnapshot, TnsError> {
        let city = self
            .cities
            .get(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        let resources = ResourceKind::ALL
            .iter()
            .map(|kind| ResourceView {
                kind: *kind,
                amount: city.resources.amount(*kind),
                cap: city.resources.cap(*kind),
            })
            .collect();
        let buildings = city
            .buildings
            .values()
            .map(|b| BuildingView {
                kind: b.kind,
                level: b.level,
                upgrading: b.upgrade.is_some(),
                upgrade_remaining_ticks: b
                    .upgrade
                    .map_or(0, |timer| timer.remaining_ticks(self.tick)),
                upgrade_total_ticks: b.upgrade.map_or(0, |timer| timer.duration_ticks),
                production_per_tick: b.production_per_tick().map_or(0, |(_, amount)| amount),
                upgrade_cost: if b.level < MAX_BUILDING_LEVEL {
                    b.kind
                        .upgrade_cost(b.level + 1)
                        .into_iter()
                        .map(|(kind, amount)| ResourceAmountView { kind, amount })
                        .collect()
                } else {
                    Vec::new()
                },
            })
            .collect();
        let marches = self
            .marches
            .values()
            .filter(|m| m.owner == player)
            .map(|m| MarchView {
                id: m.id,
                from: m.from,
                to: m.to,
                state: m.state,
                depart_tick: m.depart_tick,
                arrive_tick: m.arrive_tick,
                progress_milli: m.progress_milli(self.tick),
                troops: m.troops,
            })
            .collect();
        let active = self.active_commander.get(&player).copied();
        let commanders = self
            .commanders
            .values()
            .filter(|c| c.owner == player)
            .map(|c| c.view(Some(c.id) == active))
            .collect();
        Ok(SimSnapshot {
            protocol_version: PROTOCOL_VERSION,
            tick: self.tick,
            elapsed_ms: self.elapsed_ms(),
            player_id: player,
            resources,
            buildings,
            marches,
            garrison: city.troops,
            commanders,
            active_commander: active,
            state_hash: format!("{:016x}", self.state_hash()),
        })
    }
}

/// Resource line in a client snapshot.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ResourceView {
    pub kind: ResourceKind,
    pub amount: u64,
    pub cap: u64,
}

/// Building line in a client snapshot.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BuildingView {
    pub kind: BuildingKind,
    pub level: u8,
    pub upgrading: bool,
    pub upgrade_remaining_ticks: u32,
    pub upgrade_total_ticks: u32,
    pub production_per_tick: u64,
    pub upgrade_cost: Vec<ResourceAmountView>,
}

/// Resource amount line used for building upgrade costs.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct ResourceAmountView {
    pub kind: ResourceKind,
    pub amount: u64,
}

/// March line in a client snapshot.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct MarchView {
    pub id: u64,
    pub from: WorldPos,
    pub to: WorldPos,
    pub state: MarchState,
    pub depart_tick: u64,
    pub arrive_tick: u64,
    pub progress_milli: u32,
    pub troops: TroopCounts,
}

/// Authoritative snapshot sent to the client.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct SimSnapshot {
    pub protocol_version: u16,
    pub tick: u64,
    pub elapsed_ms: u64,
    pub player_id: PlayerId,
    pub resources: Vec<ResourceView>,
    pub buildings: Vec<BuildingView>,
    pub marches: Vec<MarchView>,
    pub garrison: TroopCounts,
    pub commanders: Vec<CommanderView>,
    pub active_commander: Option<u32>,
    pub state_hash: String,
}

/// Typed client intent carried inside the versioned protocol.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum GameIntent {
    Ping,
    StartUpgrade {
        building: BuildingKind,
    },
    StartMarch {
        from: WorldPos,
        to: WorldPos,
        troops: TroopCounts,
    },
    TrainCommander {
        commander: u32,
    },
    UpgradeSkill {
        commander: u32,
        skill: u8,
    },
    StarUpgradeCommander {
        commander: u32,
    },
    UnlockTalent {
        commander: u32,
        talent: u8,
    },
    SetActiveCommander {
        commander: u32,
    },
}

impl GameIntent {
    #[must_use]
    pub const fn kind_name(&self) -> &'static str {
        match self {
            Self::Ping => "ping",
            Self::StartUpgrade { .. } => "start_upgrade",
            Self::StartMarch { .. } => "start_march",
            Self::TrainCommander { .. } => "train_commander",
            Self::UpgradeSkill { .. } => "upgrade_skill",
            Self::StarUpgradeCommander { .. } => "star_upgrade_commander",
            Self::UnlockTalent { .. } => "unlock_talent",
            Self::SetActiveCommander { .. } => "set_active_commander",
        }
    }
}

impl SimState {
    /// Authoritative intent application. No state changes on error.
    pub fn apply_intent(
        &mut self,
        player: PlayerId,
        intent: &GameIntent,
    ) -> Result<Vec<SimEvent>, TnsError> {
        match intent {
            GameIntent::Ping => {
                if !self.cities.contains_key(&player) {
                    return Err(TnsError::UnknownPlayer(player.0));
                }
                Ok(Vec::new())
            }
            GameIntent::StartUpgrade { building } => {
                self.start_upgrade(player, *building)?;
                Ok(Vec::new())
            }
            GameIntent::StartMarch { from, to, troops } => {
                let id = self.start_march(player, *from, *to, *troops)?;
                let at = *to;
                Ok(vec![SimEvent::MarchDeparted {
                    march_id: id,
                    player_id: player,
                    to: at,
                }])
            }
            GameIntent::TrainCommander { commander } => {
                self.train_commander(player, *commander)?;
                Ok(Vec::new())
            }
            GameIntent::UpgradeSkill { commander, skill } => {
                self.upgrade_commander_skill(player, *commander, *skill)?;
                Ok(Vec::new())
            }
            GameIntent::StarUpgradeCommander { commander } => {
                self.star_upgrade_commander(player, *commander)?;
                Ok(Vec::new())
            }
            GameIntent::UnlockTalent { commander, talent } => {
                self.unlock_commander_talent(player, *commander, *talent)?;
                Ok(Vec::new())
            }
            GameIntent::SetActiveCommander { commander } => {
                self.set_active_commander(player, *commander)?;
                Ok(Vec::new())
            }
        }
    }
}

/// Versioned request from client to server.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ClientRequest {
    pub protocol_version: u16,
    pub request_id: IdempotencyKey,
    pub player_id: PlayerId,
    pub intent: GameIntent,
}

impl ClientRequest {
    /// Validate the protocol version before applying anything.
    pub fn validate(&self) -> Result<(), TnsError> {
        if self.protocol_version != PROTOCOL_VERSION {
            return Err(TnsError::ProtocolVersionMismatch {
                client: self.protocol_version,
                server: PROTOCOL_VERSION,
            });
        }
        Ok(())
    }
}

/// Error payload with stable code and fa/en user messages.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ErrorPayload {
    pub code: String,
    pub fa: String,
    pub en: String,
}

impl From<&TnsError> for ErrorPayload {
    fn from(err: &TnsError) -> Self {
        Self {
            code: err.code().to_owned(),
            fa: err.user_message(crate::Locale::Fa),
            en: err.user_message(crate::Locale::En),
        }
    }
}

/// Server response to one request.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ServerResponse {
    pub protocol_version: u16,
    pub request_id: IdempotencyKey,
    pub ok: bool,
    pub replayed: bool,
    pub error: Option<ErrorPayload>,
    pub snapshot: Option<SimSnapshot>,
}
