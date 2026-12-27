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
MAP_JSON = ROOT / "client" / "data" / "map_demo.json"
OUT_DIR = ROOT / "client" / "assets" / "map"
SCALE = 0.5  # output pixels per iso unit (tile 128x64 -> 64x32 px -> 2560x1280)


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
        blurred = Image.fromarray(m_arr, "L").filter(ImageFilter.GaussianBlur(9))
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

    def mix(a_col, b_col, t):
        return a_col * (1.0 - t[..., None]) + b_col * t[..., None]

    # Palette columns (linear-ish sRGB floats 0..1).
    deep = np.array([0.035, 0.135, 0.205], dtype=np.float32)
    deep_hi = np.array([0.075, 0.235, 0.300], dtype=np.float32)
    shallow = np.array([0.125, 0.390, 0.395], dtype=np.float32)
    river = np.array([0.085, 0.300, 0.355], dtype=np.float32)
    foam = np.array([0.780, 0.900, 0.870], dtype=np.float32)

    sand_a = np.array([0.640, 0.520, 0.345], dtype=np.float32)
    sand_b = np.array([0.790, 0.665, 0.455], dtype=np.float32)
    grass_dark = np.array([0.145, 0.255, 0.145], dtype=np.float32)
    grass_mid = np.array([0.255, 0.385, 0.205], dtype=np.float32)
    grass_warm = np.array([0.395, 0.430, 0.235], dtype=np.float32)
    grass_dry = np.array([0.500, 0.445, 0.285], dtype=np.float32)
    rock_dark = np.array([0.245, 0.225, 0.195], dtype=np.float32)
    rock_mid = np.array([0.430, 0.390, 0.320], dtype=np.float32)
    rock_hi = np.array([0.590, 0.540, 0.440], dtype=np.float32)
    snow = np.array([0.880, 0.900, 0.920], dtype=np.float32)
    road_a = np.array([0.585, 0.485, 0.335], dtype=np.float32)
    road_b = np.array([0.720, 0.615, 0.440], dtype=np.float32)

    col = np.zeros((out_h, out_w, 3), dtype=np.float32)

    # --- water base ---
    water_t = np.clip(masks[1] + masks[2] + 0.0, 0, 1)
    deep_col = mix(deep, deep_hi, np.clip(n_mid * 0.85 + n_low * 0.3, 0, 1))
    wave = 0.5 + 0.5 * np.sin((iso_x * 0.032 + iso_y * 0.065) + n_low * 6.5)
    deep_col = mix(deep_col, deep_hi, np.clip((wave - 0.78) * 1.5, 0, 0.15))
    shallow_col = mix(shallow, foam, np.clip((wave - 0.80) * 1.4, 0, 0.11))
    water_col = mix(deep_col, shallow_col, np.clip(masks[1] * 1.4 + masks[2] * 0.9, 0, 1))

    # --- land base: grass / sand / rock blended continuously ---
    veg = 0.5 * n_low + 0.55 * n_mid + 0.28 * n_med + 0.10 * n_hi
    grass_col = mix(grass_dark, grass_mid, np.clip(veg * 1.25, 0, 1))
    grass_col = mix(grass_col, grass_warm, np.clip((n_low - 0.52) * 1.8, 0, 0.75))
    grass_col = mix(grass_col, grass_dry, np.clip((n_med - 0.62) * 1.9, 0, 0.6))
    # meadow wildflower flecks + grass tufts (tiny warm/green specks)
    rng = np.random.default_rng(77)
    speck = rng.random(shape, dtype=np.float32)
    flow = np.clip((n_med - 0.42) * 2.0, 0, 1) * (speck > 0.992)
    grass_col = mix(grass_col, np.array([0.88, 0.78, 0.42], dtype=np.float32), np.clip(flow * 1.6, 0, 0.8))
    tuft = (speck < 0.014).astype(np.float32) * np.clip(0.4 + n_mid, 0, 1)
    grass_col = mix(grass_col, np.array([0.42, 0.52, 0.26], dtype=np.float32), tuft * 0.55)

    sand_col = mix(sand_a, sand_b, np.clip(0.35 + n_mid * 0.8, 0, 1))
    ripple = 0.5 + 0.5 * np.sin((iso_x * 0.05 + iso_y * 0.035) + n_low * 7.0)
    sand_col = sand_col * (0.965 + ripple * 0.05)[..., None]

    rock_col = mix(rock_dark, rock_mid, np.clip(n_med * 1.1 + n_hi * 0.35, 0, 1))
    rock_col = mix(rock_col, rock_hi, np.clip((elev * 0.02 + n_hi - 0.62) * 1.6, 0, 0.7))

    land_col = grass_col.copy()
    sand_w = np.clip((masks[3] * 1.5 + masks[4] * (np.clip((0.30 - n_low) * 1.6, 0, 0.5))) / np.maximum(masks[3] + masks[4], 1e-4), 0, 1)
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
    # river current streaks (soft)
    river_w = np.clip(masks[2] * 1.5, 0, 1)
    streak = 0.5 + 0.5 * np.sin(iso_x * 0.085 - iso_y * 0.16 + n_mid * 7.0)
    col = mix(col, foam, river_w * np.clip((streak - 0.86) * 1.6, 0, 0.20))
    # deeper water shadow near banks
    col = col * (1.0 - 0.12 * np.exp(-((shore_t) ** 2) / 0.008) * water_w)[..., None]

    # --- roads: narrow worn track with soft edges, pebble flecks ---
    road_f = bilinear_field(road, X + jx * 0.25, Y + jy * 0.25)
    road_img = Image.fromarray(np.clip(road_f * 255.0, 0, 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(7))
    road_f = np.asarray(road_img, dtype=np.float32) / 255.0
    road_n = (n_mid - 0.5) * 0.10 + (n_hi - 0.5) * 0.05
    road_alpha = np.clip((road_f + road_n - 0.42) * 3.4, 0, 0.92)
    road_color = mix(road_a, road_b, np.clip(0.35 + n_mid * 0.7, 0, 1))
    edge = road_alpha * (1.0 - road_alpha) * 4.0
    road_color = road_color * (1.0 - 0.25 * edge)[..., None]
    peb = (speck > 0.978).astype(np.float32)
    road_color = mix(road_color, road_b * 1.15, peb * 0.35)
    col = col * (1.0 - road_alpha[..., None]) + road_color * road_alpha[..., None]

    # --- gentle macro light + cloud/baked variation + painterly grain ---
    macro = 0.955 + 0.075 * n_low + 0.035 * np.sin(iso_x * 0.004 + iso_y * 0.006)
    col = col * macro[..., None]
    # warm dusty highlight from upper-left, cool depth on lower-right
    grad = np.clip((np.arange(out_w)[None, :] / out_w) * 0.35 + (np.arange(out_h)[:, None] / out_h) * 0.30, 0, 1)
    col[..., 0] += (1.0 - grad) * 0.032
    col[..., 1] += (1.0 - grad) * 0.020
    col[..., 2] -= grad * 0.018
    # fine painterly grain
    grain_rng = np.random.default_rng(909)
    g1 = grain_rng.normal(0.0, 1.0, (out_h // 2, out_w // 2)).astype(np.float32)
    gimg = Image.fromarray(np.clip(g1 * 24 + 128, 0, 255).astype(np.uint8)).resize((out_w, out_h), Image.BILINEAR)
    grain = (np.asarray(gimg, dtype=np.float32) - 128.0) / 255.0 * 0.055
    g2 = grain_rng.normal(0.0, 0.022, shape).astype(np.float32)
    col = col + (grain + g2)[..., None]

    out = Image.fromarray((np.clip(col, 0, 1) * 255.0).astype(np.uint8), "RGB")
    # slight painterly softening then crisp re-detail via unsharp mask
    out = out.filter(ImageFilter.GaussianBlur(0.35)).filter(ImageFilter.UnsharpMask(radius=1.6, percent=65, threshold=2))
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
