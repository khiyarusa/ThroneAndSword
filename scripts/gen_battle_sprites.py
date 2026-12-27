#!/usr/bin/env python3
"""Original painted battle sprites for the living world map (weak-phone atlas).

Generates a single 2048x768 RGBA atlas of original royal Persian soldiers
(infantry, archer, cavalry), barbarian raiders, banners, and battle FX
(gold command ring, skill burst, glow, dust, spark, arrow, slash, medallion
frame, scorched ground). 100% original project-owned art, no third-party assets.

The renderer draws these as batched atlas regions so an active battle stays
well under the <= 150 draw-call weak-phone gate while looking richer than
vector primitives.

Usage: scripts/gen_battle_sprites.py [out_dir]
Requires Pillow + numpy (build-time only).
"""
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "client" / "assets" / "map"
OUT_DIR.mkdir(parents=True, exist_ok=True)

CELL = 256
SS = 2
S = CELL * SS  # 512 working canvas
COLS = 8
ROWS = 3

GOLD = (214, 174, 86, 255)
GOLD_HI = (250, 228, 150, 255)
GOLD_DK = (112, 80, 28, 255)
CRIMSON = (144, 30, 38, 255)
CRIMSON_DK = (84, 14, 22, 255)
STEEL = (150, 154, 162, 255)
STEEL_DK = (72, 76, 86, 255)
SKIN = (206, 158, 116, 255)
SKIN_DK = (146, 98, 68, 255)
HAIR = (42, 28, 20, 255)


def L():
    return Image.new("RGBA", (S, S), (0, 0, 0, 0))


def P(x, y):
    return (x * SS, y * SS)


def ell(d, cx, cy, rx, ry, fill, outline=None, width=0):
    d.ellipse([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], fill=fill, outline=outline, width=max(1, int(width * SS)))


def poly(d, pts, fill, outline=None, width=0):
    pp = [P(x, y) for x, y in pts]
    d.polygon(pp, fill=fill)
    if outline:
        d.line(pp + [pp[0]], fill=outline, width=max(1, int(width * SS)), joint="curve")


def line(d, pts, fill, width=2.0, cap=False):
    d.line([P(x, y) for x, y in pts], fill=fill, width=max(1, int(width * SS)), joint="curve")
    if cap:
        for x, y in (pts[0], pts[-1]):
            ell(d, x, y, width * 0.5, width * 0.5, fill)


def arc(d, cx, cy, rx, ry, a0, a1, fill, width=2.0):
    d.arc([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], a0, a1, fill=fill, width=max(1, int(width * SS)))


def comp(base, layer_img, blur=0.0, alpha=1.0):
    if blur > 0:
        layer_img = layer_img.filter(ImageFilter.GaussianBlur(blur * SS))
    if alpha < 1.0:
        a = layer_img.getchannel("A").point(lambda v: int(v * alpha))
        layer_img.putalpha(a)
    base.alpha_composite(layer_img)


def soft_ell(base, cx, cy, rx, ry, color, blur=4.0):
    l = L()
    d = ImageDraw.Draw(l)
    ell(d, cx, cy, rx, ry, color)
    comp(base, l, blur=blur)


def shadow(base, cx=128, cy=236, rx=58, ry=17, alpha=120):
    soft_ell(base, cx, cy, rx, ry, (4, 8, 10, alpha), blur=3.0)


def grain(img, name, amount=6):
    w, h = img.size
    rnd = random.Random(sum(ord(c) for c in name))
    arr = np.asarray(img, dtype=np.int16)
    noise = np.array([[rnd.randint(-amount, amount) for _ in range(w)] for _ in range(h)], dtype=np.int16)
    mask = (arr[..., 3] > 8)
    for ch in range(3):
        arr[..., ch] = np.where(mask, np.clip(arr[..., ch] + noise, 0, 255), arr[..., ch])
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def rim_light(base, pts, color=(255, 224, 158, 110), width=3.0):
    l = L()
    d = ImageDraw.Draw(l)
    line(d, pts, color, width, cap=True)
    comp(base, l, blur=0.8)


# ---------------------------------------------------------------------------
# Troops
# ---------------------------------------------------------------------------

