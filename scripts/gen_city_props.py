#!/usr/bin/env python3
"""Original painted royal city props (trees, gardens, market life, citizens, animals).

Adds dense micro-detail + life to the city scene at one locked sun angle.
Packed into client/assets/city/city_props_atlas.png + json. Original art only.
"""
import json
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_map_props import L, P, ell, poly, line, shadow, finish, CELL  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "client" / "assets" / "city"


def cypress():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 108, 22, 8, 95)
    poly(d, [(61, 108), (62, 94), (66, 94), (67, 108)], (72, 48, 28, 255))
    poly(d, [(64, 10), (80, 44), (86, 80), (79, 102), (64, 108), (49, 102), (42, 80), (48, 44)], (22, 54, 38, 255))
    poly(d, [(64, 10), (71, 44), (73, 78), (69, 100), (64, 106), (57, 92), (58, 54)], (36, 78, 48, 220))
    line(d, [(62, 18), (55, 68), (51, 98)], (82, 124, 68, 140), 2.6)
    for i in range(24):
        y = 24 + i * 3.4
        w = 5 + (i / 24) * 12
        line(d, [(64 - w * 0.35, y), (64 - w, y + 4)], (14, 36, 24, 110), 1.3)
        line(d, [(64 + w * 0.35, y), (64 + w, y + 4)], (58, 98, 58, 80), 1.1)
    return finish(base, "cypress_big", 8)


def tree_round():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 106, 32, 12, 90)
    poly(d, [(59, 107), (61, 76), (68, 76), (70, 107)], (78, 52, 30, 255))
    line(d, [(63, 104), (64, 78)], (118, 84, 48, 220), 2.4)
    for cx, cy, rx, ry, col in [(40, 66, 22, 18, (30, 68, 40)), (88, 66, 22, 18, (26, 60, 36)),
                                 (50, 46, 24, 21, (40, 86, 46)), (78, 46, 24, 21, (36, 78, 42)),
                                 (64, 34, 27, 23, (50, 102, 52)), (64, 56, 30, 25, (44, 90, 48))]:
        ell(d, cx + 2, cy + 3, rx, ry, (14, 34, 22, 150))
        ell(d, cx, cy, rx, ry, (*col, 255))
    for cx, cy, rx, ry in [(52, 40, 11, 8), (34, 56, 8, 6), (70, 30, 12, 8), (48, 58, 10, 7)]:
        ell(d, cx, cy, rx, ry, (104, 148, 72, 130))
    return finish(base, "tree_round", 8)


def flowerbed():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 102, 38, 13, 85)
    # stone planter
    poly(d, [(24, 86), (64, 70), (104, 86), (64, 104)], (160, 148, 126, 255), outline=(86, 76, 60, 255), width=1.5)
    poly(d, [(28, 85), (64, 71), (100, 85), (64, 98)], (70, 48, 34, 255))
    rnd = random.Random(21)
    for _ in range(60):
        t = rnd.random()
        x = 64 + rnd.uniform(-32, 32)
        y = 84 + rnd.uniform(-9, 9) + (abs(x - 64) * 0.18)
        if ((x - 64) / 34) ** 2 + ((y - 84) / 12) ** 2 > 1.0:
            continue
        line(d, [(x, y), (x, y - rnd.uniform(4, 10))], (44, 96, 48, 210), 1.5)
        col = rnd.choice([(230, 86, 78), (244, 196, 78), (214, 140, 226), (248, 234, 214), (236, 118, 58)])
        for k in range(4):
            a = k * math.tau / 4 + rnd.random()
            ell(d, x + math.cos(a) * 2.6, y - 8 + math.sin(a) * 2.0, 2.5, 2.1, (*col, 240))
        ell(d, x, y - 8, 1.7, 1.5, (252, 226, 120, 255))
    return finish(base, "flowerbed", 6)


def bush():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 102, 26, 9, 80)
    for cx, cy, rx, ry, col in [(48, 90, 16, 13, (34, 72, 42)), (80, 90, 16, 13, (28, 62, 38)), (64, 82, 22, 18, (46, 90, 50))]:
        ell(d, cx + 1, cy + 2, rx, ry, (14, 32, 20, 140))
        ell(d, cx, cy, rx, ry, (*col, 255))
    for cx, cy in [(54, 76), (44, 86), (70, 80)]:
        ell(d, cx, cy, 7, 5, (96, 138, 72, 130))
    return finish(base, "bush_big", 8)


