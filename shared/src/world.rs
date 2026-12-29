//! Deterministic world map generation, isometric projection math and
//! visibility/chunk helpers shared by the authoritative server and client.
//! All generation is integer/hash based so servers and clients agree.

use crate::PROTOCOL_VERSION;
use serde::{Deserialize, Serialize};

/// Rival governor city sites on the living kingdom map: (city index, x, y, level).
/// Shared by the world map generator and the simulation's raid targets.
pub const GOVERNOR_CITY_SITES: [(u32, i64, i64, u8); 19] = [
    (1, 8, 7, 4),
    (2, 14, 4, 5),
    (3, 6, 13, 3),
    (4, 11, 30, 4),
    (5, 5, 35, 5),
    (6, 17, 36, 4),
    (7, 29, 6, 6),
    (8, 34, 12, 5),
    (9, 35, 22, 6),
    (10, 31, 34, 5),
    (11, 25, 36, 4),
    // Heartland governor cities around the royal capital so the
    // default map view reads as a dense, living kingdom.
    (12, 16, 18, 4),
    (13, 23, 17, 5),
    (14, 26, 20, 6),
    (15, 21, 24, 4),
    (16, 17, 22, 3),
    (17, 23, 15, 5),
    (18, 27, 22, 5),
    (19, 19, 25, 4),
];

pub const MAP_CHUNK_SIZE: u32 = 8;
pub const TILE_ISO_WIDTH: f32 = 128.0;
pub const TILE_ISO_HEIGHT: f32 = 64.0;
pub const DEFAULT_MAP_SEED: u64 = 0x544E535F3033; // "TNS_03"
pub const DEFAULT_MAP_WIDTH: u32 = 40;
pub const DEFAULT_MAP_HEIGHT: u32 = 40;
pub const DEFAULT_EXPLORED_RADIUS: f32 = 23.0;

/// Terrain kinds in the first-slice kingdom map.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TerrainKind {
    DeepWater,
    ShallowWater,
    River,
    Sand,
    Grass,
    Rock,
    Mountain,
}

impl TerrainKind {
    pub const ALL: [Self; 7] = [
        Self::DeepWater,
        Self::ShallowWater,
        Self::River,
        Self::Sand,
        Self::Grass,
        Self::Rock,
        Self::Mountain,
    ];

    #[must_use]
    pub const fn index(self) -> u8 {
        match self {
            Self::DeepWater => 0,
            Self::ShallowWater => 1,
            Self::River => 2,
            Self::Sand => 3,
            Self::Grass => 4,
            Self::Rock => 5,
            Self::Mountain => 6,
        }
    }

    #[must_use]
    pub const fn key(self) -> &'static str {
        match self {
            Self::DeepWater => "deep_water",
            Self::ShallowWater => "shallow_water",
            Self::River => "river",
            Self::Sand => "sand",
            Self::Grass => "grass",
            Self::Rock => "rock",
            Self::Mountain => "mountain",
        }
    }

    #[must_use]
    pub const fn is_water(self) -> bool {
        matches!(self, Self::DeepWater | Self::ShallowWater | Self::River)
    }

    #[must_use]
    pub const fn is_buildable(self) -> bool {
        matches!(self, Self::Sand | Self::Grass | Self::Rock)
    }

    #[must_use]
    pub const fn from_index(index: u8) -> Option<Self> {
        match index {
            0 => Some(Self::DeepWater),
            1 => Some(Self::ShallowWater),
            2 => Some(Self::River),
            3 => Some(Self::Sand),
            4 => Some(Self::Grass),
            5 => Some(Self::Rock),
            6 => Some(Self::Mountain),
            _ => None,
        }
    }
}

/// Map feature kinds (cities, resource nodes, camps, passes).
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum FeatureKind {
    RoyalCity,
    Oasis,
    FarmEstate,
    LumberCamp,
    StoneOutcrop,
    GoldVein,
    BarbarianCamp,
    PassWatchtower,
    MerchantVillage,
    ScoutCamp,
    PlayerCity,
}

