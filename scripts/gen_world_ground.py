#!/usr/bin/env python3
"""Paint one continuous pre-blended isometric world ground image.

Reads the authoritative deterministic kingdom snapshot (client/data/map_demo.json)
produced by the Rust core and paints a hand-tuned, noise-blended terrain surface:
biomes blend organically (no checkerboard tile grid), roads get soft worn edges,
rivers/shallows get banks + foam, grass gets meadow variation + wildflower flecks,
mountains get elevation shading + snow caps. Original procedural art, no third-party
assets. Output: client/assets/map/world_ground.png + metadata json.

The image is half the tile-space resolution (2560x1280) and is drawn as ONE
texture rect by the Godot map renderer; weak phones get rich terrain for one draw.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
KHIYAR = ROOT / "assets" / "khiyar"
MAP_JSON = ROOT / "client" / "data" / "map_demo.json"
OUT_DIR = ROOT / "client" / "assets" / "map"
SCALE = 0.60  # output pixels per iso unit (tile 128x64 -> 76.8x38.4 px -> 3072x1574)


def khiyar_sample(name: str, iso_x, iso_y, period_tiles: float, ox: float, oy: float):
    """Pass 10: sample one of Khiyar's delivered seamless_* ground diamonds
    (45-degree painted texture tiles) in world tile space. One texture tile
    spans `period_tiles` world tiles in both ground axes; the diamond content
    is sampled in its own (a,b) square coordinates so the hand-painted detail
    flows continuously across the map for the one-draw continuous ground."""
    sp = KHIYAR / f"{name}.png"
    if not sp.exists():
        return None
    arr = np.asarray(Image.open(sp).convert("RGB"), dtype=np.float32) / 255.0
    h, w = arr.shape[:2]
    X = 0.5 * (iso_x / 64.0 + iso_y / 32.0)
    Y = 0.5 * (iso_y / 32.0 - iso_x / 64.0)
    u = X / period_tiles + ox
    v = Y / period_tiles + oy
    fu = (u - np.floor(u)).astype(np.float32)
    fv = (v - np.floor(v)).astype(np.float32)
    # mirrored repeat: both edges of the tile meet the same texture edge, so no
    # straight seam line ever shows between repeated diamonds
    fu = 1.0 - np.abs(2.0 * fu - 1.0)
    fv = 1.0 - np.abs(2.0 * fv - 1.0)
    # keep the sample inside the painted diamond: the delivered tiles are
    # diamond-shaped with a transparent antialiased rim, so stay 4.5% inside
    fu = 0.045 + fu * 0.91
    fv = 0.045 + fv * 0.91
    sx = np.clip((w * 0.5) * (1.0 + fu - fv), 0.0, w - 1.001)
    sy = np.clip((h * 0.5) * (fu + fv), 0.0, h - 1.001)
    x0 = sx.astype(np.int32)
    y0 = sy.astype(np.int32)
    fx = (sx - x0)[..., None]
    fy = (sy - y0)[..., None]
    return (arr[y0, x0] * (1.0 - fx) * (1.0 - fy) + arr[y0, x0 + 1] * fx * (1.0 - fy)
            + arr[y0 + 1, x0] * (1.0 - fx) * fy + arr[y0 + 1, x0 + 1] * fx * fy)


def khiyar_blend(col, weight, sample, amount: float, cap: float = 0.80):
    """Blend a Khiyar seamless sample into the painted ground over `weight`,
    re-matching the sample's mean colour to the paint under that weight so the
    kingdom palette stays unified while the detail is Khiyar's own art."""
    if sample is None:
        return col
    m = np.clip(weight * amount, 0.0, cap)[..., None]
    total = max(float(m.sum()), 1e-4)
    cur_mean = (col * m).sum((0, 1)) / total
    tile_mean = (sample * m).sum((0, 1)) / total
    adj = np.clip(sample * (cur_mean / np.maximum(tile_mean, 1e-3)), 0.0, 1.35)
    return col * (1.0 - m) + adj * m


