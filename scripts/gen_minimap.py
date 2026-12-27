#!/usr/bin/env python3
"""Painted royal minimap image from the authoritative kingdom map snapshot.

Renders the whole kingdom as a rich hand-painted parchment/terrain chart:
blended terrain with elevation relief, forests/water/roads, all governor cities,
resource nodes, villages and barbarian camps. Unexplored tiles are shown dimmed
(not a black hole) so the minimap always reads as a living world map.
"""
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
data = json.loads((ROOT / "client" / "data" / "map_demo.json").read_text())
W = int(data["width"])
H = int(data["height"])
terrain = data["terrain"]
elevation = data.get("elevation", [128] * (W * H))
explored = data.get("explored", [1] * (W * H))
S = 4
IW, IH = 340, 348
img = Image.new("RGBA", (IW * S, IH * S), (16, 26, 38, 255))
d = ImageDraw.Draw(img)

COLORS = {
    0: (18, 46, 70),    # deep water
    1: (30, 88, 100),   # shallow water
    2: (44, 112, 124),  # river
    3: (188, 156, 104), # sand
    4: (74, 112, 58),   # grass
    5: (122, 110, 92),  # rock
    6: (150, 142, 128), # mountain
}


def mini_pos(x, y):
    u = (x - y) / (W + H) + 0.5
    v = (x + y) / (W + H)
    return ((4.0 + u * (IW - 8.0)) * S, (10.0 + v * (IH - 22.0)) * S)


# soft dark sea gradient + warm parchment edge
for yy in range(IH * S):
    t = yy / (IH * S)
    d.line([(0, yy), (IW * S, yy)], fill=(int(14 + 12 * t), int(26 + 14 * t), int(40 + 14 * t), 255))

