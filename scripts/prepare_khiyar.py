#!/usr/bin/env python3
"""Integrate Khiyar's royal graphics pack into the Godot client.

Source pack: assets/khiyar/ (authored by Khiyar, project-owned original art).
Tier split (pass 07): `--tier weak` (default / initial download bundle) ships the
256px weak derivatives + weak atlas only (keeps client assets <= 150 MB);
`--tier all` additionally copies the originals + builds the full atlas for the
optional high-tier art pack.
Outputs:
  client/assets/khiyar/<name>            - originals (only with --tier full/all)
  client/assets/khiyar/weak/<name>       - 256px weak-tier variants (portraits 512px)
  client/assets/khiyar/atlas/*.png+json  - sprite atlas (weak always; full with --tier full/all)
  client/assets/khiyar/ui9/<name>.png    - UI 9-slice pieces cropped to the main widget (pack as-is)
  client/assets/khiyar/city_ground_khiyar.png+json - city ground composed from tile2_* tiles
  client/assets/khiyar/khiyar_assets.json- dimensions, weak paths, SHA-256
  assets/khiyar/SHA256SUMS               - SHA-256 of the delivered pack
  SOURCES.md                             - provenance table (idempotent)
Run from repo root. Requires Pillow.
"""
from __future__ import annotations

import hashlib
import json
import shutil
from pathlib import Path

try:
    import numpy as _np  # optional pre-import; numpy is a hard requirement for the city ground
except Exception:  # pragma: no cover - surfaced later with a clear message
    _np = None

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "khiyar"
DST = ROOT / "client" / "assets" / "khiyar"

PORTRAIT_WEAK = (512, 640)
SPRITE_WEAK_MAX = 256

ATLAS_WEAK_NAMES = [
    "city_small", "city_medium", "city_large", "barbarian_camp",
    "node_food", "node_wood", "node_stone", "node_gold",
    "trees", "mountain", "oasis", "watchtower",
    "infantry_idle", "infantry_march", "infantry_attack",
    "cavalry_idle", "cavalry_charge", "cavalry_attack",
    "archers_idle", "archers_shoot", "spearmen_idle", "spearmen_defend",
    "catapult", "siege_tower",
    "commander_march_solid_1", "commander_march_solid_2", "commander_march_solid_3", "commander_march_solid_4",
    "fx_fire", "fx_golden_lightning", "fx_march_dust", "fx_battle_impact",
    "fx_heal", "fx_arrow_rain", "fx_smoke", "fx_victory",
    # pass 02: city life
    "citizens", "cart", "fountain", "palm", "cypress", "street_lamp",
    "market_stall", "well", "lion_statue", "bunting", "crates", "brazier",
    # pass 02: barbarian frames
    "barbarian_idle", "barbarian_run", "barbarian_attack", "barbarian_chief",
    "barbarian_archers", "barbarian_spearmen", "barbarian_campfire", "barbarian_ram",
    # pass 07: core royal-city buildings ride the weak atlas too so the whole
    # city (core + districts + life + shadows) batches from one texture.
    "keep", "wall_tower", "gate", "market", "barracks", "farm",
    "lumber", "quarry", "gold_mine", "hospital", "warehouse", "temple",
    # pass 14 (AGENT-SIGNAL v17): RoK-exact HUD chrome + resource icons ride the
    # weak atlas so every HUD button/chip batches from one GPU texture.
    "icon_food", "icon_wood", "icon_stone", "icon_gold",
    "commander_star", "alliance_emblem", "banner", "crown", "trophy", "key_lock",
]

# pass 04: delivered border/ribbon markers + outer-ring scenery vignettes are
# static weak-tier set dressing; packed into the weak atlas only (the full atlas
# stays 4096^2 so strong devices keep individual originals without a huge page).
ATLAS_WEAK_ONLY = [
    "border_corner", "border_emblem", "border_gate", "border_glow",
    "border_post", "ribbon_crimson", "ribbon_gold", "ribbon_turquoise",
    "caravanserai", "city_road", "palm_grove", "stone_bridge",
    "terraced_farms", "village", "watch_hill", "watermill",
    # pass 04 pack: mounted riders for commanders 5-8 + new map/city scenery
    "commander_march_5", "commander_march_6", "commander_march_7", "commander_march_8",
    "barbarian_camp_ruins", "forest_edge", "rocky_ridge", "oasis_large",
    # pass 05 pack: 12 extra city buildings, 12 skill/equipment icons, 8 battle
    # sprites/FX, 8 map extras — all static weak-tier set dressing.
    "academy", "stable", "forge", "archer_tower", "treasury", "alliance_hall",
    "bathhouse", "library", "mint", "harbor", "horse_farm", "moat_wall",
    "skill_sword", "skill_shield", "skill_bow", "skill_spear",
    "equip_helmet", "equip_armor", "equip_boots", "equip_gloves",
    "equip_necklace", "equip_ring", "skill_book", "potion",
    "fx_arrow_volley", "fx_shield_wall", "fx_smoke_fire", "fx_banner_break",
    "barbarian_cavalry", "archers_release", "spearmen_charge", "infantry_column",
    "walled_pass", "great_bridge", "ford", "road_segment",
    "alliance_banner_structure", "lighthouse", "abandoned_mine", "caravan_camp",
    # pass 07 pack (AGENT-SIGNAL v5): 8 readable battle units, 8 curved natural
    # border pieces, 8 continuous city ground tiles, 8 commander-panel pieces —
    # all static weak-tier set dressing batched from the one weak atlas.
    "unit_commander", "unit_cavalry", "unit_archers", "unit_infantry",
    "unit_spearmen", "unit_catapult", "unit_ram", "unit_barbarian_chief",
    "border_curve_crimson", "border_curve_corner", "border_curve_gold",
    "border_flags_row", "border_fence_curve", "border_torches_row",
    "border_stone_marker", "border_alliance_plaque",
    "ground_street", "ground_plaza_sun", "ground_avenue", "ground_alley",
    "ground_market_yard", "ground_lawn", "ground_dirt_yard", "ground_mosaic_plaza",
    "talent_tree_frame", "skill_card_frame", "star_row", "xp_bar",
    "honor_medal", "rank_insignia", "equipment_grid", "panel_bg_pattern",
    # pass 08 pack (AGENT-SIGNAL v7): dense squad blocks, continuous wall ring
    # pieces, readable border strips / minimap / compass / world frame. The four
    # commander_full_* columns ride the atlas too (their joined full-frame
    # portraits are derived below as commander_full_hero_1..4).
    "squad_archers", "squad_barbarian_cavalry", "squad_barbarians",
    "squad_cavalry", "squad_infantry", "squad_royal_guard",
    "squad_siege", "squad_spearmen",
    "wall_corner_tower", "wall_curve", "wall_main_gate", "wall_moat_segment",
    "wall_platform", "wall_segment", "wall_side_gate", "wall_tower_tall",
    "commander_full_1", "commander_full_2", "commander_full_3", "commander_full_4",
    "border_strip_crimson", "border_strip_turquoise",
    "compass_royal", "minimap_army_marker", "minimap_city_marker",
    "minimap_frame", "minimap_painted", "world_map_frame",
    # pass 09 pack (AGENT-SIGNAL v9): barbarian archer/spearman squads, full
    # march columns, army banners, selection ring / commander marker, dense
    # city fill pieces, seamless ground tiles and panel/button pieces.
    "squad_barbarian_archers", "squad_barbarian_spearmen",
    "march_column_full", "march_column_infantry",
    "army_banner_crimson", "army_banner_turquoise",
    "selection_ring_gold", "commander_marker",
    "dense_houses_row", "busy_market", "city_square_crowd",
    "plowed_field", "rocky_ground", "forest_strip", "canal_tile", "coast_edge",
    "seamless_grass", "seamless_desert", "seamless_paving",
    "frame_corner_gold", "commander_panel_bg",
    "button_state_normal", "button_state_pressed", "button_state_disabled",
    # pass 10 pack (AGENT-SIGNAL v10): city life walkers/carts/caravan/boat,
    # seamless map ground variants, big HP bars + skill pip + name plate +
    # dotted gold border, large equipment row / list card / portrait frame.
    "citizen_walk", "guard_patrol", "worker_cart", "camel_caravan",
    "horse_cart", "woman_water_jar", "child_dog", "fishing_boat",
    "seamless_beach_sand", "seamless_deep_water", "seamless_dry_earth",
    "seamless_grass_dark", "seamless_grass_light", "seamless_scorched",
    "seamless_shallow_water", "seamless_snow",
    "border_dotted_gold", "city_name_plate_small", "hp_bar_green", "hp_bar_red",
    "skill_pip_large", "equipment_row_large", "commander_list_card",
    "portrait_frame_gold",
    # pass 11 liveliness pack (AGENT-SIGNAL v12, commit d686165): menu icons,
    # live city set pieces, living map set pieces, music/celebration emblems.
    "menu_button_glow", "notification_badge", "reward_chest", "wheel_fortune",
    "event_banner", "mail_icon", "alliance_icon", "world_map_icon",
    "fountain_spray", "windmill_turning", "forge_smoke", "city_flags_wind",
    "market_crowd_lights", "clock_tower", "city_gate_open", "street_lamps_lit",
    "alliance_border_red", "alliance_border_blue", "cloud_moving", "birds_flying",
    "river_boat_waves", "mountain_mist", "forest_dense", "volcano_distant",
    "war_drum", "command_trumpet", "court_lute", "fireworks_gold", "coin_rain",
    "victory_light_ring", "crown_glowing", "music_note_gold",
    # pass 12 pack (AGENT-SIGNAL v13, commit bd11cce): continuous alliance
    # borders, solid march, ordered columns, light battle FX, living city /
    # outside-wall pieces, full commander card + alliance panel pieces.
    "border_red_continuous", "border_blue_continuous",
    "border_red_corner", "border_blue_corner", "border_gate_flag",
    "border_watchtower", "border_stone_emblem", "border_torches",
    "commander_solid_crimson", "commander_solid_turquoise",
    "column_cavalry_ordered", "column_archers_ordered", "column_infantry_ordered",
    "fx_smoke_light", "fx_march_dust_light", "fx_sword_clash",
    "city_name_plate_tiny", "city_street_crowd", "city_garden_trees",
    "farm_outside_wall", "road_caravan_outside",
    "commander_card_full",
    "alliance_hall_large", "alliance_flag_emblem", "alliance_member_frame",
    "alliance_rank_badge", "alliance_chest", "alliance_territory_map",
    "diplomacy_shield", "alliance_festival_banner",
    "menu_bg_calm", "menu_corner_gold",
    # pass 13 pack (AGENT-SIGNAL v14, commits c64f25c + efa9cac): thin flat
    # ground-level alliance borders, ordered march column + bright army flags,
    # small attached HP bars, living outside-city ring, clean commander card,
    # bright alliance panel + chat frame, calm menu without fire.
    "border_red_thin", "border_blue_thin", "border_red_thin_corner",
    "border_blue_thin_corner", "border_gold_dotted_thin", "alliance_plaque_small",
    "border_stone_tiny", "border_torch_tiny",
    "march_column_ordered", "commander_front_column",
    "hp_bar_small_green", "hp_bar_small_red", "commander_marker_bright",
    "selection_ring_small", "army_flag_crimson", "army_flag_turquoise",
    "city_plate_tiny2", "wheat_farm_farmer", "dirt_road_caravan",
    "village_outside", "watermill_river", "orchard_trees",
    "market_outside_gate", "stone_bridge_river", "watch_hill_flag",
    "commander_card_clean", "portrait_frame_clean", "progress_bar_thin",
    "alliance_chat_frame", "alliance_panel_bright",
    "menu_bg_no_fire", "menu_button_simple",
    # pass 14 (AGENT-SIGNAL v17): HUD chrome — crown-ring portrait frame, round
    # button states, name plates, panels, minimap markers, dividers.
    "avatar_frame", "button_state_pressed", "button_crimson", "button_gold",
    "button_state_normal", "name_plate", "title_bar", "panel_small", "panel_large",
    "panel_frame", "emblem_frame", "panel_bg_pattern", "divider",
    "minimap_army_marker", "minimap_city_marker", "frame_corner_gold",
]

