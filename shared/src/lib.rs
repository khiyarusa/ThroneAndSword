//! Shared core types for Throne and Sword (تخت و شمشیر).
//!
//! Stage 00 provides the protocol envelope, locale model, typed errors and a
//! small non-negative resource stock used by shell and server health checks.
//! The full deterministic simulation lands in stage 01.

use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;
use std::fmt;

pub mod commander;
pub mod sim;
pub mod world;

pub use commander::*;
pub use sim::*;
pub use world::*;

/// Current wire protocol version. Breaking changes bump this value.
pub const PROTOCOL_VERSION: u16 = 1;

/// Supported player-facing locales. Persian is first-class and RTL.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Locale {
    Fa,
    En,
}

impl Locale {
    #[must_use]
    pub const fn code(self) -> &'static str {
        match self {
            Self::Fa => "fa",
            Self::En => "en",
        }
    }

    #[must_use]
    pub const fn is_rtl(self) -> bool {
        matches!(self, Self::Fa)
    }

    /// Parse a locale code, case-insensitively accepting region suffixes (`fa-IR`).
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        let base = raw.trim().split(['-', '_']).next()?.to_ascii_lowercase();
        match base.as_str() {
            "fa" => Some(Self::Fa),
            "en" => Some(Self::En),
            _ => None,
        }
    }

    #[must_use]
    pub const fn other(self) -> Self {
        match self {
            Self::Fa => Self::En,
            Self::En => Self::Fa,
        }
    }
}

impl fmt::Display for Locale {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(self.code())
    }
}

/// Named, typed errors with user-visible fa/en messages.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum TnsError {
    #[error("protocol version mismatch: client {client}, server {server}")]
    ProtocolVersionMismatch { client: u16, server: u16 },
    #[error("invalid idempotency key")]
    InvalidIdempotencyKey,
    #[error(
        "resource {resource} cannot go negative (requested {requested}, available {available})"
    )]
    InsufficientResource {
        resource: String,
        requested: i64,
        available: i64,
    },
    #[error("resource {resource} would exceed cap {cap}")]
    ResourceCapExceeded { resource: String, cap: u64 },
    #[error("unknown locale: {0}")]
    UnknownLocale(String),
    #[error("missing localization key: {0}")]
    MissingLocalizationKey(String),
    #[error("building is already upgrading")]
    BuildingBusy,
    #[error("building is at maximum level")]
    MaxBuildingLevel,
    #[error("unknown building")]
    UnknownBuilding,
    #[error("unknown player: {0}")]
    UnknownPlayer(u64),
    #[error("invalid troops for march")]
    InvalidTroops,
    #[error("invalid march target")]
    InvalidMarchTarget,
    #[error("march limit reached")]
    MarchLimitReached,
    #[error("insufficient troops: requested {requested}, available {available}")]
    InsufficientTroops { available: u64, requested: u64 },
    #[error("invalid input: {0}")]
    InvalidInput(&'static str),
    #[error("unauthorized session")]
    Unauthorized,
    #[error("invalid credentials")]
    InvalidCredentials,
    #[error("username already taken")]
    UsernameTaken,
    #[error("rate limit exceeded")]
    RateLimited,
    #[error("storage error: {0}")]
    Storage(String),
    #[error("unknown commander")]
    UnknownCommander,
    #[error("commander belongs to another governor")]
    CommanderNotOwned,
    #[error("commander is at maximum level")]
    CommanderMaxLevel,
    #[error("commander is at maximum stars")]
    CommanderMaxStars,
    #[error("commander level or stars requirement not met")]
    StarRequirementNotMet,
    #[error("skill is at maximum level")]
    SkillMaxLevel,
    #[error("commander level requirement for skill not met")]
    SkillRequirementNotMet,
    #[error("no talent points available")]
    InsufficientTalentPoints,
    #[error("talent is locked behind stars")]
    TalentLocked,
    #[error("talent is already unlocked")]
    TalentAlreadyUnlocked,
    #[error("invalid skill index")]
    InvalidSkill,
    #[error("invalid talent index")]
    InvalidTalent,
    #[error("barbarian camp is already cleared")]
    CampAlreadyCleared,
    #[error("barbarian camp is already under attack")]
    CampUnderAttack,
    #[error("already in an alliance")]
    AlreadyInAlliance,
    #[error("not in an alliance")]
    NotInAlliance,
    #[error("unknown alliance")]
    UnknownAlliance,
    #[error("alliance name is already taken")]
    AllianceNameTaken,
    #[error("alliance tag is already taken")]
    AllianceTagTaken,
    #[error("alliance is full")]
    AllianceFull,
    #[error("invalid alliance name")]
    InvalidAllianceName,
    #[error("invalid alliance tag")]
    InvalidAllianceTag,
    #[error("invalid chat message")]
    InvalidChatMessage,
    #[error("equipment is at maximum tier")]
    EquipmentMaxLevel,
    #[error("invalid equipment slot")]
    InvalidEquipmentSlot,
    #[error("invalid building placement")]
    InvalidPlacement,
    #[error("building placement overlaps another building")]
    PlacementOccupied,
    #[error("build queue is full")]
    BuildQueueFull,
    #[error("training queue is full")]
    TrainingQueueFull,
    #[error("invalid training order")]
    InvalidTraining,
    #[error("resource node is depleted")]
    NodeDepleted,
    #[error("resource node is already being gathered")]
    NodeUnderGather,
    #[error("quest is not complete")]
    QuestNotComplete,
    #[error("quest reward already claimed")]
    QuestAlreadyClaimed,
    #[error("unknown quest")]
    UnknownQuest,
    #[error("event reward is not available yet")]
    EventNotClaimable,
    #[error("event reward already claimed")]
    EventAlreadyClaimed,
    #[error("unknown event")]
    UnknownEvent,
    #[error("help request is not available")]
    HelpNotAvailable,
    #[error("you cannot help your own request")]
    HelpOwnRequest,
    #[error("alliance tech is at maximum level")]
    AllianceTechMaxLevel,
    #[error("alliance treasury does not have enough merit")]
    InsufficientAllianceTreasury,
    #[error("invalid alliance technology")]
    InvalidAllianceTech,
    #[error("alliance flag limit reached")]
    AllianceFlagLimit,
    #[error("alliance flag is too far from your city")]
    AllianceFlagTooFar,
    #[error("alliance flag is too close to another flag")]
    AllianceFlagTooClose,
    #[error("invalid trade order")]
    InvalidTrade,
    #[error("trade limit reached for this window")]
    TradeLimitReached,
    #[error("invalid rally order")]
    InvalidRally,
    #[error("rally is not available")]
    RallyNotFound,
    #[error("rival city has nothing left to raid")]
    CityAlreadyRaided,
    #[error("unknown research topic")]
    UnknownResearch,
    #[error("research is already in progress")]
    ResearchBusy,
    #[error("research topic is at maximum level")]
    ResearchMaxLevel,
    #[error("keep level is too low for this research level")]
    ResearchRequirementNotMet,
    #[error("not enough gems")]
    InsufficientGems,
    #[error("nothing to speed up")]
    NothingToSpeedUp,
    #[error("no wounded troops in the hospital")]
    HospitalEmpty,
    #[error("healing is already in progress")]
    HealBusy,
    #[error("pact already exists or is pending")]
    PactExists,
    #[error("unknown pact")]
    PactNotFound,
    #[error("you cannot sign a pact with your own alliance")]
    CannotPactWithSelf,
    #[error("rival city is already under attack")]
    CityUnderAttack,
}

