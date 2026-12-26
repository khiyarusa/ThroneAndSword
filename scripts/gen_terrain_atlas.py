#!/usr/bin/env python3
"""Procedural original terrain tile atlas for the isometric world map.

Generates 256x128 isometric diamond tiles from layered value noise and
hand-tuned royal palettes (sand, steppe grass, rock, river, water, road, fog).
Noise + hand-tuned palettes is the approved procedural terrain pipeline
(docs/16-art-pipeline.md); no third-party art.
"""
import json
import math
from pathlib import Path

from png_io import write_png

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "client" / "assets" / "map"
CELL_W, CELL_H = 256, 128
COLS, ROWS = 4, 4


def hash2(seed, x, y):
    h = (seed * 374761393 + x * 668265263 + y * 2147483647) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFFFF) / 4294967295.0


def smooth(t):
    return t * t * (3.0 - 2.0 * t)


def vnoise(seed, x, y):
    xi, yi = math.floor(x), math.floor(y)
    xf, yf = smooth(x - xi), smooth(y - yi)
    a = hash2(seed, xi, yi)
    b = hash2(seed, xi + 1, yi)
    c = hash2(seed, xi, yi + 1)
    d = hash2(seed, xi + 1, yi + 1)
    top = a + (b - a) * xf
    bot = c + (d - c) * xf
    return top + (bot - top) * yf


def fbm(seed, x, y, oct=3):
    total = 0.0
    amp = 0.55
    freq = 1.0
    norm = 0.0
    for i in range(oct):
        total += vnoise(seed + i * 97, x * freq, y * freq) * amp
        norm += amp
        amp *= 0.5
        freq *= 2.0
    return total / norm


def lerp(a, b, t):
    return a + (b - a) * t


def mix(c1, c2, t):
    return tuple(lerp(c1[i], c2[i], t) for i in range(3))


def shade(c, f):
    return tuple(max(0.0, min(1.0, v * f)) for v in c)


def tile_pixel(kind, variant, u, v, px, py):
    """Return (r,g,b,alpha) for a tile-local pixel; u,v in 0..1 diamond space."""
    seed = 1000 + sum(ord(c) for c in kind) * 131 + variant * 17
    n = fbm(seed, px * 0.055, py * 0.055, 3)
    n2 = fbm(seed + 503, px * 0.16 + 7.0, py * 0.16 + 3.0, 2)
    grain = hash2(seed + 911, px, py)
    # Locked light from the upper-left: subtle ground shading across the tile.
    light = 1.06 - 0.09 * u * 0.5 - 0.07 * v * 0.5

    if kind == "sand":
        base = mix((0.74, 0.62, 0.43), (0.58, 0.47, 0.32), n)
        base = mix(base, (0.84, 0.74, 0.54), max(0.0, n2 - 0.55) * 1.25)
        # wind ripples
        ripple = 0.5 + 0.5 * math.sin((px * 0.09 + py * 0.22) + n * 3.0)
        base = shade(base, 0.96 + ripple * 0.06)
        if grain > 0.985:
            base = mix(base, (0.96, 0.90, 0.76), 0.5)
        c = shade(base, light)
        return (*[int(c[i] * 255) for i in range(3)], 255)

    if kind == "grass":
        base = mix((0.30, 0.39, 0.21), (0.20, 0.28, 0.15), n)
        base = mix(base, (0.42, 0.45, 0.24), max(0.0, n2 - 0.54) * 1.2)
        # dry steppe patches, earth flecks and grass tufts
        dry = fbm(seed + 77, px * 0.03 + 2.0, py * 0.03 + 9.0, 2)
        if dry > 0.58:
            base = mix(base, (0.50, 0.44, 0.27), min(0.75, (dry - 0.58) * 1.8))
        if grain > 0.965:
            base = mix(base, (0.58, 0.60, 0.30), 0.55)
        elif grain < 0.05:
            base = shade(base, 0.68)
        elif grain > 0.52 and grain < 0.56:
            base = mix(base, (0.36, 0.30, 0.20), 0.35)
        c = shade(base, light)
        return (*[int(c[i] * 255) for i in range(3)], 255)

    if kind == "rock":
        base = mix((0.45, 0.41, 0.34), (0.29, 0.26, 0.22), n)
        # cracks: dark thin veins where noise ridge is low
        ridge = abs(n2 - 0.5)
        if ridge < 0.035:
            base = shade(base, 0.62)
        base = mix(base, (0.58, 0.53, 0.43), max(0.0, n2 - 0.62) * 1.3)
        if grain > 0.982:
            base = mix(base, (0.76, 0.71, 0.60), 0.5)
        c = shade(base, light)
        return (*[int(c[i] * 255) for i in range(3)], 255)

    if kind in ("deep_water", "shallow_water", "river"):
        if kind == "deep_water":
            c1, c2, c3 = (0.03, 0.12, 0.19), (0.05, 0.19, 0.27), (0.25, 0.42, 0.46)
        elif kind == "shallow_water":
            c1, c2, c3 = (0.08, 0.27, 0.30), (0.15, 0.42, 0.43), (0.55, 0.74, 0.68)
        else:
            c1, c2, c3 = (0.05, 0.21, 0.29), (0.10, 0.34, 0.41), (0.48, 0.70, 0.68)
        base = mix(c1, c2, n)
        wave = 0.5 + 0.5 * math.sin(px * 0.12 + math.sin(py * 0.11) * 2.2 + n * 4.0)
        base = mix(base, c3, max(0.0, wave - 0.76) * 1.8)
        if kind == "river":
            streak = 0.5 + 0.5 * math.sin(px * 0.20 - py * 0.32 + n2 * 3.0)
            base = mix(base, c3, max(0.0, streak - 0.84) * 1.6)
        if kind == "shallow_water":
            # sandy shallows at the diamond rim
            rim = min(u, v, 1.0 - u, 1.0 - v)
            if rim < 0.10:
                base = mix(base, (0.62, 0.55, 0.38), (0.10 - rim) * 5.0)
        c = shade(base, 1.02)
        return (*[int(c[i] * 255) for i in range(3)], 255)

    if kind == "road":
        base = mix((0.62, 0.52, 0.37), (0.50, 0.41, 0.29), n)
        # wheel ruts along the diagonal road
        rut = abs(u - v)
        if rut < 0.05:
            base = shade(base, 0.78)
        if grain > 0.975:
            base = mix(base, (0.78, 0.70, 0.55), 0.5)
        c = shade(base, light)
        return (*[int(c[i] * 255) for i in range(3)], 255)

    # fog of war: deep royal navy with drifting cloud masses
    cloud = fbm(seed + 31, px * 0.03 + 11.0, py * 0.03 + 5.0, 3)
    base = mix((0.025, 0.055, 0.10), (0.07, 0.12, 0.19), cloud)
    base = mix(base, (0.14, 0.18, 0.24), max(0.0, cloud - 0.66) * 1.2)
    c = shade(base, 0.95 + 0.1 * cloud)
    return (*[int(c[i] * 255) for i in range(3)], 255)


