#!/usr/bin/env python3
"""Pack scene atlases into one texture per scene for weak-phone batching.

Merges the rendered feature atlas with the painted prop atlas (map) and the
city sprite atlas with the city prop atlas (city), writing combined PNG + JSON
with adjusted rects. Original project assets only.
"""
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent

def pack(dirpath, main_png, main_json, prop_png, prop_json, out_png, out_json, main_key, prop_key):
    d = ROOT / "client" / "assets" / dirpath
    main = Image.open(d / main_png).convert("RGBA")
    props = Image.open(d / prop_png).convert("RGBA")
    mmeta = json.loads((d / main_json).read_text())
    pmeta = json.loads((d / prop_json).read_text())
    w = main.width + props.width
    h = max(main.height, props.height)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.alpha_composite(main, (0, 0))
    ox = main.width
    out.alpha_composite(props, (ox, 0))
    mrects = mmeta.get(main_key, {})
    prects = {}
    for k, r in pmeta.get('sprites', {}).items():
        prects[k] = [r[0] + ox, r[1], r[2], r[3]]
    meta = {
        "size": [w, h],
        "anchor": mmeta.get("anchor", [160, 238]),
        "props_anchor": pmeta.get("anchor", [64, 108]),
        main_key: mrects,
        prop_key: prects,
    }
    out.save(d / out_png, optimize=True)
    (d / out_json).write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"packed {dirpath}/{out_png} {w}x{h} main={len(mrects)} props={len(prects)}")

pack("map", "sprites_atlas.png", "sprites_atlas.json", "props_atlas.png", "props_atlas.json",
     "scene_atlas.png", "scene_atlas.json", "sprites", "props")
pack("city", "city_sprites_atlas.png", "city_sprites_atlas.json", "city_props_atlas.png", "city_props_atlas.json",
     "scene_atlas.png", "scene_atlas.json", "sprites", "props")