def soldier_base(base, kind, barb=False, cav=False):
    """Painted royal/barbarian figure facing right; legs, cloak, armour, arms, head."""
    d = ImageDraw.Draw(base)
    if cav:
        # ---- war horse ----
        body_col = (92, 60, 38, 255)
        body_hi = (140, 96, 58, 255)
        body_dk = (50, 32, 22, 255)
        soft_ell(base, 128, 232, 92, 20, (4, 8, 10, 130), blur=3.0)
        # tail
        l = L()
        dt = ImageDraw.Draw(l)
        for i, dy in enumerate((-6, 2, 10)):
            line(dt, [(36, 166 + dy), (16 - i * 3, 198 + dy), (10, 226)], body_dk, 5.0, cap=True)
        comp(base, l, blur=0.6)
        # legs
        for lx, ang in ((84, -14), (102, 8), (158, -10), (176, 12)):
            line(d, [(lx, 180), (lx + ang * 0.6, 206), (lx + ang, 232)], body_dk if lx < 120 else body_col, 11.0, cap=True)
            ell(d, lx + ang, 234, 7, 4, (28, 20, 16, 255))
        # barrel
        ell(d, 128, 172, 66, 32, body_dk)
        ell(d, 126, 168, 64, 28, body_col)
        ell(d, 120, 158, 48, 14, body_hi)
        # neck + head
        poly(d, [(172, 156), (196, 136), (212, 146), (198, 172)], body_col)
        ell(d, 208, 142, 18, 13, body_col)
        poly(d, [(204, 134), (214, 132), (222, 150), (210, 156)], body_dk)
        ell(d, 204, 138, 3, 2, (16, 12, 10, 255))
        line(d, [(210, 130), (208, 116)], body_dk, 3.0, cap=True)
        # mane
        l = L()
        dm = ImageDraw.Draw(l)
        for i in range(6):
            line(dm, [(174 - i * 4, 150 - i * 2), (166 - i * 5, 166 - i * 2)], (34, 22, 16, 255), 5.0, cap=True)
        comp(base, l, blur=0.4)
        # royal caparison with gold trim + crimson cloth
        cap = [(74, 178), (178, 178), (184, 214), (168, 224), (160, 208), (120, 208), (110, 226), (84, 220)]
        poly(d, cap, CRIMSON if not barb else (60, 44, 28, 255), outline=GOLD if not barb else (92, 70, 40, 255), width=2.5)
        for i in range(5):
            x = 88 + i * 19
            line(d, [(x, 186), (x, 208)], (255, 220, 140, 80) if not barb else (30, 20, 12, 90), 2.0)
        # saddle
        ell(d, 122, 152, 34, 12, (60, 34, 20, 255))
        ell(d, 122, 148, 30, 9, (150, 36, 42, 255) if not barb else (72, 52, 34, 255))
        line(d, [(94, 150), (150, 150)], GOLD if not barb else (110, 84, 50, 255), 2.4)
        base_y = 138
    else:
        shadow(base)
        base_y = 0

    # ---- legs (standing figures) ----
    if not cav:
        stride = 10
        for i, (hx, ax, fw, col) in enumerate(((-14, -18, 12, (58, 44, 34, 255)), (14, 20, 14, (72, 54, 40, 255)))):
            line(d, [(128 + hx * 0.5, 176), (128 + ax * 0.6, 206), (128 + ax, 232)], col, 13.0, cap=True)
            # boot + gold greave
            line(d, [(128 + ax * 0.7, 212), (128 + ax, 232)], (34, 26, 22, 255), 13.0, cap=True)
            ell(d, 128 + ax + 5, 234, 12, 5, (26, 20, 16, 255))
            if not barb:
                line(d, [(128 + ax * 0.56, 206), (128 + ax * 0.9, 228)], GOLD_DK, 2.2)
        # crimson / fur skirt
        if barb:
            for k in range(7):
                x = 92 + k * 12
                poly(d, [(x, 190), (x + 10, 190), (x + 8 + (k % 2) * 3, 220), (x + 2, 214)], (74, 54, 34, 255))
            line(d, [(90, 190), (166, 190)], (52, 38, 24, 255), 4.0)
        else:
            poly(d, [(90, 186), (166, 186), (174, 216), (156, 222), (146, 204), (128, 224), (110, 204), (100, 222), (82, 216)], CRIMSON_DK)
            line(d, [(92, 190), (164, 190)], GOLD_DK, 2.6)
            for x in (106, 128, 150):
                ell(d, x, 208, 3, 3, GOLD)

    # ---- cloak behind ----
    l = L()
    dc = ImageDraw.Draw(l)
    if barb:
        # shaggy fur mantle
        rnd = random.Random(11 if not cav else 13)
        for i in range(26):
            px = rnd.uniform(62 + (30 if cav else 0), 172)
            py = rnd.uniform(112 + base_y * 0.4, 182 + base_y * 0.2)
            line(dc, [(px, py), (px - rnd.uniform(6, 14), py + rnd.uniform(8, 18))], (58 + i % 3 * 10, 42 + i % 4 * 6, 26, 230), 4.0, cap=True)
    else:
        # wind-blown royal cloak
        for off, shade in ((0, CRIMSON_DK), (9, CRIMSON)):
            pts = [(84 + off * 0.3, 104 + base_y), (52 + off, 144 + base_y), (38 + off, 206 + base_y), (58 + off, 200 + base_y),
                   (64 + off, 224 + base_y), (88 + off * 0.5, 190 + base_y), (100, 132 + base_y)]
            poly(dc, pts, shade)
        # folds + gold hem
        for off in (0, 6, 12):
            line(dc, [(72 + off, 132 + base_y), (54 + off, 190 + base_y), (60 + off, 212 + base_y)], (196, 64, 64, 120), 3.0)
        line(dc, [(38, 206 + base_y), (58, 200 + base_y), (64, 224 + base_y)], GOLD, 2.6)
    comp(base, l, blur=0.5)
    d = ImageDraw.Draw(base)

    # ---- torso / armour ----
    if cav:
        torso_y = 0
    else:
        torso_y = 0
    if barb:
        # bare muscular arm + leather harness
        body = [(98, 112 + base_y), (160, 112 + base_y), (168, 160 + base_y), (152, 184 + base_y), (104, 184 + base_y), (88, 160 + base_y)]
        poly(d, body, (96, 66, 42, 255))
        poly(d, [(104, 118 + base_y), (126, 114 + base_y), (130, 176 + base_y), (104, 174 + base_y)], (120, 82, 52, 255))
        line(d, [(160, 116 + base_y), (98, 176 + base_y)], (54, 36, 22, 255), 6.0)
        ell(d, 130, 148 + base_y, 9, 9, (128, 122, 116, 255))
        ell(d, 127, 145 + base_y, 4, 4, (210, 206, 190, 255))
        # war paint stripes
        line(d, [(106, 132 + base_y), (150, 132 + base_y)], (150, 34, 30, 180), 3.4)
        line(d, [(110, 144 + base_y), (142, 144 + base_y)], (150, 34, 30, 160), 2.4)
    else:
        # under-tunic shoulders
        body = [(94, 114 + base_y), (164, 114 + base_y), (172, 158 + base_y), (154, 182 + base_y), (102, 182 + base_y), (84, 158 + base_y)]
        poly(d, body, (54, 44, 40, 255))
        # lamellar rows clipped to torso polygon
        mask = Image.new("L", (S, S), 0)
        ImageDraw.Draw(mask).polygon([P(x, y) for x, y in body], fill=255)
        la = L()
        dl = ImageDraw.Draw(la)
        for r in range(5):
            y = 120 + r * 12 + base_y
            off = 7 if r % 2 else 0
            for k in range(-1, 8):
                x = 96 + k * 15 + off
                pts = [(x, y), (x + 14, y), (x + 12, y + 11), (x + 7, y + 14), (x + 2, y + 11)]
                tone = 1.0 + 0.10 * math.sin(k * 1.7 + r)
                col = (int(164 * tone), int(142 * tone), int(102 * tone), 255)
                poly(dl, pts, col)
                dl.line([P(x + 1, y + 1), P(x + 13, y + 1)], fill=(232, 206, 140, 150), width=max(1, int(1.3 * SS)))
                ell(dl, x + 7, y + 6, 1.5, 1.5, GOLD)
        aa = np.asarray(la, dtype=np.float32).copy()
        aa[..., 3] *= np.asarray(mask, dtype=np.float32) / 255.0
        la = Image.fromarray(aa.astype(np.uint8), "RGBA")
        comp(base, la, blur=0.25)
        d = ImageDraw.Draw(base)
        # gold placket + belt
        line(d, [(128, 120 + base_y), (128, 180 + base_y)], GOLD_DK, 5.0)
        ell(d, 128, 148 + base_y, 7, 7, GOLD)
        ell(d, 128, 148 + base_y, 3, 3, (150, 34, 40, 255))
        line(d, [(98, 168 + base_y), (160, 168 + base_y)], GOLD_DK, 4.0)
        # pauldrons
        for sx, col in ((92, STEEL_DK), (164, STEEL)):
            ell(d, sx, 118 + base_y, 17, 12, col)
            ell(d, sx - 2 if sx < 128 else sx + 2, 115 + base_y, 12, 7, STEEL)
            arc(d, sx, 118 + base_y, 16, 11, 200, 340, GOLD, 2.4)
            ell(d, sx, 120 + base_y, 3, 3, GOLD)
        # light sweep upper-left
        soft_ell(base, 110, 128 + base_y, 22, 16, (255, 224, 168, 40), blur=5.0)

    # ---- shield (front arm, left of chest) ----
    if barb:
        sh = (158, 146 + base_y)
        ell(d, sh[0], sh[1], 26, 31, (64, 44, 26, 255))
        ell(d, sh[0] - 1, sh[1] - 2, 23, 28, (104, 74, 42, 255))
        for k in range(4):
            line(d, [(sh[0] - 18, sh[1] - 18 + k * 12), (sh[0] + 18, sh[1] - 16 + k * 12)], (64, 44, 26, 170), 2.0)
        arc(d, sh[0], sh[1], 25, 30, 0, 360, (150, 120, 70, 255), 3.0)
        ell(d, sh[0], sh[1], 7, 8, (146, 140, 130, 255))
    else:
        sh = (162, 150 + base_y)
        ell(d, sh[0] + 2, sh[1] + 3, 27, 32, (0, 0, 0, 70))
        ell(d, sh[0], sh[1], 26, 31, GOLD_DK)
        ell(d, sh[0], sh[1], 23, 28, GOLD)
        ell(d, sh[0], sh[1], 19, 24, CRIMSON)
        ell(d, sh[0] - 1, sh[1] - 1, 17, 22, (162, 38, 44, 255))
        # sun emblem
        for k in range(8):
            a = k * math.tau / 8.0
            line(d, [(sh[0], sh[1]), (sh[0] + math.cos(a) * 11, sh[1] + math.sin(a) * 13)], GOLD_HI, 2.2)
        ell(d, sh[0], sh[1], 5, 6, GOLD_HI)
        arc(d, sh[0], sh[1], 22, 27, 200, 320, (255, 240, 190, 190), 2.2)

    # ---- head ----
    hx, hy = 126, 74 + base_y * 0.6
    neck = [(118, 96 + base_y), (138, 96 + base_y), (140, 112 + base_y), (116, 112 + base_y)]
    poly(d, neck, SKIN_DK if not barb else (116, 78, 52, 255))
    # hair/beard mass behind
    ell(d, hx, hy + 2, 20, 22, HAIR if not barb else (58, 40, 28, 255))
    # face plane
    ell(d, hx + 2, hy, 16, 18, SKIN if not barb else (148, 104, 70, 255))
    ell(d, hx - 3, hy - 3, 10, 10, (232, 190, 146, 255) if not barb else (172, 124, 84, 255))
    # cheek/nose shading
    soft_ell(base, hx + 8, hy + 3, 6, 9, (120, 78, 54, 90), blur=1.2)
    d = ImageDraw.Draw(base)
    line(d, [(hx + 6, hy - 2), (hx + 10, hy + 4)], (120, 80, 56, 210), 2.2)
    # beard (layered strands)
    rnd = random.Random(7 if not barb else 9)
    for k in range(13):
        bx = hx - 11 + k * 2.0
        line(d, [(bx, hy + 7), (bx + rnd.uniform(-2, 2), hy + 20 + rnd.uniform(0, 4))], HAIR if not barb else (46, 32, 22, 255), 2.0, cap=True)
    ell(d, hx + 2, hy + 13, 12, 9, (32, 22, 16, 235) if not barb else (46, 32, 22, 235))
    # brows + eyes + nose
    line(d, [(hx - 6, hy - 7), (hx + 8, hy - 8)], HAIR, 2.6)
    ell(d, hx + 1, hy - 3, 2.6, 1.8, (250, 244, 228, 255))
    ell(d, hx + 6, hy - 3, 2.4, 1.8, (250, 244, 228, 255))
    ell(d, hx + 2, hy - 3, 1.2, 1.4, (26, 18, 14, 255))
    ell(d, hx + 7, hy - 3, 1.2, 1.4, (26, 18, 14, 255))
    line(d, [(hx - 1, hy + 1), (hx + 10, hy + 1)], (92, 58, 40, 230), 1.6)
    # helmet / turban
    if barb:
        # spiked iron helm + horns
        poly(d, [(hx - 18, hy - 6), (hx - 16, hy - 24), (hx + 2, hy - 34), (hx + 19, hy - 22), (hx + 20, hy - 6), (hx + 10, hy - 14), (hx - 8, hy - 14)], (70, 66, 66, 255), outline=(38, 36, 36, 255), width=2.0)
        for sx in (-1, 1):
            base_hx = hx + sx * 17
            pts = [(base_hx, hy - 14), (base_hx + sx * 15, hy - 26), (base_hx + sx * 22, hy - 44), (base_hx + sx * 12, hy - 30), (base_hx + sx * 6, hy - 20)]
            poly(d, pts, (216, 206, 184, 255), outline=(96, 84, 68, 255), width=1.6)
        line(d, [(hx - 14, hy - 15), (hx + 14, hy - 15)], (150, 144, 132, 255), 2.6)
        line(d, [(hx, hy - 33), (hx, hy - 18)], (46, 44, 44, 255), 3.0)
    elif kind == "archer":
        # patterned turban + feather
        ell(d, hx, hy - 16, 20, 15, (58, 84, 96, 255))
        ell(d, hx - 2, hy - 20, 16, 9, (86, 124, 136, 255))
        arc(d, hx, hy - 14, 19, 13, 190, 350, GOLD, 2.4)
        ell(d, hx + 2, hy - 13, 4, 4, (54, 150, 156, 255))
        line(d, [(hx + 12, hy - 24), (hx + 27, hy - 36)], (236, 226, 200, 240), 2.6, cap=True)
        line(d, [(hx + 16, hy - 27), (hx + 25, hy - 34)], CRIMSON, 2.0)
        # eye + face forward
    else:
        # royal steel helmet: dome, gold band, nasal, crimson plume
        dome = [(hx - 19, hy - 9), (hx - 16, hy - 26), (hx - 4, hy - 36), (hx + 12, hy - 34), (hx + 20, hy - 22), (hx + 20, hy - 9)]
        poly(d, dome, STEEL_DK, outline=(44, 46, 54, 255), width=2.0)
        poly(d, [(hx - 12, hy - 14), (hx - 9, hy - 27), (hx + 2, hy - 33), (hx + 10, hy - 29), (hx + 4, hy - 18)], STEEL)
        poly(d, [(hx - 6, hy - 16), (hx - 3, hy - 28), (hx + 4, hy - 30), (hx + 2, hy - 18)], (214, 220, 226, 255))
        arc(d, hx, hy - 10, 20, 8, 185, 355, GOLD, 4.0)
        line(d, [(hx + 7, hy - 12), (hx + 9, hy + 9)], GOLD, 3.2)
        ell(d, hx + 9, hy + 6, 2.6, 3.2, GOLD_HI)
        # plume flowing back
        l = L()
        dp = ImageDraw.Draw(l)
        for i in range(3):
            line(dp, [(hx + 2, hy - 34), (hx - 10, hy - 44 - i * 2), (hx - 30 - i * 4, hy - 40 + i * 5)], (168, 32, 42, 235 - i * 30), 6.0 - i, cap=True)
        comp(base, l, blur=0.5)
        d = ImageDraw.Draw(base)
        ell(d, hx - 2, hy - 34, 4, 4, GOLD_HI)

    # ---- weapon arm + weapon ----
    if kind == "archer":
        # bow arm forward
        line(d, [(96, 132 + base_y), (74, 150 + base_y)], (86, 62, 46, 255), 10.0, cap=True)
        ell(d, 72, 152 + base_y, 6, 6, SKIN_DK)
        # recurve bow
        pts = [(58, 92 + base_y), (30, 120 + base_y), (26, 154 + base_y), (44, 186 + base_y), (72, 204 + base_y)]
        line(d, pts, (122, 82, 38, 255), 6.0, cap=True)
        line(d, [(58, 92 + base_y), (72, 204 + base_y)], (226, 218, 196, 190), 1.6)
        # arrow nocked
        line(d, [(46, 148 + base_y), (146, 152 + base_y)], (230, 222, 198, 255), 2.2)
        poly(d, [(146, 152 + base_y), (134, 146 + base_y), (134, 158 + base_y)], STEEL)
    elif barb:
        # axe arm raised
        line(d, [(84, 132 + base_y), (60, 116 + base_y)], (108, 72, 46, 255), 11.0, cap=True)
        ell(d, 58, 114 + base_y, 7, 7, (132, 90, 60, 255))
        line(d, [(58, 114 + base_y), (72, 62 + base_y)], (96, 68, 40, 255), 5.0)
        poly(d, [(72, 62 + base_y), (110, 46 + base_y), (118, 72 + base_y), (86, 86 + base_y), (72, 80 + base_y)], (156, 156, 162, 255), outline=(74, 74, 80, 255), width=2.0)
        line(d, [(84, 52 + base_y), (94, 78 + base_y)], (224, 226, 232, 190), 2.0)
    else:
        # spear arm + long spear with pennant
        line(d, [(94, 134 + base_y), (70, 126 + base_y)], (86, 62, 46, 255), 10.0, cap=True)
        ell(d, 68, 126 + base_y, 6, 6, SKIN_DK)
        if kind == "cavalry":
            line(d, [(68, 196), (62, 44)], (104, 74, 40, 255), 5.0)
            poly(d, [(62, 44), (54, 64), (62, 60), (70, 64)], (206, 210, 220, 255), outline=(84, 88, 98, 255), width=1.4)
            poly(d, [(66, 68), (100, 78 + math.sin(0.2) * 6), (92, 96), (66, 90)], CRIMSON)
            line(d, [(68, 70), (96, 80)], GOLD, 2.2)
        else:
            line(d, [(70, 236), (84, 40)], (104, 74, 40, 255), 5.0)
            poly(d, [(84, 40), (76, 62), (84, 56), (92, 62)], (206, 210, 220, 255), outline=(84, 88, 98, 255), width=1.4)
            # crimson pennant streaming
            wave = 4.0
            poly(d, [(86, 54), (122, 66), (112, 88), (86, 78)], CRIMSON)
            line(d, [(86, 54), (118, 67)], GOLD, 2.0)
            ell(d, 98, 72, 3, 3, GOLD_HI)

    # rim light from upper-left across helm/shoulder
    if not barb:
        rim_light(base, [(104, 104 + base_y), (108, 84 + base_y), (116, 62 + base_y)], (255, 236, 180, 120), 2.6)
        rim_light(base, [(74, 190 + base_y), (88, 150 + base_y), (92, 120 + base_y)], (255, 210, 140, 80), 2.2)
    return base