def pot_plant():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 104, 18, 6, 80)
    poly(d, [(50, 102), (54, 86), (74, 86), (78, 102)], (156, 92, 62, 255), outline=(84, 46, 30, 255), width=1.4)
    ell(d, 64, 86, 12, 4, (92, 52, 34, 255))
    for ang in [-140, -110, -80, -50, -20]:
        rad = math.radians(ang)
        pts = []
        for k in range(7):
            t = k / 6.0
            pts.append((64 + math.cos(rad) * 28 * t, 84 + math.sin(rad) * 40 * t + 12 * t * t))
        line(d, pts, (40, 90, 46, 255), 2.4)
        for k in range(1, 6):
            px, py = pts[k]
            line(d, [(px, py), (px + math.cos(rad + 1.3) * 6, py + math.sin(rad + 1.3) * 5 + 2)], (68, 120, 58, 210), 1.6)
            line(d, [(px, py), (px - math.cos(rad + 1.3) * 5, py - math.sin(rad + 1.3) * 4 + 2)], (28, 66, 40, 200), 1.4)
    return finish(base, "pot_plant", 7)


def lantern_post():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 106, 12, 5, 80)
    ell(d, 64, 104, 9, 4, (84, 76, 64, 255), outline=(46, 40, 32, 255), width=1.4)
    poly(d, [(61, 104), (61, 52), (67, 52), (67, 104)], (66, 56, 44, 255))
    line(d, [(63, 100), (63, 56)], (118, 100, 74, 200), 1.6)
    poly(d, [(54, 52), (74, 52), (74, 38), (54, 38)], (40, 34, 28, 255), outline=(150, 118, 52, 255), width=2.0)
    ell(d, 64, 45, 6.5, 7.5, (255, 208, 104, 255))
    ell(d, 64, 45, 3.4, 4.2, (255, 244, 190, 255))
    poly(d, [(52, 38), (64, 28), (76, 38)], (150, 118, 52, 255), outline=(80, 60, 24, 255), width=1.2)
    return finish(base, "lantern_post", 6)


def market_stall():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 104, 42, 12, 90)
    # counter
    poly(d, [(24, 96), (64, 82), (104, 96), (64, 110)], (120, 88, 54, 255), outline=(62, 44, 26, 255), width=1.4)
    poly(d, [(28, 82), (64, 70), (100, 82), (64, 94)], (154, 116, 72, 255), outline=(62, 44, 26, 255), width=1.4)
    # goods: fruit piles, rugs
    rnd = random.Random(5)
    for _ in range(20):
        x = rnd.uniform(40, 88)
        y = rnd.uniform(76, 88) + (abs(x - 64) * 0.16)
        ell(d, x, y, 2.6, 2.2, rnd.choice([(220, 84, 52, 255), (240, 190, 62, 255), (156, 62, 128, 255), (98, 142, 60, 255)]))
    # poles + striped awning
    for px in (30, 98):
        line(d, [(px, 94), (px, 50)], (92, 64, 36, 255), 3.2)
    top = [(22, 56), (64, 36), (106, 56), (98, 66), (64, 48), (30, 66)]
    poly(d, top, (156, 34, 42, 255), outline=(74, 18, 22, 255), width=1.5)
    for i in range(5):
        t = i / 4.0
        x0 = 26 + t * 76
        x1 = 30 + t * 68
        line(d, [(64 + (x0 - 64) * 0.72, 48), (x1, 64)], (232, 198, 112, 235), 3.0)
    # gold fringe
    for i in range(9):
        t = i / 8.0
        x = 30 + t * 68
        y = 66 - abs(t - 0.5) * 26
        ell(d, x, y + 2, 2.2, 2.2, (226, 190, 86, 255))
    return finish(base, "market_stall", 8)


