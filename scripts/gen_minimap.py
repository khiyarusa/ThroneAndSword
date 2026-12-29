#!/usr/bin/env python3
"""Painted royal minimap image from the authoritative kingdom map snapshot.

Pass 07: renders the whole kingdom as a rich hand-painted chart — deep teal sea
with wave strokes and a compass rose, a hill-shaded landmass (grass/steppe,
sand, rock ridges, snow-capped mountain ranges, forests, rivers, worn roads,
coastline foam), soft alliance territory washes with their realm borders, and
readable royal markers for the capital, governor cities, barbarian camps and
resource nodes. Unexplored tiles stay dimmed (soft fog, never a black hole).
"""
import json
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
data = json.loads((ROOT / "client" / "data" / "map_demo.json").read_text())
W = int(data["width"])
H = int(data["height"])
terrain = data["terrain"]
elevation = data.get("elevation", [128] * (W * H))
explored = data.get("explored", [1] * (W * H))
S = 3
IW, IH = 340, 348
img = Image.new("RGBA", (IW * S, IH * S), (14, 34, 52, 255))
d = ImageDraw.Draw(img, "RGBA")

ALLIANCE_RGB = {
    "Lions": (176, 52, 44),
    "Eagles": (62, 116, 196),
    "Sun Shield": (208, 168, 78),
    "Crown": (140, 88, 184),
    "Star": (62, 168, 150),
}

BASE = {
    0: (16, 42, 66),    # deep water
    1: (34, 96, 110),   # shallow water
    2: (52, 124, 138),  # river
    3: (196, 162, 104), # sand
    4: (92, 126, 66),   # steppe grass
    5: (130, 116, 94),  # rock
    6: (162, 150, 132), # mountain
}


def h01(x, y, k=0):
    v = (x * 73856093) ^ (y * 19349663) ^ (k * 83492791)
    v = (v ^ (v >> 13)) * 1274126177
    v &= 0xFFFFFFFF
    return ((v >> 8) & 0xFFFF) / 65535.0


def mini_pos(x, y):
    u = (x - y) / (W + H) + 0.5
    v = (x + y) / (W + H)
    return ((4.0 + u * (IW - 8.0)) * S, (10.0 + v * (IH - 22.0)) * S)


def t_at(x, y):
    if x < 0 or y < 0 or x >= W or y >= H:
        return 0
    return terrain[y * W + x]


def elev_at(x, y):
    if x < 0 or y < 0 or x >= W or y >= H:
        return 128.0
    idx = y * W + x
    return float(elevation[idx]) if idx < len(elevation) else 128.0


def explored_at(x, y):
    if x < 0 or y < 0 or x >= W or y >= H:
        return False
    idx = y * W + x
    return idx < len(explored) and explored[idx] != 0


# ---- sea: deep teal gradient + wave strokes + faint rhumb lines -------------
for yy in range(IH * S):
    t = yy / float(IH * S)
    d.line([(0, yy), (IW * S, yy)], fill=(int(12 + 10 * t), int(30 + 14 * t), int(48 + 16 * t), 255))
