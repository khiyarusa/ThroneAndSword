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
    AtBattle,
    Arrived,
    Gathering,
    Returning,
}

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum MarchKind {
    #[default]
    Patrol,
    Attack,
    Gather,
    /// Pass 11: a raid on a rival governor city (city attack).
    CityAttack,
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
    #[serde(default)]
    pub commander: Option<u32>,
    #[serde(default)]
    pub kind: MarchKind,
    #[serde(default)]
    pub node_id: Option<u32>,
    #[serde(default)]
    pub cargo_kind: Option<ResourceKind>,
    #[serde(default)]
    pub cargo_amount: u64,
    #[serde(default)]
    pub rally_shares: Vec<RallyJoin>,
    #[serde(default)]
    pub city_id: Option<u32>,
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
    BattleStarted {
        battle_id: u64,
        player_id: PlayerId,
        camp_id: u32,
    },
    BattleEnded {
        battle_id: u64,
        player_id: PlayerId,
        camp_id: u32,
        victory: bool,
    },
    TroopTrained {
        player_id: PlayerId,
        arm: TroopArm,
        count: u32,
    },
}

/// A player's city state.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct CityState {
    pub player_id: PlayerId,
    pub resources: ResourcePool,
    pub buildings: BTreeMap<BuildingKind, Building>,
    pub troops: TroopCounts,
    #[serde(default)]
    pub building_positions: BTreeMap<BuildingKind, (u8, u8)>,
    #[serde(default)]
    pub build_queue: Vec<BuildQueueItem>,
    #[serde(default)]
    pub training_queue: Vec<TrainingItem>,
    #[serde(default)]
    pub next_training_id: u64,
    #[serde(default)]
    pub vip_points: u64,
    #[serde(default)]
    pub claimed_quests: Vec<u32>,
    #[serde(default)]
    pub claimed_events: Vec<u32>,
    #[serde(default)]
    pub counters: QuestCounters,
    #[serde(default)]
    pub notifications: Vec<Notification>,
    #[serde(default)]
    pub next_notification_id: u64,
    #[serde(default)]
    pub trades_used: u32,
    #[serde(default)]
    pub trade_window_tick: u64,
    #[serde(default)]
    pub gems: u64,
    #[serde(default)]
    pub research_levels: BTreeMap<u8, u8>,
    #[serde(default)]
    pub research: Option<ResearchOrder>,
    #[serde(default)]
    pub wounded: TroopCounts,
    #[serde(default)]
    pub healing: Option<HealOrder>,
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
            building_positions: BTreeMap::new(),
            build_queue: Vec::new(),
            training_queue: Vec::new(),
            next_training_id: 1,
            vip_points: 0,
            claimed_quests: Vec::new(),
            claimed_events: Vec::new(),
            counters: QuestCounters::default(),
            notifications: Vec::new(),
            next_notification_id: 1,
            trades_used: 0,
            trade_window_tick: 0,
            gems: STARTER_GEMS,
            research_levels: BTreeMap::new(),
            research: None,
            wounded: TroopCounts::default(),
            healing: None,
        }
    }

    #[must_use]
    pub fn building(&self, kind: BuildingKind) -> Option<&Building> {
        self.buildings.get(&kind)
    }

    /// Authoritative city-grid position (2..=9 on both axes).
    #[must_use]
    pub fn building_pos(&self, kind: BuildingKind) -> (u8, u8) {
        if let Some(pos) = self.building_positions.get(&kind) {
            return *pos;
        }
        match kind {
            BuildingKind::Keep => (6, 5),
            BuildingKind::Farm => (3, 3),
            BuildingKind::LumberMill => (8, 3),
            BuildingKind::Quarry => (8, 8),
            BuildingKind::GoldMine => (3, 7),
            BuildingKind::Barracks => (5, 8),
        }
    }

    #[must_use]
    pub fn vip_level(&self) -> u8 {
        vip_level_for(self.vip_points)
    }

    /// Current level of a research topic.
    #[must_use]
    pub fn research_level(&self, tech: u8) -> u8 {
        self.research_levels.get(&tech).copied().unwrap_or(0)
    }

    /// Wounded troops waiting in the hospital.
    #[must_use]
    pub fn wounded_total(&self) -> u32 {
        self.wounded.total().min(u64::from(u32::MAX)) as u32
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

/// Barbarian camp owned by the world.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Camp {
    pub id: u32,
    pub level: u8,
    pub pos: WorldPos,
    pub troops: TroopCounts,
    pub initial_troops: TroopCounts,
    pub defeated_at_tick: Option<u64>,
    pub loot_food: u64,
    pub loot_gold: u64,
}

/// A rival governor city on the living kingdom map: a raid target.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct RivalCity {
    pub id: u32,
    pub name_key: String,
    pub pos: WorldPos,
    pub level: u8,
    pub garrison: TroopCounts,
    pub initial_garrison: TroopCounts,
    pub loot_food: u64,
    pub loot_gold: u64,
    pub raided_tick: Option<u64>,
}

/// Cooldown after a successful raid before the city's garrison musters again.
pub const CITY_RAID_COOLDOWN_TICKS: u64 = 600;

impl RivalCity {
    #[must_use]
    pub fn is_raided(&self, tick: u64) -> bool {
        self.raided_tick
            .is_some_and(|t| tick < t.saturating_add(CITY_RAID_COOLDOWN_TICKS))
    }
}

impl Camp {
    #[must_use]
    pub fn is_defeated(&self) -> bool {
        self.defeated_at_tick.is_some() || self.troops.is_empty()
    }
}

/// Resource node on the kingdom map (gathering target).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ResourceNode {
    pub id: u32,
    pub kind: ResourceKind,
    pub pos: WorldPos,
    pub level: u8,
    pub remaining: u64,
    pub max: u64,
}

/// Troop arm for training queues.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TroopArm {
    Infantry,
    Archer,
    Cavalry,
    Siege,
}

impl TroopArm {
    pub const ALL: [Self; 4] = [Self::Infantry, Self::Archer, Self::Cavalry, Self::Siege];

    #[must_use]
    pub const fn key(self) -> &'static str {
        match self {
            Self::Infantry => "infantry",
            Self::Archer => "archer",
            Self::Cavalry => "cavalry",
            Self::Siege => "siege",
        }
    }

    #[must_use]
    pub const fn cost_per_unit(self) -> &'static [(ResourceKind, u64)] {
        match self {
            Self::Infantry => &[(ResourceKind::Food, 4), (ResourceKind::Wood, 2)],
            Self::Archer => &[
                (ResourceKind::Food, 3),
                (ResourceKind::Wood, 4),
                (ResourceKind::Stone, 1),
            ],
            Self::Cavalry => &[(ResourceKind::Food, 6), (ResourceKind::Gold, 2)],
            Self::Siege => &[
                (ResourceKind::Wood, 8),
                (ResourceKind::Stone, 6),
                (ResourceKind::Gold, 4),
            ],
        }
    }

    #[must_use]
    pub const fn base_ticks(self) -> u32 {
        match self {
            Self::Infantry => 4,
            Self::Archer => 5,
            Self::Cavalry => 7,
            Self::Siege => 9,
        }
    }

    pub fn add_to(self, troops: &mut TroopCounts, count: u32) {
        match self {
            Self::Infantry => troops.infantry = troops.infantry.saturating_add(count),
            Self::Archer => troops.archer = troops.archer.saturating_add(count),
            Self::Cavalry => troops.cavalry = troops.cavalry.saturating_add(count),
            Self::Siege => troops.siege = troops.siege.saturating_add(count),
        }
    }
}

#[must_use]
pub fn training_cost(arm: TroopArm, count: u32) -> Vec<(ResourceKind, u64)> {
    arm.cost_per_unit()
        .iter()
        .map(|(kind, per)| (*kind, per.saturating_mul(u64::from(count))))
        .collect()
}

#[must_use]
pub fn training_ticks(arm: TroopArm, count: u32, barracks_level: u8) -> u32 {
    let speed = 4 + u64::from(barracks_level).saturating_mul(2);
    let raw = (u64::from(count) * u64::from(arm.base_ticks())).div_ceil(speed);
    raw.max(3).min(u64::from(u32::MAX)) as u32
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct TrainingItem {
    pub id: u64,
    pub arm: TroopArm,
    pub count: u32,
    pub remaining_ticks: u32,
    pub total_ticks: u32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct BuildQueueItem {
    pub building: BuildingKind,
    pub target_level: u8,
}

/// Persistent quest counters tracked per governor.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct QuestCounters {
    #[serde(default)]
    pub buildings_upgraded: u32,
    #[serde(default)]
    pub troops_trained: u64,
    #[serde(default)]
    pub resources_gathered: u64,
    #[serde(default)]
    pub battles_won: u32,
    #[serde(default)]
    pub alliance_joined: u32,
    #[serde(default)]
    pub commanders_trained: u32,
    #[serde(default)]
    pub chats_sent: u32,
    #[serde(default)]
    pub techs_upgraded: u32,
    #[serde(default)]
    pub flags_planted: u32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum QuestMetric {
    BuildingsUpgraded,
    TroopsTrained,
    ResourcesGathered,
    BattlesWon,
    AllianceJoined,
    CommandersTrained,
    ChatsSent,
    TechsUpgraded,
    FlagsPlanted,
}

impl QuestMetric {
    #[must_use]
    pub const fn key(self) -> &'static str {
        match self {
            Self::BuildingsUpgraded => "buildings_upgraded",
            Self::TroopsTrained => "troops_trained",
            Self::ResourcesGathered => "resources_gathered",
            Self::BattlesWon => "battles_won",
            Self::AllianceJoined => "alliance_joined",
            Self::CommandersTrained => "commanders_trained",
            Self::ChatsSent => "chats_sent",
            Self::TechsUpgraded => "techs_upgraded",
            Self::FlagsPlanted => "flags_planted",
        }
    }
}

impl QuestCounters {
    #[must_use]
    pub const fn value(&self, metric: QuestMetric) -> u64 {
        match metric {
            QuestMetric::BuildingsUpgraded => self.buildings_upgraded as u64,
            QuestMetric::TroopsTrained => self.troops_trained,
            QuestMetric::ResourcesGathered => self.resources_gathered,
            QuestMetric::BattlesWon => self.battles_won as u64,
            QuestMetric::AllianceJoined => self.alliance_joined as u64,
            QuestMetric::CommandersTrained => self.commanders_trained as u64,
            QuestMetric::ChatsSent => self.chats_sent as u64,
            QuestMetric::TechsUpgraded => self.techs_upgraded as u64,
            QuestMetric::FlagsPlanted => self.flags_planted as u64,
        }
    }
}

pub struct QuestDef {
    pub id: u32,
    pub title_key: &'static str,
    pub desc_key: &'static str,
    pub metric: QuestMetric,
    pub target: u64,
    pub reward: [(ResourceKind, u64); 4],
    pub reward_vip: u64,
}

pub const QUESTS: [QuestDef; 7] = [
    QuestDef {
        id: 1,
        title_key: "quest.1.title",
        desc_key: "quest.1.desc",
        metric: QuestMetric::BuildingsUpgraded,
        target: 1,
        reward: [
            (ResourceKind::Food, 0),
            (ResourceKind::Wood, 220),
            (ResourceKind::Stone, 160),
            (ResourceKind::Gold, 0),
        ],
        reward_vip: 40,
    },
    QuestDef {
        id: 2,
        title_key: "quest.2.title",
        desc_key: "quest.2.desc",
        metric: QuestMetric::TroopsTrained,
        target: 20,
        reward: [
            (ResourceKind::Food, 300),
            (ResourceKind::Wood, 0),
            (ResourceKind::Stone, 0),
            (ResourceKind::Gold, 120),
        ],
        reward_vip: 40,
    },
    QuestDef {
        id: 3,
        title_key: "quest.3.title",
        desc_key: "quest.3.desc",
        metric: QuestMetric::ResourcesGathered,
        target: 150,
        reward: [
            (ResourceKind::Food, 0),
            (ResourceKind::Wood, 200),
            (ResourceKind::Stone, 0),
            (ResourceKind::Gold, 100),
        ],
        reward_vip: 60,
    },
    QuestDef {
        id: 4,
        title_key: "quest.4.title",
        desc_key: "quest.4.desc",
        metric: QuestMetric::BattlesWon,
        target: 1,
        reward: [
            (ResourceKind::Food, 0),
            (ResourceKind::Wood, 0),
            (ResourceKind::Stone, 160),
            (ResourceKind::Gold, 240),
        ],
        reward_vip: 80,
    },
    QuestDef {
        id: 5,
        title_key: "quest.5.title",
        desc_key: "quest.5.desc",
        metric: QuestMetric::AllianceJoined,
        target: 1,
        reward: [
            (ResourceKind::Food, 200),
            (ResourceKind::Wood, 0),
            (ResourceKind::Stone, 0),
            (ResourceKind::Gold, 200),
        ],
        reward_vip: 60,
    },
    QuestDef {
        id: 6,
        title_key: "quest.6.title",
        desc_key: "quest.6.desc",
        metric: QuestMetric::CommandersTrained,
        target: 1,
        reward: [
            (ResourceKind::Food, 0),
            (ResourceKind::Wood, 0),
            (ResourceKind::Stone, 0),
            (ResourceKind::Gold, 150),
        ],
        reward_vip: 40,
    },
    QuestDef {
        id: 7,
        title_key: "quest.7.title",
        desc_key: "quest.7.desc",
        metric: QuestMetric::TechsUpgraded,
        target: 1,
        reward: [
            (ResourceKind::Food, 150),
            (ResourceKind::Wood, 150),
            (ResourceKind::Stone, 100),
            (ResourceKind::Gold, 120),
        ],
        reward_vip: 60,
    },
];

/// Timed world event kinds with real gameplay effects.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum EventKind {
    GoldenGather,
    Muster,
    RoyalFair,
}

impl EventKind {
    #[must_use]
    pub const fn key(self) -> &'static str {
        match self {
            Self::GoldenGather => "golden_gather",
            Self::Muster => "muster",
            Self::RoyalFair => "royal_fair",
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct WorldEvent {
    pub id: u32,
    pub kind: EventKind,
    pub starts_tick: u64,
    pub ends_tick: u64,
    pub reward_food: u64,
    pub reward_gold: u64,
    pub reward_vip: u64,
}

fn seed_world_events() -> Vec<WorldEvent> {
    vec![
        WorldEvent {
            id: 1,
            kind: EventKind::GoldenGather,
            starts_tick: 0,
            ends_tick: 500,
            reward_food: 300,
            reward_gold: 150,
            reward_vip: 50,
        },
        WorldEvent {
            id: 2,
            kind: EventKind::Muster,
            starts_tick: 500,
            ends_tick: 1000,
            reward_food: 0,
            reward_gold: 220,
            reward_vip: 60,
        },
        WorldEvent {
            id: 3,
            kind: EventKind::RoyalFair,
            starts_tick: 1000,
            ends_tick: 1500,
            reward_food: 250,
            reward_gold: 250,
            reward_vip: 80,
        },
    ]
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Notification {
    pub id: u64,
    pub tick: u64,
    pub kind: String,
    pub text_key: String,
    pub arg: u64,
}

pub const VIP_THRESHOLDS: [u64; 10] = [0, 100, 300, 700, 1500, 3000, 6000, 10000, 15000, 20000];

#[must_use]
pub fn vip_level_for(points: u64) -> u8 {
    let mut level = 0u8;
    for (idx, threshold) in VIP_THRESHOLDS.iter().enumerate() {
        if points >= *threshold {
            level = idx as u8;
        }
    }
    level
}

/// Value units per resource unit for the Royal Market (food/wood 1, stone 2, gold 4).
#[must_use]
pub const fn resource_worth(kind: ResourceKind) -> u64 {
    match kind {
        ResourceKind::Food | ResourceKind::Wood => 1,
        ResourceKind::Stone => 2,
        ResourceKind::Gold => 4,
    }
}

/// Market fee in percent before the VIP discount.
pub const TRADE_BASE_FEE_PCT: u64 = 15;
/// Trade orders allowed per rollover window.
pub const TRADE_MAX_PER_WINDOW: u32 = 12;
/// Length of the trade quota window in ticks.
pub const TRADE_WINDOW_TICKS: u64 = 300;
/// Maximum open rallies per alliance (one at a time).
pub const RALLY_WINDOW_TICKS: u64 = 90;
/// Maximum members (joins) in one rally.
pub const RALLY_MAX_JOINS: usize = 8;

/// Effective market fee percent after the VIP discount (never below 5%).
#[must_use]
pub fn trade_fee_pct(vip_level: u8) -> u64 {
    TRADE_BASE_FEE_PCT
        .saturating_sub(u64::from(vip_level))
        .max(5)
}

/// Royal Market state as seen by one player.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct TradeView {
    pub trades_used: u32,
    pub trades_cap: u32,
    pub fee_pct: u64,
    pub window_remaining_ticks: u64,
    #[serde(default)]
    pub worth: [u64; 4],
}

/// One governor's pledged troops in an alliance rally.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct RallyJoin {
    pub player_id: PlayerId,
    pub troops: TroopCounts,
}

/// Alliance rally: pooled troops attack a barbarian camp when launched.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Rally {
    pub id: u64,
    pub alliance_id: u32,
    pub leader: PlayerId,
    pub from: WorldPos,
    pub target: WorldPos,
    pub camp_id: u32,
    pub created_tick: u64,
    pub expire_tick: u64,
    pub joins: Vec<RallyJoin>,
}