def finish_cell(img, name, crop_pad=3):
    small = img.resize((CELL, CELL), Image.LANCZOS)
    small = grain(small, name, 5)
    return small


def make_unit(kind, barb, cav, face_left=False):
    base = L()
    soldier_base(base, kind, barb=barb, cav=cav)
    if face_left:
        base = base.transpose(Image.FLIP_LEFT_RIGHT)
    return finish_cell(base, kind + ("_l" if face_left else "_r"))


# ---------------------------------------------------------------------------
# Banners
# ---------------------------------------------------------------------------

def make_banner(royal=True, face_left=False):
    base = L()
    d = ImageDraw.Draw(base)
    # pole + finial
    line(d, [(74, 224), (74, 26)], (112, 78, 40, 255), 5.0)
    line(d, [(72, 220), (72, 30)], (202, 162, 82, 160), 1.6)
    poly(d, [(74, 16), (64, 34), (74, 28), (84, 34)], GOLD_HI, outline=GOLD_DK, width=1.4)
    ell(d, 74, 18, 4, 4, GOLD_HI)
    # cloth with folds, waving right
    if royal:
        c1, c2, c3, trim = (162, 34, 42, 255), CRIMSON_DK, (108, 18, 28, 255), GOLD
    else:
        c1, c2, c3, trim = (92, 68, 42, 255), (60, 44, 28, 255), (42, 30, 18, 255), (140, 110, 62, 255)
    cloth = [(78, 38), (196, 46), (210, 78), (190, 108), (204, 132), (160, 140), (78, 122)]
    poly(d, cloth, c1, outline=trim, width=2.6)
    # folds
    for i, x in enumerate((104, 132, 160, 186)):
        pts = [(x, 42 + i), (x - 8, 78), (x + 4, 110 - i), (x - 2 + i * 2, 136 - i)]
        line(d, pts, c2, 4.0)
        line(d, [(x + 8, 44 + i), (x + 1, 78), (x + 10, 108 - i)], (255, 150, 140, 80) if royal else (190, 160, 110, 60), 2.0)
    # swallowtail bottom edge shadow
    line(d, [(78, 122), (160, 140), (204, 132)], c3, 4.0)
    # emblem: gold sun disc
    ell(d, 132, 82, 24, 26, (0, 0, 0, 60))
    ell(d, 130, 80, 22, 24, trim)
    ell(d, 130, 80, 17, 19, c3 if royal else (74, 54, 34, 255))
    for k in range(8):
        a = k * math.tau / 8.0
        line(d, [(130, 80), (130 + math.cos(a) * 12, 80 + math.sin(a) * 13)], trim, 2.4)
    ell(d, 130, 80, 5, 6, GOLD_HI if royal else (176, 146, 92, 255))
    # tassels
    for tx in (80, 198, 180):
        for k in range(3):
            line(d, [(tx, 126 + k * 2), (tx + 2 - k * 2, 146 + k * 3)], trim, 2.2, cap=True)
    # pole shadow + highlight
    line(d, [(78, 52), (78, 120)], (0, 0, 0, 80), 4.0)
    if face_left:
        base = base.transpose(Image.FLIP_LEFT_RIGHT)
    return finish_cell(base, "banner_r" if royal else "banner_b_r")