impl TnsError {
    /// Stable machine-readable error code for telemetry and audit logs.
    #[must_use]
    pub const fn code(&self) -> &'static str {
        match self {
            Self::ProtocolVersionMismatch { .. } => "E_PROTOCOL_VERSION",
            Self::InvalidIdempotencyKey => "E_IDEMPOTENCY_KEY",
            Self::InsufficientResource { .. } => "E_INSUFFICIENT_RESOURCE",
            Self::ResourceCapExceeded { .. } => "E_RESOURCE_CAP",
            Self::UnknownLocale(_) => "E_UNKNOWN_LOCALE",
            Self::MissingLocalizationKey(_) => "E_MISSING_LOCALE_KEY",
            Self::BuildingBusy => "E_BUILDING_BUSY",
            Self::MaxBuildingLevel => "E_MAX_BUILDING_LEVEL",
            Self::UnknownBuilding => "E_UNKNOWN_BUILDING",
            Self::UnknownPlayer(_) => "E_UNKNOWN_PLAYER",
            Self::InvalidTroops => "E_INVALID_TROOPS",
            Self::InvalidMarchTarget => "E_INVALID_MARCH_TARGET",
            Self::MarchLimitReached => "E_MARCH_LIMIT",
            Self::InsufficientTroops { .. } => "E_INSUFFICIENT_TROOPS",
            Self::InvalidInput(_) => "E_INVALID_INPUT",
            Self::Unauthorized => "E_UNAUTHORIZED",
            Self::InvalidCredentials => "E_INVALID_CREDENTIALS",
            Self::UsernameTaken => "E_USERNAME_TAKEN",
            Self::RateLimited => "E_RATE_LIMITED",
            Self::Storage(_) => "E_STORAGE",
            Self::UnknownCommander => "E_UNKNOWN_COMMANDER",
            Self::CommanderNotOwned => "E_COMMANDER_NOT_OWNED",
            Self::CommanderMaxLevel => "E_COMMANDER_MAX_LEVEL",
            Self::CommanderMaxStars => "E_COMMANDER_MAX_STARS",
            Self::StarRequirementNotMet => "E_STAR_REQUIREMENT",
            Self::SkillMaxLevel => "E_SKILL_MAX_LEVEL",
            Self::SkillRequirementNotMet => "E_SKILL_REQUIREMENT",
            Self::InsufficientTalentPoints => "E_TALENT_POINTS",
            Self::TalentLocked => "E_TALENT_LOCKED",
            Self::TalentAlreadyUnlocked => "E_TALENT_UNLOCKED",
            Self::InvalidSkill => "E_INVALID_SKILL",
            Self::InvalidTalent => "E_INVALID_TALENT",
            Self::CampAlreadyCleared => "E_CAMP_CLEARED",
            Self::CampUnderAttack => "E_CAMP_UNDER_ATTACK",
            Self::CityAlreadyRaided => "E_CITY_RAIDED",
            Self::CityUnderAttack => "E_CITY_UNDER_ATTACK",
            Self::AlreadyInAlliance => "E_ALREADY_IN_ALLIANCE",
            Self::NotInAlliance => "E_NOT_IN_ALLIANCE",
            Self::UnknownAlliance => "E_UNKNOWN_ALLIANCE",
            Self::AllianceNameTaken => "E_ALLIANCE_NAME_TAKEN",
            Self::AllianceTagTaken => "E_ALLIANCE_TAG_TAKEN",
            Self::AllianceFull => "E_ALLIANCE_FULL",
            Self::InvalidAllianceName => "E_INVALID_ALLIANCE_NAME",
            Self::InvalidAllianceTag => "E_INVALID_ALLIANCE_TAG",
            Self::InvalidChatMessage => "E_INVALID_CHAT_MESSAGE",
            Self::EquipmentMaxLevel => "E_EQUIPMENT_MAX_LEVEL",
            Self::InvalidEquipmentSlot => "E_INVALID_EQUIPMENT_SLOT",
            Self::InvalidPlacement => "E_INVALID_PLACEMENT",
            Self::PlacementOccupied => "E_PLACEMENT_OCCUPIED",
            Self::BuildQueueFull => "E_BUILD_QUEUE_FULL",
            Self::TrainingQueueFull => "E_TRAINING_QUEUE_FULL",
            Self::InvalidTraining => "E_INVALID_TRAINING",
            Self::NodeDepleted => "E_NODE_DEPLETED",
            Self::NodeUnderGather => "E_NODE_UNDER_GATHER",
            Self::QuestNotComplete => "E_QUEST_NOT_COMPLETE",
            Self::QuestAlreadyClaimed => "E_QUEST_CLAIMED",
            Self::UnknownQuest => "E_UNKNOWN_QUEST",
            Self::EventNotClaimable => "E_EVENT_NOT_CLAIMABLE",
            Self::EventAlreadyClaimed => "E_EVENT_CLAIMED",
            Self::UnknownEvent => "E_UNKNOWN_EVENT",
            Self::HelpNotAvailable => "E_HELP_NOT_AVAILABLE",
            Self::HelpOwnRequest => "E_HELP_OWN_REQUEST",
            Self::AllianceTechMaxLevel => "E_ALLIANCE_TECH_MAX",
            Self::InsufficientAllianceTreasury => "E_ALLIANCE_TREASURY",
            Self::InvalidAllianceTech => "E_INVALID_ALLIANCE_TECH",
            Self::AllianceFlagLimit => "E_ALLIANCE_FLAG_LIMIT",
            Self::AllianceFlagTooFar => "E_ALLIANCE_FLAG_FAR",
            Self::AllianceFlagTooClose => "E_ALLIANCE_FLAG_CLOSE",
            Self::InvalidTrade => "E_INVALID_TRADE",
            Self::TradeLimitReached => "E_TRADE_LIMIT",
            Self::InvalidRally => "E_INVALID_RALLY",
            Self::RallyNotFound => "E_RALLY_NOT_FOUND",
            Self::UnknownResearch => "E_UNKNOWN_RESEARCH",
            Self::ResearchBusy => "E_RESEARCH_BUSY",
            Self::ResearchMaxLevel => "E_RESEARCH_MAX",
            Self::ResearchRequirementNotMet => "E_RESEARCH_REQUIREMENT",
            Self::InsufficientGems => "E_INSUFFICIENT_GEMS",
            Self::NothingToSpeedUp => "E_NOTHING_TO_SPEED_UP",
            Self::HospitalEmpty => "E_HOSPITAL_EMPTY",
            Self::HealBusy => "E_HEAL_BUSY",
            Self::PactExists => "E_PACT_EXISTS",
            Self::PactNotFound => "E_PACT_NOT_FOUND",
            Self::CannotPactWithSelf => "E_CANNOT_PACT_SELF",
        }
    }

    /// User-visible message in the requested locale.
    #[must_use]
    pub fn user_message(&self, locale: Locale) -> String {
        match (self, locale) {
            (Self::ProtocolVersionMismatch { .. }, Locale::Fa) => {
                "نسخهٔ ارتباط کلاینت با سرور هم‌خوان نیست. لطفاً بازی را به‌روزرسانی کنید.".to_owned()
            }
            (Self::ProtocolVersionMismatch { .. }, Locale::En) => {
                "The client and server versions do not match. Please update the game.".to_owned()
            }
            (Self::InvalidIdempotencyKey, Locale::Fa) => "شناسهٔ درخواست نامعتبر است.".to_owned(),
            (Self::InvalidIdempotencyKey, Locale::En) => {
                "The request identifier is invalid.".to_owned()
            }
            (Self::InsufficientResource { .. }, Locale::Fa) => "منابع کافی ندارید.".to_owned(),
            (Self::InsufficientResource { .. }, Locale::En) => {
                "You do not have enough resources.".to_owned()
            }
            (Self::ResourceCapExceeded { .. }, Locale::Fa) => "ظرفیت انبار تکمیل است.".to_owned(),
            (Self::ResourceCapExceeded { .. }, Locale::En) => {
                "Storage capacity is full.".to_owned()
            }
            (Self::UnknownLocale(_), Locale::Fa) => "زبان پشتیبانی نمی‌شود.".to_owned(),
            (Self::UnknownLocale(_), Locale::En) => "Unsupported language.".to_owned(),
            (Self::MissingLocalizationKey(_), Locale::Fa) => "متن موردنیاز پیدا نشد.".to_owned(),
            (Self::MissingLocalizationKey(_), Locale::En) => {
                "Required text could not be found.".to_owned()
            }
            (Self::BuildingBusy, Locale::Fa) => "این ساختمان هم‌اکنون در حال ارتقا است.".to_owned(),
            (Self::BuildingBusy, Locale::En) => {
                "This building is already being upgraded.".to_owned()
            }
            (Self::MaxBuildingLevel, Locale::Fa) => {
                "این ساختمان به بالاترین سطح رسیده است.".to_owned()
            }
            (Self::MaxBuildingLevel, Locale::En) => {
                "This building is already at its maximum level.".to_owned()
            }
            (Self::UnknownBuilding, Locale::Fa) => "ساختمان شناخته نشد.".to_owned(),
            (Self::UnknownBuilding, Locale::En) => "Unknown building.".to_owned(),
            (Self::UnknownPlayer(_), Locale::Fa) => "فرمانروا شناخته نشد.".to_owned(),
            (Self::UnknownPlayer(_), Locale::En) => "Unknown governor.".to_owned(),
            (Self::InvalidTroops, Locale::Fa) => {
                "دست‌کم یک دسته از سپاه را برای لشکرکشی بفرستید.".to_owned()
            }
            (Self::InvalidTroops, Locale::En) => "Send at least one troop to march.".to_owned(),
            (Self::InvalidMarchTarget, Locale::Fa) => {
                "مقصد لشکرکشی خارج از مرزهای نقشه است.".to_owned()
            }
            (Self::InvalidMarchTarget, Locale::En) => {
                "The march target is outside the map borders.".to_owned()
            }
            (Self::MarchLimitReached, Locale::Fa) => "همهٔ لشکرهای شما در راه هستند.".to_owned(),
            (Self::MarchLimitReached, Locale::En) => {
                "All of your march slots are in use.".to_owned()
            }
            (Self::InsufficientTroops { .. }, Locale::Fa) => {
                "سپاه کافی در شهر باقی نمانده است.".to_owned()
            }
            (Self::InsufficientTroops { .. }, Locale::En) => {
                "Not enough troops remain in the city.".to_owned()
            }
            (Self::InvalidInput(_), Locale::Fa) => "ورودی نامعتبر است.".to_owned(),
            (Self::InvalidInput(_), Locale::En) => "Invalid input.".to_owned(),
            (Self::Unauthorized, Locale::Fa) => "نشست شما معتبر نیست. دوباره وارد شوید.".to_owned(),
            (Self::Unauthorized, Locale::En) => {
                "Your session is not valid. Please sign in again.".to_owned()
            }
            (Self::InvalidCredentials, Locale::Fa) => {
                "نام کاربری یا گذرواژه نادرست است.".to_owned()
            }
            (Self::InvalidCredentials, Locale::En) => "Incorrect username or password.".to_owned(),
            (Self::UsernameTaken, Locale::Fa) => "این نام کاربری قبلاً ثبت شده است.".to_owned(),
            (Self::UsernameTaken, Locale::En) => "That username is already taken.".to_owned(),
            (Self::RateLimited, Locale::Fa) => {
                "درخواست‌ها بیش از حد سریع‌اند. کمی بعد دوباره تلاش کنید.".to_owned()
            }
            (Self::RateLimited, Locale::En) => "Too many requests. Please slow down.".to_owned(),
            (Self::Storage(_), Locale::Fa) => "خطای ذخیره‌سازی سرور.".to_owned(),
            (Self::Storage(_), Locale::En) => "Server storage error.".to_owned(),
            (Self::UnknownCommander, Locale::Fa) => "این فرمانده شناخته نشد.".to_owned(),
            (Self::UnknownCommander, Locale::En) => "Unknown commander.".to_owned(),
            (Self::CommanderNotOwned, Locale::Fa) => "این فرمانده زیر فرمان شما نیست.".to_owned(),
            (Self::CommanderNotOwned, Locale::En) => {
                "That commander does not answer to you.".to_owned()
            }
            (Self::CommanderMaxLevel, Locale::Fa) => {
                "این فرمانده به بالاترین سطح رسیده است.".to_owned()
            }
            (Self::CommanderMaxLevel, Locale::En) => {
                "This commander is already at maximum level.".to_owned()
            }
            (Self::CommanderMaxStars, Locale::Fa) => {
                "این فرمانده به بالاترین ستاره رسیده است.".to_owned()
            }
            (Self::CommanderMaxStars, Locale::En) => {
                "This commander is already at maximum stars.".to_owned()
            }
            (Self::StarRequirementNotMet, Locale::Fa) => {
                "برای ارتقای ستاره، سطح فرمانده کافی نیست.".to_owned()
            }
            (Self::StarRequirementNotMet, Locale::En) => {
                "The commander level is too low for the next star.".to_owned()
            }
            (Self::SkillMaxLevel, Locale::Fa) => "این مهارت به بالاترین سطح رسیده است.".to_owned(),
            (Self::SkillMaxLevel, Locale::En) => {
                "This skill is already at maximum level.".to_owned()
            }
            (Self::SkillRequirementNotMet, Locale::Fa) => {
                "برای ارتقای این مهارت، سطح فرمانده کافی نیست.".to_owned()
            }
            (Self::SkillRequirementNotMet, Locale::En) => {
                "The commander level is too low for this skill.".to_owned()
            }
            (Self::InsufficientTalentPoints, Locale::Fa) => {
                "امتیاز استعداد کافی ندارید.".to_owned()
            }
            (Self::InsufficientTalentPoints, Locale::En) => {
                "Not enough talent points are available.".to_owned()
            }
            (Self::TalentLocked, Locale::Fa) => {
                "این استعداد به ستاره‌های بیشتری نیاز دارد.".to_owned()
            }
            (Self::TalentLocked, Locale::En) => "This talent needs more stars.".to_owned(),
            (Self::TalentAlreadyUnlocked, Locale::Fa) => {
                "این استعداد پیش‌تر گشوده شده است.".to_owned()
            }
            (Self::TalentAlreadyUnlocked, Locale::En) => {
                "This talent is already unlocked.".to_owned()
            }
            (Self::InvalidSkill, Locale::Fa) => "مهارت نامعتبر است.".to_owned(),
            (Self::InvalidSkill, Locale::En) => "Invalid skill.".to_owned(),
            (Self::InvalidTalent, Locale::Fa) => "استعداد نامعتبر است.".to_owned(),
            (Self::InvalidTalent, Locale::En) => "Invalid talent.".to_owned(),
            (Self::CampAlreadyCleared, Locale::Fa) => {
                "این اردوگاه بربر پیش‌تر پاک شده است.".to_owned()
            }
            (Self::CampAlreadyCleared, Locale::En) => {
                "This barbarian camp is already cleared.".to_owned()
            }
            (Self::CampUnderAttack, Locale::Fa) => "این اردوگاه هم‌اکنون در نبرد است.".to_owned(),
            (Self::CampUnderAttack, Locale::En) => "This camp is already under attack.".to_owned(),
            (Self::CityAlreadyRaided, Locale::Fa) => {
                "این شهر تازه غارت شده و پادگانش هنوز گرد نیامده است.".to_owned()
            }
            (Self::CityAlreadyRaided, Locale::En) => {
                "This city was just raided; its garrison has not mustered yet.".to_owned()
            }
            (Self::CityUnderAttack, Locale::Fa) => "این شهر هم‌اکنون زیر حمله است.".to_owned(),
            (Self::CityUnderAttack, Locale::En) => "This city is already under attack.".to_owned(),
            (Self::AlreadyInAlliance, Locale::Fa) => "شما هم‌اکنون در یک اتحاد هستید.".to_owned(),
            (Self::AlreadyInAlliance, Locale::En) => {
                "You are already a member of an alliance.".to_owned()
            }
            (Self::NotInAlliance, Locale::Fa) => "ابتدا به یک اتحاد بپیوندید.".to_owned(),
            (Self::NotInAlliance, Locale::En) => "Join an alliance first.".to_owned(),
            (Self::UnknownAlliance, Locale::Fa) => "این اتحاد شناخته نشد.".to_owned(),
            (Self::UnknownAlliance, Locale::En) => "Unknown alliance.".to_owned(),
            (Self::AllianceNameTaken, Locale::Fa) => {
                "این نام اتحاد پیش‌تر گرفته شده است.".to_owned()
            }
            (Self::AllianceNameTaken, Locale::En) => "That alliance name is taken.".to_owned(),
            (Self::AllianceTagTaken, Locale::Fa) => {
                "این نشانهٔ اتحاد پیش‌تر گرفته شده است.".to_owned()
            }
            (Self::AllianceTagTaken, Locale::En) => "That alliance tag is taken.".to_owned(),
            (Self::AllianceFull, Locale::Fa) => "ظرفیت این اتحاد پر است.".to_owned(),
            (Self::AllianceFull, Locale::En) => "That alliance is full.".to_owned(),
            (Self::InvalidAllianceName, Locale::Fa) => {
                "نام اتحاد باید بین ۳ تا ۲۴ نویسه و بدون نویسهٔ کنترلی باشد.".to_owned()
            }
            (Self::InvalidAllianceName, Locale::En) => {
                "Alliance name must be 3 to 24 characters without control characters.".to_owned()
            }
            (Self::InvalidAllianceTag, Locale::Fa) => {
                "نشانهٔ اتحاد باید ۲ تا ۵ حرف بزرگ انگلیسی یا رقم باشد.".to_owned()
            }
            (Self::InvalidAllianceTag, Locale::En) => {
                "Alliance tag must be 2 to 5 uppercase latin letters or digits.".to_owned()
            }
            (Self::InvalidChatMessage, Locale::Fa) => {
                "پیام باید بین ۱ تا ۲۰۰ نویسه و بدون نویسهٔ کنترلی باشد.".to_owned()
            }
            (Self::InvalidChatMessage, Locale::En) => {
                "Message must be 1 to 200 characters without control characters.".to_owned()
            }
            (Self::EquipmentMaxLevel, Locale::Fa) => {
                "این تجهیزات به بالاترین درجه رسیده است.".to_owned()
            }
            (Self::EquipmentMaxLevel, Locale::En) => {
                "This equipment is at its maximum tier.".to_owned()
            }
            (Self::InvalidEquipmentSlot, Locale::Fa) => "جایگاه تجهیزات نامعتبر است.".to_owned(),
            (Self::InvalidEquipmentSlot, Locale::En) => "Invalid equipment slot.".to_owned(),
            (Self::InvalidPlacement, Locale::Fa) => {
                "این جایگاه برای ساخت‌وساز درون حصار نیست.".to_owned()
            }
            (Self::InvalidPlacement, Locale::En) => {
                "That tile is outside the buildable city grid.".to_owned()
            }
            (Self::PlacementOccupied, Locale::Fa) => {
                "این جایگاه با ساختمان دیگری فاصلهٔ کافی ندارد.".to_owned()
            }
            (Self::PlacementOccupied, Locale::En) => {
                "That placement is too close to another building.".to_owned()
            }
            (Self::BuildQueueFull, Locale::Fa) => {
                "صف ساخت پر است؛ صبر کنید تا یک ساخت آغاز شود.".to_owned()
            }
            (Self::BuildQueueFull, Locale::En) => "The build queue is full.".to_owned(),
            (Self::TrainingQueueFull, Locale::Fa) => "صف آموزش سرباز پر است.".to_owned(),
            (Self::TrainingQueueFull, Locale::En) => "The training queue is full.".to_owned(),
            (Self::InvalidTraining, Locale::Fa) => {
                "تعداد یا نوع سرباز برای آموزش نامعتبر است.".to_owned()
            }
            (Self::InvalidTraining, Locale::En) => {
                "Invalid troop count or training order.".to_owned()
            }
            (Self::NodeDepleted, Locale::Fa) => "این معدن منابع خالی شده است.".to_owned(),
            (Self::NodeDepleted, Locale::En) => "This resource node is depleted.".to_owned(),
            (Self::NodeUnderGather, Locale::Fa) => {
                "هم‌اکنون کاروانی در این معدن گردآوری می‌کند.".to_owned()
            }
            (Self::NodeUnderGather, Locale::En) => {
                "Another march is already gathering at this node.".to_owned()
            }
            (Self::QuestNotComplete, Locale::Fa) => {
                "هدف این مأموریت هنوز کامل نشده است.".to_owned()
            }
            (Self::QuestNotComplete, Locale::En) => {
                "This quest objective is not complete yet.".to_owned()
            }
            (Self::QuestAlreadyClaimed, Locale::Fa) => {
                "پاداش این مأموریت پیش‌تر گرفته شده است.".to_owned()
            }
            (Self::QuestAlreadyClaimed, Locale::En) => {
                "This quest reward was already claimed.".to_owned()
            }
            (Self::UnknownQuest, Locale::Fa) => "مأموریت شناخته نشد.".to_owned(),
            (Self::UnknownQuest, Locale::En) => "Unknown quest.".to_owned(),
            (Self::EventNotClaimable, Locale::Fa) => {
                "زمان گرفتن پاداش این رویداد نرسیده است.".to_owned()
            }
            (Self::EventNotClaimable, Locale::En) => {
                "This event reward is not available yet.".to_owned()
            }
            (Self::EventAlreadyClaimed, Locale::Fa) => {
                "پاداش این رویداد پیش‌تر گرفته شده است.".to_owned()
            }
            (Self::EventAlreadyClaimed, Locale::En) => {
                "This event reward was already claimed.".to_owned()
            }
            (Self::UnknownEvent, Locale::Fa) => "رویداد شناخته نشد.".to_owned(),
            (Self::UnknownEvent, Locale::En) => "Unknown event.".to_owned(),
            (Self::HelpNotAvailable, Locale::Fa) => {
                "این درخواست کمک دیگر در دسترس نیست.".to_owned()
            }
            (Self::HelpNotAvailable, Locale::En) => {
                "That help request is no longer available.".to_owned()
            }
            (Self::HelpOwnRequest, Locale::Fa) => {
                "نمی‌توانید به درخواست خودتان کمک کنید.".to_owned()
            }
            (Self::HelpOwnRequest, Locale::En) => "You cannot help your own request.".to_owned(),
            (Self::AllianceTechMaxLevel, Locale::Fa) => {
                "این فناوری اتحاد به بالاترین سطح رسیده است.".to_owned()
            }
            (Self::AllianceTechMaxLevel, Locale::En) => {
                "This alliance technology is at maximum level.".to_owned()
            }
            (Self::InsufficientAllianceTreasury, Locale::Fa) => {
                "خزانهٔ افتخار اتحاد کافی نیست.".to_owned()
            }
            (Self::InsufficientAllianceTreasury, Locale::En) => {
                "The alliance merit treasury is too low.".to_owned()
            }
            (Self::InvalidAllianceTech, Locale::Fa) => "فناوری اتحاد شناخته نشد.".to_owned(),
            (Self::InvalidAllianceTech, Locale::En) => "Invalid alliance technology.".to_owned(),
            (Self::AllianceFlagLimit, Locale::Fa) => {
                "اتحاد به سقف تعداد پرچم‌های سرزمین رسیده است.".to_owned()
            }
            (Self::AllianceFlagLimit, Locale::En) => {
                "The alliance has reached its territory flag limit.".to_owned()
            }
            (Self::AllianceFlagTooFar, Locale::Fa) => {
                "پرچم باید نزدیک شهر شما برافراشته شود.".to_owned()
            }
            (Self::AllianceFlagTooFar, Locale::En) => {
                "A territory flag must be planted near your city.".to_owned()
            }
            (Self::AllianceFlagTooClose, Locale::Fa) => {
                "این نقطه برای پرچم به پرچم دیگری نزدیک است.".to_owned()
            }
            (Self::AllianceFlagTooClose, Locale::En) => {
                "That spot is too close to another alliance flag.".to_owned()
            }
            (Self::InvalidTrade, Locale::Fa) => "سفارش بازار نامعتبر است.".to_owned(),
            (Self::InvalidTrade, Locale::En) => "That market order is not valid.".to_owned(),
            (Self::TradeLimitReached, Locale::Fa) => {
                "سهمیه بازار در این بازه تمام شده است.".to_owned()
            }
            (Self::TradeLimitReached, Locale::En) => {
                "The market quota for this window is used up.".to_owned()
            }
            (Self::InvalidRally, Locale::Fa) => "فرمان گردهمایی نامعتبر است.".to_owned(),
            (Self::InvalidRally, Locale::En) => "That rally order is not valid.".to_owned(),
            (Self::RallyNotFound, Locale::Fa) => "این گردهمایی دیگر در دسترس نیست.".to_owned(),
            (Self::RallyNotFound, Locale::En) => "That rally is no longer available.".to_owned(),
            (Self::UnknownResearch, Locale::Fa) => "پژوهش شناخته نشد.".to_owned(),
            (Self::UnknownResearch, Locale::En) => "Unknown research topic.".to_owned(),
            (Self::ResearchBusy, Locale::Fa) => "پژوهش دیگری در جریان است.".to_owned(),
            (Self::ResearchBusy, Locale::En) => {
                "Another research is already in progress.".to_owned()
            }
            (Self::ResearchMaxLevel, Locale::Fa) => {
                "این پژوهش به بالاترین سطح رسیده است.".to_owned()
            }
            (Self::ResearchMaxLevel, Locale::En) => {
                "This research is at its maximum level.".to_owned()
            }
            (Self::ResearchRequirementNotMet, Locale::Fa) => {
                "برای این سطح پژوهش، سطح قلعه کافی نیست.".to_owned()
            }
            (Self::ResearchRequirementNotMet, Locale::En) => {
                "The keep level is too low for this research level.".to_owned()
            }
            (Self::InsufficientGems, Locale::Fa) => "جواهر کافی ندارید.".to_owned(),
            (Self::InsufficientGems, Locale::En) => "You do not have enough gems.".to_owned(),
            (Self::NothingToSpeedUp, Locale::Fa) => "چیزی برای تسریع وجود ندارد.".to_owned(),
            (Self::NothingToSpeedUp, Locale::En) => "There is nothing to speed up.".to_owned(),
            (Self::HospitalEmpty, Locale::Fa) => "سرباز زخمی در درمانگاه نیست.".to_owned(),
            (Self::HospitalEmpty, Locale::En) => {
                "There are no wounded troops in the hospital.".to_owned()
            }
            (Self::HealBusy, Locale::Fa) => "درمان دیگری در جریان است.".to_owned(),
            (Self::HealBusy, Locale::En) => "Healing is already in progress.".to_owned(),
            (Self::PactExists, Locale::Fa) => {
                "این پیمان از قبل وجود دارد یا در انتظار پاسخ است.".to_owned()
            }
            (Self::PactExists, Locale::En) => "That pact already exists or is pending.".to_owned(),
            (Self::PactNotFound, Locale::Fa) => "پیمان شناخته نشد.".to_owned(),
            (Self::PactNotFound, Locale::En) => "Unknown pact.".to_owned(),
            (Self::CannotPactWithSelf, Locale::Fa) => {
                "با اتحاد خودتان نمی‌توانید پیمان ببندید.".to_owned()
            }
            (Self::CannotPactWithSelf, Locale::En) => {
                "You cannot sign a pact with your own alliance.".to_owned()
            }
        }
    }
}