ATLAS_NAMES = [
    # map
    "city_small", "city_medium", "city_large", "barbarian_camp",
    "node_food", "node_wood", "node_stone", "node_gold",
    "trees", "mountain", "oasis", "watchtower",
    # units
    "infantry_idle", "infantry_march", "infantry_attack",
    "cavalry_idle", "cavalry_charge", "cavalry_attack",
    "archers_idle", "archers_shoot", "spearmen_idle", "spearmen_defend",
    "catapult", "siege_tower",
    # mounted commander march sprites
    "commander_march_solid_1", "commander_march_solid_2", "commander_march_solid_3", "commander_march_solid_4",
    # fx
    "fx_fire", "fx_golden_lightning", "fx_march_dust", "fx_battle_impact",
    "fx_heal", "fx_arrow_rain", "fx_smoke", "fx_victory",
    # ui
    "icon_food", "icon_wood", "icon_stone", "icon_gold",
    "commander_star", "alliance_emblem", "banner", "crown", "trophy", "key_lock",
    # buildings
    "keep", "wall_tower", "gate", "market", "barracks", "farm",
    "lumber", "quarry", "gold_mine", "hospital", "warehouse", "temple",
    # pass 02: city life
    "citizens", "cart", "fountain", "palm", "cypress", "street_lamp",
    "market_stall", "well", "lion_statue", "bunting", "crates", "brazier",
    # pass 02: barbarian frames
    "barbarian_idle", "barbarian_run", "barbarian_attack", "barbarian_chief",
    "barbarian_archers", "barbarian_spearmen", "barbarian_campfire", "barbarian_ram",
    # pass 07: core royal-city buildings ride the weak atlas too so the whole
    # city (core + districts + life + shadows) batches from one texture.
    "keep", "wall_tower", "gate", "market", "barracks", "farm",
    "lumber", "quarry", "gold_mine", "hospital", "warehouse", "temple",
]

UI9_NAMES = [
    "panel_large", "panel_small", "button_crimson", "button_gold", "progress_bar",
    "avatar_frame", "commander_card", "divider", "corner_ornament", "title_bar",
    "name_plate", "emblem_frame",
]

TILE2_NAMES = [
    "tile2_paving", "tile2_grass", "tile2_desert", "tile2_road",
    "tile2_plaza", "tile2_dirt", "tile2_sand", "tile2_water",
]

# City ground iso box (same convention as city_view.gd: iso=( (x-y)*64, (x+y+1)*32 ))
GROUND_ISO_MIN = (-1536.0, -288.0)
GROUND_ISO_SIZE = (3072.0, 1536.0)
GROUND_SCALE = 0.75  # image px per iso px -> 2304x1152

# Outer-ring scenery vignettes placed around the royal city (iso tile coords,
# scale). Mirrored in client/scripts/city_view.gd `outer_scenery` so the ground
# painter can lay a soil apron + contact shadow + worn path under every piece.
# Pass 07: the 12 delivered district buildings sit on one continuous urban
# ground inside the outer wall line (mirrored in client/scripts/city_view.gd
# `districts`), so every district is connected by streets/plazas.
CITY_DISTRICTS = [
    ("academy", 4.30, 3.75, 0.52),
    ("library", 6.20, 3.20, 0.52),
    ("forge", 8.65, 3.75, 0.52),
    ("archer_tower", 8.75, 5.55, 0.50),
    ("alliance_hall", 7.45, 8.05, 0.54),
    ("horse_farm", 4.95, 8.65, 0.54),
    ("moat_wall", 8.35, 8.85, 0.52),
    ("stable", 2.30, 6.55, 0.52),
    ("treasury", 4.15, 6.15, 0.50),
    ("bathhouse", 3.55, 9.15, 0.50),
    ("harbor", 2.05, 9.05, 0.50),
    ("mint", 5.15, 6.75, 0.50),
    # pass 09 dense fill pieces (housing rows, busy market, central crowd square)
    ("fill_houses_a", 3.05, 2.05, 0.47),
    ("fill_houses_b", 6.95, 2.10, 0.47),
    ("fill_houses_c", 4.45, 9.20, 0.45),
    ("fill_market", 4.85, 7.55, 0.52),
    ("fill_square", 5.60, 6.75, 0.58),
]
CITY_CENTER = (5.6, 5.6)
CITY_WALL_Q = 4.0  # rounded-square radius of the wall line (cells), pass 08 compact walled city