# ---------------------------------------------------------------------------
# FX sprites
# ---------------------------------------------------------------------------

def radial_glow(color=(255, 220, 150), size=CELL, power=2.2):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = cy = (size - 1) / 2.0
    r = np.sqrt((x - cx) ** 2 + (y - cy) ** 2) / (size * 0.5)
    a = np.clip(1.0 - r, 0.0, 1.0) ** power
    arr = np.zeros((size, size, 4), dtype=np.float32)
    arr[..., 0] = color[0]
    arr[..., 1] = color[1]
    arr[..., 2] = color[2]
    arr[..., 3] = a * 255.0
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def make_ring_gold():
    base = L()
    d = ImageDraw.Draw(base)
    cx, cy = 128, 128
    # outer soft glow
    gl = L()
    dg = ImageDraw.Draw(gl)
    for rx, ry, w, col in ((116, 56, 12, (255, 190, 80, 70)), (104, 50, 8, (255, 220, 140, 110))):
        arc(dg, cx, cy, rx, ry, 0, 360, col, w)
    comp(base, gl, blur=3.0)
    d = ImageDraw.Draw(base)
    for rx, ry, w, col in ((108, 52, 8, GOLD_DK), (106, 50, 5, GOLD), (104, 49, 2.4, GOLD_HI)):
        arc(d, cx, cy, rx, ry, 0, 360, col, w)
    arc(d, cx, cy, 94, 45, 0, 360, (220, 178, 88, 160), 2.4)
    # rune ticks around ring
    for k in range(16):
        a = k * math.tau / 16.0
        x0 = cx + math.cos(a) * 96
        y0 = cy + math.sin(a) * 46
        x1 = cx + math.cos(a) * 102
        y1 = cy + math.sin(a) * 49
        line(d, [(x0, y0), (x1, y1)], GOLD_HI, 2.4, cap=True)
    return finish_cell(base, "ring_gold")


