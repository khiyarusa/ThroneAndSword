#!/usr/bin/env python3
"""Original painted map prop sprites (trees, rocks, flowers, reeds, ruins, wildlife).

Layered vector-like painting with PIL at 3x supersample: gradients, canopy/lobe
shading, locked upper-left sunlight, contact shadows, subtle texture. No third-party
art; packed into client/assets/map/props_atlas.png + json.
"""
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "client" / "assets" / "map"
CELL = 128
SS = 3
S = CELL * SS

SHADOW = (8, 20, 14, 90)


def L():
    return Image.new("RGBA", (S, S), (0, 0, 0, 0))


def P(x, y):
    return (x * SS, y * SS)


def ell(d, cx, cy, rx, ry, fill, outline=None, width=0):
    d.ellipse([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], fill=fill, outline=outline, width=int(width * SS))


def poly(d, pts, fill, outline=None, width=0):
    pp = [P(x, y) for x, y in pts]
    d.polygon(pp, fill=fill)
    if outline:
        d.line(pp + [pp[0]], fill=outline, width=int(width * SS), joint="curve")


def line(d, pts, fill, width=2.0):
    d.line([P(x, y) for x, y in pts], fill=fill, width=int(width * SS), joint="curve")


def shadow(base, cx=64, cy=108, rx=30, ry=12, alpha=80):
    l = L()
    d = ImageDraw.Draw(l)
    ell(d, cx, cy, rx, ry, (6, 14, 12, alpha))
    l = l.filter(ImageFilter.GaussianBlur(3.0 * SS))
    base.alpha_composite(l)


def finish(base, name, grain=10):
    small = base.resize((CELL, CELL), Image.LANCZOS)
    # subtle canvas grain
    rnd = random.Random(sum(ord(c) for c in name))
    px = small.load()
    for y in range(CELL):
        for x in range(CELL):
            r, g, b, a = px[x, y]
            if a > 0:
                n = rnd.randint(-grain, grain)
                px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), a)
    return small


def tree_oak():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 106, 32, 12, 95)
    # trunk
    poly(d, [(59, 106), (61, 76), (67, 76), (69, 106)], (72, 48, 28, 255))
    line(d, [(62, 104), (63, 78)], (110, 78, 46, 220), 2.2)
    # canopy clusters back-to-front
    lobes = [
        (40, 66, 22, 18, (30, 66, 38)), (88, 66, 22, 18, (26, 58, 34)),
        (50, 46, 24, 21, (38, 82, 44)), (78, 46, 24, 21, (34, 74, 40)),
        (64, 34, 27, 23, (48, 98, 50)), (64, 56, 30, 25, (42, 88, 46)),
    ]
    for cx, cy, rx, ry, col in lobes:
        ell(d, cx + 2, cy + 3, rx, ry, (14, 34, 22, 150))
        ell(d, cx, cy, rx, ry, (*col, 255))
    # sunlit highlights upper-left + leaf dabs
    for cx, cy, rx, ry in [(52, 40, 10, 8), (34, 56, 8, 6), (70, 30, 12, 8), (48, 58, 10, 7)]:
        ell(d, cx, cy, rx, ry, (96, 138, 66, 125))
    rnd = random.Random(4)
    for _ in range(46):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(4, 26)
        cx = 64 + math.cos(a) * r
        cy = 52 + math.sin(a) * r * 0.8
        ell(d, cx, cy, rnd.uniform(1.6, 3.4), rnd.uniform(1.3, 2.6), (120, 156, 78, rnd.randint(60, 140)) if cy < 55 else (18, 42, 26, rnd.randint(45, 100)))
    return finish(base, "tree_oak", 8)


def tree_pine():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 108, 24, 9, 90)
    poly(d, [(60, 108), (62, 84), (66, 84), (68, 108)], (66, 42, 26, 255))
    tiers = [(62, 72, 26, 22), (64, 54, 31, 22), (60, 38, 30, 20)]
    for cx, top, half, h in tiers:
        for i, (off, col) in enumerate([(4, (18, 46, 32)), (0, (28, 68, 44)), (-5, (48, 96, 58))]):
            pts = [(cx - half + off * 0.4, top + h), (cx, top), (cx + half + off * 0.4, top + h),
                   (cx + half * 0.45 + off * 0.4, top + h - 3), (cx - half * 0.45 + off * 0.4, top + h - 3)]
            poly(d, pts, (*col, 255 if i == 1 else 170))
    for i in range(10):
        y = 42 + i * 5
        x = 62 + math.sin(i * 1.7) * 10
        line(d, [(x, y), (x - 6, y + 6)], (120, 150, 90, 60), 1.4)
    return finish(base, "tree_pine", 8)


