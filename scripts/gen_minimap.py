#!/usr/bin/env python3
"""Painted royal minimap image from the authoritative kingdom map snapshot."""
import json
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
data = json.loads((ROOT / "client" / "data" / "map_demo.json").read_text())
W = int(data["width"]); H = int(data["height"])
terrain = data["terrain"]; explored = data.get("explored", [1] * (W * H))
S = 3
IW, IH = 170, 174
img = Image.new("RGBA", (IW * S, IH * S), (16, 28, 42, 255))
d = ImageDraw.Draw(img)
COLORS = {
    0: (22, 62, 84), 1: (36, 104, 108), 2: (30, 86, 102), 3: (176, 148, 100),
    4: (58, 92, 50), 5: (102, 92, 78), 6: (140, 132, 120),
}

def mini_pos(x, y):
    u = (x - y) / (W + H) + 0.5
    v = (x + y) / (W + H)
    return ((6.0 + u * (IW - 12.0)) * S, (10.0 + v * (IH - 24.0)) * S)

# soft dark sea gradient
for yy in range(IH * S):
    t = yy / (IH * S)
    d.line([(0, yy), (IW * S, yy)], fill=(int(14 + 8 * t), int(26 + 10 * t), int(40 + 12 * t), 255))
# land tiles as overlapping diamonds
for y in range(H):
    for x in range(W):
        idx = y * W + x
        if idx < len(explored) and explored[idx] == 0:
            continue
        t = terrain[idx]
        col = COLORS.get(t, COLORS[4])
        cx, cy = mini_pos(x + 0.5, y + 0.5)
        rx, ry = 3.6 * S, 2.2 * S
        pts = [(cx, cy - ry), (cx + rx, cy), (cx, cy + ry), (cx - rx, cy)]
        d.polygon(pts, fill=col + (255,))
        # subtle tree/variation speckle
        if t == 4 and (x * 7 + y * 13) % 5 == 0:
            d.ellipse([cx - 1.4 * S, cy - 1.4 * S, cx + 1.4 * S, cy + 1.4 * S], fill=(38, 74, 40, 255))
        elif t == 6:
            d.ellipse([cx - 1.2 * S, cy - 1.2 * S, cx + 0.4 * S, cy + 0.4 * S], fill=(198, 198, 194, 255))
# roads
for rt in data.get("road_tiles", []):
    cx, cy = mini_pos(rt[0] + 0.5, rt[1] + 0.5)
    d.ellipse([cx - 1.6 * S, cy - 1.0 * S, cx + 1.6 * S, cy + 1.0 * S], fill=(196, 166, 110, 210))
# features
for f in data.get("features", []):
    cx, cy = mini_pos(f["x"] + 0.5, f["y"] + 0.5)
    kind = f.get("kind", "")
    if kind == "royal_city":
        d.ellipse([cx - 5 * S, cy - 5 * S, cx + 5 * S, cy + 5 * S], fill=(244, 202, 94, 255), outline=(122, 86, 24, 255), width=2 * S)
        d.ellipse([cx - 2.2 * S, cy - 2.2 * S, cx + 2.2 * S, cy + 2.2 * S], fill=(156, 34, 42, 255))
    elif kind == "barbarian_camp":
        d.ellipse([cx - 2.6 * S, cy - 2.6 * S, cx + 2.6 * S, cy + 2.6 * S], fill=(190, 48, 46, 255), outline=(60, 16, 16, 255), width=S)
    else:
        d.ellipse([cx - 2.2 * S, cy - 2.2 * S, cx + 2.2 * S, cy + 2.2 * S], fill=(236, 190, 84, 255), outline=(102, 70, 20, 255), width=S)
# inner border vignette
out = img.resize((IW, IH), Image.LANCZOS)
out.save(ROOT / "client" / "assets" / "map" / "minimap.png", optimize=True)
print("wrote minimap.png 170x174")