# Pass 10: countryside anchors around the wall ring — plowed field plots. The
# continuous ground bakes a tilled-soil apron under each plot (the delivered
# plowed_field sprites are drawn as ground decals by city_view.gd) so the
# countryside is one living farm belt instead of floating scenery islets.
CITY_RING_SCENERY = [
    ("field_w1", 2.15, 10.95, 1.45),
    ("field_w2", 3.55, 12.10, 1.45),
    ("field_w3", 0.95, 10.15, 1.25),
    ("field_e1", 11.55, 8.25, 1.45),
    ("field_e2", 12.60, 8.95, 1.45),
    ("field_e3", 10.95, 9.45, 1.25),
]
# Tiles are drawn 8% larger than the 96x48 cell so each diamond overlaps its
# neighbours and the transparent antialias rim never shows as a grid seam.
GROUND_TILE_PX = (104, 52)


def _hash01(a: int, b: int) -> float:
    h = (a * 73856093) ^ (b * 19349663)
    h = (h ^ (h >> 13)) * 1274126177
    h &= 0xFFFFFFFF
    return ((h >> 8) & 0xFFFF) / 65535.0


def _vnoise(x: float, y: float, cell: float, seed: int) -> float:
    """Smooth value noise (bilinear + smoothstep): no per-tile checker jumps."""
    fx = x / cell
    fy = y / cell
    x0 = int(fx // 1)
    y0 = int(fy // 1)
    tx = fx - x0
    ty = fy - y0
    tx = tx * tx * (3.0 - 2.0 * tx)
    ty = ty * ty * (3.0 - 2.0 * ty)
    a = _hash01(x0 + seed * 131, y0 + seed * 17)
    b = _hash01(x0 + 1 + seed * 131, y0 + seed * 17)
    c = _hash01(x0 + seed * 131, y0 + 1 + seed * 17)
    d = _hash01(x0 + 1 + seed * 131, y0 + 1 + seed * 17)
    return (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * ty


def _vnoise_np(x, y, cell: float, seed: int):
    """Vectorised smooth value noise (numpy version of _vnoise)."""
    import numpy as np
    fx = x / cell
    fy = y / cell
    x0 = np.floor(fx).astype(np.int64)
    y0 = np.floor(fy).astype(np.int64)
    tx = (fx - x0).astype(np.float32)
    ty = (fy - y0).astype(np.float32)
    tx = tx * tx * (3.0 - 2.0 * tx)
    ty = ty * ty * (3.0 - 2.0 * ty)

    def h(a, b):
        hh = (a * np.int64(73856093)) ^ (b * np.int64(19349663))
        hh = (hh ^ (hh >> np.int64(13))) * np.int64(1274126177)
        hh = hh & np.int64(0xFFFFFFFF)
        return ((hh >> np.int64(8)) & np.int64(0xFFFF)).astype(np.float32) / 65535.0

    a = h(x0 + seed * 131, y0 + seed * 17)
    b = h(x0 + 1 + seed * 131, y0 + seed * 17)
    c = h(x0 + seed * 131, y0 + 1 + seed * 17)
    d = h(x0 + 1 + seed * 131, y0 + 1 + seed * 17)
    top = a + (b - a) * tx
    bot = c + (d - c) * tx
    return top + (bot - top) * ty


def _sstep(e0: float, e1: float, x):
    """Smoothstep that also accepts e0 > e1 for a falling edge."""
    import numpy as np
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _tile_material(im: Image.Image, crop=None):
    """Opaque RGB material patch from a delivered tile, holes filled with its mean tone."""
    import numpy as np
    im = im.convert("RGBA")
    if crop is not None:
        im = im.crop(crop)
    arr = np.asarray(im, dtype=np.float32)
    rgb = arr[..., :3]
    a = arr[..., 3:4] / 255.0
    solid = a[..., 0] > 0.85
    mean = rgb[solid].mean(axis=0) if solid.any() else np.array([70.0, 80.0, 40.0], dtype=np.float32)
    return rgb * a + mean[None, None, :] * (1.0 - a)


def _mirror_material(patch, size: int = 512):
    """Seamless mirror-tiled material sheet (no diamond seams, no repeats at edges)."""
    import numpy as np
    block = np.concatenate(
        [np.concatenate([patch, patch[:, ::-1]], axis=1),
         np.concatenate([patch[::-1, :], patch[::-1, ::-1]], axis=1)],
        axis=0,
    )
    ry = size // block.shape[0] + 1
    rx = size // block.shape[1] + 1
    tiled = np.tile(block, (ry, rx, 1))
    return tiled[:size, :size]


def _quilt_material(im: Image.Image, size: int = 512, seed: int = 1,
                    inner=(150, 112, 362, 144), crop=None):
    """Seamless, non-repeating material quilted from interior patches of a tile.

    Small flipped/offset patches from the tile interior (bevel rim excluded) are
    blended with a cosine feather on a toroidal grid, so the material has no
    diamond edges and wraps seamlessly when sampled in world space.
    """
    import random
    import numpy as np
    arr = _tile_material(im, crop)
    if isinstance(inner, tuple) and len(inner) == 4 and inner[2] <= im.size[0] and inner[3] <= im.size[1]:
        x0, y0, x1, y1 = inner
    else:
        x0, y0, x1, y1 = 150, 112, 362, 144
    pw, ph = 64, 32
    rng = random.Random(seed)
    out = np.zeros((size, size, 3), dtype=np.float32)
    wsum = np.zeros((size, size, 1), dtype=np.float32)
    wy = np.sin(np.linspace(0.12, np.pi - 0.12, ph, dtype=np.float32))[:, None]
    wx = np.sin(np.linspace(0.12, np.pi - 0.12, pw, dtype=np.float32))[None, :]
    win = (wy * wx)[..., None]
    for gy in range(0, size, ph // 2):
        for gx in range(0, size, pw // 2):
            cx = rng.randint(x0 + pw // 2, max(x0 + pw // 2 + 1, x1 - pw // 2))
            cy = rng.randint(y0 + ph // 2, max(y0 + ph // 2 + 1, y1 - ph // 2))
            patch = arr[cy - ph // 2:cy + ph // 2, cx - pw // 2:cx + pw // 2]
            if patch.shape[0] != ph or patch.shape[1] != pw:
                continue
            if rng.random() < 0.5:
                patch = patch[:, ::-1]
            if rng.random() < 0.5:
                patch = patch[::-1, :]
            ys = np.arange(gy, gy + ph) % size
            xs = np.arange(gx, gx + pw) % size
            out[np.ix_(ys, xs)] += patch * win
            wsum[np.ix_(ys, xs)] += win
    if float(wsum.max()) <= 0.0:
        raise RuntimeError("quilt material placed no patches; check inner rect")
    return out / np.maximum(wsum, 1e-4)


def _sample_material(mat, sx, sy, scale: float, off_u: float, off_v: float):
    """Sample a seamless material at sheet coordinates (wrap-around)."""
    import numpy as np
    size = mat.shape[0]
    u = ((sx * scale + off_u).astype(np.int64)) % size
    v = ((sy * scale + off_v).astype(np.int64)) % size
    return mat[v, u]


def _paste_clip(dst: Image.Image, src: Image.Image, px: int, py: int) -> None:
    x0 = max(0, px)
    y0 = max(0, py)
    x1 = min(dst.width, px + src.width)
    y1 = min(dst.height, py + src.height)
    if x1 <= x0 or y1 <= y0:
        return
    part = src.crop((x0 - px, y0 - py, x1 - px, y1 - py))
    dst.alpha_composite(part, (x0, y0))


def _mean_opaque_rgb(im: Image.Image) -> tuple[int, int, int]:
    px = im.load()
    sr = sg = sb = n = 0
    for y in range(0, im.height, 4):
        for x in range(0, im.width, 4):
            r, g, b, a = px[x, y]
            if a > 200:
                sr += r
                sg += g
                sb += b
                n += 1
    if n == 0:
        return (54, 68, 30)
    return (sr // n, sg // n, sb // n)


def compose_city_ground(tiles: dict[str, Image.Image]) -> Image.Image:
    """Compose one continuous, painterly city ground from the delivered tile2_* tiles.

    Instead of pasting the delivered diamond tiles (whose bevel rims read as a
    checkerboard), each tile's interior texture becomes a seamless material that
    is blended through smooth noise masks in iso space: grassy countryside with
    drifting dirt/sand patches, a packed-earth ring around the walls, a gate road
    and a paved royal core (paving, cross roads, plaza) — no visible grid.
    """
    import numpy as np
    w = int(round(GROUND_ISO_SIZE[0] * GROUND_SCALE))
    h = int(round(GROUND_ISO_SIZE[1] * GROUND_SCALE))

    # Materials built from the delivered tile interiors (crop avoids the bevel rim).
    def centred(tw: int, th: int):
        return (256 - tw // 2, 128 - th // 2, 256 + tw // 2, 128 + th // 2)

    mats = {
        "grass": _quilt_material(tiles["tile2_grass"], seed=3, inner=(176, 118, 336, 138)),
        "grass_b": _quilt_material(tiles["tile2_grass"], seed=11, inner=(176, 118, 336, 138)),
        "dirt": _quilt_material(tiles["tile2_dirt"], seed=5, inner=(176, 118, 336, 138)),
        "sand": _quilt_material(tiles["tile2_sand"], seed=7, inner=(176, 118, 336, 138)),
        "paving": _quilt_material(tiles["tile2_paving"], seed=9, inner=(176, 118, 336, 138)),
        "plaza": _quilt_material(tiles["tile2_plaza"], seed=13, inner=(176, 118, 336, 138)),
        "road": _quilt_material(tiles["tile2_road"], seed=17, inner=(176, 118, 336, 138)),
    }
    # pass 10: tilled field soil material from the delivered plowed_field art
    pf_path = SRC / "plowed_field.png"
    if pf_path.exists():
        mats["field"] = _quilt_material(Image.open(pf_path), seed=29, inner=(150, 190, 300, 390))

    sx = (np.arange(w, dtype=np.float32) + 0.5)[None, :]
    sy = (np.arange(h, dtype=np.float32) + 0.5)[:, None]
    X = GROUND_ISO_MIN[0] + sx / GROUND_SCALE
    Y = GROUND_ISO_MIN[1] + sy / GROUND_SCALE
    tx = 0.5 * (X / 64.0 + Y / 32.0)
    ty = 0.5 * (Y / 32.0 - X / 64.0)
    dx = tx - CITY_CENTER[0]
    dy = ty - CITY_CENTER[1]
    adx = np.abs(dx)
    ady = np.abs(dy)
    # rounded-square urban metric (superellipse) so the city boundary is a
    # soft organic ring, never a hard tile-aligned square.
    c = (adx ** 4 + ady ** 4) ** 0.25
    n_blob = _vnoise_np(tx, ty, 3.2, 7)
    n_patch = _vnoise_np(tx, ty, 5.0, 19)
    n_tone = _vnoise_np(tx, ty, 4.2, 31)
    n_wall = (_vnoise_np(tx, ty, 1.4, 41) - 0.5) * 0.30

    # Region masks (smooth feathers, iso space — nothing tile-aligned).
    # Pass 07: the paved city reaches out to the outer wall line (CITY_WALL_Q)
    # so the core, the road ring and all 12 districts sit on ONE continuous
    # urban ground with streets and plazas — no grass gaps / vignette islands.
    wall_q = CITY_WALL_Q + n_wall
    inside = 1.0 - _sstep(wall_q - 0.16, wall_q + 0.10, c)
    plaza = inside * (1.0 - _sstep(1.55, 2.05, adx + ady))
    road_x = (1.0 - _sstep(0.40, 0.58, adx)) * (1.0 - _sstep(wall_q - 0.2, wall_q + 0.2, c))
    road_y = (1.0 - _sstep(0.40, 0.58, ady)) * (1.0 - _sstep(wall_q - 0.2, wall_q + 0.2, c))
    diag = ((1.0 - _sstep(0.46, 0.70, np.abs(dx - dy)))
            * _sstep(0.75, 1.05, dx) * (1.0 - _sstep(wall_q - 0.2, wall_q + 0.2, c)))
    # ring street circling the royal core between the keep quarter and the
    # district belt (links all 12 districts + the radial avenues)
    ring_road = (1.0 - _sstep(0.26, 0.46, np.abs(c - 2.95)))
    ring_road2 = (1.0 - _sstep(0.22, 0.40, np.abs(c - 3.82)))
    # plaza pads under each delivered district so every district sits on a
    # paved square (connected to the ring street by the radial spokes)
    district_pads = np.zeros((h, w), dtype=np.float32)
    for _dn, _dx, _dy, _ds in CITY_DISTRICTS:
        dr = np.sqrt(((tx - _dx) ** 2 + (ty - _dy) ** 2)) ** 1.0
        district_pads = np.maximum(district_pads, 1.0 - _sstep(0.62, 1.02, dr))
    streets = np.clip(np.maximum(np.maximum(road_x, road_y), diag) + ring_road + ring_road2, 0.0, 1.0)
    road_in = inside * np.maximum(streets, district_pads * 0.9) * (1.0 - plaza)
    paving = np.clip(inside - plaza - road_in, 0.0, 1.0)

    outside = 1.0 - inside
    # Pass 10: both gate roads (main gate +y, side gate +x) run out into the
    # countryside so the city connects to its farm belt instead of sitting on a
    # floating island.
    gate_road = np.maximum(
        _sstep(wall_q - 0.2, wall_q + 0.2, dy) * (1.0 - _sstep(0.48, 0.82, np.abs(dx))),
        _sstep(wall_q - 0.2, wall_q + 0.2, dx) * (1.0 - _sstep(0.48, 0.82, np.abs(dy))),
    ) * (1.0 - _sstep(wall_q + 2.6, wall_q + 3.4, c))
    # wall strip: packed earth + cast shadow right along the wall line
    ring = (1.0 - _sstep(0.20, 0.42, np.abs(c - (wall_q + 0.30)))) * (1.0 - gate_road)
    country = np.clip(outside - ring - gate_road * outside, 0.0, 1.0)

    # canal on the left/front side of the city (watermill -> harbor mouth),
    # painted with the delivered tile2_water material so the harbour sits on
    # real water instead of its own floating pool.
    canal_pts = [(-1.6, 7.6), (-0.9, 9.4), (0.6, 11.2), (2.6, 12.6), (4.8, 13.8)]
    canal_d = np.full((h, w), 99.0, dtype=np.float32)
    for ci in range(len(canal_pts) - 1):
        ax0, ay0 = canal_pts[ci]
        ax1, ay1 = canal_pts[ci + 1]
        vx, vy = ax1 - ax0, ay1 - ay0
        vv = vx * vx + vy * vy
        tp = np.clip(((tx - ax0) * vx + (ty - ay0) * vy) / vv, 0.0, 1.0)
        dd = np.sqrt((tx - (ax0 + tp * vx)) ** 2 + (ty - (ay0 + tp * vy)) ** 2)
        canal_d = np.minimum(canal_d, dd)
    canal_w = 0.46 + 0.10 * _vnoise_np(tx, ty, 1.8, 59)
    canal = 1.0 - _sstep(canal_w - 0.10, canal_w + 0.06, canal_d)
    canal_bank = (1.0 - _sstep(canal_w + 0.10, canal_w + 0.34, canal_d)) * (1.0 - canal)

    # Base colour field: grass with drifting sand / dirt patches and gentle tone drift.
    g1 = _sample_material(mats["grass"], sx, sy, 1.0, 37.0, 11.0)
    g2 = _sample_material(mats["grass_b"], sx, sy, 1.37, 209.0, 97.0)
    mixb = (0.5 + 0.5 * _vnoise_np(tx, ty, 7.0, 71))[..., None]
    col = g1 * (1.0 - mixb * 0.55) + g2 * (mixb * 0.55)

    def mix_into(base, tex, weight):
        ww = np.clip(weight, 0.0, 1.0)[..., None]
        return base * (1.0 - ww) + tex * ww

    sand_c = country * (1.0 - _sstep(0.11, 0.19, n_patch))
    dirt_c = country * np.maximum(_sstep(0.74, 0.86, n_patch),
                                  _sstep(0.80, 0.90, n_blob) * (1.0 - _sstep(8.6, 9.6, c))) * (1.0 - sand_c)
    col = mix_into(col, _sample_material(mats["sand"], sx, sy, 1.0, 13.0, 51.0), sand_c)
    col = mix_into(col, _sample_material(mats["dirt"], sx, sy, 1.0, 77.0, 23.0), dirt_c)

    # Canal water + bank (delivered tile2_water material) before the ring band.
    water = _sample_material(_quilt_material(tiles["tile2_water"], seed=23, inner=(176, 118, 336, 138)), sx, sy, 1.0, 7.0, 29.0)
    col = mix_into(col, water, canal)
    col = mix_into(col, _sample_material(mats["dirt"], sx, sy, 1.0, 77.0, 23.0), canal_bank * 0.8)
    # Packed-earth ring round the walls (with a few sandy patches) and the gate road.
    sand_ring = 1.0 - _sstep(0.12, 0.20, n_patch)
    col = mix_into(col, _sample_material(mats["sand"], sx, sy, 1.0, 13.0, 51.0), ring * sand_ring)
    col = mix_into(col, _sample_material(mats["dirt"], sx, sy, 1.0, 77.0, 23.0), ring * (1.0 - sand_ring))
    col = mix_into(col, _sample_material(mats["road"], sx, sy, 1.0, 41.0, 67.0), gate_road * outside)
    # wall contact shadow just outside the wall line so the enclosure reads
    wall_sh = (1.0 - _sstep(0.05, 0.42, np.abs(c - (wall_q + 0.42)))) * (1.0 - canal)
    col = col * (1.0 - 0.26 * wall_sh)[..., None]

    # Pass 10 countryside: tilled-soil aprons under every plowed field plot
    # (the delivered plowed_field decals are laid on top by city_view.gd) with a
    # soft shaded rim so the farm belt melts into the grass; no scenery islets.
    apron_col = (_sample_material(mats["dirt"], sx, sy, 1.11, 91.0, 33.0) * 0.72
                 + _sample_material(mats["sand"], sx, sy, 1.0, 13.0, 51.0) * 0.28)
    field_mat = mats.get("field")
    n_furrow = _vnoise_np(tx, ty, 1.1, 73)
    for _nm, ax, ay, _sc in CITY_RING_SCENERY:
        rr = np.sqrt((tx - ax) ** 2 + (ty - ay) ** 2)
        apron = (1.0 - _sstep(_sc * 0.80, _sc * 1.30, rr)) * outside
        mottle_ring = 0.72 + 0.40 * _vnoise_np(tx, ty, 0.9, 97 + int(ax * 7) + int(ay * 3))
        col = mix_into(col, apron_col, apron * np.clip(mottle_ring, 0.0, 1.0) * 0.80)
        if field_mat is None:
            continue
        qd = (np.abs(tx - ax) ** 4 + np.abs(ty - ay) ** 4) ** 0.25
        plot = (1.0 - _sstep(_sc * 0.70, _sc * 0.94, qd + (n_patch - 0.5) * 0.24)) * outside
        soil = _sample_material(field_mat, sx, sy, 1.0, 37.0 + ax * 11.0, 19.0 + ay * 7.0) / 255.0
        # bright crop rows: sunlit gold and green strips, with the delivered
        # plowed_field furrow texture (luminance) modulating the ridge shading
        furrow = np.clip(soil.mean(axis=-1, keepdims=True) * 0.85 + 0.42, 0.72, 1.24)
        rows = (0.5 + 0.5 * np.sin((tx * 4.7 + ty * 0.6 + n_furrow * 0.5) * 2.6))[..., None]
        crop_col = (np.array([0.34, 0.47, 0.20], dtype=np.float32) * (1.0 - rows)
                    + np.array([0.78, 0.63, 0.31], dtype=np.float32) * rows)
        field_col = np.clip(crop_col * (1.08 + 0.12 * n_patch[..., None]) * furrow * 255.0, 0.0, 255.0)
        col = mix_into(col, field_col, plot * 0.92)
        rim = (1.0 - _sstep(_sc * 0.88, _sc * 1.12, qd)) * (1.0 - plot) * outside
        col = col * (1.0 - 0.16 * rim)[..., None]

    # Royal core: paving, cross + diagonal roads, central plaza. Pass 07: deeper
    # warm stone tones + darker cobbled streets so the urban fabric reads as
    # streets & squares (not a pale plate) under the buildings.
    pav = _sample_material(mats["paving"], sx, sy, 1.0, 5.0, 9.0) * np.array([0.66, 0.60, 0.50], dtype=np.float32)
    col = mix_into(col, pav, inside)
    rds = _sample_material(mats["road"], sx, sy, 1.0, 41.0, 67.0) * np.array([0.56, 0.50, 0.40], dtype=np.float32)
    col = mix_into(col, rds, road_in)
    plz = _sample_material(mats["plaza"], sx, sy, 1.0, 19.0, 3.0) * np.array([0.80, 0.72, 0.60], dtype=np.float32)
    col = mix_into(col, plz, plaza)
    # trampled earth apron outside the wall line so the city melts into the
    # countryside (no hard pale-oval edge on the grass)
    apron_w = (1.0 - _sstep(wall_q + 0.35, wall_q + 1.15, c)) * outside * (1.0 - canal)
    col = mix_into(col, apron_col, apron_w * (0.70 + 0.26 * n_patch))

    # Painterly light drift: broad warm/cool waves, soft toward the walls.
    shade = 0.87 + 0.11 * _vnoise_np(tx, ty, 6.5, 53) + 0.05 * n_tone
    col = col * shade[..., None]
    # Subtle warm sun side glow from the upper-left, cool shadows lower-right.
    sun = 0.96 + 0.08 * np.clip(1.0 - ((dx + dy) * 0.07 + 0.5), 0.0, 1.0)
    col = col * sun[..., None]
    arr = np.clip(col, 0.0, 255.0).astype(np.uint8)
    rgba = np.dstack([arr, np.full((h, w), 255, dtype=np.uint8)])
    out = Image.fromarray(rgba, "RGBA")

    # Soft alpha fade at the sheet borders so the ground melts into the scene.
    fade = 220
    alpha = out.getchannel("A")
    apx = alpha.load()
    for y in range(h):
        fy = 1.0
        if y < fade:
            fy = y / fade
        elif y > h - fade:
            fy = (h - 1 - y) / fade
        for x in range(w):
            fx = 1.0
            if x < fade:
                fx = x / fade
            elif x > w - fade:
                fx = (w - 1 - x) / fade
            f = min(fx, fy)
            if f < 1.0:
                apx[x, y] = int(apx[x, y] * f)
    out.putalpha(alpha)
    return out


def nine_slice(img: Image.Image, w: int, h: int, ml: int, mr: int, mt: int, mb: int,
               dml: int | None = None, dmr: int | None = None,
               dmt: int | None = None, dmb: int | None = None) -> Image.Image:
    """Compose a 9-slice stretch of a delivered UI piece into a small raster.

    Source margins (ml/mr/mt/mb) cut the delivered sheet; destination margins
    (dml/dmr/dmt/dmb, default = source) size the corners in the baked raster.
    """
    sw, sh = img.size
    ml = min(ml, sw // 2)
    mr = min(mr, sw // 2)
    mt = min(mt, sh // 2)
    mb = min(mb, sh // 2)
    dml = ml if dml is None else min(dml, w // 2)
    dmr = mr if dmr is None else min(dmr, w // 2)
    dmt = mt if dmt is None else min(dmt, h // 2)
    dmb = mb if dmb is None else min(dmb, h // 2)
    xs = [0, ml, sw - mr, sw]
    ys = [0, mt, sh - mb, sh]
    tx = [0, dml, w - dmr, w]
    ty = [0, dmt, h - dmb, h]
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for j in range(3):
        for i in range(3):
            sw_i = xs[i + 1] - xs[i]
            sh_j = ys[j + 1] - ys[j]
            dw = tx[i + 1] - tx[i]
            dh = ty[j + 1] - ty[j]
            if sw_i <= 0 or sh_j <= 0 or dw <= 0 or dh <= 0:
                continue
            part = img.crop((xs[i], ys[j], xs[i + 1], ys[j + 1]))
            if part.size != (dw, dh):
                part = part.resize((dw, dh), Image.LANCZOS)
            out.alpha_composite(part, (tx[i], ty[j]))
    return out


UI9_FILL_NAMES = {"panel_large", "panel_small", "commander_card", "emblem_frame",
                  "progress_bar", "name_plate"}


def fill_panel_interior(im: Image.Image, color: tuple[int, int, int, int] = (9, 15, 26, 240)) -> Image.Image:
    """Give a semi-transparent delivered panel a solid royal-navy interior so HUD
    text stays readable over the live game scene (frame art untouched)."""
    w, h = im.size
    mask = Image.new("L", (w, h), 0)
    mpx = mask.load()
    apx = im.load()
    for y in range(h):
        for x in range(w):
            if apx[x, y][3] < 245:
                mpx[x, y] = 255
    seeds = [(w // 2, h // 2), (w // 4, h // 2), (3 * w // 4, h // 2),
             (w // 2, h // 4), (w // 2, 3 * h // 4), (w // 2, h // 3), (w // 2, 2 * h // 3)]
    for sx, sy in seeds:
        if 0 <= sx < w and 0 <= sy < h and mpx[sx, sy] == 255:
            ImageDraw.floodfill(mask, (sx, sy), 128)
    fill = Image.new("RGBA", (w, h), color)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(fill, mask=mask.point(lambda v: 255 if v == 128 else 0))
    out.alpha_composite(im)
    return out


def crop_main_piece(im: Image.Image) -> Image.Image:
    """Crop a UI9 sheet to its largest connected opaque component (the main widget)."""
    from collections import deque

    w, h = im.size
    px = im.load()
    seen = bytearray(w * h)
    best = None
    for sy in range(h):
        for sx in range(w):
            if seen[sy * w + sx] or px[sx, sy][3] <= 16:
                continue
            q = deque([(sx, sy)])
            seen[sy * w + sx] = 1
            count = 0
            x0 = x1 = sx
            y0 = y1 = sy
            while q:
                x, y = q.popleft()
                count += 1
                if x < x0:
                    x0 = x
                if x > x1:
                    x1 = x
                if y < y0:
                    y0 = y
                if y > y1:
                    y1 = y
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and px[nx, ny][3] > 16:
                        seen[ny * w + nx] = 1
                        q.append((nx, ny))
            if best is None or count > best[0]:
                best = (count, x0, y0, x1, y1)
    if best is None:
        return im
    _, x0, y0, x1, y1 = best
    return im.crop((x0, y0, x1 + 1, y1 + 1))


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 16), b""):
            h.update(chunk)
    return h.hexdigest()


def pack_shelf(images: dict[str, Image.Image], max_w: int = 4096, pad: int = 2):
    """Shelf-pack RGBA images. Returns (atlas Image, {name: [x,y,w,h]})."""
    order = sorted(images.keys(), key=lambda n: (-images[n].height, -images[n].width, n))
    x = y = row_h = 0
    placed = {}
    used_w = 0
    for name in order:
        im = images[name]
        w, h = im.size
        if x + w + pad > max_w and x > 0:
            x = 0
            y += row_h + pad
            row_h = 0
        placed[name] = [x, y, w, h]
        x += w + pad
        row_h = max(row_h, h)
        used_w = max(used_w, x)
    total_h = y + row_h
    # round atlas size up to a 64px multiple (NPOT is fine in Godot 4 GL
    # Compatibility; rounding a near-full 8192 up to 16384 wasted 67 MB of
    # weak-phone texture memory once the pass-11 liveliness pack landed).
    def pot(n: int) -> int:
        return max(64, ((n + 63) // 64) * 64)

    aw = min(max_w, pot(used_w))
    ah = pot(total_h)
    atlas = Image.new("RGBA", (aw, ah), (0, 0, 0, 0))
    for name in order:
        px, py, w, h = placed[name]
        atlas.paste(images[name], (px, py))
    return atlas, placed


def _parse_tier() -> str:
    import os
    import sys
    tier = os.environ.get("TNS_KHIYAR_TIER", "weak").strip().lower()
    for i, a in enumerate(sys.argv[1:]):
        if a == "--tier" and i + 2 <= len(sys.argv) - 1:
            tier = sys.argv[i + 2].strip().lower()
        elif a.startswith("--tier="):
            tier = a.split("=", 1)[1].strip().lower()
    if tier not in {"weak", "full", "all"}:
        raise SystemExit(f"unknown --tier {tier!r} (weak|full|all)")
    return tier


def main() -> None:
    tier = _parse_tier()
    ship_full = tier in {"full", "all"}
    DST.mkdir(parents=True, exist_ok=True)
    weak_dir = DST / "weak"
    weak_dir.mkdir(exist_ok=True)
    atlas_dir = DST / "atlas"
    atlas_dir.mkdir(exist_ok=True)

    # 1. Copy delivered pack verbatim (originals stay untouched). Pass 07 tier
    # split: the weak/initial bundle does not carry the originals.
    copied = []
    derived_top = {"panel_frame_filled.png", "city_ground_khiyar.png"}
    if ship_full:
        for src in sorted(SRC.iterdir()):
            if src.is_dir() or src.name in {"SHA256SUMS"}:
                continue
            dst = DST / src.name
            shutil.copy2(src, dst)
            copied.append(src.name)
    else:
        # drop any stale originals from an earlier all-tier build
        for old in DST.glob("*.png"):
            if old.name not in derived_top:
                old.unlink()

    # 1b. Filled royal panel derived from Khiyar panel_frame (frame as-is + dark
    # navy interior so text panels remain readable over live scenes).
    pf = Image.open(SRC / "panel_frame.png").convert("RGBA")
    pw, ph = pf.size
    mask = Image.new("L", (pw, ph), 0)
    mpx = mask.load()
    apx = pf.load()
    for yy in range(ph):
        for xx in range(pw):
            if apx[xx, yy][3] < 8:
                mpx[xx, yy] = 255
    ImageDraw.floodfill(mask, (pw // 2, ph // 2), 128)
    fill = Image.new("RGBA", (pw, ph), (10, 16, 27, 232))
    out = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    out.paste(fill, mask=mask.point(lambda v: 255 if v == 128 else 0))
    out.alpha_composite(pf)
    out.save(DST / "panel_frame_filled.png", "PNG", optimize=True)

    # 1c. UI 9-slice pieces: crop each delivered sheet to its main widget so it
    # can be stretched as a StyleBoxTexture (pack art as-is, no repaint).
    ui9_dir = DST / "ui9"
    ui9_dir.mkdir(exist_ok=True)
    ui9_sizes = {}
    for name in UI9_NAMES:
        srcp = SRC / f"{name}.png"
        if not srcp.exists():
            continue
        cropped = crop_main_piece(Image.open(srcp).convert("RGBA"))
        if name in UI9_FILL_NAMES:
            cropped = fill_panel_interior(cropped)
        cropped.save(ui9_dir / f"{name}.png", "PNG", optimize=True)
        ui9_sizes[name] = list(cropped.size)

    # 1c-bis. Small raster plates for canvas-drawn labels (city / map name plates)
    # baked from the delivered name_plate 9-slice (navy hex plate; single draw
    # call per label).
    def _ui9_src(name: str) -> Image.Image:
        return Image.open(ui9_dir / f"{name}.png").convert("RGBA")

    if "name_plate" in ui9_sizes:
        np_img = _ui9_src("name_plate")
        nine_slice(np_img, 192, 48, 90, 40, 30, 30, 40, 26, 14, 14).save(
            ui9_dir / "label_plate.png", "PNG", optimize=True)
        nine_slice(np_img, 340, 88, 90, 60, 36, 36, 90, 60, 34, 34).save(
            ui9_dir / "plate_medium.png", "PNG", optimize=True)

    # 1c-ter. Compact 9-slice bakes for HUD bars, cards, buttons and progress
    # bars (stretched widgets use these so border ornaments stay crisp at HUD
    # size and Godot's StyleBoxTexture minimum sizes stay small).
    u9_bakes = {
        "panel_bar": ("panel_small", 320, 72, (56, 56, 56, 56), (44, 44, 20, 20)),
        "panel_big": ("panel_large", 420, 224, (64, 64, 64, 64), (44, 44, 20, 20)),
        "panel_card": ("panel_small", 180, 72, (48, 48, 48, 48), (22, 22, 14, 14)),
        "card_frame": ("commander_card", 232, 104, (52, 52, 62, 62), (32, 32, 28, 28)),
        "btn_crimson": ("button_crimson", 200, 52, (112, 112, 72, 72), (34, 34, 16, 16)),
        "btn_gold": ("button_gold", 200, 56, (112, 112, 66, 66), (34, 34, 17, 17)),
        "bar_slot": ("progress_bar", 256, 24, (120, 120, 48, 48), (44, 44, 10, 10)),
        "divider_sm": ("divider", 320, 24, (150, 150, 24, 24), (112, 112, 6, 6)),
    }
    for out_name, (src_name, bw, bh, sm, dm) in u9_bakes.items():
        if src_name not in ui9_sizes:
            continue
        nine_slice(_ui9_src(src_name), bw, bh, *sm, *dm).save(ui9_dir / f"{out_name}.png", "PNG", optimize=True)
    if "avatar_frame" in ui9_sizes:
        _ui9_src("avatar_frame").resize((72, 72), Image.LANCZOS).save(ui9_dir / "avatar_ring.png", "PNG", optimize=True)

    # 1d. City ground composed from the delivered 2:1 tile2_* diamonds.
    tiles = {}
    for tname in TILE2_NAMES:
        tp = SRC / f"{tname}.png"
        if tp.exists():
            tiles[tname] = Image.open(tp).convert("RGBA")
    if len(tiles) == len(TILE2_NAMES):
        ground = compose_city_ground(tiles)
        ground.save(DST / "city_ground_khiyar.png", "PNG", optimize=True)
        (DST / "city_ground_khiyar.json").write_text(json.dumps({
            "image": "city_ground_khiyar.png",
            "pixel_size": list(ground.size),
            "iso_min": list(GROUND_ISO_MIN),
            "iso_size": list(GROUND_ISO_SIZE),
            "tiles": TILE2_NAMES,
        }, indent=1))

    # 2. Weak-tier 256px variants (portraits 512px) for every PNG.
    meta = {"source": "assets/khiyar", "weak_max_px": SPRITE_WEAK_MAX,
            "portrait_weak": list(PORTRAIT_WEAK), "files": {}, "atlas": {}}
    atlas_full: dict[str, Image.Image] = {}
    atlas_weak: dict[str, Image.Image] = {}
    for src in sorted(SRC.glob("*.png")):
        im = Image.open(src).convert("RGBA")
        name = src.stem
        is_portrait = name.startswith("commander_full_") or (name.startswith("commander_") and name[len("commander_"):].isdigit())
        if is_portrait:
            w, h = PORTRAIT_WEAK
            ratio = min(w / im.width, h / im.height)
            size = (max(1, int(round(im.width * ratio))), max(1, int(round(im.height * ratio))))
        else:
            ratio = min(1.0, SPRITE_WEAK_MAX / max(im.size))
            size = (max(1, int(round(im.width * ratio))), max(1, int(round(im.height * ratio))))
        weak = im.resize(size, Image.LANCZOS) if size != im.size else im.copy()
        weak_path = weak_dir / src.name
        weak.save(weak_path, "PNG", optimize=True)
        meta["files"][name] = {
            "source": f"assets/khiyar/{src.name}",
            "size": list(im.size),
            "sha256": sha256(src),
            "weak": f"client/assets/khiyar/weak/{src.name}",
            "weak_size": list(weak.size),
        }
        if name in ATLAS_NAMES:
            atlas_full[name] = im
            if name in ATLAS_WEAK_NAMES:
                atlas_weak[name] = weak
        elif name in ATLAS_WEAK_ONLY:
            atlas_weak[name] = weak

    # 2b. Pass 08 full-frame commander portraits: Khiyar delivered each 800x800
    # portrait as two 400px column halves inside commander_full_1..4 (files 1+2
    # join into the turban king / old vizier pair, files 3+4 into the helmeted
    # champion / red-veiled heroine pair; top half = hero A/B, bottom = C/D).
    hero_src = [SRC / f"commander_full_{i}.png" for i in (1, 2, 3, 4)]
    if all(p.exists() for p in hero_src):
        cols = [Image.open(p).convert("RGBA") for p in hero_src]
        hero_specs = [
            ("commander_full_hero_1", 0, 0, 800),
            ("commander_full_hero_2", 2, 0, 800),
            ("commander_full_hero_3", 0, 800, 1600),
            ("commander_full_hero_4", 2, 800, 1600),
        ]
        for hname, ci, y0, y1 in hero_specs:
            full = Image.new("RGBA", (800, 800), (0, 0, 0, 0))
            full.paste(cols[ci].crop((0, y0, 400, y1)), (0, 0))
            full.paste(cols[ci + 1].crop((0, y0, 400, y1)), (400, 0))
            full.save(DST / (hname + "_full.png"), "PNG", optimize=True)
            weak_hero = full.resize((360, 360), Image.LANCZOS)
            weak_hero.save(weak_dir / (hname + ".png"), "PNG", optimize=True)
            meta["files"][hname] = {
                "source": "assets/khiyar/commander_full_%d..%d (joined halves)" % (ci + 1, ci + 2),
                "size": [800, 800],
                "weak": f"client/assets/khiyar/weak/{hname}.png",
                "weak_size": [360, 360],
                "derived": True,
            }
            if not ship_full:
                stale = DST / (hname + "_full.png")
                if stale.exists():
                    stale.unlink()

    # 2c. Pass 10 mounted commander-with-banner sheets: each of
    # commander_march_full_5..8 is a 400px-wide sheet holding two stacked
    # riders (files 5/6 repeat the archer + siege engineer pair, files 7/8
    # repeat the naval knight + red sword knight pair), each with its banner
    # to the right. Split the two rows out, trim to content and keep four
    # named full-body riders (weak 256 tall, still ~150px wide).
    cmf_specs = [
        ("commander_march_full_archer", "commander_march_full_5", 0),
        ("commander_march_full_engineer", "commander_march_full_5", 1),
        ("commander_march_full_naval", "commander_march_full_7", 0),
        ("commander_march_full_sword", "commander_march_full_7", 1),
    ]
    for dname, sname, row in cmf_specs:
        sp = SRC / (sname + ".png")
        if not sp.exists():
            continue
        sheet_im = Image.open(sp).convert("RGBA")
        sw, sh = sheet_im.size
        row_im = sheet_im.crop((0, int(sh * row / 2), sw, int(sh * (row + 1) / 2)))
        bbox = row_im.getbbox()
        if bbox:
            row_im = row_im.crop(bbox)
        ratio = min(1.0, SPRITE_WEAK_MAX / max(row_im.size))
        wsize = (max(1, int(round(row_im.width * ratio))), max(1, int(round(row_im.height * ratio))))
        weak_row = row_im.resize(wsize, Image.LANCZOS)
        weak_row.save(weak_dir / (dname + ".png"), "PNG", optimize=True)
        atlas_weak[dname] = weak_row
        meta["files"][dname] = {
            "source": f"assets/khiyar/{sname}.png (row {row})",
            "size": list(row_im.size),
            "weak": f"client/assets/khiyar/weak/{dname}.png",
            "weak_size": list(wsize),
            "derived": True,
        }

    # 2d. Pass 10 sheet splits (pack art as-is, cropped to the usable part):
    # border_dotted_gold.png holds the closed dotted-gold loop on the left and
    # a small sword card at the right; city_name_plate_small.png holds the
    # crown plate (y 0..260, x>=26) plus a stray sliver/pointer at the edges.
    split_specs = [
        ("border_dotted_gold_loop", "border_dotted_gold", (0, 0, 347, 413)),
        ("city_plate_khiyar", "city_name_plate_small", (26, 0, 443, 268)),
        ("commander_list_card_single", "commander_list_card", (133, 0, 448, 461)),
    ]
    for dname, sname, box in split_specs:
        sp = SRC / (sname + ".png")
        if not sp.exists():
            continue
        sheet_im = Image.open(sp).convert("RGBA")
        cut = sheet_im.crop(box)
        bbox = cut.getbbox()
        if bbox:
            cut = cut.crop(bbox)
        ratio = min(1.0, SPRITE_WEAK_MAX / max(cut.size))
        wsize = (max(1, int(round(cut.width * ratio))), max(1, int(round(cut.height * ratio))))
        weak_cut = cut.resize(wsize, Image.LANCZOS)
        weak_cut.save(weak_dir / (dname + ".png"), "PNG", optimize=True)
        atlas_weak[dname] = weak_cut
        meta["files"][dname] = {
            "source": f"assets/khiyar/{sname}.png (crop {box})",
            "size": list(cut.size),
            "weak": f"client/assets/khiyar/weak/{dname}.png",
            "weak_size": list(wsize),
            "derived": True,
        }

    # 2e. Pass 10: mirrored stone road (road_segment reflected left-right) so a
    # delivered road can run along the other iso axis (+x side-gate road) from
    # the same weak atlas, batched with the ground decals.
    rs_path = SRC / "road_segment.png"
    if rs_path.exists():
        rs_im = Image.open(rs_path).convert("RGBA").transpose(Image.FLIP_LEFT_RIGHT)
        ratio = min(1.0, SPRITE_WEAK_MAX / max(rs_im.size))
        wsize = (max(1, int(round(rs_im.width * ratio))), max(1, int(round(rs_im.height * ratio))))
        weak_rs = rs_im.resize(wsize, Image.LANCZOS)
        weak_rs.save(weak_dir / "road_segment_flip.png", "PNG", optimize=True)
        atlas_weak["road_segment_flip"] = weak_rs
        meta["files"]["road_segment_flip"] = {
            "source": "assets/khiyar/road_segment.png (mirrored)",
            "size": list(rs_im.size),
            "weak": f"client/assets/khiyar/weak/road_segment_flip.png",
            "weak_size": list(wsize),
            "derived": True,
        }

    missing = [n for n in ATLAS_NAMES if n not in atlas_full]
    if missing:
        raise SystemExit(f"atlas sprites missing from pack: {missing}")

    # 3. Sprite atlas for batched 2D map/battle/march drawing. Weak atlas is
    # always built; the full atlas belongs to the optional high-tier pack.
    weak_img, weak_rects = pack_shelf(atlas_weak, max_w=2048)
    weak_img.save(atlas_dir / "khiyar_atlas_weak.png", "PNG", optimize=True)
    if ship_full:
        full_img, full_rects = pack_shelf(atlas_full, max_w=4096)
        full_img.save(atlas_dir / "khiyar_atlas.png", "PNG", optimize=True)
    else:
        full_img, full_rects = None, {}
        stale_full = atlas_dir / "khiyar_atlas.png"
        if stale_full.exists():
            stale_full.unlink()
    atlas_meta = {
        "weak": {"texture": "res://assets/khiyar/atlas/khiyar_atlas_weak.png",
                 "size": list(weak_img.size), "sprites": weak_rects},
        "anchor": [0.5, 1.0],
    }
    if ship_full:
        atlas_meta["full"] = {"texture": "res://assets/khiyar/atlas/khiyar_atlas.png",
                              "size": list(full_img.size), "sprites": full_rects}
    (atlas_dir / "khiyar_atlas.json").write_text(json.dumps(atlas_meta, separators=(",", ":")))
    meta["tier"] = tier
    meta["full_tier_shipped"] = ship_full
    meta["atlas"] = {
        "weak": "res://assets/khiyar/atlas/khiyar_atlas_weak.png",
        "weak_size": list(weak_img.size),
        "sprites": len(ATLAS_NAMES),
        "weak_sprites": len(weak_rects),
    }
    if ship_full:
        meta["atlas"]["full"] = "res://assets/khiyar/atlas/khiyar_atlas.png"
        meta["atlas"]["full_size"] = list(full_img.size)
    meta["ui9"] = ui9_sizes
    meta["city_ground"] = "res://assets/khiyar/city_ground_khiyar.png" if (DST / "city_ground_khiyar.png").exists() else ""
    meta["weak_total_bytes"] = sum(p.stat().st_size for p in weak_dir.glob("*.png"))
    meta["atlas_weak_bytes"] = (atlas_dir / "khiyar_atlas_weak.png").stat().st_size
    meta["atlas_full_bytes"] = (atlas_dir / "khiyar_atlas.png").stat().st_size if ship_full else 0
    (DST / "khiyar_assets.json").write_text(json.dumps(meta, indent=1))

    # 4. SHA256SUMS of delivered pack.
    sums = []
    for src in sorted(SRC.glob("*")):
        if src.is_file() and src.name != "SHA256SUMS":
            sums.append(f"{sha256(src)}  {src.name}")
    (SRC / "SHA256SUMS").write_text("\n".join(sums) + "\n")

    # 5. Provenance in SOURCES.md (idempotent section, regenerated to include new pack files).
    sources = ROOT / "SOURCES.md"
    text = sources.read_text() if sources.exists() else "# SOURCES\n"
    marker = "## Khiyar royal graphics pack (2026-12-28, delivered as-is)"
    lines = [marker, "",
             "Author: Khiyar (project-owned original art, delivered 2026-12-28; pass 02 pack 2026-12-28). "
             "Source pack: `assets/khiyar/`. "
             "Original Mamluk/Persian royal art; no Lilith/Rise of Kingdoms assets copied. "
             "Licence: project-owned original work. "
             "Client copies: `client/assets/khiyar/` (originals as-is) + `client/assets/khiyar/weak/` "
             "(256px weak-tier variants, portraits 512px) + `client/assets/khiyar/atlas/` "
             f"(shelf-packed atlas full {(str(full_img.size[0]) + 'x' + str(full_img.size[1])) if full_img is not None else 'in optional high-tier pack'}, weak {weak_img.size[0]}x{weak_img.size[1]}) "
             "+ `client/assets/khiyar/ui9/` (UI 9-slice sheets cropped to the main widget) "
             "+ `client/assets/khiyar/city_ground_khiyar.png` (city ground composed from the delivered tile2_* diamonds).",
             "", "| Asset | Source / licence | Date | SHA-256 |", "|---|---|---|---|"]
    for src in sorted(SRC.glob("*")):
        if src.is_file() and src.name not in {"SHA256SUMS", "SOURCES.md"}:
            rel = f"client/assets/khiyar/{src.name}"
            lines.append(f"| `{rel}` | Khiyar original, project-owned (`assets/khiyar/{src.name}`) | 2026-12-28 | `{sha256(src)}` |")
    lines.append("")
    block = "\n".join(lines)
    if marker in text:
        start = text.index(marker)
        rest = text[start + len(marker):]
        nxt = rest.find("\n## ")
        tail = rest[nxt:] if nxt >= 0 else ""
        text = text[:start] + block + tail
    else:
        text = text.rstrip() + "\n" + block
    sources.write_text(text)

    full_desc = full_img.size if full_img is not None else "omitted(weak tier)"
    print(f"KHIYAR_PREPARE_OK tier={tier} files={len(meta['files'])} atlas_full={full_desc} atlas_weak={weak_img.size} "
          f"ui9={len(ui9_sizes)} ground={meta['city_ground']} "
          f"weak_bytes={meta['weak_total_bytes']} atlas_full_bytes={meta['atlas_full_bytes']} "
          f"atlas_weak_bytes={meta['atlas_weak_bytes']}")


if __name__ == "__main__":
    main()