impl FeatureKind {
    #[must_use]
    pub const fn key(self) -> &'static str {
        match self {
            Self::RoyalCity => "royal_city",
            Self::Oasis => "oasis",
            Self::FarmEstate => "farm_estate",
            Self::LumberCamp => "lumber_camp",
            Self::StoneOutcrop => "stone_outcrop",
            Self::GoldVein => "gold_vein",
            Self::BarbarianCamp => "barbarian_camp",
            Self::PassWatchtower => "pass_watchtower",
            Self::MerchantVillage => "merchant_village",
            Self::ScoutCamp => "scout_camp",
            Self::PlayerCity => "player_city",
        }
    }

    #[must_use]
    pub const fn is_resource_node(self) -> bool {
        matches!(
            self,
            Self::FarmEstate | Self::LumberCamp | Self::StoneOutcrop | Self::GoldVein | Self::Oasis
        )
    }
}

/// One feature placed on the world map.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct MapFeature {
    pub id: u32,
    pub kind: FeatureKind,
    pub x: u32,
    pub y: u32,
    pub level: u8,
    /// 0 = player kingdom, 1 = neutral, 2 = barbarian.
    pub faction: u8,
    /// Localization key for the display name.
    pub name_key: String,
}

/// Deterministic world map owned by the server.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct WorldMap {
    pub seed: u64,
    pub width: u32,
    pub height: u32,
    pub terrain: Vec<u8>,
    pub variant: Vec<u8>,
    pub elevation: Vec<u8>,
    pub explored: Vec<u8>,
    pub features: Vec<MapFeature>,
    pub road_tiles: Vec<(u32, u32)>,
    pub city_x: u32,
    pub city_y: u32,
}

/// Wire snapshot consumed by the Godot map renderer.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct MapSnapshot {
    pub protocol_version: u16,
    pub seed: u64,
    pub width: u32,
    pub height: u32,
    pub chunk_size: u32,
    pub tile_iso_width: u32,
    pub tile_iso_height: u32,
    pub city_x: u32,
    pub city_y: u32,
    pub terrain: Vec<u8>,
    pub variant: Vec<u8>,
    pub elevation: Vec<u8>,
    pub explored: Vec<u8>,
    pub features: Vec<MapFeature>,
    pub road_tiles: Vec<(u32, u32)>,
}

/// SplitMix64 step, stable across platforms.
#[must_use]
pub fn splitmix64(mut x: u64) -> u64 {
    x = x.wrapping_add(0x9E37_79B9_7F4A_7C15);
    let mut z = x;
    z = (z ^ (z >> 30)).wrapping_mul(0xBF58_476D_1CE4_E5B9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94D0_49BB_1331_11EB);
    z ^ (z >> 31)
}

fn hash2(seed: u64, x: u32, y: u32) -> u64 {
    let mixed = seed
        ^ (u64::from(x).wrapping_mul(0x9E37_79B9_7F4A_7C15))
        ^ (u64::from(y).wrapping_mul(0xC2B2_AE3D_27D4_EB4F));
    splitmix64(mixed)
}

fn hash_unit(seed: u64, x: u32, y: u32) -> f64 {
    (hash2(seed, x, y) >> 11) as f64 / (1u64 << 53) as f64
}

fn smooth(t: f64) -> f64 {
    t * t * (3.0 - 2.0 * t)
}

/// Bilinear value noise on integer lattice, deterministic in `seed`.
#[must_use]
pub fn value_noise(seed: u64, x: f64, y: f64) -> f64 {
    let xi = x.floor() as i64;
    let yi = y.floor() as i64;
    let xf = smooth(x - x.floor());
    let yf = smooth(y - y.floor());
    let h = |ix: i64, iy: i64| -> f64 {
        let ux = u32::try_from(ix.rem_euclid(65_536)).unwrap_or(0);
        let uy = u32::try_from(iy.rem_euclid(65_536)).unwrap_or(0);
        hash_unit(seed, ux, uy)
    };
    let a = h(xi, yi);
    let b = h(xi + 1, yi);
    let c = h(xi, yi + 1);
    let d = h(xi + 1, yi + 1);
    let top = a + (b - a) * xf;
    let bottom = c + (d - c) * xf;
    top + (bottom - top) * yf
}

fn fbm(seed: u64, x: f64, y: f64, octaves: u32) -> f64 {
    let mut total = 0.0;
    let mut amp = 0.55;
    let mut freq = 1.0;
    let mut norm = 0.0;
    for i in 0..octaves {
        total += value_noise(seed.wrapping_add(u64::from(i) * 101), x * freq, y * freq) * amp;
        norm += amp;
        amp *= 0.5;
        freq *= 2.0;
    }
    total / norm
}

