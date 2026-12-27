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

impl Camp {
    #[must_use]
    pub fn is_defeated(&self) -> bool {
        self.defeated_at_tick.is_some() || self.troops.is_empty()
    }
}

/// Active real-time battle at a camp.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Battle {
    pub id: u64,
    pub player_id: PlayerId,
    pub camp_id: u32,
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
}

/// Finished battle summary kept for client feedback.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BattleReport {
    pub battle_id: u64,
    pub player_id: PlayerId,
    pub camp_id: u32,
    pub pos: WorldPos,
    pub victory: bool,
    pub rounds: u32,
    pub attacker_losses: u32,
    pub defender_losses: u32,
    pub loot_food: u64,
    pub loot_gold: u64,
    pub ended_tick: u64,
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

/// Snapshot view of an active battle.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BattleView {
    pub id: u64,
    pub camp_id: u32,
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

fn troop_power(t: &TroopCounts) -> u64 {
    u64::from(t.infantry) * 10
        + u64::from(t.archer) * 13
        + u64::from(t.cavalry) * 16
        + u64::from(t.siege) * 18
}

/// Remove about `losses` troops from `t`, spreading proportionally across arms.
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
            battles: BTreeMap::new(),
            next_battle_id: 1,
            battle_reports: Vec::new(),
            alliances: BTreeMap::new(),
            next_alliance_id: 1,
            player_alliances: BTreeMap::new(),
            chats: Vec::new(),
            next_chat_id: 1,
            player_names: BTreeMap::new(),
        };
        sim.seed_commanders(player_id);
        sim.seed_camps();
        sim.seed_social(player_id);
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
            power = power
                .saturating_add(u64::from(c.level) * 180)
                .saturating_add(u64::from(c.stars) * 600)
                .saturating_add(c.sum_skill_levels() * 90);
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
        let alliance = Alliance {
            id,
            name: clean_name.to_owned(),
            tag: clean_tag.to_owned(),
            leader_id: player,
            leader_name,
            members: vec![member],
            created_tick: self.tick,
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
        self.player_alliances.insert(player, alliance_id);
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
        if let Some(camp) = self.camp_at(to) {
            if camp.is_defeated() {
                return Err(TnsError::CampAlreadyCleared);
            }
            if self.battles.values().any(|b| b.camp_id == camp.id) {
                return Err(TnsError::CampUnderAttack);
            }
        }
        let commander = self.active_commander.get(&player).copied();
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
            commander,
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

        // March arrivals: start battles at barbarian camps, otherwise arrive.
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
        let battle_ids: Vec<u64> = self.battles.keys().copied().collect();
        for battle_id in battle_ids {
            let Some(mut battle) = self.battles.get(&battle_id).cloned() else {
                continue;
            };
            battle.round += 1;
            let skill_round = battle.round % 3 == 0;
            let atk_dmg = battle_damage(
                &battle.attacker,
                battle.attacker_attack,
                skill_round,
                battle.attacker_health,
            );
            let def_dmg = battle_damage(
                &battle.defender,
                u64::from(70 + battle.max_rounds),
                false,
                battle.attacker_health,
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
            if let Some(camp) = self.camps.get_mut(&battle.camp_id) {
                if victory {
                    loot_food = camp.loot_food;
                    loot_gold = camp.loot_gold;
                    camp.troops = battle.defender;
                    camp.defeated_at_tick = Some(now);
                } else if battle.round >= battle.max_rounds && !battle.defender.is_empty() {
                    camp.troops = battle.defender;
                }
            }
            if let Some(city) = self.cities.get_mut(&battle.player_id) {
                if victory {
                    city.resources.add_capped(ResourceKind::Food, loot_food);
                    city.resources.add_capped(ResourceKind::Gold, loot_gold);
                    city.troops.infantry = city
                        .troops
                        .infantry
                        .saturating_add(battle.attacker.infantry);
                    city.troops.archer = city.troops.archer.saturating_add(battle.attacker.archer);
                    city.troops.cavalry =
                        city.troops.cavalry.saturating_add(battle.attacker.cavalry);
                    city.troops.siege = city.troops.siege.saturating_add(battle.attacker.siege);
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
                commander: m.commander,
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
        let battles: Vec<BattleView> = self
            .battles
            .values()
            .filter(|b| b.player_id == player)
            .map(|b| BattleView {
                id: b.id,
                camp_id: b.camp_id,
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
    pub commander: Option<u32>,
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