def rug():
    base = L()
    d = ImageDraw.Draw(base)
    pts = [(26, 78), (64, 64), (102, 78), (64, 92)]
    poly(d, pts, (132, 28, 36, 255), outline=(70, 14, 20, 255), width=1.5)
    inner = [(36, 78), (64, 68), (92, 78), (64, 88)]
    poly(d, inner, (42, 72, 92, 255), outline=(216, 176, 80, 255), width=1.6)
    for i in range(4):
        x = 44 + i * 13
        poly(d, [(x, 78 - abs(i - 1.5) * 2.0), (64, 79), (x, 78 + abs(i - 1.5) * 2.0), (64, 77)], (222, 184, 86, 220))
    return finish(base, "rug", 6)


def barrels():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 102, 26, 8, 85)
    for cx, cy, s in [(48, 90, 1.0), (76, 94, 0.85), (62, 78, 0.8)]:
        ell(d, cx, cy + 6 * s, 12 * s, 5 * s, (62, 42, 24, 255))
        d.rectangle([P(cx - 12 * s, cy - 12 * s), P(cx + 12 * s, cy + 6 * s)], fill=(128, 86, 50, 255))
        ell(d, cx, cy - 12 * s, 12 * s, 5 * s, (162, 116, 72, 255), outline=(70, 46, 26, 255), width=1.3)
        line(d, [(cx - 12 * s, cy - 6 * s), (cx + 12 * s, cy - 6 * s)], (70, 58, 44, 255), 2.0)
        line(d, [(cx - 12 * s, cy + 2 * s), (cx + 12 * s, cy + 2 * s)], (70, 58, 44, 255), 2.0)
        line(d, [(cx - 6 * s, cy - 11 * s), (cx - 6 * s, cy + 4 * s)], (190, 142, 88, 130), 1.6)
    return finish(base, "barrels", 7)


def crates():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 102, 24, 8, 85)
    for cx, cy, s in [(48, 92, 1.0), (76, 96, 0.9), (62, 80, 0.85)]:
        poly(d, [(cx - 12 * s, cy + 4 * s), (cx, cy + 10 * s), (cx + 12 * s, cy + 4 * s), (cx, cy - 2 * s)], (146, 104, 58, 255), outline=(66, 44, 24, 255), width=1.3)
        poly(d, [(cx - 12 * s, cy + 4 * s), (cx - 12 * s, cy - 6 * s), (cx, cy - 12 * s), (cx, cy - 2 * s)], (112, 78, 42, 255), outline=(66, 44, 24, 255), width=1.1)
        poly(d, [(cx + 12 * s, cy + 4 * s), (cx + 12 * s, cy - 6 * s), (cx, cy - 12 * s), (cx, cy - 2 * s)], (168, 124, 72, 255), outline=(66, 44, 24, 255), width=1.1)
        line(d, [(cx - 10 * s, cy - 4 * s), (cx + 8 * s, cy - 10 * s)], (204, 164, 104, 170), 1.4)
    return finish(base, "crates", 7)


def sacks():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 102, 26, 8, 80)
    for cx, cy, s in [(50, 92, 1.0), (76, 94, 0.9), (63, 82, 0.8)]:
        ell(d, cx, cy - 4 * s, 11 * s, 13 * s, (192, 162, 112, 255), outline=(104, 82, 52, 255), width=1.3)
        ell(d, cx - 3 * s, cy - 9 * s, 5 * s, 6 * s, (222, 196, 146, 150))
        poly(d, [(cx - 4 * s, cy - 16 * s), (cx + 4 * s, cy - 16 * s), (cx + 6 * s, cy - 11 * s), (cx - 6 * s, cy - 11 * s)], (156, 128, 84, 255), outline=(84, 64, 40, 255), width=1.2)
        line(d, [(cx - 5 * s, cy - 13 * s), (cx + 5 * s, cy - 13 * s)], (110, 84, 48, 255), 2.0)
    return finish(base, "sacks", 7)