TILES = [
    ("sand_0", "sand", 0),
    ("sand_1", "sand", 1),
    ("sand_2", "sand", 2),
    ("grass_0", "grass", 0),
    ("grass_1", "grass", 1),
    ("grass_2", "grass", 2),
    ("grass_3", "grass", 3),
    ("rock_0", "rock", 0),
    ("rock_1", "rock", 1),
    ("rock_2", "rock", 2),
    ("deep_water_0", "deep_water", 0),
    ("shallow_water_0", "shallow_water", 0),
    ("river_0", "river", 0),
    ("river_1", "river", 1),
    ("road_0", "road", 0),
    ("fog_0", "fog", 0),
]


def render_tile(kind, variant):
    buf = bytearray(CELL_W * CELL_H * 4)
    for py in range(CELL_H):
        # diamond mask (with tiny bleed to avoid seams)
        v_raw = (py + 0.5) / CELL_H
        for px in range(CELL_W):
            u_raw = (px + 0.5) / CELL_W
            # diamond: |2u-1| + |2v-1| <= 1
            if abs(2 * u_raw - 1) + abs(2 * v_raw - 1) > 1.0:
                continue
            r, g, b, a = tile_pixel(kind, variant, u_raw, v_raw, px, py)
            # subtle edge darkening for tile readability
            edge = abs(2 * u_raw - 1) + abs(2 * v_raw - 1)
            if edge > 0.95:
                k = 0.95 + (1.0 - edge) / 0.05 * 0.05
                r, g, b = int(r * k), int(g * k), int(b * k)
            i = (py * CELL_W + px) * 4
            buf[i : i + 4] = bytes((r, g, b, a))
    return buf


def main():
    atlas_w, atlas_h = CELL_W * COLS, CELL_H * ROWS
    atlas = bytearray(atlas_w * atlas_h * 4)
    meta = {"cell": [CELL_W, CELL_H], "tiles": {}}
    for idx, (name, kind, variant) in enumerate(TILES):
        cx = (idx % COLS) * CELL_W
        cy = (idx // COLS) * CELL_H
        tile = render_tile(kind, variant)
        for y in range(CELL_H):
            dst = ((cy + y) * atlas_w + cx) * 4
            src = y * CELL_W * 4
            atlas[dst : dst + CELL_W * 4] = tile[src : src + CELL_W * 4]
        meta["tiles"][name] = [cx, cy, CELL_W, CELL_H]
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    write_png(OUT_DIR / "terrain_atlas.png", atlas_w, atlas_h, atlas)
    (OUT_DIR / "terrain_atlas.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"wrote terrain_atlas.png {atlas_w}x{atlas_h} with {len(TILES)} tiles")


if __name__ == "__main__":
    main()