/// Isometric projection (grid units to screen units, no camera transform).
#[must_use]
pub fn world_to_iso(x: f32, y: f32) -> (f32, f32) {
    let sx = (x - y) * (TILE_ISO_WIDTH * 0.5);
    let sy = (x + y) * (TILE_ISO_HEIGHT * 0.5);
    (sx, sy)
}

/// Inverse of `world_to_iso`: iso pixel coordinates to fractional tile coords.
#[must_use]
pub fn iso_to_world(iso_x: f32, iso_y: f32) -> (f32, f32) {
    let a = iso_x / (TILE_ISO_WIDTH * 0.5);
    let b = iso_y / (TILE_ISO_HEIGHT * 0.5);
    ((a + b) * 0.5, (b - a) * 0.5)
}

/// Chunk coordinate for a tile (floor division for non-negative tile coords).
#[must_use]
pub const fn tile_chunk(tile: u32) -> u32 {
    tile / MAP_CHUNK_SIZE
}

/// Number of chunks along one axis for a map dimension.
#[must_use]
pub const fn chunk_axis_count(dimension: u32) -> u32 {
    dimension.div_ceil(MAP_CHUNK_SIZE)
}

/// Stable chunk key packing `(cx, cy)`.
#[must_use]
pub const fn chunk_key(cx: u32, cy: u32) -> u64 {
    ((cx as u64) << 32) | (cy as u64)
}

/// Check whether a tile rectangle intersects the current camera view in iso
/// space. Used for chunk culling and LOD decisions.
#[must_use]
pub fn iso_tile_bounds(x: u32, y: u32) -> (f32, f32, f32, f32) {
    let (cx, cy) = world_to_iso((x + 1) as f32, (y + 1) as f32);
    let (lx, ly) = world_to_iso(x as f32, y as f32);
    // diamond bounding box: top = min y at (x, y), left = min x at (x, y+1)
    let (rx, _) = world_to_iso((x + 1) as f32, y as f32);
    let (_, by) = world_to_iso((x + 1) as f32, (y + 1) as f32);
    let left = rx - TILE_ISO_WIDTH;
    let _ = (cx, cy, lx, ly);
    (left, ly, TILE_ISO_WIDTH, by - ly)
}