def cypress():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 108, 18, 7, 85)
    poly(d, [(61, 108), (62, 92), (66, 92), (67, 108)], (68, 46, 28, 255))
    pts = [(64, 16), (78, 46), (84, 78), (78, 100), (64, 106), (50, 100), (44, 78), (50, 46)]
    poly(d, pts, (22, 52, 38, 255))
    pts_l = [(64, 16), (70, 44), (72, 76), (68, 98), (64, 104), (58, 92), (58, 56)]
    poly(d, pts_l, (34, 74, 48, 210))
    line(d, [(62, 22), (56, 70), (52, 96)], (76, 116, 64, 130), 2.4)
    for i in range(18):
        y = 28 + i * 4.2
        w = 6 + (i / 18) * 10
        line(d, [(64 - w * 0.4, y), (64 - w, y + 5)], (14, 34, 24, 110), 1.2)
        line(d, [(64 + w * 0.4, y), (64 + w, y + 5)], (54, 92, 56, 80), 1.1)
    return finish(base, "cypress", 8)


def palm():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 62, 108, 26, 8, 80)
    trunk = [(58, 108), (60, 88), (62, 68), (66, 68), (66, 90), (66, 108)]
    poly(d, trunk, (96, 66, 36, 255))
    for i in range(7):
        y = 72 + i * 5
        line(d, [(61 + (y - 72) * -0.08, y), (66 + (y - 72) * -0.04, y + 1)], (64, 42, 24, 180), 1.4)
    # fronds
    for ang in [-150, -120, -90, -60, -30, 170, 10]:
        rad = math.radians(ang)
        cx, cy = 64, 64
        pts = []
        for k in range(9):
            t = k / 8.0
            x = cx + math.cos(rad) * 40 * t
            y = cy + math.sin(rad) * 34 * t + 18 * t * t
            pts.append((x, y))
        line(d, pts, (34, 80, 40, 255), 3.0)
        for k in range(1, 8):
            px, py = pts[k]
            dx = math.cos(rad + 1.2) * 6
            dy = math.sin(rad + 1.2) * 6
            line(d, [(px, py), (px + dx, py + dy + 3)], (60, 112, 52, 210), 1.6)
            line(d, [(px, py), (px - dx * 0.8, py - dy * 0.8 + 3)], (26, 62, 36, 200), 1.4)
    ell(d, 63, 64, 4, 3, (110, 74, 36, 255))
    return finish(base, "palm", 8)


def bush():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 104, 30, 10, 80)
    for cx, cy, rx, ry, col in [(46, 90, 18, 14, (34, 70, 40)), (82, 90, 18, 14, (28, 60, 36)), (64, 82, 24, 19, (44, 86, 48))]:
        ell(d, cx + 1, cy + 2, rx, ry, (14, 32, 20, 140))
        ell(d, cx, cy, rx, ry, (*col, 255))
    for cx, cy in [(54, 76), (44, 86), (70, 80)]:
        ell(d, cx, cy, 8, 6, (92, 132, 68, 130))
    rnd = random.Random(9)
    for _ in range(10):
        ell(d, rnd.uniform(42, 86), rnd.uniform(72, 98), 2.2, 2.2, (214, 76, 66, 220) if rnd.random() < 0.5 else (238, 204, 96, 220))
    return finish(base, "bush", 8)


def flowers():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 100, 28, 8, 45)
    rnd = random.Random(12)
    for _ in range(26):
        x = rnd.uniform(38, 90)
        y = rnd.uniform(72, 102)
        line(d, [(x, y), (x + rnd.uniform(-3, 3), y + rnd.uniform(4, 10))], (48, 96, 44, 210), 1.4)
        if rnd.random() < 0.55:
            col = rnd.choice([(226, 92, 86), (240, 196, 86), (205, 142, 220), (242, 232, 214), (228, 116, 52)])
            for k in range(4):
                a = k * math.tau / 4 + 0.4
                ell(d, x + math.cos(a) * 2.6, y + math.sin(a) * 2.0, 2.4, 2.0, (*col, 235))
            ell(d, x, y, 1.7, 1.5, (250, 224, 120, 255))
    return finish(base, "flowers", 6)