def tile_to_iso(x, y):
    return (x - y) * 64.0, (x + y + 1.0) * 32.0


def smooth_noise(seed, shape, freq):
    """Tileable-ish bilinear value noise sampled over a (h,w) grid."""
    rng = np.random.default_rng(seed)
    h, w = shape
    gh = max(2, int(freq[0]) + 2)
    gw = max(2, int(freq[1]) + 2)
    grid = rng.random((gh, gw), dtype=np.float32)
    ys = np.linspace(0, gh - 1.001, h, dtype=np.float32)
    xs = np.linspace(0, gw - 1.001, w, dtype=np.float32)
    y0 = np.floor(ys).astype(np.int32)
    x0 = np.floor(xs).astype(np.int32)
    fy = (ys - y0)[:, None]
    fx = (xs - x0)[None, :]
    fy = fy * fy * (3.0 - 2.0 * fy)
    fx = fx * fx * (3.0 - 2.0 * fx)
    a = grid[y0[:, None], x0[None, :]]
    b = grid[y0[:, None], x0[None, :] + 1]
    c = grid[y0[:, None] + 1, x0[None, :]]
    d = grid[y0[:, None] + 1, x0[None, :] + 1]
    top = a + (b - a) * fx
    bot = c + (d - c) * fx
    return top + (bot - top) * fy


def bilinear_field(field, X, Y, fill=0.0):
    """Sample a tile-grid field at continuous tile coordinates X,Y (tile centers at i+0.5)."""
    h, w = field.shape
    fx = np.clip(X - 0.5, 0.0, w - 1.001)
    fy = np.clip(Y - 0.5, 0.0, h - 1.001)
    x0 = np.floor(fx).astype(np.int32)
    y0 = np.floor(fy).astype(np.int32)
    tx = (fx - x0).astype(np.float32)
    ty = (fy - y0).astype(np.float32)
    x1 = np.minimum(x0 + 1, w - 1)
    y1 = np.minimum(y0 + 1, h - 1)
    a = field[y0, x0]
    b = field[y0, x1]
    c = field[y1, x0]
    d = field[y1, x1]
    top = a + (b - a) * tx
    bot = c + (d - c) * tx
    return top + (bot - top) * ty