/// Snapshot view of an open rally.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct RallyView {
    pub id: u64,
    pub alliance_id: u32,
    pub leader: PlayerId,
    pub target: WorldPos,
    pub remaining_ticks: u64,
    pub troops: TroopCounts,
    pub joins: Vec<RallyJoin>,
}

/// Active real-time battle at a camp.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Battle {
    pub id: u64,
    pub player_id: PlayerId,
    pub camp_id: u32,
    /// Pass 11: set when the battle is a raid on a rival governor city.
    #[serde(default)]
    pub city_id: Option<u32>,
    pub pos: WorldPos,
    pub march_id: u64,
    pub attacker: TroopCounts,
    pub defender: TroopCounts,
    pub attacker_start: TroopCounts,
    pub defender_start: TroopCounts,
    pub attacker_commander: Option<u32>,
    pub attacker_attack: u64,
    pub attacker_defense: u64,
    pub attacker_health: u64,
    pub round: u32,
    pub max_rounds: u32,
    pub started_tick: u64,
    #[serde(default)]
    pub rally_shares: Vec<RallyJoin>,
}

/// Finished battle summary kept for client feedback.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BattleReport {
    pub battle_id: u64,
    pub player_id: PlayerId,
    pub camp_id: u32,
    #[serde(default)]
    pub city_id: Option<u32>,
    pub pos: WorldPos,
    pub victory: bool,
    pub rounds: u32,
    pub attacker_losses: u32,
    pub defender_losses: u32,
    pub loot_food: u64,
    pub loot_gold: u64,
    pub ended_tick: u64,
}

// ---- Research (Royal Academy), hospital healing and diplomacy ------------

pub const MAX_RESEARCH_LEVEL: u8 = 5;
pub const STARTER_GEMS: u64 = 1200;
pub const HEAL_BATCH_MAX: u32 = 500;
pub const PACT_ACCEPT_TICKS: u64 = 8;

/// Static definition of one academy research topic.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ResearchDef {
    pub id: u8,
    pub key: &'static str,
    pub branch: &'static str,
    pub max_level: u8,
}

/// Ten original research topics: four economy production branches and six
/// military branches (training, march, gathering, defence, attack, medicine).
pub const RESEARCH: [ResearchDef; 10] = [
    ResearchDef {
        id: 0,
        key: "agriculture",
        branch: "economy",
        max_level: MAX_RESEARCH_LEVEL,
    },
    ResearchDef {
        id: 1,
        key: "logging",
        branch: "economy",
        max_level: MAX_RESEARCH_LEVEL,
    },
    ResearchDef {
        id: 2,
        key: "masonry",
        branch: "economy",
        max_level: MAX_RESEARCH_LEVEL,
    },
    ResearchDef {
        id: 3,
        key: "coinage",
        branch: "economy",
        max_level: MAX_RESEARCH_LEVEL,
    },
    ResearchDef {
        id: 4,
        key: "quartermaster",
        branch: "economy",
        max_level: MAX_RESEARCH_LEVEL,
    },
    ResearchDef {
        id: 5,
        key: "logistics",
        branch: "military",
        max_level: MAX_RESEARCH_LEVEL,
    },
    ResearchDef {
        id: 6,
        key: "gathering",
        branch: "economy",
        max_level: MAX_RESEARCH_LEVEL,
    },
    ResearchDef {
        id: 7,
        key: "fortification",
        branch: "military",
        max_level: MAX_RESEARCH_LEVEL,
    },
    ResearchDef {
        id: 8,
        key: "weapon_mastery",
        branch: "military",
        max_level: MAX_RESEARCH_LEVEL,
    },
    ResearchDef {
        id: 9,
        key: "medicine",
        branch: "military",
        max_level: MAX_RESEARCH_LEVEL,
    },
];

/// Look up a research topic by id.
#[must_use]
pub fn research_def(tech: u8) -> Option<&'static ResearchDef> {
    RESEARCH.iter().find(|d| d.id == tech)
}

/// Resource cost for the next research level.
#[must_use]
pub fn research_cost(target_level: u8) -> Vec<(ResourceKind, u64)> {
    let l = u64::from(target_level.max(1));
    vec![
        (ResourceKind::Food, 100 * l),
        (ResourceKind::Wood, 100 * l),
        (ResourceKind::Stone, 80 * l),
        (ResourceKind::Gold, 50 * l),
    ]
}

/// Duration of a research level in ticks.
#[must_use]
pub const fn research_ticks(target_level: u8) -> u32 {
    10 * target_level as u32
}

/// Minimum keep level required for a research level.
#[must_use]
pub const fn research_required_keep(target_level: u8) -> u8 {
    match target_level {
        0 | 1 => 1,
        2 => 3,
        3 => 5,
        4 => 7,
        _ => 9,
    }
}

/// Active academy research order.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ResearchOrder {
    pub tech: u8,
    pub target_level: u8,
    pub remaining_ticks: u32,
    pub total_ticks: u32,
}

/// Active hospital healing order (one batch at a time).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct HealOrder {
    #[serde(default)]
    pub troops: TroopCounts,
    pub count: u32,
    pub remaining_ticks: u32,
    pub total_ticks: u32,
}

/// Speed-up targets for the gem instant-finish order.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum SpeedUpTarget {
    Build,
    Train,
    Research,
    Heal,
}

/// Diplomatic pact kinds between two alliances.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum PactKind {
    Trade,
    Military,
}

impl PactKind {
    #[must_use]
    pub const fn key(self) -> &'static str {
        match self {
            Self::Trade => "trade",
            Self::Military => "military",
        }
    }
}

/// One alliance pact (pending until the partner accepts, or auto-accepted).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Pact {
    pub id: u64,
    pub a: u32,
    pub b: u32,
    pub kind: PactKind,
    pub active: bool,
    pub created_tick: u64,
}

/// Snapshot view of one research topic.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ResearchView {
    pub id: u8,
    pub key: String,
    pub branch: String,
    pub level: u8,
    pub max_level: u8,
    pub active: bool,
    pub remaining_ticks: u32,
    pub total_ticks: u32,
    pub cost_food: u64,
    pub cost_wood: u64,
    pub cost_stone: u64,
    pub cost_gold: u64,
    pub required_keep: u8,
}

/// Snapshot view of the hospital.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize, Default)]
pub struct HospitalView {
    pub wounded: TroopCounts,
    pub capacity: u32,
    pub healing: bool,
    pub heal_count: u32,
    pub heal_remaining_ticks: u32,
    pub heal_total_ticks: u32,
}

/// Snapshot view of one diplomatic pact from the viewer's alliance side.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct PactView {
    pub id: u64,
    pub alliance_id: u32,
    pub name_key: String,
    pub tag: String,
    pub kind: PactKind,
    pub active: bool,
    pub remaining_ticks: u64,
}

/// Snapshot view of a barbarian camp.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct CampView {
    pub id: u32,
    pub level: u8,
    pub x: i32,
    pub y: i32,
    pub troops: TroopCounts,
    pub total_troops: u32,
    pub max_troops: u32,
    pub defeated: bool,
    pub loot_food: u64,
    pub loot_gold: u64,
}

/// Snapshot view of a rival governor city (city-attack target).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct RivalCityView {
    pub id: u32,
    pub name_key: String,
    pub x: i32,
    pub y: i32,
    pub level: u8,
    pub total_troops: u32,
    pub loot_food: u64,
    pub loot_gold: u64,
    pub raided: bool,
}

/// Snapshot view of an active battle.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BattleView {
    pub id: u64,
    pub camp_id: u32,
    #[serde(default)]
    pub city_id: Option<u32>,
    pub x: i32,
    pub y: i32,
    pub attacker: TroopCounts,
    pub defender: TroopCounts,
    pub attacker_total: u32,
    pub defender_total: u32,
    pub attacker_max: u32,
    pub defender_max: u32,
    pub round: u32,
    pub max_rounds: u32,
    pub commander: Option<u32>,
    pub skill_round: bool,
}

/// One governor's share of survivors: `share * survivors / start`, per arm.
fn proportional_troops(
    share: TroopCounts,
    survivors: TroopCounts,
    start: TroopCounts,
) -> TroopCounts {
    let arm = |s_val: u32, sv: u32, st: u32| -> u32 {
        if st == 0 {
            0
        } else {
            u32::try_from(u64::from(s_val) * u64::from(sv) / u64::from(st)).unwrap_or(u32::MAX)
        }
    };
    TroopCounts {
        infantry: arm(share.infantry, survivors.infantry, start.infantry),
        archer: arm(share.archer, survivors.archer, start.archer),
        cavalry: arm(share.cavalry, survivors.cavalry, start.cavalry),
        siege: arm(share.siege, survivors.siege, start.siege),
    }
}

fn troop_power(t: &TroopCounts) -> u64 {
    u64::from(t.infantry) * 10
        + u64::from(t.archer) * 13
        + u64::from(t.cavalry) * 16
        + u64::from(t.siege) * 18
}

/// Remove about `losses` troops from `t`, spreading proportionally across arms.
/// Wounded troops recovered from a battle's losses: `pct` percent of each
/// arm's losses, bounded by the free hospital beds (`space`).
fn distribute_recovery(
    start: &TroopCounts,
    remain: &TroopCounts,
    pct: u64,
    space: u32,
) -> TroopCounts {
    let lost = |s: u32, r: u32| u64::from(s.saturating_sub(r));
    let mut out = TroopCounts {
        infantry: (lost(start.infantry, remain.infantry) * pct / 100).min(u64::from(u32::MAX))
            as u32,
        archer: (lost(start.archer, remain.archer) * pct / 100).min(u64::from(u32::MAX)) as u32,
        cavalry: (lost(start.cavalry, remain.cavalry) * pct / 100).min(u64::from(u32::MAX)) as u32,
        siege: (lost(start.siege, remain.siege) * pct / 100).min(u64::from(u32::MAX)) as u32,
    };
    let total = out.total();
    let space = u64::from(space);
    if total > space && total > 0 {
        let scale = |v: u32| ((u64::from(v) * space) / total).min(u64::from(u32::MAX)) as u32;
        out = TroopCounts {
            infantry: scale(out.infantry),
            archer: scale(out.archer),
            cavalry: scale(out.cavalry),
            siege: scale(out.siege),
        };
    }
    out
}

fn apply_losses(t: &mut TroopCounts, losses: u32) {
    let total = t.total();
    if total == 0 || losses == 0 {
        return;
    }
    let losses = losses.min(total as u32);
    let mut remaining = losses;
    for pass in 0..2 {
        let arms = [&mut t.siege, &mut t.cavalry, &mut t.archer, &mut t.infantry];
        for arm in arms {
            if remaining == 0 {
                break;
            }
            let cur = *arm;
            if cur == 0 {
                continue;
            }
            let share = if pass == 0 {
                ((u64::from(cur) * u64::from(losses)) / total) as u32
            } else {
                remaining
            };
            let take = share.max(1).min(cur).min(remaining);
            *arm -= take;
            remaining -= take;
        }
    }
}

fn battle_damage(
    attacker: &TroopCounts,
    commander_attack: u64,
    skill_round: bool,
    defender_health: u64,
) -> u32 {
    let base = troop_power(attacker);
    let attack_mult = 100 + commander_attack / 8;
    let skill_mult = if skill_round { 135 } else { 100 };
    let health_div = 100 + (defender_health.saturating_sub(800)) / 30;
    let raw = base * attack_mult / 100 * skill_mult / 100;
    let scaled = raw / 150 * 100 / health_div.max(50);
    scaled as u32
}

pub const MAX_BUILD_QUEUE: usize = 4;
pub const MAX_TRAINING_QUEUE: usize = 5;
pub const MAX_TRAINING_BATCH: u32 = 500;
pub const PLAYER_CITY_POS: WorldPos = WorldPos::new(20, 20);
pub const MAX_CHAT_MESSAGES: usize = 100;
pub const MAX_CHAT_LEN: usize = 200;
pub const MAX_ALLIANCE_MEMBERS: usize = 30;

/// Chat channel for kingdom-wide or alliance-only messages.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum ChatChannel {
    Kingdom,
    Alliance,
}

/// Member of an alliance.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct AllianceMember {
    pub player_id: PlayerId,
    pub name: String,
    pub role: String,
    pub power: u64,
    pub online: bool,
    pub npc: bool,
}

/// Request for alliance help on a build/training timer.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct HelpRequest {
    pub id: u64,
    pub player_id: PlayerId,
    pub player_name: String,
    pub kind: String,
    pub target_key: String,
    pub remaining_ticks: u32,
    pub helpers: u8,
    pub max_helpers: u8,
    pub created_tick: u64,
}

/// Territory flag planted by an alliance on the world map.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct AllianceFlag {
    pub id: u64,
    pub alliance_id: u32,
    pub owner: PlayerId,
    pub owner_name: String,
    pub pos: WorldPos,
    pub created_tick: u64,
}

pub const MAX_ALLIANCE_TECHS: usize = 4;
pub const MAX_ALLIANCE_TECH_LEVEL: u8 = 5;
pub const MAX_ALLIANCE_FLAGS: usize = 6;
pub const ALLIANCE_TECH_KEYS: [&str; MAX_ALLIANCE_TECHS] =
    ["economy", "military", "defense", "gathering"];

/// Player or seeded original alliance.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Alliance {
    pub id: u32,
    pub name: String,
    pub tag: String,
    pub leader_id: PlayerId,
    pub leader_name: String,
    pub members: Vec<AllianceMember>,
    pub created_tick: u64,
    #[serde(default)]
    pub treasury: u64,
    #[serde(default)]
    pub tech_levels: [u8; MAX_ALLIANCE_TECHS],
    #[serde(default)]
    pub help_requests: Vec<HelpRequest>,
    #[serde(default)]
    pub flags: Vec<AllianceFlag>,
    #[serde(default)]
    pub contributions: BTreeMap<PlayerId, u64>,
}

/// Chat message stored by the authoritative server.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ChatMessage {
    pub id: u64,
    pub channel: ChatChannel,
    pub alliance_id: Option<u32>,
    pub sender_id: PlayerId,
    pub sender_name: String,
    pub text: String,
    pub tick: u64,
}

/// Client-facing alliance view.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct AllianceView {
    pub id: u32,
    pub name: String,
    pub tag: String,
    pub leader_id: PlayerId,
    pub leader_name: String,
    pub members: Vec<AllianceMember>,
    pub member_count: u32,
    pub total_power: u64,
    pub treasury: u64,
    pub tech_levels: Vec<u8>,
    pub tech_keys: Vec<String>,
    pub help_requests: Vec<HelpRequest>,
    pub flag_count: u32,
    pub contributions: Vec<u64>,
}

impl Alliance {
    #[must_use]
    pub fn view(&self) -> AllianceView {
        AllianceView {
            id: self.id,
            name: self.name.clone(),
            tag: self.tag.clone(),
            leader_id: self.leader_id,
            leader_name: self.leader_name.clone(),
            members: self.members.clone(),
            member_count: self.members.len() as u32,
            total_power: self.members.iter().map(|m| m.power).sum(),
            treasury: self.treasury,
            tech_levels: self.tech_levels.to_vec(),
            tech_keys: ALLIANCE_TECH_KEYS.iter().map(|k| (*k).to_owned()).collect(),
            help_requests: self.help_requests.clone(),
            flag_count: self.flags.len() as u32,
            contributions: self
                .members
                .iter()
                .map(|m| self.contributions.get(&m.player_id).copied().unwrap_or(0))
                .collect(),
        }
    }
}

fn valid_alliance_name(name: &str) -> bool {
    let len = name.chars().count();
    (3..=24).contains(&len) && !name.chars().any(char::is_control) && !name.trim().is_empty()
}