def make_skill_burst():
    base = L()
    d = ImageDraw.Draw(base)
    cx, cy = 128, 128
    gl = radial_glow((255, 200, 100), CELL, 2.6)
    base.alpha_composite(gl)
    d = ImageDraw.Draw(base)
    for k in range(16):
        a = k * math.tau / 16.0
        ln = 108 if k % 2 == 0 else 76
        w = 5.0 if k % 2 == 0 else 3.0
        x1 = cx + math.cos(a) * ln
        y1 = cy + math.sin(a) * ln * 0.78
        line(d, [(cx, cy), (x1, y1)], (255, 214, 120, 150), w, cap=True)
        line(d, [(cx, cy), (cx + math.cos(a) * ln * 0.7, cy + math.sin(a) * ln * 0.55)], (255, 248, 214, 180), w * 0.45, cap=True)
    ell(d, cx, cy, 34, 34, (255, 236, 170, 150))
    ell(d, cx, cy, 20, 20, (255, 250, 228, 220))
    return finish_cell(base, "skill_burst")


def make_spark():
    base = L()
    d = ImageDraw.Draw(base)
    cx = cy = 128
    for k in range(8):
        a = k * math.tau / 8.0
        ln = 92 if k % 2 == 0 else 46
        line(d, [(cx, cy), (cx + math.cos(a) * ln, cy + math.sin(a) * ln)], (255, 214, 120, 170), 5.0, cap=True)
        line(d, [(cx, cy), (cx + math.cos(a) * ln * 0.8, cy + math.sin(a) * ln * 0.8)], (255, 250, 226, 220), 2.2, cap=True)
    ell(d, cx, cy, 24, 24, (255, 236, 170, 210))
    ell(d, cx, cy, 12, 12, (255, 255, 240, 255))
    return finish_cell(base, "spark")