def cart():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 66, 102, 38, 10, 90)
    poly(d, [(28, 88), (38, 66), (90, 66), (100, 88), (64, 100)], (140, 98, 54, 255), outline=(62, 42, 24, 255), width=1.5)
    poly(d, [(34, 82), (42, 68), (88, 68), (94, 82)], (120, 82, 44, 230))
    for cx in (44, 84):
        ell(d, cx, 96, 12, 12, (78, 56, 34, 255), outline=(40, 28, 18, 255), width=2.0)
        ell(d, cx, 96, 6, 6, (156, 116, 66, 255))
        for k in range(4):
            a = k * math.pi / 4
            line(d, [(cx - math.cos(a) * 11, 96 - math.sin(a) * 11), (cx + math.cos(a) * 11, 96 + math.sin(a) * 11)], (88, 62, 36, 230), 1.4)
    # load
    ell(d, 52, 68, 12, 8, (182, 150, 102, 255), outline=(96, 74, 44, 255), width=1.2)
    ell(d, 74, 68, 11, 7, (160, 128, 86, 255), outline=(90, 68, 40, 255), width=1.2)
    line(d, [(92, 74), (112, 92)], (96, 68, 38, 255), 3.0)
    return finish(base, "cart", 8)


def citizen(name="citizen_a", robe=(74, 106, 138), sash=(156, 34, 40), accent=(220, 186, 90)):
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 100, 14, 6, 80)
    # long modest robe
    poly(d, [(52, 100), (55, 70), (59, 58), (69, 58), (73, 70), (76, 100)], (*robe, 255), outline=(28, 30, 38, 255), width=1.3)
    poly(d, [(55, 70), (59, 58), (64, 62), (62, 100), (55, 100)], tuple(min(255, v + 28) for v in robe) + (180,))
    # sash / belt
    line(d, [(55, 76), (73, 76)], (*sash, 240), 3.0)
    line(d, [(67, 76), (69, 98)], (*sash, 220), 2.2)
    # arms
    line(d, [(56, 66), (48, 78), (50, 86)], (*robe, 255), 3.6)
    line(d, [(72, 66), (80, 78), (78, 86)], tuple(min(255, v + 16) for v in robe) + (255,), 3.2)
    ell(d, 50, 86, 3.0, 3.0, (176, 124, 86, 255))
    ell(d, 78, 86, 3.0, 3.0, (166, 114, 78, 255))
    # head + headwear (Persian cap/turban)
    ell(d, 64, 50, 9.0, 10.0, (190, 140, 100, 255), outline=(92, 62, 42, 255), width=1.2)
    ell(d, 61, 49, 5.5, 6.5, (218, 168, 124, 130))
    poly(d, [(53, 44), (57, 34), (71, 34), (75, 44), (64, 40)], (*accent, 255), outline=(84, 60, 20, 255), width=1.2)
    line(d, [(55, 43), (73, 43)], (86, 58, 24, 230), 1.6)
    ell(d, 64, 40, 2.4, 2.4, (60, 132, 136, 255))
    # short beard hint
    poly(d, [(57, 55), (64, 63), (71, 55), (69, 60), (64, 64), (59, 60)], (40, 30, 24, 230))
    return finish(base, name, 6)


def soldier():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 100, 16, 6, 85)
    # legs + boots
    poly(d, [(56, 100), (57, 82), (63, 82), (63, 100)], (70, 54, 42, 255))
    poly(d, [(65, 100), (65, 82), (71, 82), (72, 100)], (82, 64, 50, 255))
    # lamellar cuirass
    poly(d, [(52, 84), (55, 62), (59, 54), (69, 54), (73, 62), (76, 84), (64, 90)], (128, 106, 66, 255), outline=(52, 42, 26, 255), width=1.4)
    for gy in range(62, 84, 7):
        line(d, [(55, gy), (73, gy)], (72, 58, 34, 210), 1.6)
        ell(d, 64, gy + 3, 1.6, 1.6, (212, 180, 88, 230))
    line(d, [(52, 64), (47, 78)], (96, 24, 30, 255), 5.0)
    line(d, [(75, 62), (82, 74), (80, 84)], (118, 106, 66, 255), 3.4)
    # round shield on back/side
    ell(d, 46, 78, 11, 12, (142, 34, 40, 255), outline=(212, 176, 84, 255), width=2.0)
    ell(d, 46, 78, 4.0, 4.0, (216, 180, 88, 255))
    # spear
    line(d, [(84, 98), (88, 34)], (132, 102, 54, 255), 2.2)
    poly(d, [(88, 34), (92, 22), (90, 36)], (210, 214, 220, 255), outline=(96, 100, 110, 255), width=1.0)
    # helmeted head
    ell(d, 64, 48, 9.0, 9.5, (170, 120, 84, 255), outline=(78, 52, 34, 255), width=1.2)
    poly(d, [(54, 46), (56, 34), (64, 30), (72, 34), (74, 46), (64, 42)], (112, 116, 124, 255), outline=(214, 180, 84, 255), width=1.6)
    line(d, [(64, 34), (64, 56)], (196, 162, 78, 255), 2.0)
    poly(d, [(60, 55), (64, 70), (68, 55), (66, 60), (64, 62), (62, 60)], (34, 26, 22, 240))
    return finish(base, "soldier", 6)