/// Idempotency key rules: 8..=64 ASCII chars from `[A-Za-z0-9_-]`.
#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(try_from = "String", into = "String")]
pub struct IdempotencyKey(String);

impl IdempotencyKey {
    /// Validate and build a key.
    pub fn new(raw: impl Into<String>) -> Result<Self, TnsError> {
        let raw = raw.into();
        let ok_len = (8..=64).contains(&raw.len());
        let ok_chars = raw
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-');
        if ok_len && ok_chars {
            Ok(Self(raw))
        } else {
            Err(TnsError::InvalidIdempotencyKey)
        }
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

impl TryFrom<String> for IdempotencyKey {
    type Error = TnsError;

    fn try_from(value: String) -> Result<Self, Self::Error> {
        Self::new(value)
    }
}

impl From<IdempotencyKey> for String {
    fn from(value: IdempotencyKey) -> Self {
        value.0
    }
}

/// Client intent envelope. Clients send intents; the server owns all state.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct IntentEnvelope {
    pub protocol_version: u16,
    pub request_id: IdempotencyKey,
    pub kind: String,
    pub payload: serde_json::Value,
    pub sent_at_ms: u64,
}

impl IntentEnvelope {
    /// Validate version and non-empty intent kind.
    pub fn validate(&self) -> Result<(), TnsError> {
        if self.protocol_version != PROTOCOL_VERSION {
            return Err(TnsError::ProtocolVersionMismatch {
                client: self.protocol_version,
                server: PROTOCOL_VERSION,
            });
        }
        if self.kind.trim().is_empty() {
            return Err(TnsError::InvalidIdempotencyKey);
        }
        Ok(())
    }
}

/// A single resource stock that is never negative and respects a cap.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct ResourceStock {
    amount: u64,
    cap: u64,
}

