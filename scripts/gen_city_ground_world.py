#!/usr/bin/env python3
"""Paint one continuous lush royal-city ground image (Art Pass 5).

Covers tile space x,y in [-2, 15] (walled royal district x/y 1..10, a turquoise
canal ring just outside the walls at 10.86..12.18, and lush gardens, orchards,
flower meadows, cropped fields and paths beyond). Matches the 3D layout in
client/scripts/royal3d_scenes.gd build_city(). Original procedural art.
Output: client/assets/city/city_ground_world.png + json.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "client" / "assets" / "city"
TILE_W, TILE_H = 128.0, 64.0
XMIN, XMAX = -6.0, 18.0
YMIN, YMAX = -6.0, 18.0
OUT_SCALE = 0.75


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


def mix(a, b, t):
    return a * (1.0 - t[..., None]) + b * t[..., None]


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def main():
    min_x = (XMIN - YMAX) * 64.0
    max_x = (XMAX - YMIN) * 64.0
    min_y = (XMIN + YMIN + 1.0) * 32.0
    max_y = (XMAX + YMAX + 1.0) * 32.0
    out_w = int(round((max_x - min_x) * OUT_SCALE))
    out_h = int(round((max_y - min_y) * OUT_SCALE))
    px = (np.arange(out_w, dtype=np.float32) + 0.5) / OUT_SCALE
    py = (np.arange(out_h, dtype=np.float32) + 0.5) / OUT_SCALE
    iso_x = (px + min_x)[None, :]
    iso_y = (py + min_y)[:, None]
    a = iso_x / (TILE_W * 0.5)
    b = iso_y / (TILE_H * 0.5)
    X = 0.5 * (a + b)
    Y = 0.5 * (b - a)
    shape = (out_h, out_w)

    jx = (smooth_noise(211, shape, (6, 10)) - 0.5) * 0.34 + (smooth_noise(217, shape, (18, 30)) - 0.5) * 0.12
    jy = (smooth_noise(213, shape, (6, 10)) - 0.5) * 0.34 + (smooth_noise(219, shape, (18, 30)) - 0.5) * 0.12
    Xw, Yw = X + jx, Y + jy

    n_low = smooth_noise(301, shape, (6, 11))
    n_mid = smooth_noise(302, shape, (24, 42))
    n_hi = smooth_noise(303, shape, (78, 136))
    n_med = smooth_noise(304, shape, (46, 78))
    brush = 0.55 * smooth_noise(307, shape, (90, 20)) + 0.45 * smooth_noise(308, shape, (20, 90))
    rng = np.random.default_rng(505)
    speck = rng.random(shape, dtype=np.float32)

    # ---------------- masks ----------------
    inside = smoothstep(0.86, 1.0, Xw) * smoothstep(0.86, 1.0, Yw) * smoothstep(10.14, 10.0, Xw) * smoothstep(10.14, 10.0, Yw)
    ring_path = np.clip(
        smoothstep(0.86, 1.0, Xw) * smoothstep(0.86, 1.0, Yw) * smoothstep(10.14, 10.0, Xw) * smoothstep(10.14, 10.0, Yw)
        - smoothstep(1.96, 2.10, Xw) * smoothstep(1.96, 2.10, Yw) * smoothstep(9.04, 8.90, Xw) * smoothstep(9.04, 8.90, Yw),
        0.0, 1.0)
    inner = smoothstep(2.0, 2.14, Xw) * smoothstep(2.0, 2.14, Yw) * smoothstep(9.0, 8.86, Xw) * smoothstep(9.0, 8.86, Yw)
    # canal ring (two bands)
    canal_x = np.clip((Xw - 10.82) * 7.0, 0, 1) * np.clip((12.22 - Xw) * 7.0, 0, 1) * np.clip((Yw + 0.4) * 7.0, 0, 1) * np.clip((12.22 - Yw) * 7.0, 0, 1)
    canal_y = np.clip((Yw - 10.82) * 7.0, 0, 1) * np.clip((12.22 - Yw) * 7.0, 0, 1) * np.clip((Xw + 0.4) * 7.0, 0, 1) * np.clip((12.22 - Xw) * 7.0, 0, 1)
    canal = np.clip(np.maximum(canal_x, canal_y), 0, 1)
    embank = np.clip(
        np.maximum(
            np.clip((Xw - 10.60) * 9.0, 0, 1) * np.clip((10.86 - Xw) * 9.0, 0, 1) * np.clip((12.18 - Yw) * 9.0, 0, 1),
            np.clip((Yw - 10.60) * 9.0, 0, 1) * np.clip((10.86 - Yw) * 9.0, 0, 1) * np.clip((12.18 - Xw) * 9.0, 0, 1),
        ),
        0, 1)
    embank = np.maximum(embank, np.clip(
        np.maximum(
            np.clip((Xw - 12.18) * 9.0, 0, 1) * np.clip((12.44 - Xw) * 9.0, 0, 1) * np.clip((12.44 - Yw) * 9.0, 0, 1),
            np.clip((Yw - 12.18) * 9.0, 0, 1) * np.clip((12.44 - Yw) * 9.0, 0, 1) * np.clip((12.44 - Xw) * 9.0, 0, 1),
        ),
        0, 1))

    # ---------------- lush outer grounds ----------------
    grass_dark = np.array([0.095, 0.165, 0.100], dtype=np.float32)
    grass_mid = np.array([0.195, 0.270, 0.150], dtype=np.float32)
    grass_bright = np.array([0.325, 0.375, 0.205], dtype=np.float32)
    grass_gold = np.array([0.470, 0.415, 0.225], dtype=np.float32)
    veg = 0.52 * n_low + 0.48 * n_mid + 0.20 * n_hi
    grass = mix(grass_dark, grass_mid, np.clip(veg * 1.30, 0, 1))
    grass = mix(grass, grass_bright, np.clip((n_low - 0.42) * 1.7, 0, 0.75))
    grass = mix(grass, grass_gold, np.clip((n_mid - 0.60) * 1.6, 0, 0.45))
    grass = grass * (0.86 + 0.30 * brush)[..., None]
    blades = np.clip((smooth_noise(312, shape, (150, 58)) - 0.58) * 2.8, 0, 1)
    grass = mix(grass, np.array([0.40, 0.47, 0.27], dtype=np.float32), blades * 0.22)
    # dense wildflower carpets
    fleck_zone = np.clip((n_med - 0.36) * 2.4, 0, 1)
    speck2 = rng.random(shape, dtype=np.float32)
    f_cols = [
        np.array([0.98, 0.52, 0.48], dtype=np.float32),
        np.array([1.0, 0.84, 0.34], dtype=np.float32),
        np.array([0.94, 0.66, 0.94], dtype=np.float32),
        np.array([0.98, 0.96, 0.90], dtype=np.float32),
    ]
    f_cols = [
        np.array([0.74, 0.44, 0.40], dtype=np.float32),
        np.array([0.80, 0.68, 0.36], dtype=np.float32),
        np.array([0.72, 0.56, 0.72], dtype=np.float32),
        np.array([0.82, 0.80, 0.70], dtype=np.float32),
    ]
    for fi, fc in enumerate(f_cols):
        m = ((speck2 > 0.993 - fi * 0.002) & (speck > 0.94)).astype(np.float32) * fleck_zone
        grass = mix(grass, fc, np.clip(m * 0.75, 0, 0.7))
    # tree canopy shadows for depth
    canopy = np.clip((smooth_noise(316, shape, (36, 58)) - 0.55) * 3.8, 0, 1)
    grass = mix(grass, np.array([0.070, 0.145, 0.090], dtype=np.float32), canopy * 0.42)
    # terraced flower/crop fields in outer parcels (striped emerald/gold/saffron/rose)
    parcel = np.clip((smooth_noise(317, shape, (5, 9)) - 0.63) * 5.5, 0, 1)
    outer_land = (1.0 - inside) * (1.0 - canal) * (1.0 - embank)
    crop_mask = outer_land * parcel * 0.52
    band = 0.5 + 0.5 * np.sin((Xw * 1.1 + Yw * 1.1) * 9.0 + (n_mid - 0.5) * 2.0)
    crop_a = mix(np.array([0.20, 0.29, 0.14], dtype=np.float32), np.array([0.52, 0.45, 0.22], dtype=np.float32), band)
    crop_b = mix(np.array([0.44, 0.27, 0.16], dtype=np.float32), np.array([0.38, 0.20, 0.20], dtype=np.float32), band)
    parcel_id = (np.floor((Xw * 0.9 + n_low * 1.6) + 2.0) + np.floor((Yw * 0.9 + n_mid * 1.2) + 2.0) * 3.0) % 5
    crop_col = np.where((parcel_id == 0)[..., None], crop_b, crop_a)
    grass = mix(grass, crop_col, crop_mask)
    # winding warm sand paths through the outer gardens
    path_curve = np.abs(Yw - (12.6 + 0.9 * np.sin(Xw * 1.15 + 0.4))) + np.abs(Xw - (13.0 + 0.8 * np.sin(Yw * 1.05))) * 0.25
    outer_path = np.clip((0.42 - path_curve) * 3.2, 0, 1) * outer_land
    path_col = mix(np.array([0.60, 0.48, 0.31], dtype=np.float32), np.array([0.78, 0.66, 0.45], dtype=np.float32), np.clip(0.3 + n_mid * 0.8, 0, 1))
    grass = mix(grass, path_col, outer_path * 0.85)

    # ---------------- bright sandstone plaza + glazed mosaics ----------------
    plaza_a = np.array([0.54, 0.45, 0.33], dtype=np.float32)
    plaza_b = np.array([0.76, 0.68, 0.52], dtype=np.float32)
    pu = X * 2.1 + Y * 0.10 + (n_mid - 0.5) * 0.18
    pv = Y * 2.1 - X * 0.06 + (n_low - 0.5) * 0.18
    row = np.floor(pv)
    pu_off = pu + (row % 2) * 0.5
    cx = np.floor(pu_off)
    fx = pu_off - cx
    fy = pv - row
    sid = np.sin(cx * 12.9898 + row * 78.233 + np.floor(n_mid * 4.0) * 3.1) * 43758.5453
    srnd = sid - np.floor(sid)
    plaza = mix(plaza_a, plaza_b, np.clip(0.25 + srnd * 0.62 + (n_mid - 0.5) * 0.35, 0, 1))
    ex = np.minimum(fx, 1.0 - fx)
    ey = np.minimum(fy, 1.0 - fy)
    grout = np.clip(1.0 - np.minimum(ex * 10.0, ey * 14.0), 0, 1)
    plaza = plaza * (1.0 - grout[..., None] * 0.18)
    bevel = np.clip(1.0 - (fx * 5.0 + fy * 6.0), 0, 1) * (1.0 - grout)
    plaza = plaza + np.array([0.09, 0.075, 0.04], dtype=np.float32) * bevel[..., None]
    # decorative glazed tile borders (turquoise/gold/crimson) along plaza lanes
    lane = ((np.abs(Xw - 5.5) < 0.42) | (np.abs(Yw - 5.5) < 0.42)).astype(np.float32) * inner
    tile_a = np.array([0.11, 0.40, 0.41], dtype=np.float32)
    tile_b = np.array([0.72, 0.57, 0.29], dtype=np.float32)
    tile_c = np.array([0.42, 0.12, 0.14], dtype=np.float32)
    tcheck = ((np.floor(Xw * 3.0) + np.floor(Yw * 3.0)) % 3).astype(np.float32)
    mosaic = np.where((tcheck == 0)[..., None], tile_a, np.where((tcheck == 1)[..., None], tile_b, tile_c))
    mline = ((np.abs(np.abs(Xw - 5.5) - 0.46) < 0.055) | (np.abs(np.abs(Yw - 5.5) - 0.46) < 0.055)).astype(np.float32) * inner
    plaza = mix(plaza, mosaic, lane * 0.62)
    plaza = mix(plaza, tile_b, mline * 0.85)
    # central grand glazed medallion with star, rings and turquoise rosette
    mx, my = 0.0, 32.0 * (5.5 + 5.5 + 1.0)
    dx = iso_x - mx
    dy = (iso_y - my) * 1.98
    dr = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)
    in_med = np.clip((122.0 - dr) * 0.26, 0, 1)
    star = np.cos(ang * 12.0)
    ring1 = ((dr > 90.0) & (dr < 122.0)).astype(np.float32)
    ring2 = ((dr > 56.0) & (dr < 72.0)).astype(np.float32)
    med = mix(np.array([0.10, 0.28, 0.36], dtype=np.float32), np.array([0.74, 0.58, 0.28], dtype=np.float32),
              np.clip((star * 0.7 + 0.4) * (0.35 + 0.65 * (dr / 122.0)), 0, 1))
    med = mix(med, np.array([0.80, 0.65, 0.34], dtype=np.float32), np.clip(ring1 + ring2, 0, 1) * 0.9)
    med = mix(med, np.array([0.14, 0.46, 0.44], dtype=np.float32), np.clip((38.0 - dr) * 0.09, 0, 1))
    med = mix(med, np.array([0.84, 0.71, 0.42], dtype=np.float32), np.clip((9.0 - dr) * 0.3, 0, 1))
    med_shadow = np.clip((dr - 122.0) * 0.3, 0, 1) * np.exp(-((dr - 130.0) ** 2) / 300.0)
    plaza = plaza * (1.0 - 0.20 * med_shadow)[..., None]
    plaza = mix(plaza, med, in_med)
    # plaza sunlight warmth & color variation
    plaza = plaza * (0.94 + 0.12 * n_mid + 0.06 * brush)[..., None]

    # ---------------- ring road (warm terracotta paving + turquoise border) ----------------
    path_a = np.array([0.48, 0.37, 0.24], dtype=np.float32)
    path_b = np.array([0.70, 0.58, 0.38], dtype=np.float32)
    road = mix(path_a, path_b, np.clip(0.3 + n_mid * 0.72 + (brush - 0.5) * 0.35, 0, 1))
    slab = ((np.floor((X + Y) * 2.6) + np.floor((X - Y) * 2.6)) % 2).astype(np.float32)
    road = road * (0.94 + 0.06 * slab)[..., None] * (0.90 + 0.20 * brush)[..., None]
    road_edge = ring_path * (1.0 - smoothstep(0.05, 0.14, np.minimum(np.abs(Xw - 1.0), np.abs(Yw - 1.0)) * 0 + 1.0))
    # inner garden patches inside the walls (around buildings/trees)
    wall = inside * (1.0 - ring_path) * (1.0 - inner)
    wall_l = np.clip((np.abs(Xw - 1.5) < 0.42) | (np.abs(Yw - 1.5) < 0.42), 0, 1)

    # lush garden parterres inside the walls (lawns, hedges, flowers around buildings)
    garden = np.zeros(shape, dtype=np.float32)
    for gx, gy, gr in [(2.75, 2.55, 0.95), (8.55, 2.45, 0.95), (2.45, 8.70, 0.90), (8.75, 8.65, 0.90),
                       (4.15, 4.45, 0.62), (8.55, 6.75, 0.70), (3.55, 6.70, 0.62), (6.95, 7.45, 0.72),
                       (6.95, 2.35, 0.66), (4.45, 8.85, 0.62), (9.15, 4.55, 0.55), (1.95, 5.65, 0.50)]:
        gd = ((Xw - gx) ** 2 / (gr * gr) + (Yw - gy) ** 2 / (gr * gr * 0.62))
        garden = np.maximum(garden, np.clip((1.0 - gd) * 5.0, 0, 1))
    garden *= inner
    g_col = mix(np.array([0.14, 0.25, 0.14], dtype=np.float32), np.array([0.31, 0.38, 0.21], dtype=np.float32), np.clip(0.25 + n_mid * 0.8, 0, 1))
    g_fleck = ((speck > 0.988) & (n_med > 0.35)).astype(np.float32)
    g_col = mix(g_col, np.where((speck2 > 0.5)[..., None], np.array([0.74, 0.44, 0.40], dtype=np.float32), np.array([0.80, 0.68, 0.36], dtype=np.float32)), np.clip(g_fleck * 0.7, 0, 1))
    # clipped hedge border around each lawn
    hedge_ring = np.clip(garden * (1.0 - np.clip(garden * 3.0, 0, 1)), 0, 1)
    g_col = mix(g_col, np.array([0.08, 0.17, 0.10], dtype=np.float32), hedge_ring * 0.7)
    # combine inside walls
    inside_col = mix(grass, road, ring_path)
    inside_col = mix(inside_col, plaza, inner)
    inside_col = mix(inside_col, g_col, garden * 0.94)

    # ---------------- canal water (lush turquoise with caustics/foam) ----------------
    deep_w = np.array([0.055, 0.225, 0.315], dtype=np.float32)
    mid_w = np.array([0.085, 0.340, 0.375], dtype=np.float32)
    shal_w = np.array([0.185, 0.480, 0.455], dtype=np.float32)
    ripple = 0.5 + 0.5 * np.sin(Xw * 5.5 + Yw * 3.2 + n_low * 5.0 + iso_x * 0.02)
    ripple2 = 0.5 + 0.5 * np.sin(Xw * 3.1 - Yw * 5.8 + n_mid * 4.0)
    water = mix(deep_w, mid_w, np.clip(0.3 + 0.45 * ripple + 0.25 * n_low, 0, 1))
    water = mix(water, shal_w, np.clip((ripple2 - 0.55) * 1.6, 0, 0.55))
    glint = smoothstep(0.86, 0.98, ripple * 0.6 + ripple2 * 0.5)
    water = water + np.array([0.84, 0.80, 0.62], dtype=np.float32) * glint[..., None] * 0.34
    # caustic cells
    caust = np.abs(np.sin(Xw * 7.0 + n_mid * 4.0) * np.sin(Yw * 6.0 - n_low * 4.0))
    water = mix(water, shal_w * 1.08, np.clip((caust - 0.62) * 2.2, 0, 0.28))

    # ---------------- assemble ----------------
    col = grass
    col = mix(col, inside_col, inside)

    # embankment (ivory marble with gold trim and shadow)
    emb_col = mix(np.array([0.66, 0.61, 0.50], dtype=np.float32), np.array([0.82, 0.77, 0.64], dtype=np.float32), n_mid)
    col = mix(col, emb_col, embank * 0.95)
    # water + soft bank shadow + foam line
    col = mix(col, water, canal)
    foam_ring = np.clip((canal - 0.55) * 4.0, 0, 1) * np.clip((0.92 - canal) * 5.0, 0, 1)
    foam_line = np.exp(-((canal - 0.90) ** 2) / 0.0022) * np.clip(0.5 + 0.5 * np.sin(Xw * 21.0 + Yw * 17.0 + n_mid * 9.0), 0, 1)
    col = mix(col, np.array([0.80, 0.85, 0.80], dtype=np.float32), np.clip(foam_line * 0.48, 0, 1))

    # AO under walls, soft wall shadow, canal edge shading
    dxw = np.abs(X - 5.5)
    dyw = np.abs(Y - 5.5)
    wall_ao = np.exp(-((np.maximum(dxw, dyw) - 4.35) ** 2) / 0.16)
    col *= (1.0 - 0.14 * wall_ao)[..., None]
    # soft shadow from left/top around outer walls & embankment
    col *= (1.0 - 0.10 * np.clip((np.maximum(dxw, dyw) - 4.0) * 4.0, 0, 1) * (dxw > dyw))[..., None]

    # warm golden hour grading: brighter top-left, cooler rich lower-right
    light = 1.02 - 0.12 * (px / out_w)[None, :] - 0.09 * (py / out_h)[:, None]
    col = col * light[..., None]
    col[..., 0] += 0.012
    col[..., 1] += 0.010
    col[..., 2] += 0.010
    col = np.clip(col, 0, 1.2)
    col = (col - 0.5) * 1.03 + 0.5
    lum = col[..., 0:1] * 0.30 + col[..., 1:2] * 0.59 + col[..., 2:3] * 0.11
    col = lum + (col - lum) * 0.96
    # broad painterly sunlight mottling (breaks flat digital greens)
    col = col * (0.93 + 0.16 * n_low)[..., None]
    # painterly grain
    grng = np.random.default_rng(919)
    g1 = grng.normal(0.0, 1.0, (out_h // 2, out_w // 2)).astype(np.float32)
    gimg = Image.fromarray(np.clip(g1 * 20 + 128, 0, 255).astype(np.uint8)).resize((out_w, out_h), Image.BILINEAR)
    grain = (np.asarray(gimg, dtype=np.float32) - 128.0) / 255.0 * 0.035
    g2 = grng.normal(0.0, 0.012, shape).astype(np.float32)
    col = col + (grain + g2)[..., None]

    out = Image.fromarray((np.clip(col, 0, 1) * 255.0).astype(np.uint8), "RGB")
    out = out.filter(ImageFilter.GaussianBlur(0.7))
    out = out.filter(ImageFilter.UnsharpMask(radius=1.4, percent=42, threshold=3))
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
    print(f"wrote city_ground_world.png {out_w}x{out_h} iso_min=({min_x},{min_y}) iso_size=({max_x-min_x},{max_y-min_y})")


if __name__ == "__main__":
    main()