# terrain tiles as overlapping diamonds with noise tints + relief shading
for y in range(H):
    for x in range(W):
        idx = y * W + x
        t = terrain[idx]
        base = COLORS.get(t, COLORS[4])
        h = (x * 73856093 ^ y * 19349663 ^ idx * 83492791) & 255
        shade = 0.88 + (h / 255.0) * 0.24
        if idx < len(elevation) and t >= 4:
            shade += (float(elevation[idx]) / 255.0 - 0.5) * 0.18
        col = tuple(int(max(0, min(255, c * shade))) for c in base)
        if t == 4 and (x * 7 + y * 13) % 4 == 0:
            col = (int(col[0] * 0.82), int(col[1] * 1.08), int(col[2] * 0.80))
        if t == 3 and (x * 5 + y * 11) % 6 == 0:
            col = (min(255, col[0] + 12), min(255, col[1] + 10), min(255, col[2] + 6))
        is_expl = idx < len(explored) and explored[idx] != 0
        if not is_expl:
            # dimmed but visible (soft fog rather than black box)
            col = (int(col[0] * 0.52 + 16), int(col[1] * 0.52 + 20), int(col[2] * 0.52 + 26))
        cx, cy = mini_pos(x + 0.5, y + 0.5)
        rx, ry = 4.6 * S, 2.8 * S
        d.polygon([(cx, cy - ry), (cx + rx, cy), (cx, cy + ry), (cx - rx, cy)], fill=col + (255,))
        if t == 6 and is_expl:
            d.ellipse([cx - 1.5 * S, cy - 2.2 * S, cx + 1.4 * S, cy + 0.3 * S], fill=(224, 224, 218, 235))
            d.polygon([(cx - 1.4 * S, cy - 1.2 * S), (cx + 1.2 * S, cy - 1.2 * S), (cx + 2.4 * S, cy + 1.6 * S), (cx - 2.2 * S, cy + 1.6 * S)], fill=(104, 96, 84, 230))
        elif t == 4 and is_expl and (x * 3 + y * 5) % 3 == 0:
            d.ellipse([cx - 1.3 * S, cy - 1.6 * S, cx + 0.6 * S, cy + 0.0 * S], fill=(32, 66, 36, 230))
            d.ellipse([cx - 0.1 * S, cy - 0.6 * S, cx + 1.7 * S, cy + 0.9 * S], fill=(44, 82, 44, 225))
        elif t >= 1 and t <= 2:
            d.line([(cx - 1.4 * S, cy), (cx + 0.8 * S, cy)], fill=(190, 230, 228, 120), width=max(1, S // 2))

# sandy coastline glow around water edges
# roads: warm worn tracks
for rt in data.get("road_tiles", []):
    cx, cy = mini_pos(rt[0] + 0.5, rt[1] + 0.5)
    d.ellipse([cx - 2.0 * S, cy - 1.2 * S, cx + 2.0 * S, cy + 1.2 * S], fill=(214, 182, 122, 170))

# features: cities, camps, resource nodes with distinct icons
NODE_COL = {
    "farm_estate": (116, 178, 72),
    "lumber_camp": (128, 88, 44),
    "stone_outcrop": (182, 178, 168),
    "gold_vein": (248, 206, 76),
    "oasis": (70, 190, 184),
    "merchant_village": (238, 214, 160),
    "scout_camp": (200, 176, 120),
    "pass_watchtower": (224, 188, 96),
}
for f in data.get("features", []):
    cx, cy = mini_pos(f["x"] + 0.5, f["y"] + 0.5)
    kind = f.get("kind", "")
    if kind == "royal_city":
        # big royal crest marker
        d.ellipse([cx - 8 * S, cy - 8 * S, cx + 8 * S, cy + 8 * S], fill=(248, 206, 96, 255), outline=(104, 66, 16, 255), width=2 * S)
        d.polygon([(cx - 4.2 * S, cy + 2.6 * S), (cx - 4.2 * S, cy - 2.6 * S), (cx - 1.6 * S, cy - 0.3 * S), (cx, cy - 4.4 * S), (cx + 1.6 * S, cy - 0.3 * S), (cx + 4.2 * S, cy - 2.6 * S), (cx + 4.2 * S, cy + 2.6 * S)], fill=(150, 30, 38, 255), outline=(255, 236, 168, 255))
        d.ellipse([cx - 1.6 * S, cy - 1.6 * S, cx + 1.6 * S, cy + 1.6 * S], fill=(70, 190, 190, 255))
    elif kind == "player_city":
        d.ellipse([cx - 5.4 * S, cy - 5.4 * S, cx + 5.4 * S, cy + 5.4 * S], fill=(26, 40, 60, 240), outline=(236, 198, 108, 255), width=2 * S)
        d.rectangle([cx - 2.8 * S, cy - 0.6 * S, cx + 2.8 * S, cy + 3.0 * S], fill=(208, 172, 98, 255))
        d.polygon([(cx - 3.4 * S, cy - 0.8 * S), (cx, cy - 4.2 * S), (cx + 3.4 * S, cy - 0.8 * S)], fill=(154, 36, 42, 255))
        d.ellipse([cx - 1.0 * S, cy + 0.5 * S, cx + 1.0 * S, cy + 2.5 * S], fill=(64, 200, 200, 255))
        d.line([(cx, cy - 5.4 * S), (cx, cy - 8.6 * S)], fill=(236, 198, 108, 255), width=S)
        d.polygon([(cx, cy - 8.8 * S), (cx + 3.4 * S, cy - 7.4 * S), (cx, cy - 6.0 * S)], fill=(190, 44, 48, 255))
    elif kind == "barbarian_camp":
        d.polygon([(cx - 3.6 * S, cy + 3.0 * S), (cx, cy - 3.8 * S), (cx + 3.6 * S, cy + 3.0 * S)], fill=(172, 40, 40, 255), outline=(62, 14, 14, 255))
        d.line([(cx, cy - 3.8 * S), (cx, cy - 6.2 * S)], fill=(70, 30, 20, 255), width=S)
        d.polygon([(cx, cy - 6.4 * S), (cx + 3.0 * S, cy - 5.2 * S), (cx, cy - 4.0 * S)], fill=(220, 70, 54, 255))
    else:
        col = NODE_COL.get(kind, (230, 190, 90))
        d.ellipse([cx - 2.6 * S, cy - 2.6 * S, cx + 2.6 * S, cy + 2.6 * S], fill=(22, 28, 36, 200), outline=(120, 94, 44, 255), width=S)
        d.ellipse([cx - 1.5 * S, cy - 1.5 * S, cx + 1.5 * S, cy + 1.5 * S], fill=col + (255,))

# subtle vignette + gold frame
out = img.resize((IW, IH), Image.LANCZOS)
frame = ImageDraw.Draw(out)
frame.rectangle([0, 0, IW - 1, IH - 1], outline=(24, 18, 10, 255), width=2)
frame.rectangle([2, 2, IW - 3, IH - 3], outline=(150, 112, 44, 160), width=1)
out.save(ROOT / "client" / "assets" / "map" / "minimap.png", optimize=True)
print(f"wrote minimap.png {IW}x{IH}")