impl ResourceStock {
    #[must_use]
    pub const fn new(amount: u64, cap: u64) -> Self {
        let amount = if amount > cap { cap } else { amount };
        Self { amount, cap }
    }

    #[must_use]
    pub const fn amount(&self) -> u64 {
        self.amount
    }

    #[must_use]
    pub const fn cap(&self) -> u64 {
        self.cap
    }

    /// Apply a signed delta, rejecting underflow and overflow above cap.
    pub fn apply(&mut self, delta: i64, resource: &str) -> Result<(), TnsError> {
        if delta >= 0 {
            let d = delta.unsigned_abs();
            let next = self
                .amount
                .checked_add(d)
                .ok_or_else(|| TnsError::ResourceCapExceeded {
                    resource: resource.to_owned(),
                    cap: self.cap,
                })?;
            if next > self.cap {
                return Err(TnsError::ResourceCapExceeded {
                    resource: resource.to_owned(),
                    cap: self.cap,
                });
            }
            self.amount = next;
            Ok(())
        } else {
            let d = delta.unsigned_abs();
            if d > self.amount {
                return Err(TnsError::InsufficientResource {
                    resource: resource.to_owned(),
                    requested: delta,
                    available: self.amount as i64,
                });
            }
            self.amount -= d;
            Ok(())
        }
    }
}

