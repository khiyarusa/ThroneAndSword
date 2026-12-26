#!/usr/bin/env python3
"""Procedural original ground tile atlas for the royal city scene (stage 04)."""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from png_io import write_png
from gen_terrain_atlas import CELL_W, CELL_H, COLS, ROWS, hash2, fbm, mix, shade, lerp

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "client" / "assets" / "city"


def city_tile_pixel(kind, variant, u, v, px, py):
    seed = 5000 + sum(ord(c) for c in kind) * 71 + variant * 23
    n = fbm(seed, px * 0.05, py * 0.05, 3)
    n2 = fbm(seed + 17, px * 0.15 + 3.0, py * 0.15 + 8.0, 2)
    grain = hash2(seed + 33, px, py)
    light = 1.05 - 0.05 * u - 0.04 * v

    if kind == "plaza":
        # Large sandstone paving slabs with mortar lines and a glazed rosette.
        coord_u = (u + v) * 3.0
        coord_v = (u - v) * 3.0
        iu = math.floor(coord_u)
        iv = math.floor(coord_v)
        fu = coord_u - iu
        fv = coord_v - iv
        tint = 0.94 + 0.10 * hash2(seed + 7, iu, iv)
        base = mix((0.62, 0.54, 0.42), (0.50, 0.43, 0.33), n)
        base = shade(base, tint)
        mortar = min(1.0, min(fu, 1.0 - fu) * 14.0) * min(1.0, min(fv, 1.0 - fv) * 14.0)
        base = mix((0.28, 0.24, 0.19), base, 0.25 + mortar * 0.75)
        # central inlaid glazed medallion on one variant, small gold studs on others
        dx = u - 0.5
        dy = v - 0.5
        r = math.sqrt(dx * dx + dy * dy)
        if variant == 0 and r < 0.20:
            star = abs(dx) + abs(dy)
            if r < 0.085:
                base = mix(base, (0.10, 0.45, 0.48), 0.85)
            elif star < 0.17:
                base = mix(base, (0.80, 0.63, 0.24), 0.8)
            elif r < 0.20:
                base = mix(base, (0.35, 0.28, 0.20), 0.7)
        elif variant == 2 and r < 0.045:
            base = mix(base, (0.82, 0.64, 0.24), 0.75)
        if grain > 0.985:
            base = mix(base, (0.80, 0.72, 0.56), 0.4)
        c = shade(base, light)
        return (*[int(max(0, min(255, c[i] * 255))) for i in range(3)], 255)

    if kind == "garden":
        base = mix((0.26, 0.37, 0.20), (0.17, 0.27, 0.14), n)
        base = mix(base, (0.38, 0.45, 0.23), max(0.0, n2 - 0.55) * 1.25)
        # flower flecks: crimson, gold and pale blossoms
        fp = fbm(seed + 91, px * 0.23, py * 0.23, 2)
        if fp > 0.70:
            palette = [(0.62, 0.14, 0.18), (0.82, 0.66, 0.26), (0.85, 0.80, 0.68)]
            col = palette[(px * 3 + py * 5) % 3]
            base = mix(base, col, min(0.85, (fp - 0.70) * 3.2))
        if grain < 0.04:
            base = shade(base, 0.72)
        c = shade(base, light)
        return (*[int(max(0, min(255, c[i] * 255))) for i in range(3)], 255)

    if kind == "path":
        base = mix((0.66, 0.55, 0.38), (0.52, 0.42, 0.29), n)
        # rounded cobbles
        cu = (u + v) * 5.0
        cv = (u - v) * 5.0
        fu = cu - math.floor(cu)
        fv = cv - math.floor(cv)
        edge = min(1.0, min(fu, 1.0 - fu) * 8.0) * min(1.0, min(fv, 1.0 - fv) * 8.0)
        base = mix((0.34, 0.27, 0.18), base, 0.25 + edge * 0.75)
        base = shade(base, 0.92 + 0.14 * hash2(seed + 3, math.floor(cu), math.floor(cv)))
        c = shade(base, light)
        return (*[int(max(0, min(255, c[i] * 255))) for i in range(3)], 255)

    if kind == "water":
        base = mix((0.04, 0.22, 0.28), (0.09, 0.36, 0.40), n)
        wave = 0.5 + 0.5 * math.sin(px * 0.13 + math.sin(py * 0.12) * 2.1 + n * 4.0)
        base = mix(base, (0.42, 0.68, 0.64), max(0.0, wave - 0.78) * 1.8)
        c = shade(base, 1.01)
        return (*[int(max(0, min(255, c[i] * 255))) for i in range(3)], 255)

    if kind == "sand":
        return _terrain_pixel("sand", variant, u, v, px, py)
    if kind == "grass":
        return _terrain_pixel("grass", variant, u, v, px, py)
    if kind == "rock":
        return _terrain_pixel("rock", variant, u, v, px, py)
    return (0, 0, 0, 0)


def _terrain_pixel(kind, variant, u, v, px, py):
    from gen_terrain_atlas import tile_pixel
    return tile_pixel(kind, variant, u, v, px, py)


TILES = [
    ("plaza_0", "plaza", 0),
    ("plaza_1", "plaza", 1),
    ("plaza_2", "plaza", 2),
    ("plaza_3", "plaza", 3),
    ("garden_0", "garden", 0),
    ("garden_1", "garden", 1),
    ("grass_0", "grass", 0),
    ("grass_1", "grass", 1),
    ("sand_0", "sand", 0),
    ("sand_1", "sand", 1),
    ("path_0", "path", 0),
    ("path_1", "path", 1),
    ("water_0", "water", 0),
    ("water_1", "water", 1),
    ("plaza_0b", "plaza", 0),
    ("path_2", "path", 2),
]


def render_tile(kind, variant):
    buf = bytearray(CELL_W * CELL_H * 4)
    for py in range(CELL_H):
        v_raw = (py + 0.5) / CELL_H
        for px in range(CELL_W):
            u_raw = (px + 0.5) / CELL_W
            if abs(2 * u_raw - 1) + abs(2 * v_raw - 1) > 1.0:
                continue
            r, g, b, a = city_tile_pixel(kind, variant, u_raw, v_raw, px, py)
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
    write_png(OUT_DIR / "city_ground_atlas.png", atlas_w, atlas_h, atlas)
    (OUT_DIR / "city_ground_atlas.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"wrote city_ground_atlas.png {atlas_w}x{atlas_h} with {len(TILES)} tiles")


if __name__ == "__main__":
    main()