impl WorldMap {
    /// Generate the deterministic first-slice kingdom map.
    #[must_use]
    pub fn generate(seed: u64, width: u32, height: u32) -> Self {
        let width = width.max(16);
        let height = height.max(16);
        let city_x = width / 2;
        let city_y = height / 2;
        let total = (width * height) as usize;
        let mut terrain = vec![TerrainKind::Grass.index(); total];
        let mut variant = vec![0u8; total];
        let mut elevation = vec![0u8; total];
        let mut explored = vec![0u8; total];

        // River winds north-to-south west of the city.
        let river_x = |y: u32| -> i64 {
            let fy = y as f64;
            let curve = (fy * 0.31).sin() * 3.2 + (fy * 0.12 + 1.1).sin() * 1.6;
            (city_x as i64) - 5 + curve.round() as i64
        };
        // Mountain ridge along the north-east, cut by a pass gap.
        let ridge_y = |x: u32| -> i64 {
            let fx = x as f64;
            let curve = (fx * 0.22 + 0.4).sin() * 2.4;
            (city_y as i64)
                .saturating_add(7)
                .saturating_sub((x / 5) as i64)
                + curve.round() as i64
        };
        let pass_x = city_x.saturating_add(7);

        for y in 0..height {
            for x in 0..width {
                let idx = (y * width + x) as usize;
                let nx = x as f64 / 7.5;
                let ny = y as f64 / 7.5;
                let elev_noise = fbm(seed, nx, ny, 3);
                let moist = fbm(seed ^ 0xA5A5_5A5A, nx * 1.3 + 4.0, ny * 1.3 + 3.0, 3);
                let elev = (elev_noise * 255.0).clamp(0.0, 255.0) as u8;
                elevation[idx] = elev;
                variant[idx] = (hash2(seed, x, y) % 3) as u8;

                let rxl = river_x(y);
                let dx_river = (x as i64 - rxl).abs();
                let in_lake = ((x as f64 - (city_x as f64 - 8.0)).powi(2)
                    + ((y as f64 - (city_y as f64 - 6.0)) * 1.6).powi(2))
                    < 9.0;
                let ridge = (y as i64 - ridge_y(x)).abs();
                let is_pass = ridge <= 2 && (x as i64 - pass_x as i64).abs() <= 1;

                let kind = if in_lake || dx_river == 0 {
                    if in_lake {
                        TerrainKind::DeepWater
                    } else {
                        TerrainKind::River
                    }
                } else if dx_river <= 1 && hash2(seed ^ 0x33, x, y) % 4 != 0 {
                    TerrainKind::ShallowWater
                } else if ridge == 0 && !is_pass && elev_noise > 0.28 {
                    TerrainKind::Mountain
                } else if (ridge <= 2 && !is_pass) || elev_noise > 0.68 {
                    if elev_noise > 0.62 {
                        TerrainKind::Rock
                    } else {
                        TerrainKind::Grass
                    }
                } else if moist < 0.34 || (elev_noise < 0.36 && moist < 0.48) {
                    TerrainKind::Sand
                } else {
                    TerrainKind::Grass
                };
                terrain[idx] = kind.index();
            }
        }

        // Make sure the royal city plateau is clear and buildable.
        for dy in -2i64..=2 {
            for dx in -2i64..=2 {
                let x = (city_x as i64 + dx).clamp(0, width as i64 - 1) as u32;
                let y = (city_y as i64 + dy).clamp(0, height as i64 - 1) as u32;
                let idx = (y * width + x) as usize;
                if !TerrainKind::from_index(terrain[idx]).is_some_and(TerrainKind::is_buildable) {
                    terrain[idx] = TerrainKind::Grass.index();
                }
            }
        }

        // Guarantee a visible pass corridor to the north through the ridge.
        for y in (city_y.saturating_sub(2))..=(city_y.saturating_add(11)).min(height - 1) {
            let x = pass_x.min(width - 1);
            let idx = (y * width + x) as usize;
            if TerrainKind::from_index(terrain[idx]) == Some(TerrainKind::Mountain) {
                terrain[idx] = TerrainKind::Rock.index();
            }
        }

        // Feature placement on valid buildable tiles.
        let mut features = Vec::new();
        let mut next_id = 1u32;
        let mut place = |map_terrain: &mut Vec<u8>,
                         kind: FeatureKind,
                         x: i64,
                         y: i64,
                         level: u8,
                         faction: u8|
         -> MapFeature {
            let cx = x.clamp(1, width as i64 - 2) as u32;
            let cy = y.clamp(1, height as i64 - 2) as u32;
            let idx = (cy * width + cx) as usize;
            let t = TerrainKind::from_index(map_terrain[idx]).unwrap_or(TerrainKind::Grass);
            if !t.is_buildable() {
                map_terrain[idx] = TerrainKind::Grass.index();
            }
            let f = MapFeature {
                id: next_id,
                kind,
                x: cx,
                y: cy,
                level,
                faction,
                name_key: format!("map.feature.{}", kind.key()),
            };
            next_id += 1;
            f
        };

        features.push(place(
            &mut terrain,
            FeatureKind::RoyalCity,
            i64::from(city_x),
            i64::from(city_y),
            10,
            0,
        ));
        features.push(place(
            &mut terrain,
            FeatureKind::Oasis,
            i64::from(city_x) - 5,
            i64::from(city_y) - 4,
            3,
            1,
        ));
        features.push(place(
            &mut terrain,
            FeatureKind::FarmEstate,
            i64::from(city_x) + 4,
            i64::from(city_y) - 2,
            2,
            0,
        ));
        features.push(place(
            &mut terrain,
            FeatureKind::LumberCamp,
            i64::from(city_x) - 4,
            i64::from(city_y) + 4,
            2,
            1,
        ));
        features.push(place(
            &mut terrain,
            FeatureKind::StoneOutcrop,
            i64::from(city_x) + 5,
            i64::from(city_y) + 3,
            2,
            1,
        ));
        features.push(place(
            &mut terrain,
            FeatureKind::GoldVein,
            i64::from(city_x) + 2,
            i64::from(city_y) + 6,
            2,
            1,
        ));
        features.push(place(
            &mut terrain,
            FeatureKind::MerchantVillage,
            i64::from(city_x) - 7,
            i64::from(city_y) + 2,
            2,
            1,
        ));
        features.push(place(
            &mut terrain,
            FeatureKind::ScoutCamp,
            i64::from(city_x) + 1,
            i64::from(city_y) - 6,
            2,
            0,
        ));
        features.push(place(
            &mut terrain,
            FeatureKind::PassWatchtower,
            i64::from(pass_x),
            i64::from(city_y) + 7,
            3,
            0,
        ));
        features.push(place(
            &mut terrain,
            FeatureKind::BarbarianCamp,
            i64::from(city_x) + 5,
            i64::from(city_y) - 3,
            3,
            2,
        ));
        features.push(place(
            &mut terrain,
            FeatureKind::BarbarianCamp,
            i64::from(city_x) - 4,
            i64::from(city_y) + 5,
            4,
            2,
        ));
        features.push(place(
            &mut terrain,
            FeatureKind::BarbarianCamp,
            i64::from(city_x) + 3,
            i64::from(city_y) + 6,
            4,
            2,
        ));

        // Dense living kingdom: rival governor cities with original names and
        // alliance tags, resource nodes, villages and watchtowers across the map.
        let city_sites = GOVERNOR_CITY_SITES;
        for (idx, x, y, level) in city_sites {
            let mut f = place(&mut terrain, FeatureKind::PlayerCity, x, y, level, 1);
            f.name_key = format!("map.city.{idx}");
            features.push(f);
        }
        let extra_nodes: [(FeatureKind, i64, i64, u8, u8); 30] = [
            (FeatureKind::FarmEstate, 19, 17, 3, 1),
            (FeatureKind::FarmEstate, 26, 21, 3, 1),
            (FeatureKind::FarmEstate, 15, 19, 2, 1),
            (FeatureKind::LumberCamp, 27, 20, 3, 1),
            (FeatureKind::StoneOutcrop, 18, 24, 2, 1),
            (FeatureKind::GoldVein, 28, 17, 3, 1),
            (FeatureKind::MerchantVillage, 13, 17, 3, 1),
            (FeatureKind::Oasis, 26, 25, 2, 1),
            (FeatureKind::FarmEstate, 11, 8, 3, 1),
            (FeatureKind::FarmEstate, 29, 21, 2, 1),
            (FeatureKind::FarmEstate, 4, 22, 3, 1),
            (FeatureKind::FarmEstate, 24, 8, 2, 1),
            (FeatureKind::LumberCamp, 17, 9, 3, 1),
            (FeatureKind::LumberCamp, 33, 29, 3, 1),
            (FeatureKind::LumberCamp, 8, 24, 2, 1),
            (FeatureKind::LumberCamp, 28, 12, 3, 1),
            (FeatureKind::StoneOutcrop, 27, 10, 3, 1),
            (FeatureKind::StoneOutcrop, 27, 31, 3, 1),
            (FeatureKind::StoneOutcrop, 10, 12, 2, 1),
            (FeatureKind::StoneOutcrop, 35, 30, 3, 1),
            (FeatureKind::GoldVein, 31, 17, 3, 1),
            (FeatureKind::GoldVein, 21, 32, 3, 1),
            (FeatureKind::GoldVein, 23, 5, 2, 1),
            (FeatureKind::GoldVein, 7, 18, 3, 1),
            (FeatureKind::MerchantVillage, 12, 10, 3, 1),
            (FeatureKind::MerchantVillage, 28, 15, 3, 1),
            (FeatureKind::ScoutCamp, 18, 31, 2, 0),
            (FeatureKind::PassWatchtower, 31, 24, 4, 0),
            (FeatureKind::Oasis, 36, 8, 2, 1),
            (FeatureKind::Oasis, 13, 33, 2, 1),
        ];
        for (kind, x, y, level, faction) in extra_nodes {
            features.push(place(&mut terrain, kind, x, y, level, faction));
        }

        // Roads: city to pass, oasis, village and each resource node.
        let mut road_tiles = Vec::new();
        let mut road_targets = vec![
            (pass_x, city_y + 7),
            (city_x - 7, city_y + 2),
            (city_x - 5, city_y - 4),
            (city_x + 4, city_y - 2),
            (city_x - 4, city_y + 4),
            (city_x + 5, city_y + 3),
            (city_x + 2, city_y + 6),
            (city_x + 1, city_y - 6),
        ];
        for &(_, x, y, _) in &city_sites {
            road_targets.push((
                x.clamp(1, width as i64 - 2) as u32,
                y.clamp(1, height as i64 - 2) as u32,
            ));
        }
        for (kind, x, y, _, _) in extra_nodes {
            if matches!(
                kind,
                FeatureKind::MerchantVillage
                    | FeatureKind::PassWatchtower
                    | FeatureKind::ScoutCamp
                    | FeatureKind::Oasis
            ) {
                road_targets.push((
                    x.clamp(1, width as i64 - 2) as u32,
                    y.clamp(1, height as i64 - 2) as u32,
                ));
            }
        }
        for (tx, ty) in road_targets {
            let mut cx = city_x as i64;
            let mut cy = city_y as i64;
            let tx = i64::from(tx.min(width - 1));
            let ty = i64::from(ty.min(height - 1));
            while (cx, cy) != (tx, ty) {
                if cx < tx {
                    cx += 1;
                } else if cx > tx {
                    cx -= 1;
                } else if cy < ty {
                    cy += 1;
                } else if cy > ty {
                    cy -= 1;
                }
                let ux = cx.clamp(0, width as i64 - 1) as u32;
                let uy = cy.clamp(0, height as i64 - 1) as u32;
                if !road_tiles.contains(&(ux, uy)) {
                    road_tiles.push((ux, uy));
                }
            }
        }

        // Explored area: radius around the city plus road corridors.
        for y in 0..height {
            for x in 0..width {
                let dx = x as f32 - city_x as f32;
                let dy = y as f32 - city_y as f32;
                let mut visible = (dx * dx + dy * dy).sqrt() <= DEFAULT_EXPLORED_RADIUS;
                if !visible {
                    for &(rx, ry) in &road_tiles {
                        let ddx = x as f32 - rx as f32;
                        let ddy = y as f32 - ry as f32;
                        if ddx * ddx + ddy * ddy <= 2.2 {
                            visible = true;
                            break;
                        }
                    }
                }
                explored[(y * width + x) as usize] = u8::from(visible);
            }
        }

        Self {
            seed,
            width,
            height,
            terrain,
            variant,
            elevation,
            explored,
            features,
            road_tiles,
            city_x,
            city_y,
        }
    }

