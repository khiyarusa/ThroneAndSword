#!/usr/bin/env python3
"""Paint one continuous pre-blended isometric ground image for the royal city scene.

Matches the fixed 12x12 city layout in client/scripts/city_view.gd (walled royal
district with terraced orchards/gardens outside the walls, stone ring paths,
plaza with glazed royal medallion, garden beds) but blends everything organically
with continuous noise, hand-cut sandstone paving, flower beds, hedges, orchard
rows, warm sunlight and contact shading (no visible tile grid). Original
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
    if x == 0 or y == 0 or x == 11 or y == 11:
        return 4 if ((x * 3 + y * 5) % 3) != 0 else 3  # outer gardens/orchards
    if x == 1 or y == 1 or x == 10 or y == 10:
        return 1  # ring road
    if (x == 2 and y == 2) or (x == 2 and y == 9) or (x == 9 and y == 2) or (x == 9 and y == 9):
        return 3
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

    # Organic warp so all transitions flow like hand painting (no grid edges).
    jx = (smooth_noise(211, shape, (5, 9)) - 0.5) * 1.15 + (smooth_noise(217, shape, (18, 30)) - 0.5) * 0.30
    jy = (smooth_noise(213, shape, (5, 9)) - 0.5) * 1.15 + (smooth_noise(219, shape, (18, 30)) - 0.5) * 0.30
    masks = {}
    for idx in range(6):
        field = (kinds == idx).astype(np.float32)
        fm = bilinear_field(field, X + jx, Y + jy)
        arr = np.asarray(Image.fromarray(np.clip(fm * 255, 0, 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(4)), dtype=np.float32) / 255.0
        masks[idx] = arr
    total = sum(masks.values()) + 1e-5
    for k in masks:
        masks[k] /= total

    n_low = smooth_noise(301, shape, (6, 11))
    n_mid = smooth_noise(302, shape, (24, 42))
    n_hi = smooth_noise(303, shape, (78, 136))
    brush_a = smooth_noise(307, shape, (90, 20))
    brush_b = smooth_noise(308, shape, (20, 90))
    brush = 0.55 * brush_a + 0.45 * brush_b
    rng = np.random.default_rng(404)
    speck = rng.random(shape, dtype=np.float32)

    # --- outer lush gardens / orchards (no dark water moat) ---
    grass_dark = np.array([0.080, 0.205, 0.105], dtype=np.float32)
    grass_mid = np.array([0.190, 0.355, 0.160], dtype=np.float32)
    grass_warm = np.array([0.360, 0.430, 0.195], dtype=np.float32)
    grass_dry = np.array([0.520, 0.455, 0.270], dtype=np.float32)
    veg = 0.55 * n_low + 0.50 * n_mid + 0.22 * n_hi
    grass_col = mix(grass_dark, grass_mid, np.clip(veg * 1.25, 0, 1))
    grass_col = mix(grass_col, grass_warm, np.clip((n_low - 0.50) * 1.6, 0, 0.65))
    grass_col = mix(grass_col, grass_dry, np.clip((n_mid - 0.62) * 1.8, 0, 0.55))
    grass_col = grass_col * (0.86 + 0.28 * brush)[..., None]
    blades = np.clip((smooth_noise(312, shape, (140, 56)) - 0.58) * 2.8, 0, 1)
    grass_col = mix(grass_col, np.array([0.50, 0.61, 0.26], dtype=np.float32), blades * 0.30)
    fleck = (speck > 0.991).astype(np.float32)
    fleck_col = np.where((rng.random(shape) > 0.5)[..., None],
                         np.array([0.94, 0.80, 0.38], dtype=np.float32),
                         np.array([0.90, 0.48, 0.44], dtype=np.float32))
    grass_col = grass_col * (1 - fleck[..., None] * 0.8) + fleck_col * fleck[..., None] * 0.8
    # orchard groves on the outer ring: clustered canopies with faint planted rows
    outer = np.clip(masks[4] + masks[3] * 0.5, 0, 1)
    grove_field = smooth_noise(316, shape, (42, 66))
    row_phase = np.sin((X * 1.1 + Y * 1.1 + (n_low - 0.5) * 0.8) * 5.2)
    canopy = np.clip((grove_field - 0.56) * 4.5, 0, 1)
    tree_dots = canopy * np.clip((row_phase - 0.10) * 1.6, 0, 1) * outer
    tree_shade = canopy * np.clip(1.0 - (row_phase - 0.10) * 1.6, 0, 1) * outer * 0.30
    grass_col = mix(grass_col, np.array([0.075, 0.185, 0.090], dtype=np.float32), np.clip(tree_dots * 0.55 + tree_shade, 0, 0.62))
    # softly edged terraced fields in a few outer parcels (no repeating grid)
    band = 0.5 + 0.5 * np.sin((X + Y + (n_mid - 0.5) * 0.7) * 9.0)
    parcel_pick = np.clip((smooth_noise(317, shape, (6, 10)) - 0.57) * 4.5, 0, 1)
    crop_mask = outer * parcel_pick * 0.34
    crop_col = mix(np.array([0.38, 0.50, 0.20], dtype=np.float32), np.array([0.76, 0.62, 0.26], dtype=np.float32), band)
    grass_col = mix(grass_col, crop_col, crop_mask)

    # --- formal gardens (flower beds, clipped hedges, lawn) ---
    garden_dark = np.array([0.095, 0.225, 0.130], dtype=np.float32)
    garden_hi = np.array([0.265, 0.450, 0.240], dtype=np.float32)
    bed_noise = smooth_noise(321, shape, (16, 28)) * 0.6 + smooth_noise(322, shape, (34, 58)) * 0.4
    garden_col = mix(garden_dark, garden_hi, np.clip(n_mid * 1.1 + (brush - 0.5) * 0.35, 0, 1))
    flower_spots = ((bed_noise > 0.60) & (speck > 0.72)).astype(np.float32)
    flower_col = np.where((rng.random(shape) > 0.5)[..., None],
                          np.array([0.93, 0.50, 0.40], dtype=np.float32),
                          np.array([0.96, 0.82, 0.42], dtype=np.float32))
    garden_col = garden_col * (1 - flower_spots[..., None] * 0.82) + flower_col * flower_spots[..., None] * 0.82
    hedge = np.clip((smooth_noise(323, shape, (20, 34)) - 0.58) * 4.0, 0, 1) * np.clip(masks[3] * 1.6, 0, 1)
    garden_col = mix(garden_col, np.array([0.085, 0.185, 0.105], dtype=np.float32), np.clip(hedge * 0.55, 0, 0.6))

    # --- royal sandstone plaza: hand-cut irregular slabs, warm and subtle ---
    plaza_a = np.array([0.600, 0.515, 0.380], dtype=np.float32)
    plaza_b = np.array([0.760, 0.665, 0.495], dtype=np.float32)
    pu = X * 1.75 + Y * 0.10 + (n_mid - 0.5) * 0.25
    pv = Y * 1.75 - X * 0.06 + (n_low - 0.5) * 0.25
    row = np.floor(pv)
    pu_off = pu + (row % 2) * 0.5
    cx = np.floor(pu_off)
    fx = pu_off - cx
    fy = pv - row
    stone_id = np.sin(cx * 12.9898 + row * 78.233 + np.floor(n_mid * 4.0) * 3.1) * 43758.5453
    stone_rnd = stone_id - np.floor(stone_id)
    plaza_col = mix(plaza_a, plaza_b, np.clip(0.20 + stone_rnd * 0.62 + (n_mid - 0.5) * 0.42, 0, 1))
    edge_x = np.minimum(fx, 1.0 - fx)
    edge_y = np.minimum(fy, 1.0 - fy)
    grout = np.clip(1.0 - np.minimum(edge_x * 10.0, edge_y * 14.0), 0, 1)
    plaza_col = plaza_col * (1.0 - grout[..., None] * 0.26)
    bevel = np.clip(1.0 - (fx * 5.0 + fy * 6.0), 0, 1) * (1.0 - grout)
    plaza_col = plaza_col + np.array([0.085, 0.075, 0.055], dtype=np.float32) * bevel[..., None]
    # weathered tonal patches, moss in joints, drifted sand at edges
    plaza_col = mix(plaza_col, np.array([0.52, 0.49, 0.38], dtype=np.float32), np.clip((n_low - 0.52) * 1.6, 0, 0.35))
    plaza_col = mix(plaza_col, np.array([0.29, 0.33, 0.22], dtype=np.float32), np.clip((n_hi - 0.64) * 2.0, 0, 1) * grout * 0.55)
    drift = np.clip((masks[4] * 1.2 - 0.18) * 2.2, 0, 1) * np.clip(0.5 + n_mid, 0, 1) * 0.55
    plaza_col = mix(plaza_col, np.array([0.80, 0.70, 0.50], dtype=np.float32), drift)
    # warm dappled sunlight + soft shadow mottling across the plaza
    plaza_col *= (0.92 + 0.16 * n_mid + 0.08 * brush)[..., None]

    # central glazed royal medallion on the palace axis (iso center of the city)
    mx, my = 0.0, 384.0
    dx = iso_x - mx
    dy = (iso_y - my) * 1.95
    dr = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)
    in_med = np.clip((104.0 - dr) * 0.30, 0, 1)
    star = np.cos(ang * 10.0)
    ring01 = ((dr > 74.0) & (dr < 104.0)).astype(np.float32)
    ring02 = ((dr > 46.0) & (dr < 60.0)).astype(np.float32)
    med_base = mix(np.array([0.10, 0.22, 0.28], dtype=np.float32), np.array([0.80, 0.64, 0.30], dtype=np.float32),
                   np.clip((star * 0.7 + 0.4) * (0.30 + 0.70 * (dr / 104.0)), 0, 1))
    med_col = mix(med_base, np.array([0.84, 0.68, 0.32], dtype=np.float32), np.clip(ring01 + ring02, 0, 1) * 0.85)
    med_col = mix(med_col, np.array([0.10, 0.44, 0.46], dtype=np.float32), np.clip((30.0 - dr) * 0.09, 0, 1))
    med_col = mix(med_col, np.array([0.90, 0.78, 0.44], dtype=np.float32), np.clip((7.0 - dr) * 0.25, 0, 1))
    # soft cast shadow to lower-right of the medallion
    med_shadow = np.clip((dr - 104.0) * 0.3, 0, 1) * np.exp(-((dr - 112.0) ** 2) / 260.0)
    plaza_col *= (1.0 - 0.28 * med_shadow)[..., None]
    plaza_col = mix(plaza_col, med_col, in_med)

    # --- ring road / paths: packed warm earth with worn slabs ---
    path_a = np.array([0.575, 0.455, 0.305], dtype=np.float32)
    path_b = np.array([0.760, 0.640, 0.440], dtype=np.float32)
    path_col = mix(path_a, path_b, np.clip(0.30 + n_mid * 0.72 + (brush - 0.5) * 0.35, 0, 1))
    slabs = ((np.floor((X + Y) * 2.4) + np.floor((X - Y) * 2.4)) % 2).astype(np.float32)
    path_col = path_col * (0.95 + (0.05 + 0.05 * slabs))[..., None]
    path_col = path_col * (0.90 + 0.20 * brush)[..., None]
    path_col = mix(path_col, np.array([0.82, 0.73, 0.55], dtype=np.float32), (speck > 0.975).astype(np.float32) * 0.30)
    # wheel ruts and stone kerb hints along the ring road
    path_col = mix(path_col, np.array([0.44, 0.34, 0.22], dtype=np.float32), np.clip((np.abs(np.sin((X - Y) * 2.4)) < 0.10).astype(np.float32) * 0.25, 0, 1))

    # combine land layers
    land_w = masks[2] + masks[3] + masks[4] + masks[1]
    land_col = grass_col.copy()
    garden_t = np.clip(masks[3] / np.maximum(masks[3] + masks[4] + masks[1] + masks[2], 1e-4), 0, 1)
    land_col = mix(land_col, garden_col, np.clip(garden_t * 1.25, 0, 1))
    path_t = np.clip(masks[1] / np.maximum(masks[1] + masks[2] + masks[3] + masks[4], 1e-4), 0, 1)
    land_col = mix(land_col, path_col, np.clip(path_t * 1.15, 0, 1))
    plaza_t = np.clip(masks[2] / np.maximum(masks[1] + masks[2] + masks[3] + masks[4], 1e-4), 0, 1)
    land_col = mix(land_col, plaza_col, np.clip(plaza_t * 1.18, 0, 1))
    col = land_col

    # subtle ambient occlusion under the outer wall ring (walls around x/y=1..10)
    dxw = np.abs(X - 5.5)
    dyw = np.abs(Y - 5.5)
    wall_ao = np.exp(-((np.maximum(dxw, dyw) - 4.35) ** 2) / 0.16)
    col *= (1.0 - 0.20 * wall_ao)[..., None]
    # soft cast shadows along inner walls (sun from upper-left)
    col *= (1.0 - 0.10 * np.clip((np.maximum(dxw, dyw) - 4.0) * 4.0, 0, 1) * (dxw > dyw))[..., None]

    # golden-hour grading: warm highlights upper-left, cooler shade lower-right
    light = 1.07 - 0.15 * (px / out_w)[None, :] - 0.11 * (py / out_h)[:, None]
    col *= light[..., None]
    col[..., 0] += 0.040
    col[..., 1] += 0.018
    col[..., 2] -= 0.014
    col = np.clip(col, 0, 1.2)
    col = (col - 0.5) * 1.10 + 0.5
    lum = col[..., 0:1] * 0.30 + col[..., 1:2] * 0.59 + col[..., 2:3] * 0.11
    col = lum + (col - lum) * 1.16
    # painterly grain
    grain_rng = np.random.default_rng(919)
    g1 = grain_rng.normal(0.0, 1.0, (out_h // 2, out_w // 2)).astype(np.float32)
    gimg = Image.fromarray(np.clip(g1 * 22 + 128, 0, 255).astype(np.uint8)).resize((out_w, out_h), Image.BILINEAR)
    grain = (np.asarray(gimg, dtype=np.float32) - 128.0) / 255.0 * 0.045
    g2 = grain_rng.normal(0.0, 0.016, shape).astype(np.float32)
    col = col + (grain + g2)[..., None]

    out = Image.fromarray((np.clip(col, 0, 1) * 255.0).astype(np.uint8), "RGB")
    out = out.filter(ImageFilter.UnsharpMask(radius=1.5, percent=70, threshold=2))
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