def horse(name="horse", coat=(116, 76, 46), mane=(42, 28, 20), saddle=(142, 32, 40)):
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 102, 28, 8, 85)
    # body
    ell(d, 62, 82, 26, 14, (*coat, 255), outline=(46, 30, 20, 255), width=1.4)
    # neck + head
    poly(d, [(78, 78), (90, 52), (98, 56), (88, 86)], (*coat, 255), outline=(46, 30, 20, 255), width=1.3)
    ell(d, 95, 52, 8, 11, (*coat, 255), outline=(46, 30, 20, 255), width=1.2)
    poly(d, [(91, 42), (93, 32), (96, 43)], (60, 40, 28, 255))
    poly(d, [(98, 43), (102, 34), (102, 46)], (60, 40, 28, 255))
    ell(d, 98, 49, 1.5, 1.5, (16, 12, 10, 255))
    # mane
    line(d, [(82, 76), (90, 52), (96, 44)], (*mane, 255), 4.0)
    # legs
    for lx, tilt in [(44, -2), (52, 2), (72, -2), (80, 2)]:
        line(d, [(lx, 92), (lx + tilt, 104)], tuple(max(0, v - 26) for v in coat) + (255,), 4.0)
    ell(d, 44 + 0, 104, 3.4, 2.2, (34, 24, 18, 255))
    ell(d, 52 + 2, 104, 3.4, 2.2, (34, 24, 18, 255))
    ell(d, 72 - 2, 104, 3.4, 2.2, (34, 24, 18, 255))
    ell(d, 80 + 2, 104, 3.4, 2.2, (34, 24, 18, 255))
    # saddle + blanket
    poly(d, [(48, 72), (66, 68), (76, 74), (66, 82), (46, 80)], (*saddle, 255), outline=(212, 176, 84, 255), width=1.8)
    line(d, [(46, 80), (42, 88)], (212, 176, 84, 230), 2.0)
    # tail
    line(d, [(38, 78), (28, 88), (26, 98)], (*mane, 255), 3.6)
    return finish(base, name, 7)


def camel():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 102, 30, 9, 85)
    ell(d, 60, 80, 26, 15, (186, 148, 94, 255), outline=(88, 64, 36, 255), width=1.4)
    # hump
    ell(d, 58, 64, 13, 12, (178, 140, 88, 255), outline=(88, 64, 36, 255), width=1.3)
    # load bundle
    poly(d, [(48, 60), (66, 56), (72, 66), (54, 72)], (156, 34, 40, 255), outline=(212, 176, 84, 255), width=1.6)
    line(d, [(56, 60), (68, 62)], (222, 190, 102, 230), 1.8)
    # neck + head
    poly(d, [(80, 78), (92, 48), (100, 52), (90, 86)], (190, 152, 98, 255), outline=(88, 64, 36, 255), width=1.3)
    ell(d, 96, 46, 9, 7, (194, 156, 102, 255), outline=(88, 64, 36, 255), width=1.2)
    poly(d, [(92, 40), (94, 30), (97, 41)], (112, 80, 46, 255))
    ell(d, 99, 45, 1.5, 1.5, (18, 12, 8, 255))
    # legs
    for lx in (40, 50, 68, 78):
        line(d, [(lx, 88), (lx + 1, 105)], (148, 114, 70, 255), 3.8)
        ell(d, lx + 1, 105, 4.4, 2.6, (96, 70, 40, 255))
    line(d, [(34, 76), (28, 90)], (112, 80, 46, 255), 3.0)
    return finish(base, "camel", 7)