    /// Default first-slice kingdom map.
    #[must_use]
    pub fn default_kingdom() -> Self {
        Self::generate(DEFAULT_MAP_SEED, DEFAULT_MAP_WIDTH, DEFAULT_MAP_HEIGHT)
    }

    #[must_use]
    pub fn index(&self, x: u32, y: u32) -> Option<usize> {
        (x < self.width && y < self.height).then(|| (y * self.width + x) as usize)
    }

    #[must_use]
    pub fn terrain_at(&self, x: u32, y: u32) -> Option<TerrainKind> {
        self.index(x, y)
            .and_then(|i| TerrainKind::from_index(self.terrain[i]))
    }

    #[must_use]
    pub fn is_explored(&self, x: u32, y: u32) -> bool {
        self.index(x, y).is_some_and(|i| self.explored[i] != 0)
    }

    /// Feature occupying tile `(x, y)`, if any.
    #[must_use]
    pub fn feature_at(&self, x: u32, y: u32) -> Option<&MapFeature> {
        self.features.iter().find(|f| f.x == x && f.y == y)
    }

    #[must_use]
    pub fn snapshot(&self) -> MapSnapshot {
        MapSnapshot {
            protocol_version: PROTOCOL_VERSION,
            seed: self.seed,
            width: self.width,
            height: self.height,
            chunk_size: MAP_CHUNK_SIZE,
            tile_iso_width: TILE_ISO_WIDTH as u32,
            tile_iso_height: TILE_ISO_HEIGHT as u32,
            city_x: self.city_x,
            city_y: self.city_y,
            terrain: self.terrain.clone(),
            variant: self.variant.clone(),
            elevation: self.elevation.clone(),
            explored: self.explored.clone(),
            features: self.features.clone(),
            road_tiles: self.road_tiles.clone(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn default_map_is_deterministic_and_well_formed() {
        let a = WorldMap::default_kingdom();
        let b = WorldMap::default_kingdom();
        assert_eq!(a, b);
        assert_eq!(a.terrain.len(), (a.width * a.height) as usize);
        assert_eq!(a.variant.len(), a.terrain.len());
        assert_eq!(a.explored.len(), a.terrain.len());
        assert!(a.terrain_at(a.city_x, a.city_y).unwrap().is_buildable());
        assert!(a.is_explored(a.city_x, a.city_y));
        assert!(!a.is_explored(0, 0));
        assert!(a.terrain.contains(&TerrainKind::River.index()));
        assert!(a.terrain.contains(&TerrainKind::Mountain.index()));
        assert!(a.terrain.contains(&TerrainKind::Sand.index()));
        assert!(a.features.iter().any(|f| f.kind == FeatureKind::RoyalCity));
        let camps = a
            .features
            .iter()
            .filter(|f| f.kind == FeatureKind::BarbarianCamp)
            .count();
        assert_eq!(camps, 3);
        for f in &a.features {
            assert!(f.x < a.width && f.y < a.height);
            assert!(a.terrain_at(f.x, f.y).unwrap().is_buildable());
        }
        assert!(!a.road_tiles.is_empty());
        for &(rx, ry) in &a.road_tiles {
            assert!(rx < a.width && ry < a.height);
        }
    }

    #[test]
    fn iso_projection_roundtrip_and_extents() {
        for x in [0.0f32, 1.0, 7.25, 19.5, 39.0] {
            for y in [0.0f32, 2.0, 13.75, 20.0, 31.0] {
                let (ix, iy) = world_to_iso(x, y);
                let (wx, wy) = iso_to_world(ix, iy);
                assert!((wx - x).abs() < 1e-4);
                assert!((wy - y).abs() < 1e-4);
            }
        }
        let (_, top) = world_to_iso(0.0, 0.0);
        let (_, bottom) = world_to_iso(39.0, 39.0);
        assert!(bottom > top);
    }

    #[test]
    fn chunks_partition_map_tiles() {
        let map = WorldMap::default_kingdom();
        let chunks = chunk_axis_count(map.width);
        let mut seen = std::collections::BTreeSet::new();
        for y in 0..map.height {
            for x in 0..map.width {
                let cx = tile_chunk(x);
                let cy = tile_chunk(y);
                assert!(cx < chunks && cy < chunks);
                seen.insert(chunk_key(cx, cy));
            }
        }
        assert_eq!(seen.len(), (chunks * chunks) as usize);
    }

    proptest::proptest! {
        #[test]
        fn iso_projection_roundtrips_any_tile_coord(
            x in -50.0f32..=200.0,
            y in -50.0f32..=200.0,
        ) {
            let (ix, iy) = world_to_iso(x, y);
            let (wx, wy) = iso_to_world(ix, iy);
            proptest::prop_assert!((wx - x).abs() < 1e-2);
            proptest::prop_assert!((wy - y).abs() < 1e-2);
        }

        #[test]
        fn world_generation_is_deterministic_for_any_seed(
            seed in proptest::prelude::any::<u64>(),
            width in 16u32..=48,
            height in 16u32..=48,
        ) {
            let a = WorldMap::generate(seed, width, height);
            let b = WorldMap::generate(seed, width, height);
            proptest::prop_assert_eq!(&a.terrain, &b.terrain);
            proptest::prop_assert_eq!(&a.explored, &b.explored);
            proptest::prop_assert_eq!(&a.features, &b.features);
            proptest::prop_assert!(a.terrain.len() == (width * height) as usize);
            proptest::prop_assert!(a.terrain.iter().all(|t| TerrainKind::from_index(*t).is_some()));
            proptest::prop_assert!(a.features.iter().all(|f| f.x < width && f.y < height));
            proptest::prop_assert!(a.is_explored(a.city_x, a.city_y));
        }
    }

    #[test]
    fn snapshot_is_stable_for_client() {
        let map = WorldMap::default_kingdom();
        let snap = map.snapshot();
        let json = serde_json::to_string(&snap).unwrap();
        let back: MapSnapshot = serde_json::from_str(&json).unwrap();
        assert_eq!(snap, back);
        assert_eq!(snap.protocol_version, PROTOCOL_VERSION);
    }
}
