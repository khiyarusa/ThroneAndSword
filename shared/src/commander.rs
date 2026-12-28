//! Authoritative commander system: original royal commanders, stars, skills,
//! talents and derived army stats. All math is integer-only and deterministic.

use crate::{PlayerId, ResourceKind, ResourcePool, TnsError};
use serde::{Deserialize, Serialize};

pub const MAX_COMMANDER_LEVEL: u8 = 60;
pub const MAX_COMMANDER_STARS: u8 = 5;
pub const MAX_SKILL_LEVEL: u8 = 5;
pub const SKILL_COUNT: usize = 4;
pub const TALENT_COUNT: usize = 4;
pub const TALENT_REQUIRED_STARS: [u8; TALENT_COUNT] = [0, 1, 2, 3];
pub const EQUIPMENT_SLOTS: usize = 3;
pub const MAX_EQUIPMENT_LEVEL: u8 = 5;
pub const EQUIPMENT_SLOT_KEYS: [&str; EQUIPMENT_SLOTS] = ["weapon", "armor", "trinket"];
pub const TRAIN_XP_GAIN: u64 = 80;

/// Original first-slice royal commanders.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum CommanderTemplate {
    Ardeshir,
    Shapur,
    Farrokh,
    Kianoush,
    Mahin,
    Arash,
    Daryush,
    Kaveh,
}

impl CommanderTemplate {
    pub const ALL: [Self; 8] = [
        Self::Ardeshir,
        Self::Shapur,
        Self::Farrokh,
        Self::Kianoush,
        Self::Mahin,
        Self::Arash,
        Self::Daryush,
        Self::Kaveh,
    ];

