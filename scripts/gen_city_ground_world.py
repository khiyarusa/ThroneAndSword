#!/usr/bin/env python3
"""Paint one continuous pre-blended isometric ground image for the royal city scene.

Matches the fixed 12x12 city layout in client/scripts/city_view.gd (canal border,
stone ring paths, plaza with glazed royal medallion, garden beds, grass corners)
but blends everything organically with continuous noise, stone paving patterns,
flower beds, water ripples and foam banks (no visible tile grid). Original
procedural art. Output: client/assets/city/city_ground_world.png + json.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "client" / "assets" / "city"
GRID = 12
TILE_W, TILE_H = 128.0, 64.0


def ground_kind_at(x, y):
    # Mirrors city_view._ground_kind_at exactly.
    if x == 0 or y == 0:
        return 0  # water
    if x == 11 or y == 11:
        return 4 if (x + y) % 2 == 0 else 3  # grass / garden
    if x == 1 or y == 1 or x == 10 or y == 10:
        return 1  # path
    if (x == 2 and y == 2) or (x == 2 and y == 9) or (x == 9 and y == 2) or (x == 9 and y == 9):
        return 3  # garden
    if (x == 5 and y == 2) or (x == 2 and y == 5) or (x == 5 and y == 9) or (x == 9 and y == 5):
        return 3
    if (x + y) % 7 == 0:
        return 1
    return 2  # plaza


def smooth_noise(seed, shape, freq):
    rng = np.random.default_rng(seed)
    h, w = shape
    gh, gw = max(2, int(freq[0]) + 2), max(2, int(freq[1]) + 2)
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
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy


def bilinear_field(field, X, Y):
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
    return (a + (b - a) * tx) * (1 - ty) + (c + (d - c) * tx) * ty


def mix(a, b, t):
    return a * (1.0 - t[..., None]) + b * t[..., None]


def main():
    kinds = np.zeros((GRID, GRID), dtype=np.int32)
    for y in range(GRID):
        for x in range(GRID):
            kinds[y, x] = ground_kind_at(x, y)

    min_x, max_x = -768.0, 768.0
    min_y, max_y = 0.0, 768.0
    out_w, out_h = 1536, 768
    px = np.arange(out_w, dtype=np.float32) + 0.5
    py = np.arange(out_h, dtype=np.float32) + 0.5
    iso_x = (px + min_x)[None, :]
    iso_y = (py + min_y)[:, None]
    a = iso_x / (TILE_W * 0.5)
    b = iso_y / (TILE_H * 0.5)
    X = 0.5 * (a + b)
    Y = 0.5 * (b - a)
    shape = (out_h, out_w)

    # Organic domain warp so all ground transitions flow like hand painting.
    jx = (smooth_noise(211, shape, (5, 9)) - 0.5) * 0.85 + (smooth_noise(217, shape, (18, 30)) - 0.5) * 0.22
    jy = (smooth_noise(213, shape, (5, 9)) - 0.5) * 0.85 + (smooth_noise(219, shape, (18, 30)) - 0.5) * 0.22
    masks = {}
    for idx in range(6):
        field = (kinds == idx).astype(np.float32)
        fm = bilinear_field(field, X + jx, Y + jy)
        arr = np.asarray(Image.fromarray(np.clip(fm * 255, 0, 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(5)), dtype=np.float32) / 255.0
        masks[idx] = arr
    total = sum(masks.values()) + 1e-5
    for k in masks:
        masks[k] /= total

    n_low = smooth_noise(301, shape, (6, 11))
    n_mid = smooth_noise(302, shape, (22, 38))
    n_hi = smooth_noise(303, shape, (70, 122))
    rng = np.random.default_rng(404)
    speck = rng.random(shape, dtype=np.float32)
    col = np.zeros((out_h, out_w, 3), dtype=np.float32)

    # --- canal water ---
    deep = np.array([0.045, 0.160, 0.205], dtype=np.float32)
    teal = np.array([0.090, 0.300, 0.330], dtype=np.float32)
    foam = np.array([0.790, 0.910, 0.880], dtype=np.float32)
    wave = 0.5 + 0.5 * np.sin(iso_x * 0.06 + iso_y * 0.11 + n_low * 6.0)
    water_col = mix(deep, teal, np.clip(n_mid * 0.8 + n_low * 0.3, 0, 1))
    water_col = mix(water_col, foam, np.clip((wave - 0.86) * 1.6, 0, 0.13) * (0.5 + 0.5 * n_hi))

    # --- grass / garden ---
    grass_dark = np.array([0.165, 0.290, 0.160], dtype=np.float32)
    grass_mid = np.array([0.275, 0.420, 0.220], dtype=np.float32)
    grass_warm = np.array([0.420, 0.455, 0.245], dtype=np.float32)
    garden_dark = np.array([0.120, 0.250, 0.150], dtype=np.float32)
    garden_hi = np.array([0.270, 0.450, 0.250], dtype=np.float32)
    veg = 0.55 * n_low + 0.5 * n_mid + 0.2 * n_hi
    grass_col = mix(grass_dark, grass_mid, np.clip(veg * 1.25, 0, 1))
    grass_col = mix(grass_col, grass_warm, np.clip((n_low - 0.5) * 1.5, 0, 0.6))
    # wildflower / blossom flecks on grass
    fleck = (speck > 0.992).astype(np.float32)
    fleck_col = np.where((rng.random(shape) > 0.5)[..., None],
                         np.array([0.90, 0.76, 0.36], dtype=np.float32),
                         np.array([0.86, 0.46, 0.42], dtype=np.float32))
    grass_col = grass_col * (1 - fleck[..., None] * 0.75) + fleck_col * fleck[..., None] * 0.75
    tuft = (speck < 0.02).astype(np.float32)
    grass_col = mix(grass_col, np.array([0.42, 0.55, 0.28], dtype=np.float32), tuft * 0.4)

    # formal garden beds: rows of flowers / low hedges
    bed_noise = 0.5 + 0.5 * np.sin(iso_x * 0.10 + iso_y * 0.22 + n_mid * 3.0) * np.sin(iso_y * 0.18 - iso_x * 0.04)
    garden_col = mix(garden_dark, garden_hi, np.clip(n_mid * 1.1, 0, 1))
    flower_spots = ((bed_noise > 0.70) & (speck > 0.78)).astype(np.float32)
    flower_col = np.where((rng.random(shape) > 0.5)[..., None],
                          np.array([0.92, 0.54, 0.42], dtype=np.float32),
                          np.array([0.96, 0.82, 0.42], dtype=np.float32))
    garden_col = garden_col * (1 - flower_spots[..., None] * 0.85) + flower_col * flower_spots[..., None] * 0.85
    # low clipped hedge edging around gardens
    hedge = np.clip((masks[3] * 1.4) * (1 - np.abs(bed_noise - 0.42) * 4.0), 0, 1)
    garden_col = mix(garden_col, np.array([0.105, 0.215, 0.125], dtype=np.float32), hedge * 0.55)

    # --- cobbled royal plaza: staggered stone paving + warm light ---
    plaza_a = np.array([0.560, 0.500, 0.405], dtype=np.float32)
    plaza_b = np.array([0.690, 0.630, 0.520], dtype=np.float32)
    # diamond paving cells ~0.42 tile, offset rows
    pu = X * 2.35 + Y * 0.08
    pv = Y * 2.35 - X * 0.05
    row = np.floor(pv)
    pu_off = pu + (row % 2) * 0.5
    cx = np.floor(pu_off)
    fx = pu_off - cx
    fy = pv - row
    stone_id = np.sin(cx * 12.9898 + row * 78.233) * 43758.5453
    stone_rnd = stone_id - np.floor(stone_id)
    plaza_col = mix(plaza_a, plaza_b, np.clip(0.25 + stone_rnd * 0.6 + (n_mid - 0.5) * 0.35, 0, 1))
    # stone bevel: highlight top-left inside cell, dark grout lines
    edge_x = np.minimum(fx, 1.0 - fx)
    edge_y = np.minimum(fy, 1.0 - fy)
    grout = np.clip(1.0 - np.minimum(edge_x * 7.5, edge_y * 11.0), 0, 1)
    plaza_col = plaza_col * (1.0 - grout[..., None] * 0.42)
    bevel = np.clip(1.0 - (fx * 4.5 + fy * 5.5), 0, 1) * (1.0 - grout)
    plaza_col = plaza_col + np.array([0.10, 0.09, 0.07], dtype=np.float32) * bevel[..., None]
    # damp / warm variation and tiny moss in cracks
    plaza_col = mix(plaza_col, np.array([0.30, 0.33, 0.22], dtype=np.float32), np.clip((n_hi - 0.66) * 2.0, 0, 1) * grout * 0.5)

    # central glazed royal medallion near the keep plaza
    mx, my = 320.0, 340.0  # iso coords (city center-ish); medallion center
    dx = iso_x - mx
    dy = (iso_y - my) * 1.9
    dr = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)
    in_med = np.clip((92.0 - dr) * 0.35, 0, 1)
    ring_col = np.where(((dr // 1) % 2 == 0)[..., None], np.array([0.78, 0.62, 0.30], dtype=np.float32), np.array([0.10, 0.32, 0.36], dtype=np.float32))
    star = np.cos(ang * 8.0)
    med_col = mix(np.array([0.120, 0.240, 0.300], dtype=np.float32), np.array([0.800, 0.640, 0.300], dtype=np.float32),
                  np.clip((star * 0.6 + 0.4) * (0.35 + 0.65 * (dr / 92.0)), 0, 1))
    med_col = mix(med_col, np.array([0.10, 0.42, 0.44], dtype=np.float32), np.clip((24.0 - dr) * 0.08, 0, 1))
    med_ring = ((dr > 72.0) & (dr < 92.0)).astype(np.float32)
    med_col = mix(med_col, np.array([0.84, 0.68, 0.32], dtype=np.float32), med_ring * 0.75)
    plaza_col = mix(plaza_col, med_col, in_med)
    # medallion shadow rim
    plaza_col *= (1.0 - 0.25 * np.exp(-((dr - 94.0) ** 2) / 30.0))[..., None]

    # --- paths: warmer packed earth with slab edges ---
    path_a = np.array([0.630, 0.535, 0.395], dtype=np.float32)
    path_b = np.array([0.760, 0.660, 0.490], dtype=np.float32)
    path_col = mix(path_a, path_b, np.clip(0.3 + n_mid * 0.7, 0, 1))
    rut = np.abs(np.sin((X - Y) * 3.1))
    path_col = path_col * (0.94 + 0.07 * rut)[..., None]
    slabs = ((np.floor((X + Y) * 2.2) + np.floor((X - Y) * 2.2)) % 2).astype(np.float32)
    path_col = path_col * (0.95 + 0.06 * slabs)[..., None]
    path_col = mix(path_col, np.array([0.80, 0.71, 0.54], dtype=np.float32), (speck > 0.975).astype(np.float32) * 0.3)

    # combine land layers
    land_w = masks[2] + masks[3] + masks[4] + masks[1]
    land_col = grass_col.copy()
    garden_t = np.clip(masks[3] / np.maximum(masks[3] + masks[4] + masks[1] + masks[2], 1e-4), 0, 1)
    land_col = mix(land_col, garden_col, np.clip(garden_t * 1.15, 0, 1))
    path_t = np.clip(masks[1] / np.maximum(masks[1] + masks[2] + masks[3] + masks[4], 1e-4), 0, 1)
    land_col = mix(land_col, path_col, np.clip(path_t * 1.15, 0, 1))
    plaza_t = np.clip(masks[2] / np.maximum(masks[1] + masks[2] + masks[3] + masks[4], 1e-4), 0, 1)
    land_col = mix(land_col, plaza_col, np.clip(plaza_t * 1.18, 0, 1))

    # combine water/land with stone bank + foam
    water_w = masks[0]
    shore_t = land_w / np.maximum(land_w + water_w, 1e-5)
    shore = np.clip((shore_t - 0.45) * 9.0, 0, 1)
    col[:] = water_col
    col[:] = col * (1.0 - shore[..., None]) + land_col * shore[..., None]
    # bank stone curb
    rim = np.exp(-((shore_t - 0.44) ** 2) / 0.0015)
    col = mix(col, np.array([0.60, 0.54, 0.44], dtype=np.float32), rim * 0.35 * land_w)
    # foam line at water side
    foam_band = np.exp(-((shore_t - 0.50) ** 2) / 0.00012)
    broken = np.clip(0.35 + 0.65 * np.sin(iso_x * 0.09 + iso_y * 0.16 + n_mid * 8.0) + (n_hi - 0.5) * 1.2, 0, 1)
    col = mix(col, foam, foam_band * broken * 0.55)
    # subtle ambient occlusion near the outer wall ring (x/y == 1 or 10)
    dxw = np.abs(X - 5.5)
    dyw = np.abs(Y - 5.5)
    wall_ao = np.exp(-((np.maximum(dxw, dyw) - 4.55) ** 2) / 0.12)
    col *= (1.0 - 0.16 * wall_ao)[..., None]

    # warm sunlight from upper-left + gentle vignette + grain
    light = 1.06 - 0.16 * (px / out_w)[None, :] - 0.10 * (py / out_h)[:, None]
    col *= light[..., None]
    col[..., 0] += 0.035
    col[..., 2] -= 0.012
    grain_rng = np.random.default_rng(919)
    g1 = grain_rng.normal(0.0, 1.0, (out_h // 2, out_w // 2)).astype(np.float32)
    gimg = Image.fromarray(np.clip(g1 * 22 + 128, 0, 255).astype(np.uint8)).resize((out_w, out_h), Image.BILINEAR)
    grain = (np.asarray(gimg, dtype=np.float32) - 128.0) / 255.0 * 0.045
    g2 = grain_rng.normal(0.0, 0.016, shape).astype(np.float32)
    col = col + (grain + g2)[..., None]

    out = Image.fromarray((np.clip(col, 0, 1) * 255.0).astype(np.uint8), "RGB")
    out = out.filter(ImageFilter.GaussianBlur(0.3)).filter(ImageFilter.UnsharpMask(radius=1.4, percent=55, threshold=2))
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out.save(OUT_DIR / "city_ground_world.png", optimize=True)
    meta = {
        "image": "city_ground_world.png",
        "pixel_size": [out_w, out_h],
        "iso_min": [min_x, min_y],
        "iso_size": [max_x - min_x, max_y - min_y],
        "tile_w": TILE_W,
        "tile_h": TILE_H,
    }
    (OUT_DIR / "city_ground_world.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"wrote city_ground_world.png {out_w}x{out_h}")


if __name__ == "__main__":
    main()