def make_dust():
    base = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    arr = np.zeros((S, S, 4), dtype=np.float32)
    y, x = np.mgrid[0:S, 0:S].astype(np.float32)
    # layered noise-lobed puff
    rng = np.random.default_rng(7)
    phase = rng.uniform(0, 6.28, 3)
    n = 0.55 + 0.25 * np.sin(x * 0.018 + phase[0]) + 0.20 * np.sin(y * 0.024 + phase[1]) + 0.15 * np.sin((x + y) * 0.031 + phase[2])
    r = np.sqrt(((x - S * 0.5) / (S * 0.43)) ** 2 + ((y - S * 0.5) / (S * 0.40)) ** 2)
    a = np.clip(1.0 - r, 0, 1) ** 1.5 * np.clip(n, 0, 1)
    arr[..., 0] = 214
    arr[..., 1] = 184
    arr[..., 2] = 138
    arr[..., 3] = a * 190
    base = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    return finish_cell(base, "dust")


def make_arrow():
    base = L()
    d = ImageDraw.Draw(base)
    # pointing right, horizontally centred
    line(d, [(34, 128), (206, 128)], (176, 130, 76, 255), 6.0)
    line(d, [(40, 126), (200, 126)], (238, 208, 148, 150), 2.0)
    poly(d, [(204, 128), (164, 108), (176, 128), (164, 148)], (214, 218, 226, 255), outline=(82, 86, 96, 255), width=1.6)
    for k in range(3):
        off = k * 12
        poly(d, [(36 + off, 128), (18 + off, 104), (52 + off, 118)], (150, 44, 40, 240))
        poly(d, [(36 + off, 128), (18 + off, 152), (52 + off, 138)], (180, 60, 52, 235))
    return finish_cell(base, "arrow")