def rock(name="rock", scale=1.0, tone=0):
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 104, 26 * scale, 8 * scale, 85)
    cx, cy = 64, 90
    pts = [
        (cx - 26 * scale, cy), (cx - 20 * scale, cy - 20 * scale), (cx - 4 * scale, cy - 30 * scale),
        (cx + 14 * scale, cy - 24 * scale), (cx + 26 * scale, cy - 8 * scale), (cx + 22 * scale, cy + 4 * scale),
        (cx - 18 * scale, cy + 5 * scale),
    ]
    poly(d, pts, (92 + tone, 84 + tone, 72 + tone, 255))
    # lit face
    lit = [(cx - 20 * scale, cy - 12 * scale), (cx - 4 * scale, cy - 29 * scale), (cx + 8 * scale, cy - 22 * scale),
           (cx - 2 * scale, cy - 4 * scale), (cx - 18 * scale, cy + 1 * scale)]
    poly(d, lit, (140 + tone, 128 + tone, 106 + tone, 255))
    # shadow face
    sh = [(cx + 8 * scale, cy - 22 * scale), (cx + 24 * scale, cy - 8 * scale), (cx + 21 * scale, cy + 3 * scale),
          (cx + 2 * scale, cy + 2 * scale)]
    poly(d, sh, (62 + tone, 56 + tone, 48 + tone, 255))
    # cracks & highlights
    line(d, [(cx - 6 * scale, cy - 24 * scale), (cx - 1 * scale, cy - 12 * scale), (cx - 7 * scale, cy - 4 * scale)], (54, 48, 42, 200), 1.4)
    line(d, [(cx - 14 * scale, cy - 14 * scale), (cx - 6 * scale, cy - 20 * scale)], (188, 176, 150, 190), 2.0)
    rnd = random.Random(sum(ord(c) for c in name))
    for _ in range(14):
        px = cx + rnd.uniform(-20, 18) * scale
        py = cy + rnd.uniform(-24, 2) * scale
        ell(d, px, py, rnd.uniform(1, 2.4) * scale, rnd.uniform(0.8, 2) * scale, (128 + tone, 116 + tone, 96 + tone, 90))
    return finish(base, name, 7)


def reeds():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 102, 24, 7, 45)
    rnd = random.Random(15)
    for _ in range(18):
        x = rnd.uniform(44, 86)
        h = rnd.uniform(26, 42)
        bend = rnd.uniform(-6, 6)
        line(d, [(x, 104), (x + bend * 0.4, 104 - h * 0.6), (x + bend, 104 - h)], (86, 120, 62, 220), 2.0)
        if rnd.random() < 0.35:
            ell(d, x + bend, 104 - h - 2, 2.2, 6.0, (118, 76, 42, 235))
    return finish(base, "reeds", 6)


def grass_tuft():
    base = L()
    d = ImageDraw.Draw(base)
    rnd = random.Random(18)
    for _ in range(14):
        x = rnd.uniform(44, 84)
        h = rnd.uniform(10, 22)
        line(d, [(x, 104), (x + rnd.uniform(-6, 6), 104 - h)], (74, 106, 52, 210), 1.8)
        line(d, [(x + 1, 104), (x + rnd.uniform(-4, 8), 104 - h * 0.8)], (116, 140, 74, 150), 1.2)
    return finish(base, "grass_tuft", 5)


def ruins():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 66, 104, 34, 10, 85)
    # plinth
    poly(d, [(28, 98), (64, 88), (102, 98), (66, 110)], (160, 146, 122, 255), outline=(84, 74, 60, 255), width=1.4)
    poly(d, [(28, 98), (64, 88), (64, 96), (30, 104)], (120, 108, 90, 255))
    # broken columns
    for x, top, w in [(42, 62, 10), (62, 48, 11), (82, 70, 9)]:
        poly(d, [(x - w / 2, 94), (x - w / 2 + 1, top), (x + w / 2 - 1, top), (x + w / 2, 94)], (186, 170, 140, 255), outline=(90, 78, 62, 255), width=1.2)
        poly(d, [(x + 1, 93), (x + 1, top + 2), (x + w / 2 - 1, top + 1), (x + w / 2, 93)], (110, 98, 80, 220))
        for gy in range(top + 8, 92, 9):
            line(d, [(x - w / 2 + 1, gy), (x + w / 2 - 1, gy)], (120, 106, 86, 130), 1.1)
        poly(d, [(x - w / 2 - 2, top), (x, top - 4), (x + w / 2 + 2, top), (x + w / 2, top + 3), (x - w / 2, top + 3)], (208, 192, 160, 255), outline=(90, 78, 62, 255), width=1.0)
    line(d, [(28, 68), (46, 60)], (150, 136, 112, 230), 3.0)
    ell(d, 72, 92, 5, 3, (60, 112, 66, 220))
    return finish(base, "ruins", 8)


