#!/usr/bin/env python3
"""Pack the 320x320 procedural map sprites into one atlas + metadata JSON."""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from png_io import write_png
from verify_screenshots import read_png

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "client" / "assets" / "map" / "sprites"
OUT_PNG = ROOT / "client" / "assets" / "map" / "sprites_atlas.png"
OUT_JSON = ROOT / "client" / "assets" / "map" / "sprites_atlas.json"
CELL = 320
COLS = 4
NAMES = [
    "royal_city",
    "oasis",
    "farm_estate",
    "lumber_camp",
    "stone_outcrop",
    "gold_vein",
    "barbarian_camp",
    "pass_watchtower",
    "merchant_village",
    "scout_camp",
    "mountain_crag",
    "mountain_crag_b",
    "palm_cluster",
]
ANCHOR = [160, 238]


def main():
    rows = (len(NAMES) + COLS - 1) // COLS
    aw, ah = CELL * COLS, CELL * rows
    atlas = bytearray(aw * ah * 4)
    meta = {"cell": CELL, "anchor": ANCHOR, "sprites": {}}
    for i, name in enumerate(NAMES):
        png = SRC / f"{name}.png"
        if not png.exists():
            raise SystemExit(f"missing sprite: {png}")
        w, h, ch, data = read_png(png)
        if (w, h) != (CELL, CELL) or ch != 4:
            raise SystemExit(f"{png}: expected {CELL}x{CELL} RGBA, got {w}x{h} ch={ch}")
        cx = (i % COLS) * CELL
        cy = (i // COLS) * CELL
        for y in range(CELL):
            src = y * w * 4
            dst = ((cy + y) * aw + cx) * 4
            atlas[dst : dst + CELL * 4] = data[src : src + CELL * 4]
        meta["sprites"][name] = [cx, cy, CELL, CELL]
    write_png(OUT_PNG, aw, ah, atlas)
    OUT_JSON.write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"packed {len(NAMES)} sprites into {OUT_PNG.name} {aw}x{ah}")


if __name__ == "__main__":
    main()