def make_slash():
    base = L()
    d = ImageDraw.Draw(base)
    cx, cy = 128, 128
    for r, w, col in ((100, 16, (255, 200, 100, 90)), (96, 10, (255, 226, 150, 190)), (92, 4, (255, 252, 232, 245))):
        arc(d, cx, cy, r, r * 0.72, 200, 320, col, w)
    for i in range(7):
        a = math.radians(206 + i * 17)
        x = cx + math.cos(a) * 108
        y = cy + math.sin(a) * 78
        ell(d, x, y, 3.5, 3.5, (255, 246, 210, 220))
    return finish_cell(base, "slash")


def make_medallion_frame():
    base = L()
    d = ImageDraw.Draw(base)
    cx = cy = 128
    # outer glow
    l = L()
    dl = ImageDraw.Draw(l)
    ell(dl, cx, cy, 104, 104, (255, 196, 92, 80))
    comp(base, l, blur=5.0)
    d = ImageDraw.Draw(base)
    for r, col in ((100, GOLD_DK), (94, GOLD), (88, GOLD_HI), (82, GOLD_DK)):
        ell(d, cx, cy, r, r, col)
    # black inner disc (portrait drawn over)
    ell(d, cx, cy, 78, 78, (10, 12, 18, 245))
    ell(d, cx, cy, 76, 76, (18, 22, 30, 255))
    # notches/studs
    for k in range(12):
        a = k * math.tau / 12.0
        ell(d, cx + math.cos(a) * 91, cy + math.sin(a) * 91, 4.5, 4.5, (64, 150, 156, 255))
    # top crown arc + bottom point
    arc(d, cx, cy, 86, 86, 210, 330, (255, 242, 194, 220), 4.0)
    poly(d, [(cx - 16, cy + 86), (cx, cy + 112), (cx + 16, cy + 86)], GOLD, outline=GOLD_DK, width=2.0)
    ell(d, cx, cy + 94, 6, 6, (54, 150, 156, 255))
    return finish_cell(base, "medallion_frame")


