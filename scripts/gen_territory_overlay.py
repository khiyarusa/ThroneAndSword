#!/usr/bin/env python3
"""Paint the alliance territory overlay (fill + pulsing borders) for the world map.

Reads the authoritative kingdom snapshot + locale alliance tags, assigns each
governor city to its alliance, and renders soft territory fills with crisp
luminous borders into a single RGBA overlay drawn over the painted ground with
one texture rect (weak-phone friendly). Original procedural art, no third-party
assets. Output: client/assets/map/territory_overlay.png + json metadata.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
MAP_JSON = ROOT / "client" / "data" / "map_demo.json"
LOCALE_EN = ROOT / "client" / "data" / "locales" / "en.json"
OUT = ROOT / "client" / "assets" / "map" / "territory_overlay.png"
META = ROOT / "client" / "assets" / "map" / "territory_overlay.json"

SCALE = 0.30  # half of ground resolution: smooth, cheap, scales to same rect
ALLIANCE_COLORS = {
    "Lions": (0.80, 0.24, 0.20),
    "Eagles": (0.26, 0.52, 0.86),
    "Sun Shield": (0.90, 0.72, 0.32),
    "Crown": (0.62, 0.38, 0.80),
    "Star": (0.26, 0.72, 0.64),
}


def smooth_noise(seed, shape, freq):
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


def main():
    data = json.loads(MAP_JSON.read_text())
    en = json.loads(LOCALE_EN.read_text())
    W = int(data["width"])
    H = int(data["height"])
    terrain = np.array(data["terrain"], dtype=np.int32).reshape(H, W)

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

    alliance_names = list(ALLIANCE_COLORS.keys())
    owned = np.full((out_h, out_w), -1, dtype=np.int16)
    strength = np.zeros((out_h, out_w), dtype=np.float32)
    for feat in data.get("features", []):
        if feat.get("kind") != "player_city":
            continue
        label = en.get(str(feat.get("name_key", "")), "")
        tag = ""
        if "[" in label and "]" in label:
            tag = label[label.index("[") + 1 : label.index("]")]
        if tag not in ALLIANCE_COLORS:
            continue
        aid = alliance_names.index(tag)
        cxp = float(feat["x"]) + 0.5
        cyp = float(feat["y"]) + 0.5
        radius = 2.7 + float(int(feat.get("level", 3))) * 0.20
        # Organic edges via low-frequency noise warp.
        d = np.maximum(np.abs(X - cxp), np.abs(Y - cyp))
        f = np.clip(1.0 - d / radius, 0.0, 1.0)
        take = f > strength
        owned[take] = aid
        strength[take] = f[take]

    # Natural frontiers: unwarp border slightly and cut territory over deep water/mountain.
    warp_x = (smooth_noise(501, (out_h, out_w), (14, 22)) - 0.5) * 1.2
    warp_y = (smooth_noise(502, (out_h, out_w), (14, 22)) - 0.5) * 1.2
    xi = np.clip((X + warp_x).astype(np.int32), 0, W - 1)
    yi = np.clip((Y + warp_y).astype(np.int32), 0, H - 1)
    terr_s = terrain[yi, xi]
    land_ok = (terr_s >= 3) & (terr_s != 6)
    owned = np.where(land_ok & (owned >= 0), owned, -1)
    strength = np.where(land_ok, strength, 0.0)

    # Border detection (4-neighbour ownership change, 2px thick).
    border = np.zeros((out_h, out_w), dtype=bool)
    pad = np.pad(owned, 1, mode="edge")
    up, dn = pad[:-2, 1:-1], pad[2:, 1:-1]
    lf, rg = pad[1:-1, :-2], pad[1:-1, 2:]
    diff = ((up != owned) | (dn != owned) | (lf != owned) | (rg != owned)) & (owned >= 0)
    border |= diff
    for _ in range(1):  # thicken slightly
        bp = np.pad(border, 1, mode="constant")
        border |= bp[:-2, 1:-1] | bp[2:, 1:-1] | bp[1:-1, :-2] | bp[1:-1, 2:]
    border &= owned >= 0

    grain = 0.86 + 0.28 * smooth_noise(505, (out_h, out_w), (90, 150))
    rgba = np.zeros((out_h, out_w, 4), dtype=np.float32)
    palette = np.array(list(ALLIANCE_COLORS.values()), dtype=np.float32)
    has = owned >= 0
    col = np.zeros((out_h, out_w, 3), dtype=np.float32)
    col[has] = palette[np.clip(owned[has], 0, len(palette) - 1)]
    # Inner fill glow stronger near borders so territory reads as a political map.
    fill_a = np.where(has, (0.075 + 0.10 * strength) * grain, 0.0)
    rgba[..., :3] = col
    rgba[..., 3] = fill_a
    # Border strokes: bright gold-tinted alliance color, double edge highlight.
    edge_col = np.clip(col * 0.92 + 0.10, 0.0, 1.0)
    rgba[border, :3] = edge_col[border]
    rgba[border, 3] = 0.58
    # subtle inner gold trace just inside border
    bpad = np.pad(border, 2, mode="constant")
    inner = bpad[:-4, 2:-2] | bpad[4:, 2:-2] | bpad[2:-2, :-4] | bpad[2:-2, 4:]
    inner &= has & ~border
    rgba[inner, :3] = np.clip(rgba[inner, :3] * 0.55 + np.array([0.78, 0.62, 0.32]) * 0.45, 0, 1)
    rgba[inner, 3] = 0.30

    out = np.clip(rgba * 255.0, 0, 255).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(OUT, optimize=True)
    META.write_text(json.dumps({
        "image": "territory_overlay.png",
        "pixel_size": [out_w, out_h],
        "iso_min": [min_x, min_y],
        "iso_size": [max_x - min_x, max_y - min_y],
        "alliances": alliance_names,
    }, indent=2) + "\n")
    print(f"wrote {OUT.name} {out_w}x{out_h}, owned cities:", int(((owned >= 0).sum()) > 0))


if __name__ == "__main__":
    main()