def statue():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 104, 26, 9, 90)
    # pedestal
    poly(d, [(40, 96), (64, 84), (88, 96), (64, 108)], (170, 158, 138, 255), outline=(76, 68, 56, 255), width=1.5)
    poly(d, [(46, 94), (46, 82), (64, 74), (82, 82), (82, 94), (64, 102)], (204, 190, 164, 255), outline=(92, 84, 68, 255), width=1.4)
    # royal lion-like guardian silhouette (abstract heraldic beast on plinth)
    poly(d, [(52, 78), (56, 58), (66, 52), (78, 58), (80, 72), (72, 78), (70, 62), (58, 66), (58, 78)], (198, 168, 82, 255), outline=(92, 68, 20, 255), width=1.5)
    ell(d, 74, 56, 8, 7, (212, 182, 94, 255), outline=(92, 68, 20, 255), width=1.4)
    ell(d, 76, 55, 1.5, 1.5, (30, 22, 10, 255))
    line(d, [(56, 52), (52, 42)], (212, 182, 94, 255), 2.6)
    line(d, [(64, 48), (64, 36)], (212, 182, 94, 255), 2.6)
    ell(d, 64, 34, 3.2, 3.2, (54, 140, 144, 255), outline=(212, 182, 94, 255), width=1.4)
    return finish(base, "statue", 7)


def banner_pole():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 104, 12, 5, 80)
    line(d, [(64, 104), (64, 30)], (126, 96, 52, 255), 3.4)
    ell(d, 64, 28, 4.0, 4.0, (224, 188, 86, 255), outline=(102, 74, 24, 255), width=1.2)
    poly(d, [(64, 34), (94, 40), (88, 54), (94, 68), (64, 62), (58, 48)], (156, 34, 40, 255), outline=(212, 176, 84, 255), width=1.8)
    ell(d, 76, 50, 5.0, 5.0, (224, 188, 86, 235))
    return finish(base, "banner_pole", 6)


def haystack():
    base = L()
    d = ImageDraw.Draw(base)
    shadow(base, 64, 102, 28, 9, 85)
    ell(d, 64, 88, 26, 18, (178, 140, 68, 255), outline=(92, 68, 26, 255), width=1.4)
    ell(d, 58, 78, 18, 12, (204, 164, 82, 200))
    rnd = random.Random(33)
    for _ in range(40):
        x = rnd.uniform(40, 88)
        y = rnd.uniform(72, 100)
        if ((x - 64) / 26) ** 2 + ((y - 88) / 18) ** 2 > 1:
            continue
        line(d, [(x, y), (x + rnd.uniform(-6, 6), y + rnd.uniform(4, 9))], (128, 94, 40, 140), 1.4)
    return finish(base, "haystack", 7)


SPRITES = {
    "cypress_big": cypress,
    "tree_round": tree_round,
    "flowerbed": flowerbed,
    "bush_big": bush,
    "pot_plant": pot_plant,
    "lantern_post": lantern_post,
    "market_stall": market_stall,
    "rug": rug,
    "barrels": barrels,
    "crates": crates,
    "sacks": sacks,
    "cart": cart,
    "citizen_a": lambda: citizen("citizen_a", (62, 98, 132), (156, 34, 40)),
    "citizen_b": lambda: citizen("citizen_b", (98, 76, 118), (214, 178, 84), (54, 132, 136)),
    "citizen_c": lambda: citizen("citizen_c", (128, 102, 58), (58, 104, 76), (156, 34, 40)),
    "soldier": soldier,
    "horse": horse,
    "camel": camel,
    "statue": statue,
    "banner_pole": banner_pole,
    "haystack": haystack,
}


def main():
    cols = 5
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
    atlas.save(OUT_DIR / "city_props_atlas.png", optimize=True)
    (OUT_DIR / "city_props_atlas.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"wrote city_props_atlas.png {atlas.size[0]}x{atlas.size[1]} with {len(SPRITES)} sprites")


if __name__ == "__main__":
    main()