def make_scorch():
    y, x = np.mgrid[0:S, 0:S].astype(np.float32)
    r = np.sqrt(((x - S * 0.5) / (S * 0.46)) ** 2 + ((y - S * 0.5) / (S * 0.30)) ** 2)
    a = np.clip(1.0 - r, 0, 1) ** 1.6
    arr = np.zeros((S, S, 4), dtype=np.float32)
    arr[..., 0] = 44
    arr[..., 1] = 26
    arr[..., 2] = 14
    arr[..., 3] = a * 150
    base = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    return finish_cell(base, "scorch")


def make_solid():
    img = Image.new("RGBA", (CELL, CELL), (255, 255, 255, 255))
    return img


def make_glow():
    return radial_glow((255, 224, 150), CELL, 2.0)


# ---------------------------------------------------------------------------
# Pack atlas
# ---------------------------------------------------------------------------

def main():
    items = []  # (name, image, anchor)
    for kind, barb, cav, base_name in (
        ("infantry", False, False, "royal_infantry"),
        ("archer", False, False, "royal_archer"),
        ("cavalry", False, True, "royal_cavalry"),
        ("barbarian", True, False, "barbarian"),
    ):
        for face_left in (False, True):
            img = make_unit(kind, barb, cav, face_left)
            items.append((base_name + ("_l" if face_left else "_r"), img, [0.5, 0.92]))
    for face_left in (False, True):
        items.append(("banner_royal" + ("_l" if face_left else "_r"), make_banner(True, face_left), [0.29, 0.07]))
        items.append(("banner_barbarian" + ("_l" if face_left else "_r"), make_banner(False, face_left), [0.29, 0.07]))
    items.append(("ring_gold", make_ring_gold(), [0.5, 0.5]))
    items.append(("skill_burst", make_skill_burst(), [0.5, 0.5]))
    items.append(("glow", make_glow(), [0.5, 0.5]))
    items.append(("spark", make_spark(), [0.5, 0.5]))
    items.append(("dust", make_dust(), [0.5, 0.5]))
    items.append(("arrow", make_arrow(), [0.5, 0.5]))
    items.append(("slash", make_slash(), [0.5, 0.5]))
    items.append(("medallion_frame", make_medallion_frame(), [0.5, 0.5]))
    items.append(("scorch", make_scorch(), [0.5, 0.5]))
    items.append(("solid", make_solid(), [0.5, 0.5]))

    rows = (len(items) + COLS - 1) // COLS
    W = COLS * CELL
    H = rows * CELL
    atlas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    meta = {"size": [W, H], "cell": CELL, "sprites": {}, "anchors": {}}
    for i, (name, img, anchor) in enumerate(items):
        cx = (i % COLS) * CELL
        cy = (i // COLS) * CELL
        atlas.alpha_composite(img, (cx, cy))
        meta["sprites"][name] = [cx, cy, CELL, CELL]
        meta["anchors"][name] = anchor
    atlas.save(OUT_DIR / "battle_atlas.png", optimize=True)
    (OUT_DIR / "battle_atlas.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"wrote battle atlas {W}x{H} with {len(items)} sprites")


if __name__ == "__main__":
    main()