    #[must_use]
    pub const fn key(self) -> &'static str {
        match self {
            Self::Ardeshir => "ardeshir",
            Self::Shapur => "shapur",
            Self::Farrokh => "farrokh",
            Self::Kianoush => "kianoush",
            Self::Mahin => "mahin",
            Self::Arash => "arash",
            Self::Daryush => "daryush",
            Self::Kaveh => "kaveh",
        }
    }

    #[must_use]
    pub const fn rarity(self) -> Rarity {
        match self {
            Self::Ardeshir => Rarity::Royal,
            Self::Shapur => Rarity::Legendary,
            Self::Farrokh => Rarity::Elite,
            Self::Kianoush => Rarity::Veteran,
            Self::Mahin => Rarity::Royal,
            Self::Arash => Rarity::Legendary,
            Self::Daryush => Rarity::Elite,
            Self::Kaveh => Rarity::Veteran,
        }
    }

    #[must_use]
    pub const fn role(self) -> CommanderRole {
        match self {
            Self::Ardeshir => CommanderRole::Guardian,
            Self::Shapur => CommanderRole::Lancer,
            Self::Farrokh => CommanderRole::Marksman,
            Self::Kianoush => CommanderRole::Engineer,
            Self::Mahin => CommanderRole::Guardian,
            Self::Arash => CommanderRole::Marksman,
            Self::Daryush => CommanderRole::Lancer,
            Self::Kaveh => CommanderRole::Engineer,
        }
    }

    /// Base stats at level 1, star 0: (attack, defense, health, march_speed_bps, capacity).
    #[must_use]
    pub const fn base_stats(self) -> (u64, u64, u64, u64, u64) {
        match self {
            Self::Ardeshir => (112, 138, 980, 5_000, 1_800),
            Self::Shapur => (136, 102, 880, 5_600, 1_550),
            Self::Farrokh => (124, 86, 820, 5_200, 1_400),
            Self::Kianoush => (106, 118, 900, 4_800, 1_650),
            Self::Mahin => (128, 126, 940, 5_300, 1_700),
            Self::Arash => (140, 84, 800, 5_400, 1_400),
            Self::Daryush => (130, 108, 900, 5_800, 1_600),
            Self::Kaveh => (104, 122, 920, 4_700, 1_750),
        }
    }

    #[must_use]
    pub const fn rarity_cost_multiplier(self) -> u64 {
        match self.rarity() {
            Rarity::Veteran => 1,
            Rarity::Elite => 2,
            Rarity::Legendary => 3,
            Rarity::Royal => 4,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Rarity {
    Veteran,
    Elite,
    Legendary,
    Royal,
}

impl Rarity {
    #[must_use]
    pub const fn key(self) -> &'static str {
        match self {
            Self::Veteran => "veteran",
            Self::Elite => "elite",
            Self::Legendary => "legendary",
            Self::Royal => "royal",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum CommanderRole {
    Guardian,
    Lancer,
    Marksman,
    Engineer,
}

impl CommanderRole {
    #[must_use]
    pub const fn key(self) -> &'static str {
        match self {
            Self::Guardian => "guardian",
            Self::Lancer => "lancer",
            Self::Marksman => "marksman",
            Self::Engineer => "engineer",
        }
    }
}

/// Persistent commander progression owned by the authoritative simulation.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Commander {
    pub id: u32,
    pub owner: PlayerId,
    pub template: CommanderTemplate,
    pub level: u8,
    pub xp: u64,
    pub stars: u8,
    pub talent_points: u32,
    pub skill_levels: [u8; SKILL_COUNT],
    pub talents: [bool; TALENT_COUNT],
    #[serde(default)]
    pub equipment: [u8; EQUIPMENT_SLOTS],
}

#[must_use]
pub fn xp_needed(level: u8) -> u64 {
    let lvl = u64::from(level.clamp(1, MAX_COMMANDER_LEVEL));
    100 + (lvl - 1) * 60
}

#[must_use]
pub fn train_food_cost(level: u8) -> u64 {
    let lvl = u64::from(level.max(1));
    120 + lvl * 12
}

#[must_use]
pub fn train_gold_cost(level: u8) -> u64 {
    let lvl = u64::from(level.max(1));
    40 + lvl * 4
}

#[must_use]
pub fn star_stone_cost(target_star: u8) -> u64 {
    220 * u64::from(target_star.max(1))
}

#[must_use]
pub fn star_gold_cost(target_star: u8) -> u64 {
    140 * u64::from(target_star.max(1))
}

#[must_use]
pub fn star_required_level(target_star: u8) -> u8 {
    target_star.max(1).saturating_mul(4)
}

#[must_use]
pub fn skill_required_level(next_level: u8) -> u8 {
    next_level.max(1).saturating_mul(3).saturating_sub(2)
}

#[must_use]
pub fn skill_gold_cost(template: CommanderTemplate, next_level: u8) -> u64 {
    45 * u64::from(next_level.max(1)) * template.rarity_cost_multiplier()
}

impl Commander {
    #[must_use]
    pub fn new_starter(id: u32, owner: PlayerId, template: CommanderTemplate) -> Self {
        Self {
            id,
            owner,
            template,
            level: 1,
            xp: 0,
            stars: 0,
            talent_points: 0,
            skill_levels: [1, 0, 0, 0],
            talents: [false; TALENT_COUNT],
            equipment: [0; EQUIPMENT_SLOTS],
        }
    }

    #[must_use]
    pub fn starter_roster(owner: PlayerId, first_id: u32) -> Vec<Commander> {
        let mut ardeshir = Commander::new_starter(first_id, owner, CommanderTemplate::Ardeshir);
        ardeshir.level = 8;
        ardeshir.stars = 2;
        ardeshir.skill_levels = [3, 2, 1, 1];
        ardeshir.talents = [true, true, false, false];
        ardeshir.talent_points = 7;

        let mut shapur = Commander::new_starter(first_id + 1, owner, CommanderTemplate::Shapur);
        shapur.level = 5;
        shapur.stars = 1;
        shapur.skill_levels = [2, 1, 0, 0];
        shapur.talents = [true, false, false, false];
        shapur.talent_points = 4;

        let mut farrokh = Commander::new_starter(first_id + 2, owner, CommanderTemplate::Farrokh);
        farrokh.level = 3;
        farrokh.skill_levels = [1, 1, 0, 0];
        farrokh.talent_points = 2;

        let kianoush = Commander::new_starter(first_id + 3, owner, CommanderTemplate::Kianoush);

        let mut mahin = Commander::new_starter(first_id + 4, owner, CommanderTemplate::Mahin);
        mahin.level = 4;
        mahin.stars = 1;
        mahin.skill_levels = [1, 1, 0, 0];
        mahin.talents = [true, false, false, false];
        mahin.talent_points = 2;

        let mut arash = Commander::new_starter(first_id + 5, owner, CommanderTemplate::Arash);
        arash.level = 2;
        arash.skill_levels = [1, 0, 0, 0];
        arash.talent_points = 1;

        let mut daryush = Commander::new_starter(first_id + 6, owner, CommanderTemplate::Daryush);
        daryush.level = 2;
        daryush.talent_points = 1;

        let kaveh = Commander::new_starter(first_id + 7, owner, CommanderTemplate::Kaveh);

        vec![
            ardeshir, shapur, farrokh, kianoush, mahin, arash, daryush, kaveh,
        ]
    }

    #[must_use]
    pub fn sum_skill_levels(&self) -> u64 {
        self.skill_levels.iter().map(|l| u64::from(*l)).sum()
    }

    /// Derived authoritative stats: (attack, defense, health, march_speed_bps, capacity).
    #[must_use]
    pub fn derived_stats(&self) -> (u64, u64, u64, u64, u64) {
        let (base_atk, base_def, base_hp, base_speed, base_cap) = self.template.base_stats();
        let lvl_bonus = 6 * u64::from(self.level.saturating_sub(1));
        let star_bonus = 8 * u64::from(self.stars);
        let skill_bonus = 2 * self.sum_skill_levels();
        let atk_pct =
            100 + lvl_bonus + star_bonus + skill_bonus + if self.talents[0] { 6 } else { 0 };
        let def_pct =
            100 + lvl_bonus + star_bonus + skill_bonus + if self.talents[1] { 6 } else { 0 };
        let hp_pct =
            100 + lvl_bonus + star_bonus + skill_bonus + if self.talents[2] { 8 } else { 0 };
        let equip_weapon = u64::from(self.equipment[0]);
        let equip_armor = u64::from(self.equipment[1]);
        let equip_trinket = u64::from(self.equipment[2]);
        let atk_pct = atk_pct + equip_weapon * 8;
        let def_pct = def_pct + equip_armor * 8;
        let hp_pct = hp_pct + equip_armor * 5;
        let speed_pct = 100 + if self.talents[3] { 5 } else { 0 } + equip_trinket * 6;
        let cap_pct =
            100 + star_bonus / 2 + if self.talents[3] { 10 } else { 0 } + equip_trinket * 6;
        (
            base_atk * atk_pct / 100,
            base_def * def_pct / 100,
            base_hp * hp_pct / 100,
            base_speed * speed_pct / 100,
            base_cap * cap_pct / 100,
        )
    }

    /// Cost to forge the next tier of an equipment slot (slot 0 weapon,
    /// 1 armor, 2 trinket). Tier 0 means empty.
    #[must_use]
    pub fn equipment_cost(&self, slot: u8) -> Option<Vec<(ResourceKind, u64)>> {
        let idx = usize::from(slot);
        if idx >= EQUIPMENT_SLOTS {
            return None;
        }
        let next = u64::from(self.equipment[idx]) + 1;
        if next > u64::from(MAX_EQUIPMENT_LEVEL) {
            return None;
        }
        let mult = self.template.rarity_cost_multiplier();
        Some(match idx {
            0 => vec![
                (ResourceKind::Wood, 60 * next * mult),
                (ResourceKind::Gold, 40 * next * mult),
            ],
            1 => vec![
                (ResourceKind::Stone, 70 * next * mult),
                (ResourceKind::Gold, 35 * next * mult),
            ],
            _ => vec![
                (ResourceKind::Food, 50 * next * mult),
                (ResourceKind::Gold, 45 * next * mult),
            ],
        })
    }

    pub fn forge_equipment(
        &mut self,
        slot: u8,
        resources: &mut ResourcePool,
    ) -> Result<(), TnsError> {
        let idx = usize::from(slot);
        if idx >= EQUIPMENT_SLOTS {
            return Err(TnsError::InvalidEquipmentSlot);
        }
        if self.equipment[idx] >= MAX_EQUIPMENT_LEVEL {
            return Err(TnsError::EquipmentMaxLevel);
        }
        let cost = self
            .equipment_cost(slot)
            .ok_or(TnsError::InvalidEquipmentSlot)?;
        resources.spend_many(&cost)?;
        self.equipment[idx] += 1;
        Ok(())
    }

    pub fn train(&mut self, resources: &mut ResourcePool) -> Result<(), TnsError> {
        if self.level >= MAX_COMMANDER_LEVEL {
            return Err(TnsError::CommanderMaxLevel);
        }
        let cost = [
            (ResourceKind::Food, train_food_cost(self.level)),
            (ResourceKind::Gold, train_gold_cost(self.level)),
        ];
        resources.spend_many(&cost)?;
        self.xp = self.xp.saturating_add(TRAIN_XP_GAIN);
        while self.level < MAX_COMMANDER_LEVEL && self.xp >= xp_needed(self.level) {
            self.xp -= xp_needed(self.level);
            self.level += 1;
            self.talent_points = self.talent_points.saturating_add(1);
        }
        if self.level >= MAX_COMMANDER_LEVEL {
            self.xp = 0;
        }
        Ok(())
    }

    pub fn upgrade_skill(
        &mut self,
        skill: u8,
        resources: &mut ResourcePool,
    ) -> Result<(), TnsError> {
        let idx = usize::from(skill);
        if idx >= SKILL_COUNT {
            return Err(TnsError::InvalidSkill);
        }
        let current = self.skill_levels[idx];
        if current >= MAX_SKILL_LEVEL {
            return Err(TnsError::SkillMaxLevel);
        }
        let next = current + 1;
        if self.level < skill_required_level(next) {
            return Err(TnsError::SkillRequirementNotMet);
        }
        let cost = [(ResourceKind::Gold, skill_gold_cost(self.template, next))];
        resources.spend_many(&cost)?;
        self.skill_levels[idx] = next;
        Ok(())
    }

    pub fn star_upgrade(&mut self, resources: &mut ResourcePool) -> Result<(), TnsError> {
        if self.stars >= MAX_COMMANDER_STARS {
            return Err(TnsError::CommanderMaxStars);
        }
        let target = self.stars + 1;
        if self.level < star_required_level(target) {
            return Err(TnsError::StarRequirementNotMet);
        }
        let cost = [
            (ResourceKind::Stone, star_stone_cost(target)),
            (ResourceKind::Gold, star_gold_cost(target)),
        ];
        resources.spend_many(&cost)?;
        self.stars = target;
        self.talent_points = self.talent_points.saturating_add(1);
        Ok(())
    }

    pub fn unlock_talent(&mut self, talent: u8) -> Result<(), TnsError> {
        let idx = usize::from(talent);
        if idx >= TALENT_COUNT {
            return Err(TnsError::InvalidTalent);
        }
        if self.talents[idx] {
            return Err(TnsError::TalentAlreadyUnlocked);
        }
        if self.stars < TALENT_REQUIRED_STARS[idx] {
            return Err(TnsError::TalentLocked);
        }
        if self.talent_points == 0 {
            return Err(TnsError::InsufficientTalentPoints);
        }
        self.talent_points -= 1;
        self.talents[idx] = true;
        Ok(())
    }
}

/// Skill cost/availability line in a commander snapshot.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct SkillUpgradeView {
    pub gold_cost: u64,
    pub required_level: u8,
    pub can_upgrade: bool,
}

/// Authoritative commander line in `SimSnapshot`.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct CommanderView {
    pub id: u32,
    pub template: CommanderTemplate,
    pub rarity: Rarity,
    pub role: CommanderRole,
    pub active: bool,
    pub level: u8,
    pub xp: u64,
    pub xp_needed: u64,
    pub stars: u8,
    pub max_stars: u8,
    pub talent_points: u32,
    pub skill_levels: Vec<u8>,
    pub skill_max_level: u8,
    pub skill_upgrades: Vec<SkillUpgradeView>,
    pub talents_unlocked: Vec<bool>,
    pub talent_required_stars: Vec<u8>,
    pub attack: u64,
    pub defense: u64,
    pub health: u64,
    pub march_speed_bps: u64,
    pub command_capacity: u64,
    pub train_food_cost: u64,
    pub train_gold_cost: u64,
    pub train_xp_gain: u64,
    pub star_stone_cost: u64,
    pub star_gold_cost: u64,
    pub star_required_level: u8,
    pub can_star_upgrade: bool,
    pub can_train: bool,
    pub equipment_levels: Vec<u8>,
    pub equipment_max_level: u8,
    pub equipment_slots: Vec<String>,
    pub equipment_next_costs: Vec<Vec<(String, u64)>>,
}