for i in range(120):
    wx = h01(i, 3, 7) * IW * S
    wy = h01(i, 5, 11) * IH * S
    wl = (7.0 + h01(i, 9, 13) * 14.0) * S
    col = (120, 176, 190, 26) if i % 3 else (186, 214, 208, 22)
    d.arc([wx - wl, wy - wl * 0.35, wx + wl, wy + wl * 0.35], 200, 340, fill=col, width=max(1, S // 2))
# compass rose in the top-left open sea
cxc, cyc, cr = 34.0 * S, 36.0 * S, 17.0 * S
d.ellipse([cxc - cr, cyc - cr, cxc + cr, cyc + cr], outline=(196, 160, 86, 120), width=max(1, S // 2))
d.ellipse([cxc - cr * 0.62, cyc - cr * 0.62, cxc + cr * 0.62, cyc + cr * 0.62], outline=(196, 160, 86, 80), width=1)
for k in range(8):
    a = k * math.pi / 4.0
    ln = cr * (0.95 if k % 2 == 0 else 0.55)
    tip = (cxc + math.cos(a) * ln, cyc + math.sin(a) * ln)
    s1 = (cxc + math.cos(a + 1.47) * cr * 0.16, cyc + math.sin(a + 1.47) * cr * 0.16)
    s2 = (cxc + math.cos(a - 1.47) * cr * 0.16, cyc + math.sin(a - 1.47) * cr * 0.16)
    d.polygon([(cxc, cyc), s1, tip], fill=(232, 196, 112, 150 if k % 2 == 0 else 90))
    d.polygon([(cxc, cyc), s2, tip], fill=(132, 92, 44, 150 if k % 2 == 0 else 90))

# soft alliance territory washes on the sea (clipped later by land draw)
washes = Image.new("RGBA", (IW * S, IH * S), (0, 0, 0, 0))
wd = ImageDraw.Draw(washes, "RGBA")
en_locale = json.loads((ROOT / "client" / "data" / "locales" / "en.json").read_text())
for feat in data.get("features", []):
    if feat.get("kind") != "player_city":
        continue
    label = en_locale.get(str(feat.get("name_key", "")), "")
    if "[" not in label:
        continue
    tag = label[label.index("[") + 1 : label.index("]")]
    rgb = ALLIANCE_RGB.get(tag)
    if not rgb:
        continue
    cx, cy = mini_pos(float(feat["x"]) + 0.5, float(feat["y"]) + 0.5)
    rr = (7.2 + 0.35 * int(feat.get("level", 3))) * S
    wd.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=rgb + (54,))
washes = washes.filter(ImageFilter.GaussianBlur(radius=2.4 * S))

# ---- land: hill-shaded terrain diamonds (overlapped so the sheet is seamless)
for y in range(H):
    for x in range(W):
        t = t_at(x, y)
        if t <= 1:
            continue
        base = BASE.get(t, BASE[4])
        h = h01(x, y, 1)
        shade = 0.90 + h * 0.20
        # hillshade from the NW: elevation gradient along +x / +y
        if t >= 4:
            gx = elev_at(x + 1, y) - elev_at(x - 1, y)
            gy = elev_at(x, y + 1) - elev_at(x, y - 1)
            hs = (-gx - gy) / 255.0
            shade += hs * 0.42
            shade += (elev_at(x, y) / 255.0 - 0.5) * 0.16
        col = tuple(int(max(0, min(255, c * shade))) for c in base)
        if t == 4 and (x * 7 + y * 13) % 5 == 0:
            col = (int(col[0] * 0.86), int(col[1] * 1.07), int(col[2] * 0.82))
        is_expl = explored_at(x, y)
        if not is_expl:
            col = (int(col[0] * 0.56 + 14), int(col[1] * 0.56 + 20), int(col[2] * 0.56 + 28))
        if t == 2:
            col = (56, 130, 146)
            if not explored_at(x, y):
                col = (int(col[0] * 0.6 + 12), int(col[1] * 0.6 + 18), int(col[2] * 0.6 + 24))
        cx, cy = mini_pos(x + 0.5, y + 0.5)
        rx, ry = 5.55 * S, 3.33 * S
        d.polygon([(cx, cy - ry), (cx + rx, cy), (cx, cy + ry), (cx - rx, cy)], fill=col + (255,))
img = Image.alpha_composite(img, washes)
d = ImageDraw.Draw(img, "RGBA")

# soft sea-foam / shallow halo along the coast, then details per tile
for y in range(H):
    for x in range(W):
        t = t_at(x, y)
        cx, cy = mini_pos(x + 0.5, y + 0.5)
        is_expl = explored_at(x, y)
        if t <= 1:
            near_land = any(t_at(x + dx, y + dy) >= 2 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)))
            if near_land:
                d.polygon([(cx, cy - 3.05 * S), (cx + 5.05 * S, cy), (cx, cy + 3.05 * S), (cx - 5.05 * S, cy)],
                          outline=(150, 206, 206, 70))
            continue
        if not is_expl:
            continue
        if t == 6:
            # snow-capped peak with sunlit / shaded faces
            pk = 3.0 * S
            d.polygon([(cx - pk, cy + 1.5 * S), (cx, cy - 4.4 * S), (cx + pk, cy + 1.5 * S)], fill=(120, 104, 86, 245))
            d.polygon([(cx, cy - 4.4 * S), (cx + pk, cy + 1.5 * S), (cx + 0.5 * S, cy + 1.9 * S)], fill=(70, 60, 48, 235))
            d.polygon([(cx - 1.2 * S, cy - 2.3 * S), (cx, cy - 4.4 * S), (cx + 1.2 * S, cy - 2.3 * S)], fill=(240, 240, 232, 240))
        elif t == 5:
            d.polygon([(cx - 2.4 * S, cy + 1.2 * S), (cx - 0.6 * S, cy - 2.0 * S), (cx + 1.4 * S, cy - 0.6 * S)],
                      fill=(104, 94, 80, 225))
        elif t == 4 and (x * 3 + y * 5) % 2 == 0:
            for k in range(2):
                ox = (h01(x, y, 20 + k) - 0.5) * 2.2 * S
                oy = (h01(x, y, 30 + k) - 0.5) * 1.2 * S
                d.ellipse([cx + ox - 1.3 * S, cy + oy - 1.7 * S, cx + ox + 0.6 * S, cy + oy + 0.1 * S], fill=(30, 66, 36, 235))
                d.ellipse([cx + ox - 0.1 * S, cy + oy - 0.6 * S, cx + ox + 1.6 * S, cy + oy + 0.9 * S], fill=(48, 88, 46, 225))
        elif t == 3 and (x * 5 + y * 11) % 4 == 0:
            d.ellipse([cx - 1.2 * S, cy - 0.8 * S, cx + 1.2 * S, cy + 0.8 * S], fill=(224, 194, 134, 180))

# rivers as connected strokes between river tile centres
def link_tiles(pred, col, width, jitter=0.0):
    for y in range(H):
        for x in range(W):
            if not pred(t_at(x, y)):
                continue
            cx, cy = mini_pos(x + 0.5, y + 0.5)
            for dx, dy in ((1, 0), (0, 1)):
                if not pred(t_at(x + dx, y + dy)):
                    continue
                nx, ny = mini_pos(x + dx + 0.5, y + dy + 0.5)
                d.line([(cx, cy), (nx, ny)], fill=col, width=width)


link_tiles(lambda t: t == 2, (126, 204, 214, 190), max(1, int(1.2 * S)))
roads = {(int(r[0]), int(r[1])) for r in data.get("road_tiles", [])}
for (rx, ry) in roads:
    cx, cy = mini_pos(rx + 0.5, ry + 0.5)
    for dx, dy in ((1, 0), (0, 1)):
        if (rx + dx, ry + dy) in roads:
            nx, ny = mini_pos(rx + dx + 0.5, ry + dy + 0.5)
            d.line([(cx, cy), (nx, ny)], fill=(214, 182, 120, 150), width=max(1, int(1.1 * S)))
for (rx, ry) in roads:
    cx, cy = mini_pos(rx + 0.5, ry + 0.5)
    d.ellipse([cx - 1.4 * S, cy - 0.9 * S, cx + 1.4 * S, cy + 0.9 * S], fill=(220, 188, 124, 120))

# ---- features: royal capital, governor cities, camps, resource nodes --------
NODE_COL = {
    "farm_estate": (122, 182, 78),
    "lumber_camp": (132, 92, 46),
    "stone_outcrop": (190, 186, 176),
    "gold_vein": (250, 208, 78),
    "oasis": (72, 194, 188),
    "merchant_village": (240, 216, 162),
    "scout_camp": (202, 178, 122),
    "pass_watchtower": (226, 190, 98),
}
for f in data.get("features", []):
    cx, cy = mini_pos(float(f["x"]) + 0.5, float(f["y"]) + 0.5)
    kind = f.get("kind", "")
    if kind == "royal_city":
        d.ellipse([cx - 8.5 * S, cy - 8.5 * S, cx + 8.5 * S, cy + 8.5 * S], fill=(248, 206, 96, 255),
                  outline=(96, 60, 14, 255), width=2 * S)
        d.polygon([(cx - 4.4 * S, cy + 2.8 * S), (cx - 4.4 * S, cy - 2.6 * S), (cx - 1.6 * S, cy - 0.3 * S),
                   (cx, cy - 4.6 * S), (cx + 1.6 * S, cy - 0.3 * S), (cx + 4.4 * S, cy - 2.6 * S),
                   (cx + 4.4 * S, cy + 2.8 * S)], fill=(150, 30, 38, 255), outline=(255, 236, 168, 255))
        d.ellipse([cx - 1.7 * S, cy - 1.7 * S, cx + 1.7 * S, cy + 1.7 * S], fill=(70, 190, 190, 255))
    elif kind == "player_city":
        label = en_locale.get(str(f.get("name_key", "")), "")
        tag = label[label.index("[") + 1 : label.index("]")] if "[" in label else ""
        rgb = ALLIANCE_RGB.get(tag, (200, 162, 90))
        # realm border ring + keep icon in the alliance colour
        rr = 5.6 * S
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(24, 38, 56, 236), outline=rgb + (255,), width=2 * S)
        d.rectangle([cx - 2.9 * S, cy - 0.4 * S, cx + 2.9 * S, cy + 3.1 * S], fill=(212, 176, 102, 255))
        d.polygon([(cx - 3.5 * S, cy - 0.6 * S), (cx, cy - 4.0 * S), (cx + 3.5 * S, cy - 0.6 * S)], fill=rgb + (255,))
        d.ellipse([cx - 1.0 * S, cy + 0.8 * S, cx + 1.0 * S, cy + 2.8 * S], fill=(64, 200, 200, 255))
        d.line([(cx, cy - 5.4 * S), (cx, cy - 8.8 * S)], fill=(238, 200, 110, 255), width=S)
        d.polygon([(cx, cy - 9.0 * S), (cx + 3.4 * S, cy - 7.6 * S), (cx, cy - 6.2 * S)], fill=rgb + (255,))
    elif kind == "barbarian_camp":
        d.polygon([(cx - 3.8 * S, cy + 3.1 * S), (cx, cy - 3.8 * S), (cx + 3.8 * S, cy + 3.1 * S)],
                  fill=(176, 40, 40, 255), outline=(58, 12, 12, 255))
        d.line([(cx, cy - 3.8 * S), (cx, cy - 6.2 * S)], fill=(70, 30, 20, 255), width=S)
        d.polygon([(cx, cy - 6.4 * S), (cx + 3.0 * S, cy - 5.2 * S), (cx, cy - 4.0 * S)], fill=(224, 72, 54, 255))
    else:
        col = NODE_COL.get(kind, (230, 190, 90))
        d.ellipse([cx - 2.8 * S, cy - 2.8 * S, cx + 2.8 * S, cy + 2.8 * S], fill=(22, 28, 36, 210),
                  outline=(132, 100, 46, 255), width=S)
        d.ellipse([cx - 1.6 * S, cy - 1.6 * S, cx + 1.6 * S, cy + 1.6 * S], fill=col + (255,))

# downsample + gold frame
out = img.resize((IW, IH), Image.LANCZOS)
frame = ImageDraw.Draw(out)
frame.rectangle([0, 0, IW - 1, IH - 1], outline=(24, 18, 10, 255), width=2)
frame.rectangle([2, 2, IW - 3, IH - 3], outline=(160, 120, 48, 190), width=1)
frame.rectangle([5, 5, IW - 6, IH - 6], outline=(96, 70, 28, 110), width=1)
out.save(ROOT / "client" / "assets" / "map" / "minimap.png", optimize=True)
print(f"wrote minimap.png {IW}x{IH}")