fn valid_alliance_tag(tag: &str) -> bool {
    (2..=5).contains(&tag.len())
        && tag
            .bytes()
            .all(|b| b.is_ascii_uppercase() || b.is_ascii_digit())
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
    #[serde(default)]
    pub camps: BTreeMap<u32, Camp>,
    #[serde(default)]
    pub rival_cities: BTreeMap<u32, RivalCity>,
    #[serde(default)]
    pub battles: BTreeMap<u64, Battle>,
    #[serde(default)]
    next_battle_id: u64,
    #[serde(default)]
    pub battle_reports: Vec<BattleReport>,
    #[serde(default)]
    pub alliances: BTreeMap<u32, Alliance>,
    #[serde(default)]
    next_alliance_id: u32,
    #[serde(default)]
    pub player_alliances: BTreeMap<PlayerId, u32>,
    #[serde(default)]
    pub chats: Vec<ChatMessage>,
    #[serde(default)]
    next_chat_id: u64,
    #[serde(default)]
    pub player_names: BTreeMap<PlayerId, String>,
    #[serde(default)]
    pub resource_nodes: BTreeMap<u32, ResourceNode>,
    #[serde(default)]
    pub world_events: Vec<WorldEvent>,
    #[serde(default)]
    next_help_id: u64,
    #[serde(default)]
    next_flag_id: u64,
    #[serde(default)]
    pub rallies: BTreeMap<u64, Rally>,
    #[serde(default)]
    next_rally_id: u64,
    #[serde(default)]
    pub pacts: Vec<Pact>,
    #[serde(default)]
    next_pact_id: u64,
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
            camps: BTreeMap::new(),
            rival_cities: BTreeMap::new(),
            battles: BTreeMap::new(),
            next_battle_id: 1,
            battle_reports: Vec::new(),
            alliances: BTreeMap::new(),
            next_alliance_id: 1,
            player_alliances: BTreeMap::new(),
            chats: Vec::new(),
            next_chat_id: 1,
            player_names: BTreeMap::new(),
            resource_nodes: BTreeMap::new(),
            world_events: Vec::new(),
            next_help_id: 1,
            next_flag_id: 1,
            rallies: BTreeMap::new(),
            next_rally_id: 1,
            pacts: Vec::new(),
            next_pact_id: 1,
        };
        sim.seed_commanders(player_id);
        sim.seed_camps();
        sim.seed_social(player_id);
        sim.seed_world();
        sim
    }

    fn seed_social(&mut self, player: PlayerId) {
        self.player_names
            .entry(player)
            .or_insert_with(|| "chat.governor".to_owned());
        if !self.alliances.is_empty() {
            return;
        }
        let npc = |id: PlayerId, name: &str, role: &str, power: u64| AllianceMember {
            player_id: id,
            name: name.to_owned(),
            role: role.to_owned(),
            power,
            online: true,
            npc: true,
        };
        let members = vec![
            npc(PlayerId(9001), "npc.arash", "leader", 142_000),
            npc(PlayerId(9002), "npc.bardia", "officer", 118_000),
            npc(PlayerId(9003), "npc.parviz", "officer", 104_500),
            npc(PlayerId(9004), "npc.navid", "member", 86_400),
        ];
        let mut contributions = BTreeMap::new();
        contributions.insert(PlayerId(9001), 120);
        contributions.insert(PlayerId(9002), 80);
        contributions.insert(PlayerId(9003), 60);
        contributions.insert(PlayerId(9004), 30);
        let help_requests = vec![
            HelpRequest {
                id: 900_001,
                player_id: PlayerId(9002),
                player_name: "npc.bardia".to_owned(),
                kind: "build".to_owned(),
                target_key: "lumber_mill".to_owned(),
                remaining_ticks: 24,
                helpers: 0,
                max_helpers: 3,
                created_tick: 0,
            },
            HelpRequest {
                id: 900_002,
                player_id: PlayerId(9003),
                player_name: "npc.parviz".to_owned(),
                kind: "training".to_owned(),
                target_key: "archer".to_owned(),
                remaining_ticks: 18,
                helpers: 0,
                max_helpers: 3,
                created_tick: 0,
            },
        ];
        self.alliances.insert(
            1,
            Alliance {
                id: 1,
                name: "alliance.sun_shield.name".to_owned(),
                tag: "SUN".to_owned(),
                leader_id: PlayerId(9001),
                leader_name: "npc.arash".to_owned(),
                members,
                created_tick: 0,
                treasury: 260,
                tech_levels: [0; MAX_ALLIANCE_TECHS],
                help_requests,
                flags: vec![
                    AllianceFlag {
                        id: 800_001,
                        alliance_id: 1,
                        owner: PlayerId(9001),
                        owner_name: "npc.arash".to_owned(),
                        pos: WorldPos::new(18, 18),
                        created_tick: 0,
                    },
                    AllianceFlag {
                        id: 800_002,
                        alliance_id: 1,
                        owner: PlayerId(9002),
                        owner_name: "npc.bardia".to_owned(),
                        pos: WorldPos::new(17, 21),
                        created_tick: 0,
                    },
                ],
                contributions,
            },
        );
        self.next_alliance_id = 2;
        let seeds: [(ChatChannel, Option<u32>, PlayerId, &str, &str); 5] = [
            (
                ChatChannel::Kingdom,
                None,
                PlayerId(9002),
                "npc.bardia",
                "chat.seed.kingdom.1",
            ),
            (
                ChatChannel::Kingdom,
                None,
                PlayerId(9003),
                "npc.parviz",
                "chat.seed.kingdom.2",
            ),
            (
                ChatChannel::Kingdom,
                None,
                PlayerId(9004),
                "npc.navid",
                "chat.seed.kingdom.3",
            ),
            (
                ChatChannel::Alliance,
                Some(1),
                PlayerId(9001),
                "npc.arash",
                "chat.seed.alliance.1",
            ),
            (
                ChatChannel::Alliance,
                Some(1),
                PlayerId(9002),
                "npc.bardia",
                "chat.seed.alliance.2",
            ),
        ];
        for (channel, alliance_id, sender_id, sender_name, text) in seeds {
            let id = self.next_chat_id;
            self.next_chat_id += 1;
            self.chats.push(ChatMessage {
                id,
                channel,
                alliance_id,
                sender_id,
                sender_name: sender_name.to_owned(),
                text: text.to_owned(),
                tick: 0,
            });
        }
    }

    pub fn set_player_name(&mut self, player: PlayerId, name: &str) {
        let clean: String = name.chars().filter(|c| !c.is_control()).take(24).collect();
        if !clean.trim().is_empty() {
            self.player_names.insert(player, clean.trim().to_owned());
        }
    }

    #[must_use]
    pub fn player_name(&self, player: PlayerId) -> String {
        self.player_names
            .get(&player)
            .cloned()
            .unwrap_or_else(|| "chat.governor".to_owned())
    }

    #[must_use]
    pub fn player_alliance(&self, player: PlayerId) -> Option<&Alliance> {
        self.player_alliances
            .get(&player)
            .and_then(|id| self.alliances.get(id))
    }

    fn member_power(&self, player: PlayerId) -> u64 {
        let mut power = 1000u64;
        if let Some(city) = self.cities.get(&player) {
            for kind in ResourceKind::ALL {
                power = power.saturating_add(city.resources.amount(kind) / 10);
            }
            power = power.saturating_add(city.troops.total().saturating_mul(12));
            power = power.saturating_add(city.resources.amount(ResourceKind::Gold) * 2);
        }
        for c in self.commanders.values().filter(|c| c.owner == player) {
            let equip: u32 = c.equipment.iter().map(|e| u32::from(*e)).sum();
            power = power
                .saturating_add(u64::from(c.level) * 180)
                .saturating_add(u64::from(c.stars) * 600)
                .saturating_add(c.sum_skill_levels() * 90)
                .saturating_add(u64::from(equip) * 220);
        }
        if let Some(city) = self.cities.get(&player) {
            power = power.saturating_add(u64::from(city.vip_level()) * 800);
        }
        power
    }

    pub fn create_alliance(
        &mut self,
        player: PlayerId,
        name: &str,
        tag: &str,
    ) -> Result<u32, TnsError> {
        if !self.cities.contains_key(&player) {
            return Err(TnsError::UnknownPlayer(player.0));
        }
        if self.player_alliances.contains_key(&player) {
            return Err(TnsError::AlreadyInAlliance);
        }
        let clean_name = name.trim();
        let clean_tag = tag.trim();
        if !valid_alliance_name(clean_name) {
            return Err(TnsError::InvalidAllianceName);
        }
        if !valid_alliance_tag(clean_tag) {
            return Err(TnsError::InvalidAllianceTag);
        }
        if self
            .alliances
            .values()
            .any(|a| a.name.eq_ignore_ascii_case(clean_name))
        {
            return Err(TnsError::AllianceNameTaken);
        }
        if self
            .alliances
            .values()
            .any(|a| a.tag.eq_ignore_ascii_case(clean_tag))
        {
            return Err(TnsError::AllianceTagTaken);
        }
        let id = self.next_alliance_id;
        self.next_alliance_id = self.next_alliance_id.saturating_add(1);
        let leader_name = self.player_name(player);
        let power = self.member_power(player);
        let member = AllianceMember {
            player_id: player,
            name: leader_name.clone(),
            role: "leader".to_owned(),
            power,
            online: true,
            npc: false,
        };
        let mut contributions = BTreeMap::new();
        contributions.insert(player, 0);
        let alliance = Alliance {
            id,
            name: clean_name.to_owned(),
            tag: clean_tag.to_owned(),
            leader_id: player,
            leader_name,
            members: vec![member],
            created_tick: self.tick,
            treasury: 0,
            tech_levels: [0; MAX_ALLIANCE_TECHS],
            help_requests: Vec::new(),
            flags: Vec::new(),
            contributions,
        };
        self.alliances.insert(id, alliance);
        self.player_alliances.insert(player, id);
        Ok(id)
    }

    pub fn join_alliance(&mut self, player: PlayerId, alliance_id: u32) -> Result<(), TnsError> {
        if !self.cities.contains_key(&player) {
            return Err(TnsError::UnknownPlayer(player.0));
        }
        if self.player_alliances.contains_key(&player) {
            return Err(TnsError::AlreadyInAlliance);
        }
        let power = self.member_power(player);
        let player_name = self.player_name(player);
        let alliance = self
            .alliances
            .get_mut(&alliance_id)
            .ok_or(TnsError::UnknownAlliance)?;
        if alliance.members.iter().any(|m| m.player_id == player) {
            return Err(TnsError::AlreadyInAlliance);
        }
        if alliance.members.len() >= MAX_ALLIANCE_MEMBERS {
            return Err(TnsError::AllianceFull);
        }
        alliance.members.push(AllianceMember {
            player_id: player,
            name: player_name,
            role: "member".to_owned(),
            power,
            online: true,
            npc: false,
        });
        if let Some(ally) = self.alliances.get_mut(&alliance_id) {
            ally.contributions.entry(player).or_insert(0);
        }
        self.player_alliances.insert(player, alliance_id);
        if let Some(city) = self.cities.get_mut(&player) {
            city.counters.alliance_joined = 1;
        }
        Ok(())
    }

    pub fn leave_alliance(&mut self, player: PlayerId) -> Result<(), TnsError> {
        let alliance_id = self
            .player_alliances
            .remove(&player)
            .ok_or(TnsError::NotInAlliance)?;
        let mut remove_alliance = false;
        if let Some(alliance) = self.alliances.get_mut(&alliance_id) {
            alliance.members.retain(|m| m.player_id != player);
            if alliance.members.is_empty() {
                remove_alliance = true;
            } else if alliance.leader_id == player {
                if let Some(next) = alliance.members.first_mut() {
                    next.role = "leader".to_owned();
                    alliance.leader_id = next.player_id;
                    alliance.leader_name = next.name.clone();
                }
            }
        }
        if remove_alliance {
            self.alliances.remove(&alliance_id);
            self.player_alliances.retain(|_, aid| *aid != alliance_id);
        }
        Ok(())
    }

    pub fn send_chat(
        &mut self,
        player: PlayerId,
        channel: ChatChannel,
        text: &str,
    ) -> Result<u64, TnsError> {
        if !self.cities.contains_key(&player) {
            return Err(TnsError::UnknownPlayer(player.0));
        }
        let clean = text.trim();
        let len = clean.chars().count();
        if len == 0 || len > MAX_CHAT_LEN || clean.chars().any(char::is_control) {
            return Err(TnsError::InvalidChatMessage);
        }
        let alliance_id = match channel {
            ChatChannel::Kingdom => None,
            ChatChannel::Alliance => Some(
                *self
                    .player_alliances
                    .get(&player)
                    .ok_or(TnsError::NotInAlliance)?,
            ),
        };
        let id = self.next_chat_id;
        self.next_chat_id += 1;
        let sender_name = self.player_name(player);
        self.chats.push(ChatMessage {
            id,
            channel,
            alliance_id,
            sender_id: player,
            sender_name,
            text: clean.to_owned(),
            tick: self.tick,
        });
        if self.chats.len() > MAX_CHAT_MESSAGES {
            let excess = self.chats.len() - MAX_CHAT_MESSAGES;
            self.chats.drain(0..excess);
        }
        if let Some(city) = self.cities.get_mut(&player) {
            city.counters.chats_sent = city.counters.chats_sent.saturating_add(1);
        }
        Ok(id)
    }

    fn seed_camps(&mut self) {
        if cfg!(test) && self.camps.is_empty() {
            // deterministic test world still seeds the default camps
        }
        if !self.camps.is_empty() {
            return;
        }
        let defs: [(u32, u8, i32, i32, u32, u32, u32); 3] = [
            (1, 3, 25, 17, 45, 28, 12),
            (2, 4, 16, 25, 60, 38, 18),
            (3, 4, 23, 26, 65, 40, 20),
        ];
        for (id, level, x, y, inf, arch, cav) in defs {
            let troops = TroopCounts {
                infantry: inf,
                archer: arch,
                cavalry: cav,
                siege: 0,
            };
            let loot_food = 150 * u64::from(level);
            let loot_gold = 90 * u64::from(level);
            self.camps.insert(
                id,
                Camp {
                    id,
                    level,
                    pos: WorldPos::new(x, y),
                    troops,
                    initial_troops: troops,
                    defeated_at_tick: None,
                    loot_food,
                    loot_gold,
                },
            );
        }
    }

    fn seed_world(&mut self) {
        if self.world_events.is_empty() {
            self.world_events = seed_world_events();
        }
        if self.rival_cities.is_empty() {
            for (idx, x, y, level) in crate::world::GOVERNOR_CITY_SITES {
                let lv = u32::from(level.max(1));
                let garrison = TroopCounts {
                    infantry: 30 * lv,
                    archer: 20 * lv,
                    cavalry: 10 * lv,
                    siege: 0,
                };
                self.rival_cities.insert(
                    idx,
                    RivalCity {
                        id: idx,
                        name_key: format!("map.city.{idx}"),
                        pos: WorldPos::new(x as i32, y as i32),
                        level,
                        garrison,
                        initial_garrison: garrison,
                        loot_food: 120 * u64::from(level),
                        loot_gold: 80 * u64::from(level),
                        raided_tick: None,
                    },
                );
            }
        }
        if self.resource_nodes.is_empty() {
            let defs: [(u32, ResourceKind, i32, i32, u8, u64); 8] = [
                (1, ResourceKind::Food, 24, 18, 2, 900),
                (2, ResourceKind::Food, 19, 17, 3, 1200),
                (3, ResourceKind::Wood, 16, 24, 2, 900),
                (4, ResourceKind::Wood, 17, 9, 3, 1200),
                (5, ResourceKind::Stone, 25, 23, 2, 800),
                (6, ResourceKind::Stone, 10, 12, 2, 800),
                (7, ResourceKind::Gold, 22, 26, 2, 500),
                (8, ResourceKind::Gold, 7, 18, 3, 700),
            ];
            for (id, kind, x, y, level, amount) in defs {
                self.resource_nodes.insert(
                    id,
                    ResourceNode {
                        id,
                        kind,
                        pos: WorldPos::new(x, y),
                        level,
                        remaining: amount,
                        max: amount,
                    },
                );
            }
        }
    }

    fn notify(&mut self, player: PlayerId, kind: &str, text_key: &str, arg: u64) {
        if let Some(city) = self.cities.get_mut(&player) {
            let id = city.next_notification_id;
            city.next_notification_id = city.next_notification_id.saturating_add(1);
            city.notifications.push(Notification {
                id,
                tick: self.tick,
                kind: kind.to_owned(),
                text_key: text_key.to_owned(),
                arg,
            });
            if city.notifications.len() > 30 {
                let excess = city.notifications.len() - 30;
                city.notifications.drain(0..excess);
            }
        }
    }

    fn active_event(&self) -> Option<&WorldEvent> {
        self.world_events
            .iter()
            .find(|e| self.tick >= e.starts_tick && self.tick < e.ends_tick)
    }

    fn alliance_bonus(&self, player: PlayerId, tech_idx: usize, per_level: u64) -> u64 {
        self.player_alliances
            .get(&player)
            .and_then(|id| self.alliances.get(id))
            .map_or(0, |a| {
                u64::from(a.tech_levels[tech_idx].min(MAX_ALLIANCE_TECH_LEVEL)) * per_level
            })
    }

    fn maybe_create_help_request(
        &mut self,
        player: PlayerId,
        kind: &str,
        target_key: &str,
        remaining_ticks: u32,
    ) {
        let Some(alliance_id) = self.player_alliances.get(&player).copied() else {
            return;
        };
        let player_name = self.player_name(player);
        let id = self.next_help_id;
        self.next_help_id = self.next_help_id.saturating_add(1);
        if let Some(alliance) = self.alliances.get_mut(&alliance_id) {
            if alliance.help_requests.len() >= 12 {
                return;
            }
            alliance.help_requests.push(HelpRequest {
                id,
                player_id: player,
                player_name,
                kind: kind.to_owned(),
                target_key: target_key.to_owned(),
                remaining_ticks,
                helpers: 0,
                max_helpers: 5,
                created_tick: self.tick,
            });
        }
    }

    /// Place a building on the city grid (authoritative placement).
    pub fn place_building(
        &mut self,
        player: PlayerId,
        kind: BuildingKind,
        x: u8,
        y: u8,
    ) -> Result<(), TnsError> {
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        if !(2..=9).contains(&x) || !(2..=9).contains(&y) {
            return Err(TnsError::InvalidPlacement);
        }
        if !city.buildings.contains_key(&kind) {
            return Err(TnsError::UnknownBuilding);
        }
        for other in BuildingKind::ALL {
            if other == kind {
                continue;
            }
            let (ox, oy) = city.building_pos(other);
            let dx = i32::from(x) - i32::from(ox);
            let dy = i32::from(y) - i32::from(oy);
            if dx * dx + dy * dy < 4 {
                return Err(TnsError::PlacementOccupied);
            }
        }
        city.building_positions.insert(kind, (x, y));
        Ok(())
    }

    /// Queue a troop training batch at the barracks.
    pub fn start_training(
        &mut self,
        player: PlayerId,
        arm: TroopArm,
        count: u32,
    ) -> Result<(), TnsError> {
        if count == 0 || count > MAX_TRAINING_BATCH {
            return Err(TnsError::InvalidTraining);
        }
        let muster_event = self.active_event().map(|e| e.kind) == Some(EventKind::Muster);
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        if city.training_queue.len() >= MAX_TRAINING_QUEUE {
            return Err(TnsError::TrainingQueueFull);
        }
        let cost = training_cost(arm, count);
        city.resources.spend_many(&cost)?;
        let barracks_level = city
            .buildings
            .get(&BuildingKind::Barracks)
            .map_or(1, |b| b.level);
        let mut ticks = training_ticks(arm, count, barracks_level);
        let quartermaster = u64::from(city.research_level(4)) * 4;
        if quartermaster > 0 {
            ticks = (ticks.saturating_mul(100) / (100 + quartermaster as u32)).max(2);
        }
        if muster_event {
            ticks = ticks.saturating_mul(3).div_ceil(4).max(2);
        }
        let id = city.next_training_id;
        city.next_training_id = city.next_training_id.saturating_add(1);
        city.training_queue.push(TrainingItem {
            id,
            arm,
            count,
            remaining_ticks: ticks,
            total_ticks: ticks,
        });
        self.maybe_create_help_request(player, "training", arm.key(), ticks);
        Ok(())
    }

    /// Forge the next equipment tier for a commander.
    pub fn forge_commander_equipment(
        &mut self,
        player: PlayerId,
        commander: u32,
        slot: u8,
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
        c.forge_equipment(slot, &mut city.resources)
    }

    /// Exchange one resource for another on the Royal Market. Returns the
    /// amount received after the (VIP-discounted) market fee.
    pub fn trade_resource(
        &mut self,
        player: PlayerId,
        give: ResourceKind,
        want: ResourceKind,
        amount: u64,
    ) -> Result<u64, TnsError> {
        if give == want || amount == 0 || amount > 100_000 {
            return Err(TnsError::InvalidTrade);
        }
        let vip_level = self.cities.get(&player).map_or(0, CityState::vip_level);
        let fee_pct = trade_fee_pct(vip_level).saturating_sub(self.trade_pact_discount(player));
        let received = amount
            .saturating_mul(resource_worth(give))
            .saturating_mul(100 - fee_pct)
            / (resource_worth(want) * 100);
        if received == 0 {
            return Err(TnsError::InvalidTrade);
        }
        let now = self.tick;
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        if now.saturating_sub(city.trade_window_tick) >= TRADE_WINDOW_TICKS {
            city.trade_window_tick = now;
            city.trades_used = 0;
        }
        if city.trades_used >= TRADE_MAX_PER_WINDOW {
            return Err(TnsError::TradeLimitReached);
        }
        let cap = city.resources.cap(want);
        if city.resources.amount(want).saturating_add(received) > cap {
            return Err(TnsError::ResourceCapExceeded {
                resource: want.key().to_owned(),
                cap,
            });
        }
        city.resources.spend(give, amount)?;
        city.resources.add_capped(want, received);
        city.trades_used = city.trades_used.saturating_add(1);
        self.notify(player, "trade", "notify.trade_done", received);
        Ok(received)
    }

    /// Open an alliance rally against a barbarian camp. One open rally per
    /// alliance at a time.
    pub fn start_rally(
        &mut self,
        player: PlayerId,
        from: WorldPos,
        to: WorldPos,
    ) -> Result<u64, TnsError> {
        self.validate_position(from)?;
        self.validate_position(to)?;
        if !self.cities.contains_key(&player) {
            return Err(TnsError::UnknownPlayer(player.0));
        }
        let alliance_id = *self
            .player_alliances
            .get(&player)
            .ok_or(TnsError::NotInAlliance)?;
        let (camp_id, camp_troops) = {
            let camp = self.camp_at(to).ok_or(TnsError::InvalidMarchTarget)?;
            (camp.id, camp.troops)
        };
        let _ = camp_troops;
        if self.camps.get(&camp_id).is_some_and(Camp::is_defeated) {
            return Err(TnsError::CampAlreadyCleared);
        }
        if self.battles.values().any(|b| b.camp_id == camp_id) {
            return Err(TnsError::CampUnderAttack);
        }
        if self.rallies.values().any(|r| r.alliance_id == alliance_id) {
            return Err(TnsError::InvalidRally);
        }
        let id = self.next_rally_id;
        self.next_rally_id = self.next_rally_id.saturating_add(1);
        self.rallies.insert(
            id,
            Rally {
                id,
                alliance_id,
                leader: player,
                from,
                target: to,
                camp_id,
                created_tick: self.tick,
                expire_tick: self.tick.saturating_add(RALLY_WINDOW_TICKS),
                joins: Vec::new(),
            },
        );
        Ok(id)
    }

    /// Pledge troops to an open rally. The troops are escrowed (removed from
    /// the governor's garrison) until the rally launches or is released.
    pub fn join_rally(
        &mut self,
        player: PlayerId,
        rally_id: u64,
        troops: TroopCounts,
    ) -> Result<(), TnsError> {
        if troops.is_empty() {
            return Err(TnsError::InvalidTroops);
        }
        let rally = self.rallies.get(&rally_id).ok_or(TnsError::RallyNotFound)?;
        if self.player_alliances.get(&player).copied() != Some(rally.alliance_id) {
            return Err(TnsError::NotInAlliance);
        }
        if self.tick > rally.expire_tick {
            return Err(TnsError::RallyNotFound);
        }
        let already = rally.joins.iter().any(|j| j.player_id == player);
        if !already && rally.joins.len() >= RALLY_MAX_JOINS {
            return Err(TnsError::InvalidRally);
        }
        self.cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?
            .troops
            .subtract(&troops)?;
        let rally = self
            .rallies
            .get_mut(&rally_id)
            .ok_or(TnsError::RallyNotFound)?;
        if let Some(existing) = rally.joins.iter_mut().find(|j| j.player_id == player) {
            existing.troops.infantry = existing.troops.infantry.saturating_add(troops.infantry);
            existing.troops.archer = existing.troops.archer.saturating_add(troops.archer);
            existing.troops.cavalry = existing.troops.cavalry.saturating_add(troops.cavalry);
            existing.troops.siege = existing.troops.siege.saturating_add(troops.siege);
        } else {
            rally.joins.push(RallyJoin {
                player_id: player,
                troops,
            });
        }
        Ok(())
    }

    /// Sum of all pledged troops in one rally.
    #[must_use]
    pub fn rally_troops(joins: &[RallyJoin]) -> TroopCounts {
        let mut total = TroopCounts::default();
        for join in joins {
            total.infantry = total.infantry.saturating_add(join.troops.infantry);
            total.archer = total.archer.saturating_add(join.troops.archer);
            total.cavalry = total.cavalry.saturating_add(join.troops.cavalry);
            total.siege = total.siege.saturating_add(join.troops.siege);
        }
        total
    }

    /// Return escrowed rally troops to the governors who pledged them.
    fn release_rally(&mut self, rally: &Rally) {
        for join in &rally.joins {
            if let Some(city) = self.cities.get_mut(&join.player_id) {
                city.troops.infantry = city.troops.infantry.saturating_add(join.troops.infantry);
                city.troops.archer = city.troops.archer.saturating_add(join.troops.archer);
                city.troops.cavalry = city.troops.cavalry.saturating_add(join.troops.cavalry);
                city.troops.siege = city.troops.siege.saturating_add(join.troops.siege);
            }
        }
    }

    /// Launch an open rally: the leader marches the pooled troops to the camp.
    pub fn launch_rally(&mut self, player: PlayerId, rally_id: u64) -> Result<u64, TnsError> {
        let rally = self
            .rallies
            .get(&rally_id)
            .cloned()
            .ok_or(TnsError::RallyNotFound)?;
        if rally.leader != player
            || self.player_alliances.get(&player).copied() != Some(rally.alliance_id)
        {
            return Err(TnsError::InvalidRally);
        }
        if self.tick > rally.expire_tick {
            return Err(TnsError::RallyNotFound);
        }
        let camp = self
            .camps
            .get(&rally.camp_id)
            .filter(|c| !c.is_defeated())
            .ok_or(TnsError::CampAlreadyCleared)?;
        let _ = camp.id;
        if self.battles.values().any(|b| b.camp_id == rally.camp_id) {
            return Err(TnsError::CampUnderAttack);
        }
        let total = Self::rally_troops(&rally.joins);
        if total.is_empty() {
            return Err(TnsError::InvalidRally);
        }
        if self.active_march_count(player) >= self.config.max_marches_per_player as usize {
            return Err(TnsError::MarchLimitReached);
        }
        let commander = self.active_commander.get(&player).copied();
        let speed_base = commander
            .and_then(|cid| self.commanders.get(&cid))
            .map_or(5_000, |c| c.derived_stats().3.max(1));
        let vip_level = self
            .cities
            .get(&player)
            .map_or(0, |c| u64::from(c.vip_level()));
        let logistics = self.research_pct(player, 5);
        let speed_milli = (u64::from(DEFAULT_SPEED_MILLI_TILES_PER_TICK) * speed_base / 5_000)
            .max(100)
            .saturating_mul(100 + vip_level + logistics)
            / 100;
        let id = self.next_march_id;
        self.next_march_id = self.next_march_id.saturating_add(1);
        let dist = distance_milli(rally.from, rally.target);
        let ticks = travel_ticks(dist, speed_milli.max(1) as u32);
        self.marches.insert(
            id,
            March {
                id,
                owner: player,
                from: rally.from,
                to: rally.target,
                troops: total,
                speed_milli_per_tick: speed_milli.min(u64::from(u32::MAX)) as u32,
                depart_tick: self.tick,
                arrive_tick: self.tick.saturating_add(ticks),
                state: MarchState::Outbound,
                commander,
                kind: MarchKind::Attack,
                node_id: None,
                cargo_kind: None,
                cargo_amount: 0,
                rally_shares: rally.joins.clone(),
                city_id: None,
            },
        );
        self.rallies.remove(&rally_id);
        Ok(id)
    }

    /// Donate city resources to the alliance merit treasury.
    pub fn donate_alliance(
        &mut self,
        player: PlayerId,
        kind: ResourceKind,
        amount: u64,
    ) -> Result<u64, TnsError> {
        if !(10..=5000).contains(&amount) {
            return Err(TnsError::InvalidInput("donation"));
        }
        let alliance_id = *self
            .player_alliances
            .get(&player)
            .ok_or(TnsError::NotInAlliance)?;
        {
            let city = self
                .cities
                .get_mut(&player)
                .ok_or(TnsError::UnknownPlayer(player.0))?;
            city.resources.spend(kind, amount)?;
        }
        let merit = (amount / 2).max(1);
        if let Some(alliance) = self.alliances.get_mut(&alliance_id) {
            alliance.treasury = alliance.treasury.saturating_add(merit);
            let entry = alliance.contributions.entry(player).or_insert(0);
            *entry = entry.saturating_add(merit);
        }
        self.notify(player, "alliance", "notify.alliance_donation", merit);
        Ok(merit)
    }

    pub fn upgrade_alliance_tech(&mut self, player: PlayerId, tech: u8) -> Result<(), TnsError> {
        let idx = usize::from(tech);
        if idx >= MAX_ALLIANCE_TECHS {
            return Err(TnsError::InvalidAllianceTech);
        }
        let alliance_id = *self
            .player_alliances
            .get(&player)
            .ok_or(TnsError::NotInAlliance)?;
        let (level, cost) = {
            let alliance = self
                .alliances
                .get(&alliance_id)
                .ok_or(TnsError::UnknownAlliance)?;
            let level = alliance.tech_levels[idx];
            if level >= MAX_ALLIANCE_TECH_LEVEL {
                return Err(TnsError::AllianceTechMaxLevel);
            }
            (level, u64::from(level + 1) * 100)
        };
        let alliance = self
            .alliances
            .get_mut(&alliance_id)
            .ok_or(TnsError::UnknownAlliance)?;
        if alliance.treasury < cost {
            return Err(TnsError::InsufficientAllianceTreasury);
        }
        alliance.treasury -= cost;
        alliance.tech_levels[idx] = level + 1;
        if let Some(city) = self.cities.get_mut(&player) {
            city.counters.techs_upgraded = city.counters.techs_upgraded.saturating_add(1);
        }
        self.notify(
            player,
            "alliance",
            "notify.alliance_tech",
            u64::from(level + 1),
        );
        Ok(())
    }

    /// Help another alliance member's request; reduces their timer.
    pub fn help_alliance(&mut self, player: PlayerId, request_id: u64) -> Result<(), TnsError> {
        let alliance_id = *self
            .player_alliances
            .get(&player)
            .ok_or(TnsError::NotInAlliance)?;
        let (owner, is_build, target_key) = {
            let alliance = self
                .alliances
                .get(&alliance_id)
                .ok_or(TnsError::UnknownAlliance)?;
            let req = alliance
                .help_requests
                .iter()
                .find(|r| r.id == request_id)
                .ok_or(TnsError::HelpNotAvailable)?;
            if req.player_id == player {
                return Err(TnsError::HelpOwnRequest);
            }
            (req.player_id, req.kind == "build", req.target_key.clone())
        };
        // Apply timer reduction to the owner's active build/training.
        let mut reduced = false;
        if let Some(owner_city) = self.cities.get_mut(&owner) {
            if is_build {
                // reduce any building whose upgrade timer is active (first match)
                for b in owner_city.buildings.values_mut() {
                    if let Some(timer) = b.upgrade.as_mut() {
                        if timer.duration_ticks > 1 {
                            timer.duration_ticks = timer.duration_ticks.saturating_sub(3).max(1);
                        }
                        reduced = true;
                        break;
                    }
                }
            } else if let Some(item) = owner_city.training_queue.first_mut() {
                if item.remaining_ticks > 1 {
                    item.remaining_ticks = item.remaining_ticks.saturating_sub(3).max(1);
                }
                if item.total_ticks > 1 {
                    item.total_ticks = item.total_ticks.saturating_sub(1).max(1);
                }
                reduced = true;
            }
        }
        let _ = (reduced, target_key);
        let complete = {
            let alliance = self
                .alliances
                .get_mut(&alliance_id)
                .ok_or(TnsError::UnknownAlliance)?;
            let req = alliance
                .help_requests
                .iter_mut()
                .find(|r| r.id == request_id)
                .ok_or(TnsError::HelpNotAvailable)?;
            req.helpers = req.helpers.saturating_add(1);
            let done = req.helpers >= req.max_helpers;
            if let Some(entry) = alliance.contributions.get_mut(&player) {
                *entry = entry.saturating_add(5);
            } else {
                alliance.contributions.insert(player, 5);
            }
            alliance.treasury = alliance.treasury.saturating_add(10);
            if done {
                alliance.help_requests.retain(|r| r.id != request_id);
            }
            done
        };
        let _ = complete;
        self.notify(player, "help", "notify.help_sent", 10);
        if self.cities.contains_key(&owner) {
            self.notify(owner, "help", "notify.help_received", 3);
        }
        Ok(())
    }

    pub fn plant_alliance_flag(
        &mut self,
        player: PlayerId,
        pos: WorldPos,
    ) -> Result<u64, TnsError> {
        self.validate_position(pos)?;
        let alliance_id = *self
            .player_alliances
            .get(&player)
            .ok_or(TnsError::NotInAlliance)?;
        let dx = i64::from(pos.x) - i64::from(PLAYER_CITY_POS.x);
        let dy = i64::from(pos.y) - i64::from(PLAYER_CITY_POS.y);
        if dx * dx + dy * dy > 14 * 14 {
            return Err(TnsError::AllianceFlagTooFar);
        }
        let flags = self
            .alliances
            .get(&alliance_id)
            .ok_or(TnsError::UnknownAlliance)?
            .flags
            .clone();
        if flags.len() >= MAX_ALLIANCE_FLAGS {
            return Err(TnsError::AllianceFlagLimit);
        }
        for f in &flags {
            let fx = i64::from(pos.x) - i64::from(f.pos.x);
            let fy = i64::from(pos.y) - i64::from(f.pos.y);
            if fx * fx + fy * fy < 4 {
                return Err(TnsError::AllianceFlagTooClose);
            }
        }
        let id = self.next_flag_id;
        self.next_flag_id = self.next_flag_id.saturating_add(1);
        let owner_name = self.player_name(player);
        if let Some(alliance) = self.alliances.get_mut(&alliance_id) {
            alliance.flags.push(AllianceFlag {
                id,
                alliance_id,
                owner: player,
                owner_name,
                pos,
                created_tick: self.tick,
            });
        }
        if let Some(city) = self.cities.get_mut(&player) {
            city.counters.flags_planted = city.counters.flags_planted.saturating_add(1);
        }
        self.notify(player, "alliance", "notify.flag_planted", id);
        Ok(id)
    }

    pub fn claim_quest(&mut self, player: PlayerId, quest_id: u32) -> Result<(), TnsError> {
        let def = QUESTS
            .iter()
            .find(|q| q.id == quest_id)
            .ok_or(TnsError::UnknownQuest)?;
        let (progress, already) = {
            let city = self
                .cities
                .get(&player)
                .ok_or(TnsError::UnknownPlayer(player.0))?;
            (
                city.counters.value(def.metric).min(def.target),
                city.claimed_quests.contains(&quest_id),
            )
        };
        if already {
            return Err(TnsError::QuestAlreadyClaimed);
        }
        if progress < def.target {
            return Err(TnsError::QuestNotComplete);
        }
        if let Some(city) = self.cities.get_mut(&player) {
            city.claimed_quests.push(quest_id);
            for (kind, amount) in def.reward {
                if amount > 0 {
                    city.resources.add_capped(kind, amount);
                }
            }
            city.vip_points = city.vip_points.saturating_add(def.reward_vip);
        }
        self.notify(player, "quest", "notify.quest_claimed", u64::from(quest_id));
        Ok(())
    }

    pub fn claim_event(&mut self, player: PlayerId, event_id: u32) -> Result<(), TnsError> {
        let event = self
            .world_events
            .iter()
            .find(|e| e.id == event_id)
            .cloned()
            .ok_or(TnsError::UnknownEvent)?;
        if self.tick < event.ends_tick {
            return Err(TnsError::EventNotClaimable);
        }
        {
            let city = self
                .cities
                .get(&player)
                .ok_or(TnsError::UnknownPlayer(player.0))?;
            if city.claimed_events.contains(&event_id) {
                return Err(TnsError::EventAlreadyClaimed);
            }
        }
        if let Some(city) = self.cities.get_mut(&player) {
            city.claimed_events.push(event_id);
            if event.reward_food > 0 {
                city.resources
                    .add_capped(ResourceKind::Food, event.reward_food);
            }
            if event.reward_gold > 0 {
                city.resources
                    .add_capped(ResourceKind::Gold, event.reward_gold);
            }
            city.vip_points = city.vip_points.saturating_add(event.reward_vip);
        }
        self.notify(player, "event", "notify.event_claimed", u64::from(event_id));
        Ok(())
    }

    #[must_use]
    pub fn camp_at(&self, pos: WorldPos) -> Option<&Camp> {
        self.camps.values().find(|c| c.pos == pos)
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
        self.seed_camps();
        self.seed_social(player_id);
        self.seed_world();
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
        let new_level: u8;
        {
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
            c.train(&mut city.resources)?;
            city.counters.commanders_trained = city.counters.commanders_trained.saturating_add(1);
            new_level = c.level;
        }
        self.notify(
            player,
            "commander",
            "notify.commander_trained",
            u64::from(new_level),
        );
        Ok(())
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
            .filter(|m| m.owner == player && m.state != MarchState::Arrived)
            .count()
    }

    /// Begin a building upgrade: spend resources, start timer.
    /// Research bonus in percentage points (10 % per level, 0 at level 0).
    #[must_use]
    pub fn research_pct(&self, player: PlayerId, tech: u8) -> u64 {
        self.cities
            .get(&player)
            .map_or(0, |c| u64::from(c.research_level(tech)))
            * 10
    }

    /// Hospital capacity: base + keep level + VIP + medicine research.
    #[must_use]
    pub fn hospital_capacity(&self, player: PlayerId) -> u32 {
        let Some(city) = self.cities.get(&player) else {
            return 0;
        };
        let keep = city
            .building(BuildingKind::Keep)
            .map_or(1, |b| u32::from(b.level));
        let capacity = 300
            + keep * 120
            + u32::from(city.vip_level()) * 20
            + u32::from(city.research_level(9)) * 40;
        capacity.min(20_000)
    }

    /// Gems needed to instantly finish a timer with `remaining` ticks left.
    #[must_use]
    pub fn gem_cost(remaining_ticks: u32) -> u64 {
        u64::from(remaining_ticks).div_ceil(2).max(1)
    }

    /// Start researching the next level of one academy topic.
    pub fn start_research(&mut self, player: PlayerId, tech: u8) -> Result<(), TnsError> {
        let def = research_def(tech).ok_or(TnsError::UnknownResearch)?;
        let vip_level = self
            .cities
            .get(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?
            .vip_level();
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        if city.research.is_some() {
            return Err(TnsError::ResearchBusy);
        }
        let level = city.research_level(tech);
        if level >= def.max_level {
            return Err(TnsError::ResearchMaxLevel);
        }
        let target_level = level + 1;
        let keep = city.building(BuildingKind::Keep).map_or(1, |b| b.level);
        if keep < research_required_keep(target_level) {
            return Err(TnsError::ResearchRequirementNotMet);
        }
        let cost = research_cost(target_level);
        city.resources.spend_many(&cost)?;
        let base = research_ticks(target_level);
        let dur = (base * 100 / (100 + u32::from(vip_level))).max(1);
        city.research = Some(ResearchOrder {
            tech,
            target_level,
            remaining_ticks: dur,
            total_ticks: dur,
        });
        self.notify(
            player,
            "research",
            "notify.research_started",
            u64::from(target_level),
        );
        Ok(())
    }

    /// Send wounded troops into the hospital's healing queue.
    pub fn start_heal(&mut self, player: PlayerId) -> Result<u32, TnsError> {
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        if city.healing.is_some() {
            return Err(TnsError::HealBusy);
        }
        let total = city.wounded_total();
        if total == 0 {
            return Err(TnsError::HospitalEmpty);
        }
        let count = total.min(HEAL_BATCH_MAX);
        let mut left = count;
        let mut picked = TroopCounts::default();
        for slot in [0u8, 1, 2, 3] {
            if left == 0 {
                break;
            }
            let take = match slot {
                0 => city.wounded.infantry.min(left),
                1 => city.wounded.archer.min(left),
                2 => city.wounded.cavalry.min(left),
                _ => city.wounded.siege.min(left),
            };
            match slot {
                0 => {
                    city.wounded.infantry -= take;
                    picked.infantry = take;
                }
                1 => {
                    city.wounded.archer -= take;
                    picked.archer = take;
                }
                2 => {
                    city.wounded.cavalry -= take;
                    picked.cavalry = take;
                }
                _ => {
                    city.wounded.siege -= take;
                    picked.siege = take;
                }
            }
            left -= take;
        }
        let cost = vec![
            (ResourceKind::Food, u64::from(count)),
            (ResourceKind::Wood, u64::from(count)),
        ];
        if let Err(err) = city.resources.spend_many(&cost) {
            // restore the wounded pool on error (no state change on failure)
            city.wounded.infantry = city.wounded.infantry.saturating_add(picked.infantry);
            city.wounded.archer = city.wounded.archer.saturating_add(picked.archer);
            city.wounded.cavalry = city.wounded.cavalry.saturating_add(picked.cavalry);
            city.wounded.siege = city.wounded.siege.saturating_add(picked.siege);
            return Err(err);
        }
        let dur = (count / 20).max(1);
        city.healing = Some(HealOrder {
            troops: picked,
            count,
            remaining_ticks: dur,
            total_ticks: dur,
        });
        self.notify(player, "heal", "notify.heal_started", u64::from(count));
        Ok(count)
    }

    /// Instantly finish the active build / training / research / healing timer
    /// by spending gems. Returns the gems spent.
    pub fn speed_up(&mut self, player: PlayerId, target: SpeedUpTarget) -> Result<u64, TnsError> {
        let now = self.tick;
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        let (spent, kind_key): (u64, &str) = match target {
            SpeedUpTarget::Build => {
                let kind = city
                    .buildings
                    .values()
                    .find(|b| b.upgrade.is_some())
                    .map(|b| b.kind)
                    .ok_or(TnsError::NothingToSpeedUp)?;
                let remaining = city
                    .buildings
                    .get(&kind)
                    .and_then(|b| b.upgrade)
                    .map_or(1, |timer| timer.remaining_ticks(now).max(1));
                let cost = Self::gem_cost(remaining);
                if city.gems < cost {
                    return Err(TnsError::InsufficientGems);
                }
                city.gems -= cost;
                if let Some(b) = city.buildings.get_mut(&kind) {
                    b.upgrade = None;
                    b.level = b.level.saturating_add(1).min(MAX_BUILDING_LEVEL);
                }
                city.counters.buildings_upgraded =
                    city.counters.buildings_upgraded.saturating_add(1);
                (cost, "notify.building_upgraded")
            }
            SpeedUpTarget::Train => {
                let Some(item) = city.training_queue.first().cloned() else {
                    return Err(TnsError::NothingToSpeedUp);
                };
                let cost = Self::gem_cost(item.remaining_ticks.max(1));
                if city.gems < cost {
                    return Err(TnsError::InsufficientGems);
                }
                city.gems -= cost;
                city.training_queue.remove(0);
                item.arm.add_to(&mut city.troops, item.count);
                city.counters.troops_trained = city
                    .counters
                    .troops_trained
                    .saturating_add(u64::from(item.count));
                (cost, "notify.training_done")
            }
            SpeedUpTarget::Research => {
                let Some(order) = city.research.clone() else {
                    return Err(TnsError::NothingToSpeedUp);
                };
                let cost = Self::gem_cost(order.remaining_ticks.max(1));
                if city.gems < cost {
                    return Err(TnsError::InsufficientGems);
                }
                city.gems -= cost;
                city.research = None;
                *city.research_levels.entry(order.tech).or_insert(0) = order.target_level;
                (cost, "notify.research_done")
            }
            SpeedUpTarget::Heal => {
                let Some(order) = city.healing.clone() else {
                    return Err(TnsError::NothingToSpeedUp);
                };
                let cost = Self::gem_cost(order.remaining_ticks.max(1));
                if city.gems < cost {
                    return Err(TnsError::InsufficientGems);
                }
                city.gems -= cost;
                city.healing = None;
                city.troops.infantry = city.troops.infantry.saturating_add(order.troops.infantry);
                city.troops.archer = city.troops.archer.saturating_add(order.troops.archer);
                city.troops.cavalry = city.troops.cavalry.saturating_add(order.troops.cavalry);
                city.troops.siege = city.troops.siege.saturating_add(order.troops.siege);
                (cost, "notify.heal_done")
            }
        };
        self.notify(player, "speedup", kind_key, spent);
        Ok(spent)
    }

    /// Propose a diplomatic pact with another alliance (pending for a few ticks).
    pub fn propose_pact(
        &mut self,
        player: PlayerId,
        alliance: u32,
        kind: PactKind,
    ) -> Result<u64, TnsError> {
        let my = *self
            .player_alliances
            .get(&player)
            .ok_or(TnsError::NotInAlliance)?;
        if my == alliance {
            return Err(TnsError::CannotPactWithSelf);
        }
        if !self.alliances.contains_key(&alliance) {
            return Err(TnsError::UnknownAlliance);
        }
        let exists = self.pacts.iter().any(|p| {
            p.kind == kind && ((p.a == my && p.b == alliance) || (p.a == alliance && p.b == my))
        });
        if exists {
            return Err(TnsError::PactExists);
        }
        let id = self.next_pact_id;
        self.next_pact_id = self.next_pact_id.saturating_add(1);
        self.pacts.push(Pact {
            id,
            a: my,
            b: alliance,
            kind,
            active: false,
            created_tick: self.tick,
        });
        self.notify(player, "diplomacy", "notify.pact_offered", id);
        Ok(id)
    }

    /// Accept or decline a pending pact (called by a member of the partner).
    pub fn respond_pact(
        &mut self,
        player: PlayerId,
        pact: u64,
        accept: bool,
    ) -> Result<(), TnsError> {
        let my = *self
            .player_alliances
            .get(&player)
            .ok_or(TnsError::NotInAlliance)?;
        let pos = self
            .pacts
            .iter()
            .position(|p| p.id == pact)
            .ok_or(TnsError::PactNotFound)?;
        if self.pacts[pos].b != my && self.pacts[pos].a != my {
            return Err(TnsError::PactNotFound);
        }
        if accept {
            if let Some(p) = self.pacts.get_mut(pos) {
                p.active = true;
            }
            self.notify(player, "diplomacy", "notify.pact_signed", pact);
        } else {
            self.pacts.remove(pos);
        }
        Ok(())
    }

    /// Break an active or pending pact.
    pub fn break_pact(&mut self, player: PlayerId, pact: u64) -> Result<(), TnsError> {
        let my = *self
            .player_alliances
            .get(&player)
            .ok_or(TnsError::NotInAlliance)?;
        let pos = self
            .pacts
            .iter()
            .position(|p| p.id == pact && (p.a == my || p.b == my))
            .ok_or(TnsError::PactNotFound)?;
        self.pacts.remove(pos);
        self.notify(player, "diplomacy", "notify.pact_broken", pact);
        Ok(())
    }

    /// Active pact of one kind for the player's alliance?
    #[must_use]
    pub fn has_active_pact(&self, player: PlayerId, kind: PactKind) -> bool {
        let Some(my) = self.player_alliances.get(&player) else {
            return false;
        };
        self.pacts
            .iter()
            .any(|p| p.active && p.kind == kind && (p.a == *my || p.b == *my))
    }

    /// Market fee discount (percentage points) from an active trade pact.
    #[must_use]
    pub fn trade_pact_discount(&self, player: PlayerId) -> u64 {
        if self.has_active_pact(player, PactKind::Trade) {
            3
        } else {
            0
        }
    }

    /// Battle support from an active military pact (percentage points).
    #[must_use]
    pub fn military_pact_bonus(&self, player: PlayerId) -> u64 {
        if self.has_active_pact(player, PactKind::Military) {
            10
        } else {
            0
        }
    }

    pub fn start_upgrade(&mut self, player: PlayerId, kind: BuildingKind) -> Result<(), TnsError> {
        let tick = self.tick;
        let vip_level = self
            .cities
            .get(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?
            .vip_level();
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        let building = city.buildings.get(&kind).ok_or(TnsError::UnknownBuilding)?;
        if building.upgrade.is_some() || city.build_queue.iter().any(|q| q.building == kind) {
            return Err(TnsError::BuildingBusy);
        }
        if building.level >= MAX_BUILDING_LEVEL {
            return Err(TnsError::MaxBuildingLevel);
        }
        let target_level = building.level + 1;
        let any_active = city.buildings.values().any(|b| b.upgrade.is_some());
        let will_queue = any_active || !city.build_queue.is_empty();
        if will_queue && city.build_queue.len() >= MAX_BUILD_QUEUE {
            return Err(TnsError::BuildQueueFull);
        }
        let cost = kind.upgrade_cost(target_level);
        city.resources.spend_many(&cost)?;
        if will_queue {
            city.build_queue.push(BuildQueueItem {
                building: kind,
                target_level,
            });
            return Ok(());
        }
        let base = kind.upgrade_ticks(target_level);
        let dur = (base * 100 / (100 + u32::from(vip_level))).max(1);
        if let Some(b) = city.buildings.get_mut(&kind) {
            b.upgrade = Some(Timer::new(tick, dur));
        }
        self.maybe_create_help_request(player, "build", kind.key(), dur);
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
        let mut kind = MarchKind::Patrol;
        let mut node_id: Option<u32> = None;
        let mut cargo_kind: Option<ResourceKind> = None;
        let mut city_id: Option<u32> = None;
        if let Some(rcity) = self.rival_cities.values().find(|c| c.pos == to) {
            if rcity.id == 0 {
                return Err(TnsError::InvalidMarchTarget);
            }
            if rcity.is_raided(self.tick) {
                return Err(TnsError::CityAlreadyRaided);
            }
            if self.battles.values().any(|b| b.city_id == Some(rcity.id)) {
                return Err(TnsError::CityUnderAttack);
            }
            kind = MarchKind::CityAttack;
            city_id = Some(rcity.id);
        } else if let Some(camp) = self.camp_at(to) {
            if camp.is_defeated() {
                return Err(TnsError::CampAlreadyCleared);
            }
            if self.battles.values().any(|b| b.camp_id == camp.id) {
                return Err(TnsError::CampUnderAttack);
            }
            kind = MarchKind::Attack;
        } else if let Some(node) = self.resource_nodes.values().find(|n| n.pos == to) {
            if node.remaining == 0 {
                return Err(TnsError::NodeDepleted);
            }
            if self.marches.values().any(|m| {
                m.node_id == Some(node.id)
                    && matches!(m.state, MarchState::Outbound | MarchState::Gathering)
            }) {
                return Err(TnsError::NodeUnderGather);
            }
            kind = MarchKind::Gather;
            node_id = Some(node.id);
            cargo_kind = Some(node.kind);
        }
        let commander = self.active_commander.get(&player).copied();
        let speed_base = commander
            .and_then(|cid| self.commanders.get(&cid))
            .map_or(5_000, |c| c.derived_stats().3.max(1));
        let vip_level = self
            .cities
            .get(&player)
            .map_or(0, |c| u64::from(c.vip_level()));
        let speed_milli = (u64::from(DEFAULT_SPEED_MILLI_TILES_PER_TICK) * speed_base / 5_000)
            .max(100)
            .saturating_mul(100 + vip_level)
            / 100;
        let city = self
            .cities
            .get_mut(&player)
            .ok_or(TnsError::UnknownPlayer(player.0))?;
        city.troops.subtract(&troops)?;
        let dist = distance_milli(from, to);
        let ticks = travel_ticks(dist, speed_milli.max(1) as u32);
        let id = self.next_march_id;
        self.next_march_id += 1;
        let march = March {
            id,
            owner: player,
            from,
            to,
            troops,
            speed_milli_per_tick: speed_milli.min(u64::from(u32::MAX)) as u32,
            depart_tick: self.tick,
            arrive_tick: self.tick + ticks,
            state: MarchState::Outbound,
            commander,
            kind,
            node_id,
            cargo_kind,
            cargo_amount: 0,
            rally_shares: Vec::new(),
            city_id,
        };
        self.marches.insert(id, march);
        Ok(id)
    }

    /// Advance one fixed tick: production, timers, queues, gathering, help,
    /// march arrivals and real-time battles.
    pub fn advance_tick(&mut self) -> Vec<SimEvent> {
        self.tick += 1;
        let now = self.tick;
        let mut events = Vec::new();
        let active_event_kind = self.active_event().map(|e| e.kind);
        let starting_events: Vec<u32> = self
            .world_events
            .iter()
            .filter(|e| e.starts_tick == now)
            .map(|e| e.id)
            .collect();
        let city_ids: Vec<PlayerId> = self.cities.keys().copied().collect();
        let mut completed_builds: Vec<(PlayerId, BuildingKind, u8)> = Vec::new();
        let mut completed_training: Vec<(PlayerId, TroopArm, u32)> = Vec::new();
        let mut queued_starts: Vec<(PlayerId, BuildingKind, u32)> = Vec::new();
        let mut completed_research: Vec<(PlayerId, u8, u8)> = Vec::new();
        let mut completed_heals: Vec<(PlayerId, u32)> = Vec::new();

        for pid in &city_ids {
            let vip_level = self.cities.get(pid).map_or(0, CityState::vip_level);
            let econ_bonus = self.alliance_bonus(*pid, 0, 2);
            let research_res = [
                self.research_pct(*pid, 0),
                self.research_pct(*pid, 1),
                self.research_pct(*pid, 2),
                self.research_pct(*pid, 3),
            ];
            let base_pct = 100 + u64::from(vip_level) + econ_bonus;
            if let Some(city) = self.cities.get_mut(pid) {
                // Production into caps (paused while a building is upgrading).
                for building in city.buildings.values() {
                    if let Some((kind, amount)) = building.production_per_tick() {
                        let pct = base_pct + research_res[kind.index()];
                        let boosted = if pct == 100 {
                            amount
                        } else {
                            (amount.saturating_mul(pct) / 100).max(1)
                        };
                        city.resources.add_capped(kind, boosted);
                    }
                }
                // Building upgrade timers.
                for building in city.buildings.values_mut() {
                    let done = building
                        .upgrade
                        .as_ref()
                        .is_some_and(|timer| timer.is_done(now));
                    if done {
                        building.upgrade = None;
                        building.level = building.level.saturating_add(1).min(MAX_BUILDING_LEVEL);
                        completed_builds.push((*pid, building.kind, building.level));
                    }
                }
                // Single build queue: start the next queued upgrade when free.
                if !city.buildings.values().any(|b| b.upgrade.is_some())
                    && !city.build_queue.is_empty()
                {
                    let item = city.build_queue.remove(0);
                    if let Some(b) = city.buildings.get_mut(&item.building) {
                        if b.level < item.target_level && b.upgrade.is_none() {
                            let base = item.building.upgrade_ticks(item.target_level);
                            let dur = (base * 100 / (100 + u32::from(vip_level))).max(1);
                            b.upgrade = Some(Timer::new(now, dur));
                            queued_starts.push((*pid, item.building, dur));
                        }
                    }
                }
                // Troop training queue (one batch at a time).
                if let Some(item) = city.training_queue.first_mut() {
                    item.remaining_ticks = item.remaining_ticks.saturating_sub(1);
                }
                let done_training = city
                    .training_queue
                    .first()
                    .is_some_and(|item| item.remaining_ticks == 0);
                if done_training {
                    let item = city.training_queue.remove(0);
                    item.arm.add_to(&mut city.troops, item.count);
                    city.counters.troops_trained = city
                        .counters
                        .troops_trained
                        .saturating_add(u64::from(item.count));
                    completed_training.push((*pid, item.arm, item.count));
                }
                // Academy research timer.
                if let Some(order) = city.research.as_mut() {
                    order.remaining_ticks = order.remaining_ticks.saturating_sub(1);
                }
                let research_done = city
                    .research
                    .as_ref()
                    .is_some_and(|order| order.remaining_ticks == 0);
                if research_done {
                    if let Some(order) = city.research.take() {
                        *city.research_levels.entry(order.tech).or_insert(0) = order.target_level;
                        completed_research.push((*pid, order.tech, order.target_level));
                    }
                }
                // Hospital healing timer.
                if let Some(order) = city.healing.as_mut() {
                    order.remaining_ticks = order.remaining_ticks.saturating_sub(1);
                }
                let heal_done = city
                    .healing
                    .as_ref()
                    .is_some_and(|order| order.remaining_ticks == 0);
                if heal_done {
                    if let Some(order) = city.healing.take() {
                        city.troops.infantry =
                            city.troops.infantry.saturating_add(order.troops.infantry);
                        city.troops.archer = city.troops.archer.saturating_add(order.troops.archer);
                        city.troops.cavalry =
                            city.troops.cavalry.saturating_add(order.troops.cavalry);
                        city.troops.siege = city.troops.siege.saturating_add(order.troops.siege);
                        completed_heals.push((*pid, order.count));
                    }
                }
            }
        }

        for (pid, tech, level) in completed_research {
            self.notify(
                pid,
                "research",
                "notify.research_done",
                u64::from(tech) * 100 + u64::from(level),
            );
        }
        for (pid, count) in completed_heals {
            self.notify(pid, "heal", "notify.heal_done", u64::from(count));
        }

        // Pending diplomatic pacts auto-accept after the partner council meets.
        let due_pacts: Vec<(u64, Vec<PlayerId>, u8)> = self
            .pacts
            .iter()
            .filter(|p| !p.active && now.saturating_sub(p.created_tick) >= PACT_ACCEPT_TICKS)
            .map(|p| {
                let members: Vec<PlayerId> = self
                    .cities
                    .keys()
                    .filter(|pid| {
                        self.player_alliances
                            .get(pid)
                            .is_some_and(|aid| *aid == p.a || *aid == p.b)
                    })
                    .copied()
                    .collect();
                (p.id, members, p.kind as u8)
            })
            .collect();
        for (pact_id, members, kind_idx) in due_pacts {
            if let Some(p) = self.pacts.iter_mut().find(|p| p.id == pact_id) {
                p.active = true;
            }
            for pid in members {
                self.notify(pid, "diplomacy", "notify.pact_signed", u64::from(kind_idx));
            }
        }

        for (pid, kind, level) in completed_builds {
            events.push(SimEvent::BuildingUpgraded {
                player_id: pid,
                building: kind,
                level,
            });
            if let Some(city) = self.cities.get_mut(&pid) {
                city.counters.buildings_upgraded =
                    city.counters.buildings_upgraded.saturating_add(1);
            }
            self.notify(pid, "build", "notify.building_upgraded", u64::from(level));
        }
        for (pid, arm, count) in completed_training {
            events.push(SimEvent::TroopTrained {
                player_id: pid,
                arm,
                count,
            });
            self.notify(pid, "training", "notify.training_done", u64::from(count));
        }
        for (pid, kind, dur) in queued_starts {
            self.maybe_create_help_request(pid, "build", kind.key(), dur);
        }
        for eid in starting_events {
            for pid in &city_ids {
                self.notify(*pid, "event", "notify.event_started", u64::from(eid));
            }
        }

        // Alliance help: NPC members help the player's own requests periodically.
        if now % 4 == 0 {
            for pid in &city_ids {
                let Some(aid) = self.player_alliances.get(pid).copied() else {
                    continue;
                };
                let req_ids: Vec<u64> = self
                    .alliances
                    .get(&aid)
                    .map(|a| {
                        a.help_requests
                            .iter()
                            .filter(|r| r.player_id == *pid && r.helpers < r.max_helpers)
                            .map(|r| r.id)
                            .collect()
                    })
                    .unwrap_or_default();
                for rid in req_ids {
                    let mut applied = false;
                    if let Some(city) = self.cities.get_mut(pid) {
                        for b in city.buildings.values_mut() {
                            if let Some(timer) = b.upgrade.as_mut() {
                                if timer.duration_ticks > 1 {
                                    timer.duration_ticks =
                                        timer.duration_ticks.saturating_sub(1).max(1);
                                    applied = true;
                                }
                                break;
                            }
                        }
                        if !applied {
                            if let Some(item) = city.training_queue.first_mut() {
                                if item.remaining_ticks > 1 {
                                    item.remaining_ticks =
                                        item.remaining_ticks.saturating_sub(1).max(1);
                                    applied = true;
                                }
                            }
                        }
                    }
                    let done = if let Some(a) = self.alliances.get_mut(&aid) {
                        if let Some(r) = a.help_requests.iter_mut().find(|r| r.id == rid) {
                            r.helpers = r.helpers.saturating_add(1);
                            r.helpers >= r.max_helpers
                        } else {
                            false
                        }
                    } else {
                        false
                    };
                    if done {
                        if let Some(a) = self.alliances.get_mut(&aid) {
                            a.help_requests.retain(|r| r.id != rid);
                        }
                    }
                    if applied {
                        self.notify(*pid, "help", "notify.help_received", 1);
                    }
                }
            }
        }

        // Sync/prune alliance help requests against live timers.
        let mut build_rem: BTreeMap<PlayerId, u32> = BTreeMap::new();
        let mut train_rem: BTreeMap<PlayerId, u32> = BTreeMap::new();
        for (pid, city) in &self.cities {
            if let Some(rem) = city
                .buildings
                .values()
                .filter_map(|b| b.upgrade.as_ref())
                .map(|t| t.remaining_ticks(now))
                .max()
            {
                build_rem.insert(*pid, rem);
            }
            if let Some(item) = city.training_queue.first() {
                train_rem.insert(*pid, item.remaining_ticks);
            }
        }
        for alliance in self.alliances.values_mut() {
            for req in alliance.help_requests.iter_mut() {
                if req.player_id.0 >= 9000 {
                    // NPC help requests stay open until alliance members help.
                    req.remaining_ticks = req.remaining_ticks.max(1);
                } else if req.kind == "build" {
                    req.remaining_ticks = build_rem.get(&req.player_id).copied().unwrap_or(0);
                } else {
                    req.remaining_ticks = train_rem.get(&req.player_id).copied().unwrap_or(0);
                }
            }
            alliance.help_requests.retain(|req| req.remaining_ticks > 0);
        }

        // --- Alliance rallies: launch as soon as the join window expires ------
        let expired_rallies: Vec<u64> = self
            .rallies
            .values()
            .filter(|r| r.expire_tick <= now)
            .map(|r| r.id)
            .collect();
        for rally_id in expired_rallies {
            let Some(rally) = self.rallies.get(&rally_id).cloned() else {
                continue;
            };
            if Self::rally_troops(&rally.joins).is_empty() {
                self.rallies.remove(&rally_id);
                continue;
            }
            if let Ok(march_id) = self.launch_rally(rally.leader, rally_id) {
                events.push(SimEvent::MarchDeparted {
                    march_id,
                    player_id: rally.leader,
                    to: rally.target,
                });
            } else {
                self.release_rally(&rally);
                self.rallies.remove(&rally_id);
            }
        }

        // --- Marches: returning gather marches reach the city and deliver cargo ---
        let returning_ids: Vec<u64> = self
            .marches
            .values()
            .filter(|m| m.state == MarchState::Returning && now >= m.arrive_tick)
            .map(|m| m.id)
            .collect();
        for march_id in returning_ids {
            let Some(march) = self.marches.get(&march_id).cloned() else {
                continue;
            };
            let mut added = 0u64;
            if let (Some(kind), Some(city)) = (march.cargo_kind, self.cities.get_mut(&march.owner))
            {
                if march.cargo_amount > 0 {
                    added = city.resources.add_capped(kind, march.cargo_amount);
                    city.counters.resources_gathered =
                        city.counters.resources_gathered.saturating_add(added);
                }
            }
            if let Some(m) = self.marches.get_mut(&march_id) {
                m.state = MarchState::Arrived;
                m.cargo_amount = 0;
            }
            events.push(SimEvent::MarchArrived {
                march_id,
                player_id: march.owner,
                at: march.to,
            });
            self.notify(march.owner, "gather", "notify.gather_done", added);
        }

        // --- Gathering marches collect from resource nodes each tick ---
        let gather_ids: Vec<u64> = self
            .marches
            .values()
            .filter(|m| m.state == MarchState::Gathering)
            .map(|m| m.id)
            .collect();
        for march_id in gather_ids {
            let Some(march) = self.marches.get(&march_id).cloned() else {
                continue;
            };
            let mut finish = false;
            let mut gained = 0u64;
            let mut node_kind: Option<ResourceKind> = march.cargo_kind;
            let mut node_pos = march.to;
            if let Some(nid) = march.node_id {
                let vip_level = u64::from(
                    self.cities
                        .get(&march.owner)
                        .map_or(0, CityState::vip_level),
                );
                let tech_bonus = self.alliance_bonus(march.owner, 3, 4);
                let research_gather = self.research_pct(march.owner, 6) / 5;
                if let Some(node) = self.resource_nodes.get_mut(&nid) {
                    let mut rate = 12
                        + u64::from(node.level) * 4
                        + vip_level * 2
                        + tech_bonus
                        + research_gather;
                    if active_event_kind == Some(EventKind::GoldenGather) {
                        rate = rate.saturating_mul(3) / 2;
                    }
                    let capacity = 300 + march.troops.total() * 2;
                    let room = capacity.saturating_sub(march.cargo_amount);
                    let take = rate.min(node.remaining).min(room);
                    node.remaining -= take;
                    gained = take;
                    node_kind = Some(node.kind);
                    node_pos = node.pos;
                    if node.remaining == 0 {
                        finish = true;
                    }
                } else {
                    finish = true;
                }
            } else {
                finish = true;
            }
            let cargo = march.cargo_amount.saturating_add(gained);
            let capacity = 300 + march.troops.total() * 2;
            let gather_elapsed = now.saturating_sub(march.arrive_tick);
            if cargo >= capacity || gather_elapsed >= 25 {
                finish = true;
            }
            if finish {
                let ticks_back = travel_ticks(
                    distance_milli(node_pos, march.from),
                    march.speed_milli_per_tick.max(1),
                );
                if let Some(m) = self.marches.get_mut(&march_id) {
                    m.cargo_amount = cargo;
                    m.cargo_kind = node_kind;
                    m.state = if cargo == 0 {
                        MarchState::Arrived
                    } else {
                        MarchState::Returning
                    };
                    if cargo > 0 {
                        let city_pos = m.from;
                        m.from = node_pos;
                        m.to = city_pos;
                        m.depart_tick = now;
                        m.arrive_tick = now + ticks_back;
                    }
                }
            } else if let Some(m) = self.marches.get_mut(&march_id) {
                m.cargo_amount = cargo;
                m.cargo_kind = node_kind;
            }
        }

        // --- Outbound march arrivals ---
        let arriving: Vec<u64> = self
            .marches
            .values()
            .filter(|m| m.state == MarchState::Outbound && now >= m.arrive_tick)
            .map(|m| m.id)
            .collect();
        for march_id in arriving {
            let Some(march) = self.marches.get(&march_id).cloned() else {
                continue;
            };
            if march.kind == MarchKind::Gather {
                let node_ok = march
                    .node_id
                    .and_then(|nid| self.resource_nodes.get(&nid))
                    .is_some_and(|n| n.remaining > 0);
                if node_ok {
                    if let Some(m) = self.marches.get_mut(&march_id) {
                        m.state = MarchState::Gathering;
                    }
                } else {
                    if let Some(m) = self.marches.get_mut(&march_id) {
                        m.state = MarchState::Arrived;
                    }
                    events.push(SimEvent::MarchArrived {
                        march_id,
                        player_id: march.owner,
                        at: march.to,
                    });
                }
                continue;
            }
            if march.kind == MarchKind::CityAttack {
                let raid_id = march.city_id;
                let can_raid = raid_id.is_some_and(|cid| {
                    self.rival_cities
                        .get(&cid)
                        .is_some_and(|c| !c.garrison.is_empty() && !c.is_raided(now))
                        && !self.battles.values().any(|b| b.city_id == Some(cid))
                });
                if let Some(cid) = raid_id.filter(|_| can_raid) {
                    let (att, def_stat, hp) = march
                        .commander
                        .and_then(|ccid| self.commanders.get(&ccid))
                        .map_or((0, 0, 0), |c| {
                            let (a, d, h, _, _) = c.derived_stats();
                            (a, d, h)
                        });
                    let garrison = self
                        .rival_cities
                        .get(&cid)
                        .map_or(TroopCounts::default(), |c| c.garrison);
                    let battle_id = self.next_battle_id;
                    self.next_battle_id += 1;
                    let battle = Battle {
                        id: battle_id,
                        player_id: march.owner,
                        camp_id: 0,
                        city_id: Some(cid),
                        pos: march.to,
                        march_id,
                        attacker: march.troops,
                        defender: garrison,
                        attacker_start: march.troops,
                        defender_start: garrison,
                        attacker_commander: march.commander,
                        attacker_attack: att,
                        attacker_defense: def_stat,
                        attacker_health: hp,
                        round: 0,
                        max_rounds: 20,
                        started_tick: now,
                        rally_shares: march.rally_shares.clone(),
                    };
                    self.battles.insert(battle_id, battle);
                    if let Some(m) = self.marches.get_mut(&march_id) {
                        m.state = MarchState::AtBattle;
                    }
                    events.push(SimEvent::BattleStarted {
                        battle_id,
                        player_id: march.owner,
                        camp_id: 0,
                    });
                    continue;
                }
            }
            let camp_id = self.camp_at(march.to).map(|c| c.id);
            if let Some(camp_id) = camp_id {
                if self.camps.get(&camp_id).is_some_and(|c| !c.is_defeated())
                    && !self.battles.values().any(|b| b.camp_id == camp_id)
                {
                    let (att, def, hp) = march
                        .commander
                        .and_then(|cid| self.commanders.get(&cid))
                        .map_or((0, 0, 0), |c| {
                            let (a, d, h, _, _) = c.derived_stats();
                            (a, d, h)
                        });
                    let camp_troops = self
                        .camps
                        .get(&camp_id)
                        .map_or(TroopCounts::default(), |c| c.troops);
                    let battle_id = self.next_battle_id;
                    self.next_battle_id += 1;
                    let battle = Battle {
                        id: battle_id,
                        player_id: march.owner,
                        camp_id,
                        city_id: None,
                        pos: march.to,
                        march_id,
                        attacker: march.troops,
                        defender: camp_troops,
                        attacker_start: march.troops,
                        defender_start: camp_troops,
                        attacker_commander: march.commander,
                        attacker_attack: att,
                        attacker_defense: def,
                        attacker_health: hp,
                        round: 0,
                        max_rounds: 20,
                        started_tick: now,
                        rally_shares: march.rally_shares.clone(),
                    };
                    self.battles.insert(battle_id, battle);
                    if let Some(m) = self.marches.get_mut(&march_id) {
                        m.state = MarchState::AtBattle;
                    }
                    events.push(SimEvent::BattleStarted {
                        battle_id,
                        player_id: march.owner,
                        camp_id,
                    });
                    continue;
                }
            }
            if let Some(m) = self.marches.get_mut(&march_id) {
                m.state = MarchState::Arrived;
            }
            events.push(SimEvent::MarchArrived {
                march_id,
                player_id: march.owner,
                at: march.to,
            });
        }

        // Real-time battles advance one round per tick.
        let mut battle_ids: Vec<u64> = self.battles.keys().copied().collect();
        battle_ids.sort_unstable();
        for battle_id in battle_ids {
            let Some(mut battle) = self.battles.get(&battle_id).cloned() else {
                continue;
            };
            battle.round += 1;
            let skill_round = battle.round % 3 == 0;
            let military_bonus = self.alliance_bonus(battle.player_id, 1, 3);
            let defense_bonus = self.alliance_bonus(battle.player_id, 2, 3);
            let research_attack = self.research_pct(battle.player_id, 8);
            let research_defense = self.research_pct(battle.player_id, 7);
            let pact_bonus = self.military_pact_bonus(battle.player_id);
            let atk_dmg = battle_damage(
                &battle.attacker,
                battle.attacker_attack + military_bonus * 10 + research_attack + pact_bonus * 5,
                skill_round,
                battle.attacker_health,
            );
            let def_dmg = battle_damage(
                &battle.defender,
                u64::from(70 + battle.max_rounds),
                false,
                battle.attacker_health
                    + defense_bonus * 100
                    + research_defense * 10
                    + pact_bonus * 40,
            );
            apply_losses(&mut battle.defender, atk_dmg);
            apply_losses(&mut battle.attacker, def_dmg);
            let attacker_dead = battle.attacker.is_empty();
            let defender_dead = battle.defender.is_empty();
            let finished = attacker_dead || defender_dead || battle.round >= battle.max_rounds;
            if !finished {
                self.battles.insert(battle_id, battle);
                continue;
            }
            let victory = if defender_dead && !attacker_dead {
                true
            } else if attacker_dead {
                false
            } else {
                troop_power(&battle.attacker) * battle.defender_start.total().max(1)
                    > troop_power(&battle.defender) * battle.attacker_start.total().max(1)
            };
            let att_losses = battle
                .attacker_start
                .total()
                .saturating_sub(battle.attacker.total()) as u32;
            let def_losses = battle
                .defender_start
                .total()
                .saturating_sub(battle.defender.total()) as u32;
            let mut loot_food = 0;
            let mut loot_gold = 0;
            if let Some(cid) = battle.city_id {
                // Pass 11 city attack: raiding a rival governor city.
                if let Some(rcity) = self.rival_cities.get_mut(&cid) {
                    if victory {
                        loot_food = rcity.loot_food;
                        loot_gold = rcity.loot_gold;
                        if active_event_kind == Some(EventKind::RoyalFair) {
                            loot_food = loot_food.saturating_mul(3) / 2;
                            loot_gold = loot_gold.saturating_mul(3) / 2;
                        }
                        rcity.garrison = battle.defender;
                        rcity.raided_tick = Some(now);
                    } else if battle.round >= battle.max_rounds && !battle.defender.is_empty() {
                        rcity.garrison = battle.defender;
                    }
                }
            } else if let Some(camp) = self.camps.get_mut(&battle.camp_id) {
                if victory {
                    loot_food = camp.loot_food;
                    loot_gold = camp.loot_gold;
                    if active_event_kind == Some(EventKind::RoyalFair) {
                        loot_food = loot_food.saturating_mul(3) / 2;
                        loot_gold = loot_gold.saturating_mul(3) / 2;
                    }
                    camp.troops = battle.defender;
                    camp.defeated_at_tick = Some(now);
                } else if battle.round >= battle.max_rounds && !battle.defender.is_empty() {
                    camp.troops = battle.defender;
                }
            }
            // Rally survivors go home to the governors who pledged them, in
            // proportion to their share; any rounding remainder goes to the
            // rally leader.
            let mut leader_share = battle.attacker;
            for join in &battle.rally_shares {
                let back = proportional_troops(join.troops, battle.attacker, battle.attacker_start);
                leader_share.infantry = leader_share.infantry.saturating_sub(back.infantry);
                leader_share.archer = leader_share.archer.saturating_sub(back.archer);
                leader_share.cavalry = leader_share.cavalry.saturating_sub(back.cavalry);
                leader_share.siege = leader_share.siege.saturating_sub(back.siege);
                if let Some(city) = self.cities.get_mut(&join.player_id) {
                    city.troops.infantry = city.troops.infantry.saturating_add(back.infantry);
                    city.troops.archer = city.troops.archer.saturating_add(back.archer);
                    city.troops.cavalry = city.troops.cavalry.saturating_add(back.cavalry);
                    city.troops.siege = city.troops.siege.saturating_add(back.siege);
                }
            }
            let wounded_pct = 50
                + self.research_pct(battle.player_id, 9)
                + u64::from(
                    self.cities
                        .get(&battle.player_id)
                        .map_or(0, CityState::vip_level),
                ) * 2;
            let hospital_cap = self.hospital_capacity(battle.player_id);
            if let Some(city) = self.cities.get_mut(&battle.player_id) {
                let space = hospital_cap.saturating_sub(city.wounded_total());
                let rec = distribute_recovery(
                    &battle.attacker_start,
                    &battle.attacker,
                    wounded_pct.min(90),
                    space,
                );
                city.wounded.infantry = city.wounded.infantry.saturating_add(rec.infantry);
                city.wounded.archer = city.wounded.archer.saturating_add(rec.archer);
                city.wounded.cavalry = city.wounded.cavalry.saturating_add(rec.cavalry);
                city.wounded.siege = city.wounded.siege.saturating_add(rec.siege);
                if victory {
                    city.resources.add_capped(ResourceKind::Food, loot_food);
                    city.resources.add_capped(ResourceKind::Gold, loot_gold);
                    city.troops.infantry =
                        city.troops.infantry.saturating_add(leader_share.infantry);
                    city.troops.archer = city.troops.archer.saturating_add(leader_share.archer);
                    city.troops.cavalry = city.troops.cavalry.saturating_add(leader_share.cavalry);
                    city.troops.siege = city.troops.siege.saturating_add(leader_share.siege);
                    city.counters.battles_won = city.counters.battles_won.saturating_add(1);
                    city.vip_points = city.vip_points.saturating_add(20);
                } else if !battle.rally_shares.is_empty() {
                    // Defeated or not, the leader keeps the rounding remainder of
                    // the pooled troops.
                    city.troops.infantry =
                        city.troops.infantry.saturating_add(leader_share.infantry);
                    city.troops.archer = city.troops.archer.saturating_add(leader_share.archer);
                    city.troops.cavalry = city.troops.cavalry.saturating_add(leader_share.cavalry);
                    city.troops.siege = city.troops.siege.saturating_add(leader_share.siege);
                }
            }
            if let Some(march) = self.marches.get_mut(&battle.march_id) {
                march.state = MarchState::Arrived;
                march.troops = battle.attacker;
            }
            self.battle_reports.push(BattleReport {
                battle_id,
                player_id: battle.player_id,
                camp_id: battle.camp_id,
                city_id: battle.city_id,
                pos: battle.pos,
                victory,
                rounds: battle.round,
                attacker_losses: att_losses,
                defender_losses: def_losses,
                loot_food,
                loot_gold,
                ended_tick: now,
            });
            if self.battle_reports.len() > 16 {
                let excess = self.battle_reports.len() - 16;
                self.battle_reports.drain(0..excess);
            }
            self.battles.remove(&battle_id);
            events.push(SimEvent::BattleEnded {
                battle_id,
                player_id: battle.player_id,
                camp_id: battle.camp_id,
                victory,
            });
            if victory {
                self.notify(battle.player_id, "battle", "notify.battle_won", loot_gold);
            } else {
                self.notify(
                    battle.player_id,
                    "battle",
                    "notify.battle_lost",
                    att_losses as u64,
                );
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
            .map(|b| {
                let (px, py) = city.building_pos(b.kind);
                BuildingView {
                    kind: b.kind,
                    level: b.level,
                    pos_x: px,
                    pos_y: py,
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
                }
            })
            .collect();
        let marches = self
            .marches
            .values()
            .filter(|m| m.owner == player)
            .map(|m| MarchView {
                id: m.id,
                kind: m.kind,
                city_id: m.city_id,
                from: m.from,
                to: m.to,
                state: m.state,
                depart_tick: m.depart_tick,
                arrive_tick: m.arrive_tick,
                progress_milli: m.progress_milli(self.tick),
                speed_milli_per_tick: m.speed_milli_per_tick,
                troops: m.troops,
                commander: m.commander,
                node_id: m.node_id,
                cargo_kind: m.cargo_kind,
                cargo_amount: m.cargo_amount,
            })
            .collect();
        let camps: Vec<CampView> = self
            .camps
            .values()
            .map(|c| CampView {
                id: c.id,
                level: c.level,
                x: c.pos.x,
                y: c.pos.y,
                troops: c.troops,
                total_troops: c.troops.total() as u32,
                max_troops: c.initial_troops.total() as u32,
                defeated: c.is_defeated(),
                loot_food: c.loot_food,
                loot_gold: c.loot_gold,
            })
            .collect();
        let rival_cities: Vec<RivalCityView> = self
            .rival_cities
            .values()
            .map(|c| RivalCityView {
                id: c.id,
                name_key: c.name_key.clone(),
                x: c.pos.x,
                y: c.pos.y,
                level: c.level,
                total_troops: c.garrison.total() as u32,
                loot_food: c.loot_food,
                loot_gold: c.loot_gold,
                raided: c.is_raided(self.tick),
            })
            .collect();
        let battles: Vec<BattleView> = self
            .battles
            .values()
            .filter(|b| b.player_id == player)
            .map(|b| BattleView {
                id: b.id,
                camp_id: b.camp_id,
                city_id: b.city_id,
                x: b.pos.x,
                y: b.pos.y,
                attacker: b.attacker,
                defender: b.defender,
                attacker_total: b.attacker.total() as u32,
                defender_total: b.defender.total() as u32,
                attacker_max: b.attacker_start.total() as u32,
                defender_max: b.defender_start.total() as u32,
                round: b.round,
                max_rounds: b.max_rounds,
                commander: b.attacker_commander,
                skill_round: b.round > 0 && b.round % 3 == 0,
            })
            .collect();
        let reports: Vec<BattleReport> = self
            .battle_reports
            .iter()
            .filter(|r| r.player_id == player)
            .cloned()
            .collect();
        let my_alliance_id = self.player_alliances.get(&player).copied();
        let alliances: Vec<AllianceView> = self.alliances.values().map(Alliance::view).collect();
        let chats: Vec<ChatMessage> = self
            .chats
            .iter()
            .filter(|m| match m.channel {
                ChatChannel::Kingdom => true,
                ChatChannel::Alliance => m.alliance_id == my_alliance_id,
            })
            .cloned()
            .collect();
        let active = self.active_commander.get(&player).copied();
        let commanders = self
            .commanders
            .values()
            .filter(|c| c.owner == player)
            .map(|c| c.view(Some(c.id) == active))
            .collect();
        let resource_nodes: Vec<ResourceNodeView> = self
            .resource_nodes
            .values()
            .map(|n| ResourceNodeView {
                id: n.id,
                kind: n.kind,
                x: n.pos.x,
                y: n.pos.y,
                level: n.level,
                remaining: n.remaining,
                max: n.max,
            })
            .collect();
        let build_queue: Vec<BuildQueueView> = city
            .build_queue
            .iter()
            .map(|q| BuildQueueView {
                building: q.building,
                target_level: q.target_level,
            })
            .collect();
        let training_queue: Vec<TrainingQueueView> = city
            .training_queue
            .iter()
            .map(|t| TrainingQueueView {
                id: t.id,
                arm: t.arm,
                count: t.count,
                remaining_ticks: t.remaining_ticks,
                total_ticks: t.total_ticks,
            })
            .collect();
        let quests: Vec<QuestView> = QUESTS
            .iter()
            .map(|q| {
                let progress = city.counters.value(q.metric).min(q.target);
                QuestView {
                    id: q.id,
                    title_key: q.title_key.to_owned(),
                    desc_key: q.desc_key.to_owned(),
                    metric: q.metric.key().to_owned(),
                    progress,
                    target: q.target,
                    completed: progress >= q.target,
                    claimed: city.claimed_quests.contains(&q.id),
                    reward_food: q.reward[0].1,
                    reward_wood: q.reward[1].1,
                    reward_stone: q.reward[2].1,
                    reward_gold: q.reward[3].1,
                    reward_vip: q.reward_vip,
                }
            })
            .collect();
        let events_view: Vec<EventView> = self
            .world_events
            .iter()
            .map(|e| {
                let active = self.tick >= e.starts_tick && self.tick < e.ends_tick;
                let completed = self.tick >= e.ends_tick;
                EventView {
                    id: e.id,
                    kind: e.kind,
                    starts_tick: e.starts_tick,
                    ends_tick: e.ends_tick,
                    active,
                    completed,
                    claimed: city.claimed_events.contains(&e.id),
                    remaining_ticks: e.ends_tick.saturating_sub(self.tick),
                    reward_food: e.reward_food,
                    reward_gold: e.reward_gold,
                    reward_vip: e.reward_vip,
                }
            })
            .collect();
        let vip_level = city.vip_level();
        let next_threshold = VIP_THRESHOLDS
            .get(usize::from(vip_level) + 1)
            .copied()
            .unwrap_or(*VIP_THRESHOLDS.last().unwrap_or(&0));
        let vip = VipView {
            points: city.vip_points,
            level: vip_level,
            max_level: (VIP_THRESHOLDS.len() - 1) as u8,
            next_threshold,
            production_bonus_pct: u64::from(vip_level),
            build_speed_pct: u64::from(vip_level),
            march_speed_pct: u64::from(vip_level),
            gather_bonus_pct: u64::from(vip_level),
        };
        let notifications: Vec<NotificationView> = city
            .notifications
            .iter()
            .rev()
            .take(20)
            .map(|n| NotificationView {
                id: n.id,
                tick: n.tick,
                kind: n.kind.clone(),
                text_key: n.text_key.clone(),
                arg: n.arg,
            })
            .collect();
        // Rankings: NPC governors + real players.
        let mut gov_rows: Vec<(String, String, u64, bool, bool)> = Vec::new();
        for alliance in self.alliances.values() {
            for m in &alliance.members {
                if m.npc {
                    gov_rows.push((m.name.clone(), alliance.tag.clone(), m.power, false, true));
                }
            }
            for m in &alliance.members {
                if !m.npc && self.cities.contains_key(&m.player_id) {
                    gov_rows.push((
                        m.name.clone(),
                        alliance.tag.clone(),
                        self.member_power(m.player_id),
                        m.player_id == player,
                        false,
                    ));
                }
            }
        }
        if !self.player_alliances.contains_key(&player) {
            gov_rows.push((
                self.player_name(player),
                "—".to_owned(),
                self.member_power(player),
                true,
                false,
            ));
        }
        gov_rows.sort_by(|a, b| b.2.cmp(&a.2).then_with(|| a.0.cmp(&b.0)));
        let governor_rankings: Vec<RankingEntryView> = gov_rows
            .into_iter()
            .enumerate()
            .map(
                |(idx, (name, tag, power, is_player, is_npc))| RankingEntryView {
                    rank: idx as u32 + 1,
                    name,
                    alliance_tag: tag,
                    power,
                    is_player,
                    is_npc,
                },
            )
            .collect();
        let mut ally_rows: Vec<&Alliance> = self.alliances.values().collect();
        ally_rows.sort_by(|a, b| {
            let pa: u64 = a.members.iter().map(|m| m.power).sum();
            let pb: u64 = b.members.iter().map(|m| m.power).sum();
            pb.cmp(&pa).then_with(|| a.id.cmp(&b.id))
        });
        let alliance_rankings: Vec<AllianceRankingView> = ally_rows
            .into_iter()
            .enumerate()
            .map(|(idx, a)| AllianceRankingView {
                rank: idx as u32 + 1,
                id: a.id,
                name: a.name.clone(),
                tag: a.tag.clone(),
                power: a.members.iter().map(|m| m.power).sum(),
                member_count: a.members.len() as u32,
            })
            .collect();
        let (my_tag, my_aid) = match my_alliance_id.and_then(|id| self.alliances.get(&id)) {
            Some(a) => (a.tag.clone(), Some(a.id)),
            None => ("—".to_owned(), None),
        };
        let keep_level = city.building(BuildingKind::Keep).map_or(1, |b| b.level);
        let player_city = PlayerCityView {
            name: self.player_name(player),
            alliance_tag: my_tag,
            alliance_id: my_aid,
            x: PLAYER_CITY_POS.x,
            y: PLAYER_CITY_POS.y,
            level: keep_level,
        };
        let alliance_flags: Vec<AllianceFlagView> = self
            .alliances
            .values()
            .flat_map(|a| {
                a.flags.iter().map(move |f| AllianceFlagView {
                    id: f.id,
                    alliance_id: a.id,
                    alliance_tag: a.tag.clone(),
                    owner: f.owner_name.clone(),
                    x: f.pos.x,
                    y: f.pos.y,
                })
            })
            .collect();
        let trade_elapsed = self.tick.saturating_sub(city.trade_window_tick);
        let trade_remaining = if city.trades_used == 0 || trade_elapsed >= TRADE_WINDOW_TICKS {
            TRADE_WINDOW_TICKS
        } else {
            TRADE_WINDOW_TICKS - trade_elapsed
        };
        let trade = TradeView {
            trades_used: city.trades_used,
            trades_cap: TRADE_MAX_PER_WINDOW,
            fee_pct: trade_fee_pct(vip_level),
            window_remaining_ticks: trade_remaining,
            worth: [
                resource_worth(ResourceKind::Food),
                resource_worth(ResourceKind::Wood),
                resource_worth(ResourceKind::Stone),
                resource_worth(ResourceKind::Gold),
            ],
        };
        let viewer_alliance = self.player_alliances.get(&player).copied();
        let rallies: Vec<RallyView> = self
            .rallies
            .values()
            .filter(|r| Some(r.alliance_id) == viewer_alliance)
            .map(|r| RallyView {
                id: r.id,
                alliance_id: r.alliance_id,
                leader: r.leader,
                target: r.target,
                remaining_ticks: r.expire_tick.saturating_sub(self.tick),
                troops: Self::rally_troops(&r.joins),
                joins: r.joins.clone(),
            })
            .collect();
        let gems = city.gems;
        let research_views: Vec<ResearchView> = RESEARCH
            .iter()
            .map(|def| {
                let level = city.research_level(def.id);
                let active = city.research.as_ref().is_some_and(|o| o.tech == def.id);
                let target = (level + 1).min(def.max_level);
                let cost = if level < def.max_level {
                    research_cost(target)
                } else {
                    Vec::new()
                };
                let cost_of = |kind: ResourceKind| {
                    cost.iter()
                        .find(|(k, _)| *k == kind)
                        .map_or(0, |(_, amount)| *amount)
                };
                ResearchView {
                    id: def.id,
                    key: def.key.to_owned(),
                    branch: def.branch.to_owned(),
                    level,
                    max_level: def.max_level,
                    active,
                    remaining_ticks: city
                        .research
                        .as_ref()
                        .filter(|o| o.tech == def.id)
                        .map_or(0, |o| o.remaining_ticks),
                    total_ticks: city
                        .research
                        .as_ref()
                        .filter(|o| o.tech == def.id)
                        .map_or(0, |o| o.total_ticks),
                    cost_food: cost_of(ResourceKind::Food),
                    cost_wood: cost_of(ResourceKind::Wood),
                    cost_stone: cost_of(ResourceKind::Stone),
                    cost_gold: cost_of(ResourceKind::Gold),
                    required_keep: research_required_keep(target),
                }
            })
            .collect();
        let hospital = HospitalView {
            wounded: city.wounded,
            capacity: self.hospital_capacity(player),
            healing: city.healing.is_some(),
            heal_count: city.healing.as_ref().map_or(0, |o| o.count),
            heal_remaining_ticks: city.healing.as_ref().map_or(0, |o| o.remaining_ticks),
            heal_total_ticks: city.healing.as_ref().map_or(0, |o| o.total_ticks),
        };
        let diplomacy: Vec<PactView> = self
            .pacts
            .iter()
            .filter_map(|p| {
                let other = if Some(p.a) == my_alliance_id {
                    p.b
                } else if Some(p.b) == my_alliance_id {
                    p.a
                } else {
                    return None;
                };
                let ally = self.alliances.get(&other)?;
                Some(PactView {
                    id: p.id,
                    alliance_id: other,
                    name_key: ally.name.clone(),
                    tag: ally.tag.clone(),
                    kind: p.kind,
                    active: p.active,
                    remaining_ticks: if p.active {
                        0
                    } else {
                        PACT_ACCEPT_TICKS.saturating_sub(self.tick.saturating_sub(p.created_tick))
                    },
                })
            })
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
            camps,
            battles,
            battle_reports: reports,
            alliances,
            chats,
            my_alliance_id,
            state_hash: format!("{:016x}", self.state_hash()),
            resource_nodes,
            build_queue,
            training_queue,
            quests,
            events: events_view,
            vip,
            notifications,
            governor_rankings,
            alliance_rankings,
            player_city,
            alliance_flags,
            trade,
            rallies,
            rival_cities,
            gems,
            research: research_views,
            hospital,
            diplomacy,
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
    pub pos_x: u8,
    pub pos_y: u8,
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
    pub kind: MarchKind,
    #[serde(default)]
    pub city_id: Option<u32>,
    pub from: WorldPos,
    pub to: WorldPos,
    pub state: MarchState,
    pub depart_tick: u64,
    pub arrive_tick: u64,
    pub progress_milli: u32,
    pub speed_milli_per_tick: u32,
    pub troops: TroopCounts,
    pub commander: Option<u32>,
    pub node_id: Option<u32>,
    pub cargo_kind: Option<ResourceKind>,
    pub cargo_amount: u64,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ResourceNodeView {
    pub id: u32,
    pub kind: ResourceKind,
    pub x: i32,
    pub y: i32,
    pub level: u8,
    pub remaining: u64,
    pub max: u64,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BuildQueueView {
    pub building: BuildingKind,
    pub target_level: u8,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct TrainingQueueView {
    pub id: u64,
    pub arm: TroopArm,
    pub count: u32,
    pub remaining_ticks: u32,
    pub total_ticks: u32,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct QuestView {
    pub id: u32,
    pub title_key: String,
    pub desc_key: String,
    pub metric: String,
    pub progress: u64,
    pub target: u64,
    pub completed: bool,
    pub claimed: bool,
    pub reward_food: u64,
    pub reward_wood: u64,
    pub reward_stone: u64,
    pub reward_gold: u64,
    pub reward_vip: u64,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct EventView {
    pub id: u32,
    pub kind: EventKind,
    pub starts_tick: u64,
    pub ends_tick: u64,
    pub active: bool,
    pub completed: bool,
    pub claimed: bool,
    pub remaining_ticks: u64,
    pub reward_food: u64,
    pub reward_gold: u64,
    pub reward_vip: u64,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct VipView {
    pub points: u64,
    pub level: u8,
    pub max_level: u8,
    pub next_threshold: u64,
    pub production_bonus_pct: u64,
    pub build_speed_pct: u64,
    pub march_speed_pct: u64,
    pub gather_bonus_pct: u64,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct NotificationView {
    pub id: u64,
    pub tick: u64,
    pub kind: String,
    pub text_key: String,
    pub arg: u64,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct RankingEntryView {
    pub rank: u32,
    pub name: String,
    pub alliance_tag: String,
    pub power: u64,
    pub is_player: bool,
    pub is_npc: bool,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct AllianceRankingView {
    pub rank: u32,
    pub id: u32,
    pub name: String,
    pub tag: String,
    pub power: u64,
    pub member_count: u32,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct PlayerCityView {
    pub name: String,
    pub alliance_tag: String,
    pub alliance_id: Option<u32>,
    pub x: i32,
    pub y: i32,
    pub level: u8,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct AllianceFlagView {
    pub id: u64,
    pub alliance_id: u32,
    pub alliance_tag: String,
    pub owner: String,
    pub x: i32,
    pub y: i32,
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
    pub camps: Vec<CampView>,
    pub battles: Vec<BattleView>,
    pub battle_reports: Vec<BattleReport>,
    pub alliances: Vec<AllianceView>,
    pub chats: Vec<ChatMessage>,
    pub my_alliance_id: Option<u32>,
    pub state_hash: String,
    pub resource_nodes: Vec<ResourceNodeView>,
    pub build_queue: Vec<BuildQueueView>,
    pub training_queue: Vec<TrainingQueueView>,
    pub quests: Vec<QuestView>,
    pub events: Vec<EventView>,
    pub vip: VipView,
    pub notifications: Vec<NotificationView>,
    pub governor_rankings: Vec<RankingEntryView>,
    pub alliance_rankings: Vec<AllianceRankingView>,
    pub player_city: PlayerCityView,
    pub alliance_flags: Vec<AllianceFlagView>,
    #[serde(default)]
    pub trade: TradeView,
    #[serde(default)]
    pub rallies: Vec<RallyView>,
    #[serde(default)]
    pub rival_cities: Vec<RivalCityView>,
    #[serde(default)]
    pub gems: u64,
    #[serde(default)]
    pub research: Vec<ResearchView>,
    #[serde(default)]
    pub hospital: HospitalView,
    #[serde(default)]
    pub diplomacy: Vec<PactView>,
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
    CreateAlliance {
        name: String,
        tag: String,
    },
    JoinAlliance {
        alliance_id: u32,
    },
    LeaveAlliance,
    SendChat {
        channel: ChatChannel,
        text: String,
    },
    PlaceBuilding {
        building: BuildingKind,
        pos_x: u8,
        pos_y: u8,
    },
    TrainTroops {
        arm: TroopArm,
        count: u32,
    },
    ForgeEquipment {
        commander: u32,
        slot: u8,
    },
    ClaimQuest {
        quest: u32,
    },
    ClaimEvent {
        event: u32,
    },
    DonateAlliance {
        resource: ResourceKind,
        amount: u64,
    },
    UpgradeAllianceTech {
        tech: u8,
    },
    HelpAlliance {
        request: u64,
    },
    PlantAllianceFlag {
        pos: WorldPos,
    },
    TradeResource {
        give: ResourceKind,
        want: ResourceKind,
        amount: u64,
    },
    StartRally {
        from: WorldPos,
        to: WorldPos,
    },
    JoinRally {
        rally: u64,
        troops: TroopCounts,
    },
    LaunchRally {
        rally: u64,
    },
    StartResearch {
        tech: u8,
    },
    SpeedUp {
        target: SpeedUpTarget,
    },
    HealTroops,
    ProposePact {
        alliance: u32,
        kind: PactKind,
    },
    RespondPact {
        pact: u64,
        accept: bool,
    },
    BreakPact {
        pact: u64,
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
            Self::CreateAlliance { .. } => "create_alliance",
            Self::JoinAlliance { .. } => "join_alliance",
            Self::LeaveAlliance => "leave_alliance",
            Self::SendChat { .. } => "send_chat",
            Self::PlaceBuilding { .. } => "place_building",
            Self::TrainTroops { .. } => "train_troops",
            Self::ForgeEquipment { .. } => "forge_equipment",
            Self::ClaimQuest { .. } => "claim_quest",
            Self::ClaimEvent { .. } => "claim_event",
            Self::DonateAlliance { .. } => "donate_alliance",
            Self::UpgradeAllianceTech { .. } => "upgrade_alliance_tech",
            Self::HelpAlliance { .. } => "help_alliance",
            Self::PlantAllianceFlag { .. } => "plant_alliance_flag",
            Self::TradeResource { .. } => "trade_resource",
            Self::StartRally { .. } => "start_rally",
            Self::JoinRally { .. } => "join_rally",
            Self::LaunchRally { .. } => "launch_rally",
            Self::StartResearch { .. } => "start_research",
            Self::SpeedUp { .. } => "speed_up",
            Self::HealTroops => "heal_troops",
            Self::ProposePact { .. } => "propose_pact",
            Self::RespondPact { .. } => "respond_pact",
            Self::BreakPact { .. } => "break_pact",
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
            GameIntent::CreateAlliance { name, tag } => {
                self.create_alliance(player, name, tag)?;
                Ok(Vec::new())
            }
            GameIntent::JoinAlliance { alliance_id } => {
                self.join_alliance(player, *alliance_id)?;
                Ok(Vec::new())
            }
            GameIntent::LeaveAlliance => {
                self.leave_alliance(player)?;
                Ok(Vec::new())
            }
            GameIntent::SendChat { channel, text } => {
                self.send_chat(player, *channel, text)?;
                Ok(Vec::new())
            }
            GameIntent::PlaceBuilding {
                building,
                pos_x,
                pos_y,
            } => {
                self.place_building(player, *building, *pos_x, *pos_y)?;
                Ok(Vec::new())
            }
            GameIntent::TrainTroops { arm, count } => {
                self.start_training(player, *arm, *count)?;
                Ok(Vec::new())
            }
            GameIntent::ForgeEquipment { commander, slot } => {
                self.forge_commander_equipment(player, *commander, *slot)?;
                Ok(Vec::new())
            }
            GameIntent::ClaimQuest { quest } => {
                self.claim_quest(player, *quest)?;
                Ok(Vec::new())
            }
            GameIntent::ClaimEvent { event } => {
                self.claim_event(player, *event)?;
                Ok(Vec::new())
            }
            GameIntent::DonateAlliance { resource, amount } => {
                self.donate_alliance(player, *resource, *amount)?;
                Ok(Vec::new())
            }
            GameIntent::UpgradeAllianceTech { tech } => {
                self.upgrade_alliance_tech(player, *tech)?;
                Ok(Vec::new())
            }
            GameIntent::HelpAlliance { request } => {
                self.help_alliance(player, *request)?;
                Ok(Vec::new())
            }
            GameIntent::PlantAllianceFlag { pos } => {
                self.plant_alliance_flag(player, *pos)?;
                Ok(Vec::new())
            }
            GameIntent::TradeResource { give, want, amount } => {
                self.trade_resource(player, *give, *want, *amount)?;
                Ok(Vec::new())
            }
            GameIntent::StartRally { from, to } => {
                self.start_rally(player, *from, *to)?;
                Ok(Vec::new())
            }
            GameIntent::JoinRally { rally, troops } => {
                self.join_rally(player, *rally, *troops)?;
                Ok(Vec::new())
            }
            GameIntent::LaunchRally { rally } => {
                self.launch_rally(player, *rally)?;
                Ok(Vec::new())
            }
            GameIntent::StartResearch { tech } => {
                self.start_research(player, *tech)?;
                Ok(Vec::new())
            }
            GameIntent::SpeedUp { target } => {
                self.speed_up(player, *target)?;
                Ok(Vec::new())
            }
            GameIntent::HealTroops => {
                self.start_heal(player)?;
                Ok(Vec::new())
            }
            GameIntent::ProposePact { alliance, kind } => {
                self.propose_pact(player, *alliance, *kind)?;
                Ok(Vec::new())
            }
            GameIntent::RespondPact { pact, accept } => {
                self.respond_pact(player, *pact, *accept)?;
                Ok(Vec::new())
            }
            GameIntent::BreakPact { pact } => {
                self.break_pact(player, *pact)?;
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