def main():
    data = json.loads(MAP_JSON.read_text())
    W = int(data["width"])
    H = int(data["height"])
    terrain = np.array(data["terrain"], dtype=np.int32).reshape(H, W)
    elevation = np.array(data.get("elevation", [0] * (W * H)), dtype=np.float32).reshape(H, W)
    road = np.zeros((H, W), dtype=np.float32)
    for rt in data.get("road_tiles", []):
        rx, ry = int(rt[0]), int(rt[1])
        if 0 <= rx < W and 0 <= ry < H:
            road[ry, rx] = 1.0

    # Iso bounds for output image.
    min_x = -(H - 1) * 64.0 - 64.0
    max_x = (W - 1) * 64.0 + 64.0
    min_y = -32.0
    max_y = (W + H - 2) * 32.0 + 96.0
    out_w = int(round((max_x - min_x) * SCALE))
    out_h = int(round((max_y - min_y) * SCALE))
    px = np.arange(out_w, dtype=np.float32) + 0.5
    py = np.arange(out_h, dtype=np.float32) + 0.5
    iso_x = (px / SCALE + min_x)[None, :]
    iso_y = (py / SCALE + min_y)[:, None]
    a = iso_x / 64.0
    b = iso_y / 32.0
    X = 0.5 * (a + b)
    Y = 0.5 * (b - a)
    shape = (out_h, out_w)

    # Continuous low-frequency masks for each terrain class + organic domain warp
    # (large warps break the tile grid completely; fine warps add painterly coast edges).
    jx = (smooth_noise(11, shape, (5, 9)) - 0.5) * 3.4 + (smooth_noise(17, shape, (19, 32)) - 0.5) * 0.55
    jy = (smooth_noise(13, shape, (5, 9)) - 0.5) * 3.4 + (smooth_noise(19, shape, (19, 32)) - 0.5) * 0.55
    masks = {}
    for idx in range(7):
        f = (terrain == idx).astype(np.float32)
        # slight pre-blend at tile scale so warped biomes overlap organically
        fm = bilinear_field(f, X + jx, Y + jy)
        masks[idx] = fm
        m_arr = np.clip(fm * 255.0, 0, 255).astype(np.uint8)
        blurred = Image.fromarray(m_arr, "L").filter(ImageFilter.GaussianBlur(4))
        masks[idx] = np.asarray(blurred, dtype=np.float32) / 255.0
    # sharpen blended masks to organic edges while keeping soft transitions
    total = sum(masks.values()) + 1e-5
    for k in masks:
        masks[k] = masks[k] / total

    # Multi-scale terrain detail (sampled in world tile space so it flows across the map).
    n_low = smooth_noise(101, shape, (8, 14))
    n_mid = smooth_noise(102, shape, (28, 48))
    n_hi = smooth_noise(103, shape, (86, 150))
    n_med = smooth_noise(104, shape, (52, 92))
    elev = bilinear_field(elevation, X, Y)
    # Directional painterly brush strokes aligned with the isometric axes.
    stroke_a = smooth_noise(107, shape, (120, 22))
    stroke_b = smooth_noise(108, shape, (22, 120))
    stroke_c = smooth_noise(109, shape, (220, 40))
    brush = 0.50 * stroke_a + 0.30 * stroke_b + 0.20 * stroke_c

    def mix(a_col, b_col, t):
        return a_col * (1.0 - t[..., None]) + b_col * t[..., None]

    # Palette columns (linear-ish sRGB floats 0..1).
    deep = np.array([0.050, 0.155, 0.225], dtype=np.float32)
    deep_hi = np.array([0.070, 0.230, 0.305], dtype=np.float32)
    shallow = np.array([0.130, 0.410, 0.430], dtype=np.float32)
    river = np.array([0.100, 0.320, 0.390], dtype=np.float32)
    foam = np.array([0.800, 0.840, 0.800], dtype=np.float32)

    sand_a = np.array([0.560, 0.405, 0.245], dtype=np.float32)
    sand_b = np.array([0.805, 0.665, 0.435], dtype=np.float32)
    grass_dark = np.array([0.105, 0.185, 0.110], dtype=np.float32)
    grass_mid = np.array([0.200, 0.285, 0.155], dtype=np.float32)
    grass_warm = np.array([0.335, 0.375, 0.195], dtype=np.float32)
    grass_dry = np.array([0.470, 0.425, 0.235], dtype=np.float32)
    rock_dark = np.array([0.215, 0.185, 0.170], dtype=np.float32)
    rock_mid = np.array([0.375, 0.315, 0.270], dtype=np.float32)
    rock_hi = np.array([0.585, 0.515, 0.425], dtype=np.float32)
    snow = np.array([0.880, 0.875, 0.860], dtype=np.float32)
    road_a = np.array([0.505, 0.385, 0.245], dtype=np.float32)
    road_b = np.array([0.745, 0.605, 0.385], dtype=np.float32)

    col = np.zeros((out_h, out_w, 3), dtype=np.float32)

    # --- water base ---
    water_t = np.clip(masks[1] + masks[2] + 0.0, 0, 1)
    deep_col = mix(deep, deep_hi, np.clip(n_mid * 0.85 + n_low * 0.3, 0, 1))
    wave = 0.5 + 0.5 * np.sin((iso_x * 0.024 + iso_y * 0.040) + n_low * 8.5 + n_mid * 2.2)
    deep_col = mix(deep_col, deep_hi, np.clip((wave - 0.72) * 1.2, 0, 0.12))
    shallow_col = mix(shallow, foam, np.clip((wave - 0.88) * 1.2, 0, 0.06))
    water_col = mix(deep_col, shallow_col, np.clip(masks[1] * 1.4 + masks[2] * 0.9, 0, 1))
    # Pass 15: real depth gradient — deep navy-teal core fading to turquoise
    # shallows near every bank (replaces the flat teal with hatch lines).
    wbin = (np.clip(masks[0] + masks[1] + masks[2], 0, 1) > 0.45).astype(np.float32)
    wcore_img = Image.fromarray(np.clip(wbin * 255.0, 0, 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(15))
    wcore = np.clip((np.asarray(wcore_img, dtype=np.float32) / 255.0 - 0.50) * 2.4, 0, 1)
    depth_t = np.clip(0.14 + 0.80 * (1.0 - wcore) + (n_mid - 0.5) * 0.20, 0, 1)
    water_col = water_col * 0.26 + mix(deep_col, shallow_col, depth_t) * 0.74
    # Pass 10/15: Khiyar seamless water detail kept subtle so no hatch shows
    water_col = khiyar_blend(water_col, np.clip(masks[1] + masks[2], 0, 1),
                             khiyar_sample("seamless_shallow_water", iso_x, iso_y, 2.8, 0.21, 0.63), 0.08)
    water_col = khiyar_blend(water_col, np.clip(masks[0], 0, 1),
                             khiyar_sample("seamless_deep_water", iso_x, iso_y, 3.2, 0.47, 0.11), 0.09)

    # --- land base: grass / sand / rock blended continuously ---
    veg = 0.5 * n_low + 0.55 * n_mid + 0.28 * n_med + 0.10 * n_hi
    grass_col = mix(grass_dark, grass_mid, np.clip(veg * 1.25, 0, 1))
    grass_col = mix(grass_col, grass_warm, np.clip((n_low - 0.52) * 1.8, 0, 0.75))
    grass_col = mix(grass_col, grass_dry, np.clip((n_med - 0.62) * 1.9, 0, 0.6))
    # meadow wildflower flecks + grass tufts (tiny warm/green specks)
    rng = np.random.default_rng(77)
    speck = rng.random(shape, dtype=np.float32)
    flow = np.clip((n_med - 0.34) * 2.2, 0, 1) * (speck > 0.994)
    flow_col = np.where((rng.random(shape) > 0.5)[..., None],
                        np.array([0.76, 0.46, 0.40], dtype=np.float32),
                        np.array([0.80, 0.68, 0.36], dtype=np.float32))
    grass_col = mix(grass_col, flow_col, np.clip(flow * 1.2, 0, 0.72))
    tuft = (speck < 0.018).astype(np.float32) * np.clip(0.4 + n_mid, 0, 1)
    grass_col = mix(grass_col, np.array([0.38, 0.44, 0.25], dtype=np.float32), tuft * 0.45)
    # Clustered darker foliage blotches + sunlit blade strokes give painted depth.
    blotch = np.clip((smooth_noise(111, shape, (38, 60)) - 0.54) * 2.6, 0, 1)
    grass_col = mix(grass_col, np.array([0.085, 0.155, 0.095], dtype=np.float32), blotch * 0.38)
    grass_col = grass_col * (0.90 + 0.20 * brush)[..., None]
    blades = np.clip((smooth_noise(112, shape, (150, 60)) - 0.62) * 2.8, 0, 1)
    grass_col = mix(grass_col, np.array([0.38, 0.46, 0.27], dtype=np.float32), blades * 0.18)

    sand_col = mix(sand_a, sand_b, np.clip(0.32 + n_mid * 0.80 + (brush - 0.5) * 0.35, 0, 1))
    ripple = 0.5 + 0.5 * np.sin((iso_x * 0.055 + iso_y * 0.040) + n_low * 7.5 + n_med * 1.6)
    crest = np.clip((ripple - 0.72) * 2.4, 0, 1)
    sand_col = sand_col * (0.93 + ripple * 0.10)[..., None]
    sand_col = mix(sand_col, np.array([0.88, 0.75, 0.48], dtype=np.float32), crest * 0.12)
    grain_sand = np.clip((smooth_noise(115, shape, (180, 70)) - 0.58) * 2.4, 0, 1)
    sand_col = sand_col * (0.90 + grain_sand * 0.16)[..., None]
    # lush grassy savanna patches + wild blooms breaking up the desert
    savanna = np.clip((smooth_noise(121, shape, (18, 30)) - 0.20) * 2.8, 0, 1) * np.clip(0.62 + n_low * 0.7, 0, 1)
    grass_patch = mix(np.array([0.16, 0.26, 0.14], dtype=np.float32), np.array([0.31, 0.38, 0.19], dtype=np.float32), np.clip(n_mid * 1.1, 0, 1))
    bloom = ((speck > 0.995) & (n_med > 0.42)).astype(np.float32)
    grass_patch = mix(grass_patch, np.array([0.74, 0.50, 0.34], dtype=np.float32), np.clip(bloom * 0.7, 0, 0.75))
    sand_col = mix(sand_col, grass_patch, np.clip(savanna * 0.88, 0, 0.92))
    # tiny dark-green scrub shrubs
    scrub = np.clip((smooth_noise(123, shape, (95, 150)) - 0.66) * 3.8, 0, 1)
    sand_col = mix(sand_col, np.array([0.11, 0.21, 0.12], dtype=np.float32), np.clip(scrub * 0.45, 0, 0.5))

    stratum = 0.5 + 0.5 * np.sin(elev * 0.55 + (n_med - 0.5) * 5.0 + iso_y * 0.012)
    rock_col = mix(rock_dark, rock_mid, np.clip(n_med * 1.05 + n_hi * 0.35 + (brush - 0.5) * 0.4, 0, 1))
    rock_col = mix(rock_col, rock_hi, np.clip((elev * 0.025 + n_hi - 0.58) * 1.8 + (stratum - 0.5) * 0.45, 0, 0.8))
    cracks = np.clip((1.0 - np.abs(stratum - 0.5) * 6.0), 0, 1) * 0.10
    rock_col = rock_col * (1.0 - cracks)[..., None]
    # mossy green highland cover so rocky terrain reads lush instead of dry
    moss = np.clip((smooth_noise(131, shape, (22, 36)) - 0.34) * 2.6, 0, 1)
    moss_col = mix(np.array([0.12, 0.22, 0.13], dtype=np.float32), np.array([0.27, 0.34, 0.18], dtype=np.float32), np.clip(n_mid * 1.2, 0, 1))
    rock_col = mix(rock_col, moss_col, np.clip(moss * 0.50, 0, 0.55))

    land_col = grass_col.copy()
    sand_w = np.clip((masks[3] * 1.25 + masks[4] * (np.clip((0.26 - n_low) * 1.5, 0, 0.35))) / np.maximum(masks[3] + masks[4], 1e-4), 0, 1)
    land_col = mix(land_col, sand_col, np.clip(sand_w, 0, 1))
    rock_w = np.clip((masks[5] * 1.25 + masks[6] * 1.4) / np.maximum(masks[5] + masks[6] + masks[4], 1e-4), 0, 1)
    land_col = mix(land_col, rock_col, np.clip(rock_w, 0, 1))

    # mountain elevation form lighting (lock sun upper-left) + snow caps
    mount_w = np.clip(masks[6] * 1.3, 0, 1)
    slope_light = np.clip(0.92 + (n_hi - n_mid) * 0.55 + (elev - 14.0) * 0.012, 0.55, 1.35)
    rock_col = rock_col * slope_light[..., None]
    snow_mask = np.clip((elev - 17.0) * 0.09 + (n_med - 0.56) * 1.1 + (n_hi - 0.5) * 0.6, 0, 1) * mount_w
    rock_col = mix(rock_col, snow, snow_mask * 0.55)
    land_col = mix(land_col, rock_col, np.clip(mount_w * 1.05, 0, 1))

    # --- Pass 10: Khiyar seamless ground detail, blended per terrain class ----
    # Each biome samples Khiyar's delivered seamless_* diamonds (two offset
    # periods per class break visible repetition) colour-matched to the paint.
    gl_s = khiyar_sample("seamless_grass_light", iso_x, iso_y, 2.4, 0.13, 0.41)
    gd_s = khiyar_sample("seamless_grass_dark", iso_x, iso_y, 3.1, 0.57, 0.23)
    if gl_s is not None and gd_s is not None:
        gmix = np.clip(0.30 + (n_low - 0.5) * 1.7 + (n_mid - 0.5) * 0.7, 0, 1)[..., None]
        land_col = khiyar_blend(land_col, masks[4], gd_s * (1.0 - gmix) + gl_s * gmix, 0.60)
    land_col = khiyar_blend(land_col, masks[3],
                            khiyar_sample("seamless_beach_sand", iso_x, iso_y, 3.0, 0.31, 0.77), 0.55)
    de_s = khiyar_sample("seamless_dry_earth", iso_x, iso_y, 2.6, 0.71, 0.19)
    sc_s = khiyar_sample("seamless_scorched", iso_x, iso_y, 3.3, 0.27, 0.63)
    if de_s is not None and sc_s is not None:
        rmix = np.clip(0.30 + (n_mid - 0.5) * 1.5 + (n_hi - 0.5) * 0.6, 0, 1)[..., None]
        land_col = khiyar_blend(land_col, masks[5], de_s * (1.0 - rmix) + sc_s * rmix, 0.52)
        land_col = khiyar_blend(land_col, masks[6], sc_s * 0.6 + de_s * 0.4, 0.42)
        land_col = khiyar_blend(land_col, masks[6] * snow_mask,
                                khiyar_sample("seamless_snow", iso_x, iso_y, 3.4, 0.83, 0.37), 0.50)

    # --- farmland plots & irrigated strips around farm estates and cities ---
    field_centers = []
    for feat in data.get("features", []):
        k = feat.get("kind", "")
        if k in ("farm_estate", "merchant_village", "player_city", "royal_city"):
            fx, fy = float(feat["x"]) + 0.5, float(feat["y"]) + 0.5
            # iso-space tile centered on the feature
            field_centers.append((fx, fy, 1.0 if k == "farm_estate" else 0.55))
    if field_centers:
        crop_gold = np.array([0.66, 0.53, 0.25], dtype=np.float32)
        crop_green = np.array([0.25, 0.35, 0.17], dtype=np.float32)
        for fx, fy, rad in field_centers:
            cx_iso = (fx - fy) * 64.0
            cy_iso = (fx + fy + 1.0) * 32.0
            ext = 2.9 / rad
            x0 = max(0, int((cx_iso - ext * 64.0 * 1.4 - min_x) * SCALE))
            x1 = min(out_w, int((cx_iso + ext * 64.0 * 1.4 - min_x) * SCALE) + 1)
            y0 = max(0, int((cy_iso - ext * 32.0 * 1.9 - min_y) * SCALE))
            y1 = min(out_h, int((cy_iso + ext * 32.0 * 1.9 - min_y) * SCALE) + 1)
            if x1 <= x0 or y1 <= y0:
                continue
            siso_x = iso_x[:, x0:x1]
            siso_y = iso_y[y0:y1, :]
            sX = 0.5 * (siso_x / 64.0 + siso_y / 32.0)
            sY = 0.5 * (siso_y / 32.0 - siso_x / 64.0)
            dx = (sX - fx) * rad
            dy = (sY - fy) * rad
            dist = np.sqrt((dx * 0.85) ** 2 + (dy * 1.15) ** 2)
            m = np.clip(1.0 - dist / 2.6, 0, 1)
            parcel = (np.floor(dx / 1.1) + np.floor(dy / 1.1) * 3.0) % 4.0
            m = np.clip((m - 0.12) * 2.2, 0, 1) * np.clip(0.55 + 0.45 * np.sin(parcel * 1.9 + 0.7), 0.25, 1.0)
            rows = 0.5 + 0.5 * np.sin((dx * 7.5 + dy * 3.2) + parcel * 2.0)
            crop_col = mix(crop_green, crop_gold, np.clip(0.30 + rows * 0.42 + (n_mid[y0:y1, x0:x1] - 0.5) * 0.70, 0, 1))
            crop_col = crop_col * (0.90 + 0.14 * rows)[..., None]
            a = np.clip(m * 0.34, 0, 0.40)[..., None]
            land_col[y0:y1, x0:x1] = land_col[y0:y1, x0:x1] * (1.0 - a) + crop_col * a

    # combine water + land with organic shoreline
    land_w = np.clip(masks[3] + masks[4] + masks[5] + masks[6], 0, 1)
    water_w = np.clip(masks[0] + masks[1] + masks[2], 0, 1)
    shore_t = land_w / np.maximum(land_w + water_w, 1e-5)
    # sharpen boundary into a painterly bank
    shore = np.clip((shore_t - 0.47) * 9.0, 0, 1)
    col[:] = water_col
    col = col * (1.0 - shore[..., None]) + land_col * shore[..., None]

    # wet sand bank + thin broken foam line
    rim = np.exp(-((shore_t - 0.46) ** 2) / 0.0018)
    col = mix(col, sand_b * 0.90, rim * 0.34 * land_w)
    foam_band = np.exp(-((shore_t - 0.515) ** 2) / 0.00009)
    broken = np.clip(0.35 + 0.65 * np.sin(iso_x * 0.075 + iso_y * 0.125 + n_mid * 8.0) + (n_hi - 0.5) * 1.4, 0, 1)
    col = mix(col, foam, foam_band * broken * 0.55)
    # river current streaks: broad soft flow bands + tiny sun glints (no hatch)
    river_w = np.clip(masks[2] * 1.5, 0, 1)
    streak = 0.5 + 0.5 * np.sin(iso_x * 0.030 - iso_y * 0.052 + n_low * 8.0 + n_mid * 4.0)
    col = mix(col, shallow * 1.30, river_w * np.clip((streak - 0.78) * 1.0, 0, 0.12))
    glint = np.clip((np.sin(iso_x * 0.11 + iso_y * 0.085 + n_mid * 10.0) - 0.90) * 4.0, 0, 1) * water_w
    col = mix(col, foam * 0.92, glint * 0.16)
    # deeper water shadow near banks
    col = col * (1.0 - 0.12 * np.exp(-((shore_t) ** 2) / 0.008) * water_w)[..., None]

    # --- roads: narrow winding dirt tracks (strong organic domain warp so the
    # straight tile runs meander like real caravan trails; no slab bars) ---
    rwx = (smooth_noise(141, shape, (9, 15)) - 0.5) * 2.10 + (smooth_noise(142, shape, (24, 40)) - 0.5) * 0.62 + (smooth_noise(145, shape, (58, 92)) - 0.5) * 0.18
    rwy = (smooth_noise(143, shape, (9, 15)) - 0.5) * 2.10 + (smooth_noise(144, shape, (24, 40)) - 0.5) * 0.62 + (smooth_noise(146, shape, (58, 92)) - 0.5) * 0.18
    road_f = bilinear_field(road, X + rwx, Y + rwy)
    road_img = Image.fromarray(np.clip(road_f * 255.0, 0, 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(4))
    road_f = np.asarray(road_img, dtype=np.float32) / 255.0
    road_n = (n_mid - 0.5) * 0.12 + (n_hi - 0.5) * 0.06
    road_alpha = np.clip((road_f + road_n - 0.54) * 3.8, 0, 0.82)
    road_color = mix(road_a, road_b, np.clip(0.30 + n_mid * 0.62 + (brush - 0.5) * 0.30, 0, 1))
    edge = np.clip(road_alpha * (1.0 - road_alpha) * 4.0, 0, 1)
    road_color = road_color * (1.0 - 0.34 * edge)[..., None]
    # Natural worn dirt track: soft mottled tone (no paving hatch / plank stripes).
    mottle = 0.92 + 0.12 * n_mid + 0.06 * (n_low - 0.5)
    road_color = road_color * mottle[..., None]
    peb = (speck > 0.988).astype(np.float32)
    road_color = mix(road_color, road_b * 1.12, peb * 0.35)
    # tracks never pave over water: only a faint damp ford trace at a crossing
    dry_w = 1.0 - np.clip(water_w * 1.9, 0, 1)
    road_alpha = road_alpha * (0.10 + 0.90 * dry_w)
    ford = np.clip(road_f * 4.0, 0, 1) * np.clip(water_w * 1.4, 0, 1)
    ford_col = mix(np.array([0.36, 0.29, 0.19], dtype=np.float32), np.array([0.50, 0.42, 0.27], dtype=np.float32), np.clip(0.4 + n_mid * 0.5, 0, 1))
    road_color = mix(road_color, ford_col, ford)
    road_alpha = np.maximum(road_alpha, ford * 0.16)
    col = col * (1.0 - road_alpha[..., None]) + road_color * road_alpha[..., None]

    # --- gentle macro light + cloud/baked variation + painterly grain ---
    macro = 0.955 + 0.075 * n_low + 0.035 * np.sin(iso_x * 0.004 + iso_y * 0.006)
    col = col * macro[..., None]
    # warm dusty highlight from upper-left, cool depth on lower-right
    grad = np.clip((np.arange(out_w)[None, :] / out_w) * 0.35 + (np.arange(out_h)[:, None] / out_h) * 0.30, 0, 1)
    col[..., 0] += (1.0 - grad) * 0.032
    col[..., 1] += (1.0 - grad) * 0.020
    col[..., 2] -= grad * 0.018
    # filmic contrast + richer saturation + golden hour warmth
    col = np.clip(col, 0, 1.2)
    col = (col - 0.5) * 1.10 + 0.5
    lum = col[..., 0:1] * 0.30 + col[..., 1:2] * 0.59 + col[..., 2:3] * 0.11
    col = lum + (col - lum) * 1.14
    col[..., 0] *= 1.03
    col[..., 1] *= 1.025
    col[..., 2] *= 0.97
    # broad painterly light/shade variation across the kingdom
    col = col * (0.94 + 0.13 * n_low)[..., None]
    # fine painterly grain
    grain_rng = np.random.default_rng(909)
    g1 = grain_rng.normal(0.0, 1.0, (out_h // 2, out_w // 2)).astype(np.float32)
    gimg = Image.fromarray(np.clip(g1 * 24 + 128, 0, 255).astype(np.uint8)).resize((out_w, out_h), Image.BILINEAR)
    grain = (np.asarray(gimg, dtype=np.float32) - 128.0) / 255.0 * 0.032
    g2 = grain_rng.normal(0.0, 0.014, shape).astype(np.float32)
    col = col + (grain + g2)[..., None]

    out = Image.fromarray((np.clip(col, 0, 1) * 255.0).astype(np.uint8), "RGB")
    # slight painterly softening then crisp re-detail via unsharp mask
    out = out.filter(ImageFilter.GaussianBlur(0.8))
    out = out.filter(ImageFilter.UnsharpMask(radius=1.6, percent=45, threshold=3))
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out.save(OUT_DIR / "world_ground.png", optimize=True)
    meta = {
        "image": "world_ground.png",
        "pixel_size": [out_w, out_h],
        "iso_min": [min_x, min_y],
        "iso_size": [max_x - min_x, max_y - min_y],
        "tile_w": 128,
        "tile_h": 64,
    }
    (OUT_DIR / "world_ground.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"wrote world_ground.png {out_w}x{out_h} iso_min=({min_x},{min_y}) iso_size=({max_x-min_x},{max_y-min_y})")


if __name__ == "__main__":
    main()