impl Commander {
    #[must_use]
    pub fn view(&self, active: bool) -> CommanderView {
        let (attack, defense, health, march_speed_bps, command_capacity) = self.derived_stats();
        let skill_upgrades = (0..SKILL_COUNT)
            .map(|idx| {
                let current = self.skill_levels[idx];
                if current >= MAX_SKILL_LEVEL {
                    SkillUpgradeView {
                        gold_cost: 0,
                        required_level: 0,
                        can_upgrade: false,
                    }
                } else {
                    let next = current + 1;
                    let required = skill_required_level(next);
                    SkillUpgradeView {
                        gold_cost: skill_gold_cost(self.template, next),
                        required_level: required,
                        can_upgrade: self.level >= required,
                    }
                }
            })
            .collect();
        let next_star = self.stars + 1;
        let star_requirement = star_required_level(next_star.min(MAX_COMMANDER_STARS));
        CommanderView {
            id: self.id,
            template: self.template,
            rarity: self.template.rarity(),
            role: self.template.role(),
            active,
            level: self.level,
            xp: self.xp,
            xp_needed: xp_needed(self.level),
            stars: self.stars,
            max_stars: MAX_COMMANDER_STARS,
            talent_points: self.talent_points,
            skill_levels: self.skill_levels.to_vec(),
            skill_max_level: MAX_SKILL_LEVEL,
            skill_upgrades,
            talents_unlocked: self.talents.to_vec(),
            talent_required_stars: TALENT_REQUIRED_STARS.to_vec(),
            attack,
            defense,
            health,
            march_speed_bps,
            command_capacity,
            train_food_cost: train_food_cost(self.level),
            train_gold_cost: train_gold_cost(self.level),
            train_xp_gain: TRAIN_XP_GAIN,
            star_stone_cost: if self.stars >= MAX_COMMANDER_STARS {
                0
            } else {
                star_stone_cost(next_star)
            },
            star_gold_cost: if self.stars >= MAX_COMMANDER_STARS {
                0
            } else {
                star_gold_cost(next_star)
            },
            star_required_level: star_requirement,
            can_star_upgrade: self.stars < MAX_COMMANDER_STARS && self.level >= star_requirement,
            can_train: self.level < MAX_COMMANDER_LEVEL,
            equipment_levels: self.equipment.to_vec(),
            equipment_max_level: MAX_EQUIPMENT_LEVEL,
            equipment_slots: EQUIPMENT_SLOT_KEYS
                .iter()
                .map(|s| (*s).to_owned())
                .collect(),
            equipment_next_costs: (0..EQUIPMENT_SLOTS)
                .map(|slot| {
                    self.equipment_cost(slot as u8)
                        .map(|cost| {
                            cost.into_iter()
                                .map(|(kind, amount)| (kind.key().to_owned(), amount))
                                .collect()
                        })
                        .unwrap_or_default()
                })
                .collect(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn starter_roster_is_deterministic_and_complete() {
        let roster = Commander::starter_roster(PlayerId(1), 1);
        assert_eq!(roster.len(), 8);
        assert_eq!(roster[0].template, CommanderTemplate::Ardeshir);
        assert_eq!(roster[4].template, CommanderTemplate::Mahin);
        assert_eq!(roster[7].template, CommanderTemplate::Kaveh);
        assert_eq!(roster.len(), CommanderTemplate::ALL.len());
        assert_eq!(
            roster[0].derived_stats().0,
            112 * (100 + 6 * 7 + 8 * 2 + 2 * 7 + 6) / 100
        );
        for c in &roster {
            assert_eq!(c.owner, PlayerId(1));
            assert!(c.level >= 1 && c.level <= MAX_COMMANDER_LEVEL);
            assert!(c.stars <= MAX_COMMANDER_STARS);
            assert!(c.skill_levels.iter().all(|l| *l <= MAX_SKILL_LEVEL));
        }
    }

    #[test]
    fn training_spends_resources_and_levels_up() {
        let mut c = Commander::new_starter(1, PlayerId(1), CommanderTemplate::Farrokh);
        let mut res = ResourcePool::new([1000, 0, 0, 1000], [5000; 4]);
        for _ in 0..3 {
            c.train(&mut res).unwrap();
        }
        assert!(c.level >= 2);
        assert!(res.amount(ResourceKind::Food) < 1000);
        assert!(res.amount(ResourceKind::Gold) < 1000);
        assert!(c.talent_points >= 1);
    }

    proptest::proptest! {
        #![proptest_config(proptest::prelude::ProptestConfig::with_cases(48))]

        #[test]
        fn commander_progression_keeps_all_bounds_and_stats_monotonic(
            template_idx in 0usize..4,
            actions in proptest::collection::vec((0u8..5, 0u8..4), 0..40),
        ) {
            use proptest::prelude::*;
            let template = CommanderTemplate::ALL[template_idx];
            let mut c = Commander::new_starter(1, PlayerId(1), template);
            let mut res = ResourcePool::new([1_000_000; 4], [1_000_000; 4]);
            let (mut last_atk, mut last_def, mut last_hp, _, _) = c.derived_stats();
            for (kind, arg) in actions {
                let before_level = c.level;
                let before_stars = c.stars;
                let _ = match kind {
                    0 => c.train(&mut res),
                    1 => c.upgrade_skill(arg, &mut res),
                    2 => c.star_upgrade(&mut res),
                    _ => c.unlock_talent(arg),
                };
                prop_assert!(c.level <= MAX_COMMANDER_LEVEL);
                prop_assert!(c.stars <= MAX_COMMANDER_STARS);
                prop_assert!(c.skill_levels.iter().all(|l| *l <= MAX_SKILL_LEVEL));
                prop_assert!(c.level >= before_level);
                prop_assert!(c.stars >= before_stars);
                let (atk, def, hp, _, _) = c.derived_stats();
                prop_assert!(atk >= last_atk);
                prop_assert!(def >= last_def);
                prop_assert!(hp >= last_hp);
                last_atk = atk;
                last_def = def;
                last_hp = hp;
            }
            for kind in ResourceKind::ALL {
                prop_assert!(res.amount(kind) <= res.cap(kind));
            }
        }

        #[test]
        fn failed_training_never_mutates_resources_or_commander(
            template_idx in 0usize..4,
            attempts in 0u8..12,
            food in 0u64..500,
            gold in 0u64..500,
        ) {
            let template = CommanderTemplate::ALL[template_idx];
            let mut c = Commander::new_starter(1, PlayerId(1), template);
            let mut res = ResourcePool::new([food, 0, 0, gold], [5000; 4]);
            let mut spent_ok = 0u32;
            for _ in 0..attempts {
                let before = c.clone();
                let before_food = res.amount(ResourceKind::Food);
                let before_gold = res.amount(ResourceKind::Gold);
                match c.train(&mut res) {
                    Ok(()) => {
                        spent_ok += 1;
                        assert!(res.amount(ResourceKind::Food) <= before_food);
                        assert!(res.amount(ResourceKind::Gold) <= before_gold);
                    }
                    Err(_) => {
                        assert_eq!(c, before);
                        assert_eq!(res.amount(ResourceKind::Food), before_food);
                        assert_eq!(res.amount(ResourceKind::Gold), before_gold);
                    }
                }
            }
            assert!(spent_ok <= u32::from(attempts));
        }
    }

    #[test]
    fn caps_and_requirements_are_enforced() {
        let mut c = Commander::new_starter(1, PlayerId(1), CommanderTemplate::Kianoush);
        let mut res = ResourcePool::new([5000; 4], [5000; 4]);
        assert_eq!(
            c.star_upgrade(&mut res),
            Err(TnsError::StarRequirementNotMet)
        );
        assert_eq!(c.unlock_talent(0), Err(TnsError::InsufficientTalentPoints));
        assert_eq!(c.unlock_talent(2), Err(TnsError::TalentLocked));
        assert_eq!(
            c.upgrade_skill(0, &mut res),
            Err(TnsError::SkillRequirementNotMet)
        );
        assert_eq!(c.upgrade_skill(9, &mut res), Err(TnsError::InvalidSkill));
        c.stars = MAX_COMMANDER_STARS;
        assert_eq!(c.star_upgrade(&mut res), Err(TnsError::CommanderMaxStars));
        c.level = MAX_COMMANDER_LEVEL;
        assert_eq!(c.train(&mut res), Err(TnsError::CommanderMaxLevel));
        c.skill_levels[0] = MAX_SKILL_LEVEL;
        assert_eq!(c.upgrade_skill(0, &mut res), Err(TnsError::SkillMaxLevel));
    }
}
