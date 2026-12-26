#!/usr/bin/env python3
"""Pack the procedural royal city sprites into one atlas + metadata JSON."""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from png_io import write_png
from verify_screenshots import read_png

ROOT = Path(__file__).resolve().parent.parent
SRC_CITY = ROOT / "client" / "assets" / "city" / "sprites"
SRC_MAP = ROOT / "client" / "assets" / "map" / "sprites"
OUT_PNG = ROOT / "client" / "assets" / "city" / "city_sprites_atlas.png"
OUT_JSON = ROOT / "client" / "assets" / "city" / "city_sprites_atlas.json"
CELL = 320
COLS = 4
# (atlas name, source path)
SPRITES = [
    ("keep", SRC_MAP / "royal_city.png"),
    ("barracks", SRC_CITY / "barracks.png"),
    ("house_a", SRC_CITY / "house_a.png"),
    ("house_b", SRC_CITY / "house_b.png"),
    ("tower", SRC_CITY / "tower.png"),
    ("gate", SRC_CITY / "gate.png"),
    ("fountain", SRC_CITY / "fountain.png"),
    ("market", SRC_CITY / "market.png"),
    ("palm_grove", SRC_CITY / "palm_grove.png"),
    ("wall_x", SRC_CITY / "wall_x.png"),
    ("wall_y", SRC_CITY / "wall_y.png"),
    ("guard", SRC_CITY / "guard.png"),
    ("worker", SRC_CITY / "worker.png"),
    ("camel", SRC_CITY / "camel.png"),
    ("farm_estate", SRC_MAP / "farm_estate.png"),
    ("lumber_camp", SRC_MAP / "lumber_camp.png"),
    ("stone_outcrop", SRC_MAP / "stone_outcrop.png"),
    ("gold_vein", SRC_MAP / "gold_vein.png"),
]
ANCHOR = [160, 238]


def main():
    rows = (len(SPRITES) + COLS - 1) // COLS
    aw, ah = CELL * COLS, CELL * rows
    atlas = bytearray(aw * ah * 4)
    meta = {"cell": CELL, "anchor": ANCHOR, "sprites": {}}
    for i, (name, png) in enumerate(SPRITES):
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
    print(f"packed {len(SPRITES)} city sprites into {OUT_PNG.name} {aw}x{ah}")


if __name__ == "__main__":
    main()