def tent():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 104, 34, 10, 85)
    poly(d, [(30, 102), (64, 58), (98, 102)], (156, 136, 108, 255), outline=(76, 62, 46, 255), width=1.4)
    poly(d, [(64, 58), (98, 102), (64, 100)], (112, 96, 74, 235))
    poly(d, [(56, 100), (64, 76), (72, 100)], (38, 32, 28, 240))
    line(d, [(64, 58), (64, 40)], (92, 70, 38, 255), 2.0)
    poly(d, [(64, 40), (84, 46), (74, 52), (84, 56), (64, 54)], (156, 34, 40, 240))
    line(d, [(36, 100), (64, 62), (92, 100)], (224, 206, 170, 110), 1.8)
    return finish(base, "tent", 8)


def well():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 104, 28, 9, 85)
    ell(d, 64, 94, 26, 11, (126, 114, 96, 255), outline=(70, 60, 48, 255), width=1.6)
    ell(d, 64, 90, 22, 8, (156, 142, 120, 255))
    ell(d, 64, 90, 15, 5, (28, 54, 66, 255))
    poly(d, [(40, 88), (40, 56), (45, 56), (45, 88)], (96, 68, 40, 255))
    poly(d, [(84, 88), (84, 56), (88, 56), (88, 88)], (82, 58, 34, 255))
    line(d, [(40, 58), (86, 58)], (120, 88, 50, 255), 4.0)
    poly(d, [(32, 62), (64, 42), (96, 62)], (142, 44, 40, 255), outline=(74, 20, 22, 255), width=1.3)
    line(d, [(64, 58), (64, 78)], (190, 170, 130, 220), 1.4)
    poly(d, [(60, 76), (70, 76), (69, 88), (61, 88)], (118, 86, 48, 255), outline=(64, 46, 26, 255), width=1.0)
    return finish(base, "well", 8)


def deer():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 102, 20, 6, 70)
    body = [(48, 86), (56, 78), (78, 78), (86, 86), (80, 96), (56, 96)]
    poly(d, body, (128, 86, 52, 255))
    line(d, [(54, 92), (52, 104)], (92, 60, 36, 255), 2.6)
    line(d, [(60, 94), (61, 104)], (92, 60, 36, 255), 2.4)
    line(d, [(78, 94), (80, 104)], (92, 60, 36, 255), 2.4)
    line(d, [(84, 90), (88, 103)], (92, 60, 36, 255), 2.2)
    poly(d, [(80, 82), (88, 58), (95, 60), (88, 86)], (140, 96, 58, 255))
    ell(d, 93, 58, 7, 5, (150, 104, 64, 255))
    line(d, [(93, 54), (90, 42)], (98, 70, 42, 255), 1.8)
    line(d, [(93, 54), (98, 40)], (98, 70, 42, 255), 1.8)
    line(d, [(90, 44), (85, 40)], (98, 70, 42, 255), 1.4)
    line(d, [(98, 44), (103, 38)], (98, 70, 42, 255), 1.4)
    ell(d, 90, 57, 1.4, 1.4, (20, 14, 10, 255))
    return finish(base, "deer", 6)


SPRITES = {
    "tree_oak": tree_oak,
    "tree_pine": tree_pine,
    "cypress": cypress,
    "palm": palm,
    "bush": bush,
    "flowers": flowers,
    "rock": lambda: rock("rock", 0.85, 0),
    "boulder": lambda: rock("boulder", 1.15, 14),
    "reeds": reeds,
    "grass_tuft": grass_tuft,
    "ruins": ruins,
    "tent": tent,
    "well": well,
    "deer": deer,
}


def main():
    cols = 4
    rows = (len(SPRITES) + cols - 1) // cols
    atlas = Image.new("RGBA", (cols * CELL, rows * CELL), (0, 0, 0, 0))
    meta = {"cell": CELL, "anchor": [64, 108], "sprites": {}}
    for i, (name, fn) in enumerate(SPRITES.items()):
        img = fn()
        cx = (i % cols) * CELL
        cy = (i // cols) * CELL
        atlas.alpha_composite(img, (cx, cy))
        meta["sprites"][name] = [cx, cy, CELL, CELL]
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    atlas.save(OUT_DIR / "props_atlas.png", optimize=True)
    (OUT_DIR / "props_atlas.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"wrote props_atlas.png {atlas.size[0]}x{atlas.size[1]} with {len(SPRITES)} sprites")


if __name__ == "__main__":
    main()