/// In-memory localization catalog loaded from the shared JSON files.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct LocalizationCatalog {
    pub locale: Locale,
    pub strings: BTreeMap<String, String>,
}

const FA_JSON: &str = include_str!("../../client/data/locales/fa.json");
const EN_JSON: &str = include_str!("../../client/data/locales/en.json");

impl LocalizationCatalog {
    /// Load a locale shipped with the client data directory.
    pub fn bundled(locale: Locale) -> Result<Self, TnsError> {
        let raw = match locale {
            Locale::Fa => FA_JSON,
            Locale::En => EN_JSON,
        };
        let strings: BTreeMap<String, String> = serde_json::from_str(raw)
            .map_err(|_| TnsError::MissingLocalizationKey("<file>".into()))?;
        Ok(Self { locale, strings })
    }

    pub fn get(&self, key: &str) -> Result<&str, TnsError> {
        self.strings
            .get(key)
            .map(String::as_str)
            .ok_or_else(|| TnsError::MissingLocalizationKey(key.to_owned()))
    }
}

/// Verify that fa and en catalogs have identical key sets and no blank values.
pub fn validate_locale_parity(
    fa: &LocalizationCatalog,
    en: &LocalizationCatalog,
) -> Result<(), TnsError> {
    for (key, value) in &fa.strings {
        if value.trim().is_empty() {
            return Err(TnsError::MissingLocalizationKey(key.clone()));
        }
        if !en.strings.contains_key(key) {
            return Err(TnsError::MissingLocalizationKey(format!("en:{key}")));
        }
    }
    for (key, value) in &en.strings {
        if value.trim().is_empty() {
            return Err(TnsError::MissingLocalizationKey(key.clone()));
        }
        if !fa.strings.contains_key(key) {
            return Err(TnsError::MissingLocalizationKey(format!("fa:{key}")));
        }
    }
    Ok(())
}

#[cfg(test)]
mod sim_tests;
#[cfg(test)]
mod tests;
