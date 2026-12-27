#!/usr/bin/env python3
"""Generate original royal UI ornament textures + painted HUD icons.

Outputs 9-slice panels/buttons (gold-trimmed navy/crimson), round buttons,
avatar medallion frame, HUD resource bar, and painted icons (food, wood, stone,
gold, power, VIP crown, gem, quest scroll, chat). 100% original procedural art.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "client" / "assets" / "theme"
OUT.mkdir(parents=True, exist_ok=True)

GOLD = (212, 172, 82)
GOLD_HI = (246, 220, 132)
GOLD_DK = (118, 84, 28)
NAVY_TOP = (22, 40, 62)
NAVY_BOT = (8, 17, 30)
CRIM_TOP = (142, 32, 44)
CRIM_BOT = (72, 14, 22)


def grad_rect(w, h, top, bot, radius=8, alpha=245):
    arr = np.zeros((h, w, 4), dtype=np.float32)
    t = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    col = np.array(top, dtype=np.float32)[None, None, :] * (1 - t[..., None]) + np.array(bot, dtype=np.float32)[None, None, :] * t[..., None]
    arr[..., :3] = np.broadcast_to(col, (h, w, 3))
    arr[..., 3] = alpha
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, w - 1, h - 1], radius=radius, fill=255)
    img.putalpha(mask.point(lambda v: int(v * alpha / 255)))
    return img


def panel(name, top, bot, gem=(54, 150, 156), size=96, margin=24):
    S = size * 3
    base = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    # drop shadow + layered antique-gold frame (dark outer, bright bevel, inner shadow)
    d.rounded_rectangle([2, 5, S - 3, S - 1], radius=20, fill=(0, 0, 0, 165))
    d.rounded_rectangle([3, 2, S - 5, S - 5], radius=19, fill=(64, 42, 14, 255))
    d.rounded_rectangle([6, 5, S - 7, S - 8], radius=16, fill=GOLD_DK)
    d.rounded_rectangle([9, 8, S - 10, S - 11], radius=14, fill=GOLD)
    d.rounded_rectangle([11, 9, S - 12, S - 13], radius=13, fill=GOLD_HI + (150,))
    d.rounded_rectangle([14, 12, S - 15, S - 15], radius=11, fill=(10, 18, 28, 255))
    # inner gradient fill (uniform vertical gradient so 9-slice stays seamless)
    inner = grad_rect(S - 34, S - 34, top, bot, radius=8, alpha=248)
    arr = np.asarray(inner, dtype=np.float32)
    # woven royal-cloth sheen bands (stretch horizontally like fabric threads)
    for y in (int(arr.shape[0] * 0.20), int(arr.shape[0] * 0.52), int(arr.shape[0] * 0.82)):
        arr[y:y + 2, :, :3] = np.clip(arr[y:y + 2, :, :3] + 16.0, 0, 255)
        arr[y + 2:y + 4, :, :3] = np.clip(arr[y + 2:y + 4, :, :3] - 10.0, 0, 255)
    inner = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    base.alpha_composite(inner, (17, 15))
    # inner gold hairline + deep inset edge
    d.rounded_rectangle([20, 18, S - 21, S - 21], radius=8, outline=(236, 202, 118, 170), width=2)
    d.rounded_rectangle([23, 21, S - 24, S - 24], radius=7, outline=(6, 12, 20, 190), width=2)
    # corner filigree: scroll arcs + gold rosette with gem (kept inside the 24px 9-slice margin)
    for sx, sy in [(1, 1), (-1, 1), (1, -1), (-1, -1)]:
        cx = 22 if sx > 0 else S - 22
        cy = 22 if sy > 0 else S - 22
        x0 = 4 if sx > 0 else S - 68
        y0 = 4 if sy > 0 else S - 68
        x1 = 68 if sx > 0 else S - 4
        y1 = 68 if sy > 0 else S - 4
        d.arc([x0, y0, x1, y1], 0, 360, fill=GOLD_DK + (230,), width=5)
        d.arc([x0 + 6, y0 + 6, x1 - 6, y1 - 6], 0, 360, fill=GOLD_HI + (235,), width=3)
        # leaf scrolls fanning into the frame
        for ang in (0, 90, 180, 270):
            a = math.radians(ang)
            px, py = cx + math.cos(a) * 14, cy + math.sin(a) * 14
            d.ellipse([px - 4, py - 4, px + 4, py + 4], fill=GOLD + (210,))
        d.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], fill=(54, 38, 12, 255))
        d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=GOLD)
        d.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=gem)
        d.ellipse([cx - 2, cy - 3, cx + 2, cy], fill=(235, 252, 250, 235))
    out = base.resize((size, size), Image.LANCZOS)
    out.save(OUT / name, optimize=True)

def button(name, top, bot, border, size=64, margin=16, gem=(54, 150, 156)):
    S = size * 3
    base = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    d.rounded_rectangle([3, 5, S - 4, S - 1], radius=12, fill=(0, 0, 0, 150))
    d.rounded_rectangle([2, 2, S - 3, S - 4], radius=12, fill=(border[0] // 2, border[1] // 2, border[2] // 2, 255))
    d.rounded_rectangle([5, 5, S - 6, S - 7], radius=10, fill=border)
    inner = grad_rect(S - 18, S - 18, top, bot, radius=8, alpha=252)
    base.alpha_composite(inner, (9, 9))
    # top gloss + bottom shade
    d.rounded_rectangle([10, 10, S - 11, S // 2 - 2], radius=7, fill=(255, 255, 255, 20))
    d.line([(14, 13), (S - 15, 13)], fill=(255, 240, 200, 90), width=3)
    d.rounded_rectangle([7, 7, S - 8, S - 9], radius=9, outline=border + (200,), width=2)
    # side gem accents
    for cx in (22, S - 22):
        d.ellipse([cx - 6, S // 2 - 6, cx + 6, S // 2 + 6], fill=GOLD_DK)
        d.ellipse([cx - 4, S // 2 - 4, cx + 4, S // 2 + 4], fill=gem)
    out = base.resize((size, size), Image.LANCZOS)
    out.save(OUT / name, optimize=True)


def round_button(name, top, bot, border):
    size = 64
    S = size * 4
    base = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    d.ellipse([8, 16, S - 8, S - 4], fill=(0, 0, 0, 150))
    d.ellipse([6, 6, S - 10, S - 10], fill=(border[0] // 2, border[1] // 2, border[2] // 2, 255))
    d.ellipse([12, 12, S - 16, S - 16], fill=border)
    inner = grad_rect(S - 52, S - 52, top, bot, radius=200, alpha=255)
    mask = Image.new("L", (S - 52, S - 52), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, S - 53, S - 53], fill=255)
    inner.putalpha(mask)
    base.alpha_composite(inner, (26, 24))
    d.arc([18, 18, S - 22, S - 22], 200, 320, fill=GOLD_HI + (170,), width=5)
    d.ellipse([S // 2 - 44, S // 2 - 48, S // 2 - 18, S // 2 - 28], fill=(255, 255, 255, 42))
    out = base.resize((size, size), Image.LANCZOS)
    out.save(OUT / name, optimize=True)


def icon(name, draw_fn, size=48):
    S = size * 4
    base = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    draw_fn(d, S)
    out = base.resize((size, size), Image.LANCZOS)
    out.save(OUT / name, optimize=True)


def _shine(d, cx, cy, r):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(255, 255, 255, 70))


def icon_food(d, S):
    # wheat sheaf
    cx, cy = S // 2, S // 2
    d.ellipse([cx - S * 0.38, cy - S * 0.34, cx + S * 0.38, cy + S * 0.42], fill=(92, 62, 24, 240))
    d.ellipse([cx - S * 0.34, cy - S * 0.34, cx + S * 0.34, cy + S * 0.34], fill=(188, 140, 48, 255))
    d.line([(cx, S * 0.86), (cx, S * 0.26)], fill=(120, 82, 30, 255), width=10)
    for i in range(6):
        y = S * 0.30 + i * S * 0.095
        for side in (-1, 1):
            x = cx + side * S * 0.10
            d.ellipse([x - 22, y - 28, x + 22, y + 20], fill=(246, 208, 96, 255), outline=(150, 104, 30, 255), width=4)
            d.ellipse([x - 10, y - 18, x + 4, y - 4], fill=(255, 240, 170, 150))
    d.arc([cx - 34, S * 0.36, cx + 34, S * 0.78], 190, 350, fill=(150, 36, 38, 255), width=12)


def icon_wood(d, S):
    for x, y, s in [(S * 0.34, S * 0.44, 1.0), (S * 0.60, S * 0.52, 0.92), (S * 0.45, S * 0.66, 0.95)]:
        # log cylinder diagonal
        d.rounded_rectangle([x - S * 0.26 * s, y - S * 0.14 * s, x + S * 0.28 * s, y + S * 0.16 * s], radius=20, fill=(122, 78, 40, 255), outline=(66, 40, 20, 255), width=5)
        d.rounded_rectangle([x - S * 0.20 * s, y - S * 0.10 * s, x + S * 0.20 * s, y - S * 0.01 * s], radius=10, fill=(172, 120, 66, 190))
        d.ellipse([x - S * 0.30 * s, y - S * 0.15 * s, x - S * 0.10 * s, y + S * 0.17 * s], fill=(226, 186, 122, 255), outline=(110, 72, 34, 255), width=5)
        d.ellipse([x - S * 0.24 * s, y - S * 0.07 * s, x - S * 0.15 * s, y + S * 0.09 * s], outline=(150, 104, 54, 255), width=4)
    d.ellipse([S * 0.42, S * 0.10, S * 0.66, S * 0.32], fill=(70, 132, 62, 255))
    d.ellipse([S * 0.30, S * 0.18, S * 0.52, S * 0.36], fill=(90, 152, 72, 255))
    d.ellipse([S * 0.56, S * 0.18, S * 0.76, S * 0.36], fill=(84, 146, 68, 255))


def icon_stone(d, S):
    d.ellipse([S * 0.12, S * 0.62, S * 0.90, S * 0.90], fill=(72, 66, 56, 230))
    d.polygon([(S * 0.16, S * 0.68), (S * 0.24, S * 0.36), (S * 0.48, S * 0.20), (S * 0.72, S * 0.34), (S * 0.84, S * 0.64), (S * 0.52, S * 0.82), (S * 0.24, S * 0.78)], fill=(126, 118, 104, 255), outline=(62, 56, 48, 255))
    d.polygon([(S * 0.24, S * 0.36), (S * 0.48, S * 0.20), (S * 0.56, S * 0.48), (S * 0.30, S * 0.60)], fill=(176, 166, 146, 255))
    d.polygon([(S * 0.56, S * 0.48), (S * 0.72, S * 0.34), (S * 0.84, S * 0.64), (S * 0.52, S * 0.82)], fill=(84, 78, 68, 255))
    d.line([(S * 0.48, S * 0.25), (S * 0.54, S * 0.50), (S * 0.48, S * 0.74)], fill=(60, 54, 46, 255), width=6)
    d.line([(S * 0.30, S * 0.40), (S * 0.42, S * 0.34)], fill=(230, 220, 198, 190), width=8)


def icon_gold(d, S):
    cx, cy = S // 2, S // 2 + S * 0.04
    d.ellipse([cx - S * 0.38, cy - S * 0.22, cx + S * 0.38, cy + S * 0.38], fill=(110, 76, 20, 255))
    d.ellipse([cx - S * 0.38, cy - S * 0.32, cx + S * 0.38, cy + S * 0.28], fill=(240, 198, 78, 255), outline=(128, 86, 22, 255), width=6)
    d.ellipse([cx - S * 0.26, cy - S * 0.24, cx + S * 0.26, cy + S * 0.18], outline=(176, 128, 36, 255), width=6)
    d.polygon([(cx, cy - S * 0.20), (cx + S * 0.10, cy - S * 0.02), (cx, cy + S * 0.14), (cx - S * 0.10, cy - S * 0.02)], fill=(188, 136, 40, 255), outline=(255, 236, 160, 255))
    d.arc([cx - S * 0.28, cy - S * 0.26, cx + S * 0.22, cy + S * 0.16], 190, 280, fill=(255, 248, 210, 200), width=8)
    # sparkles
    for sx, sy, r in [(S * 0.74, S * 0.20, 14), (S * 0.22, S * 0.22, 10)]:
        d.line([(sx - r, sy), (sx + r, sy)], fill=(255, 244, 188, 240), width=6)
        d.line([(sx, sy - r), (sx, sy + r)], fill=(255, 244, 188, 240), width=6)


def icon_power(d, S):
    # crossed sword + crimson shield
    d.polygon([(S * 0.24, S * 0.14), (S * 0.34, S * 0.14), (S * 0.80, S * 0.66), (S * 0.72, S * 0.74), (S * 0.20, S * 0.22)], fill=(200, 208, 220, 255), outline=(70, 76, 88, 255))
    d.polygon([(S * 0.76, S * 0.14), (S * 0.66, S * 0.14), (S * 0.20, S * 0.66), (S * 0.28, S * 0.74), (S * 0.80, S * 0.22)], fill=(170, 178, 190, 255), outline=(70, 76, 88, 255))
    d.line([(S * 0.16, S * 0.62), (S * 0.38, S * 0.84)], fill=(212, 172, 82, 255), width=14)
    d.line([(S * 0.84, S * 0.62), (S * 0.62, S * 0.84)], fill=(212, 172, 82, 255), width=14)
    d.ellipse([S * 0.36, S * 0.40, S * 0.64, S * 0.78], fill=(148, 32, 42, 255), outline=(238, 204, 110, 255), width=7)
    d.line([(S * 0.50, S * 0.46), (S * 0.50, S * 0.72)], fill=(244, 216, 130, 255), width=7)
    d.line([(S * 0.40, S * 0.56), (S * 0.60, S * 0.56)], fill=(244, 216, 130, 255), width=7)


def icon_vip(d, S):
    # royal crown with turquoise gems
    pts = [(S * 0.14, S * 0.72), (S * 0.12, S * 0.34), (S * 0.32, S * 0.50), (S * 0.50, S * 0.16), (S * 0.68, S * 0.50), (S * 0.88, S * 0.34), (S * 0.86, S * 0.72)]
    d.polygon([(x, y + S * 0.05) for x, y in pts], fill=(80, 52, 14, 230))
    d.polygon(pts, fill=(234, 190, 72, 255), outline=(120, 82, 20, 255))
    d.rectangle([S * 0.16, S * 0.70, S * 0.84, S * 0.84], fill=(212, 168, 60, 255), outline=(120, 82, 20, 255), width=6)
    for cx, cy, col in [(S * 0.50, S * 0.16, (60, 168, 172)), (S * 0.12, S * 0.34, (60, 168, 172)), (S * 0.88, S * 0.34, (60, 168, 172)), (S * 0.50, S * 0.77, (156, 32, 42))]:
        d.ellipse([cx - 18, cy - 18, cx + 18, cy + 18], fill=col, outline=(255, 232, 170, 255), width=5)
        d.ellipse([cx - 8, cy - 10, cx - 1, cy - 3], fill=(255, 255, 255, 200))
    d.line([(S * 0.32, S * 0.50), (S * 0.50, S * 0.24), (S * 0.68, S * 0.50)], fill=(255, 236, 160, 170), width=8)


def icon_gem(d, S):
    cx, cy = S // 2, S // 2
    d.polygon([(cx - S * 0.10, S * 0.14), (cx + S * 0.10, S * 0.14), (cx + S * 0.36, S * 0.38), (cx, S * 0.86), (cx - S * 0.36, S * 0.38)], fill=(38, 148, 168, 255), outline=(16, 66, 82, 255))
    d.polygon([(cx - S * 0.10, S * 0.14), (cx + S * 0.10, S * 0.14), (cx + S * 0.16, S * 0.38), (cx - S * 0.16, S * 0.38)], fill=(94, 202, 214, 255))
    d.polygon([(cx - S * 0.36, S * 0.38), (cx - S * 0.16, S * 0.38), (cx, S * 0.86)], fill=(28, 116, 142, 255))
    d.polygon([(cx + S * 0.16, S * 0.38), (cx + S * 0.36, S * 0.38), (cx, S * 0.86)], fill=(20, 94, 118, 255))
    d.line([(cx - S * 0.10, S * 0.14), (cx, S * 0.86), (cx + S * 0.10, S * 0.14)], fill=(170, 234, 240, 150), width=5)


def icon_quest(d, S):
    # rolled scroll
    d.rounded_rectangle([S * 0.20, S * 0.16, S * 0.80, S * 0.84], radius=20, fill=(236, 220, 186, 255), outline=(120, 88, 44, 255), width=7)
    for sx in (S * 0.20, S * 0.80):
        d.rounded_rectangle([sx - 20, S * 0.10, sx + 20, S * 0.90], radius=20, fill=(206, 172, 106, 255), outline=(108, 76, 30, 255), width=6)
        d.ellipse([sx - 12, S * 0.84, sx + 12, S * 0.92], fill=(160, 32, 40, 255))
    for i in range(4):
        y = S * 0.32 + i * S * 0.11
        d.line([(S * 0.34, y), (S * 0.66, y)], fill=(120, 88, 48, 210), width=8)
    d.ellipse([S * 0.44, S * 0.66, S * 0.58, S * 0.77], fill=(160, 32, 40, 255))


def icon_chat(d, S):
    d.rounded_rectangle([S * 0.12, S * 0.18, S * 0.88, S * 0.68], radius=28, fill=(228, 214, 186, 255), outline=(108, 78, 38, 255), width=8)
    d.polygon([(S * 0.26, S * 0.66), (S * 0.20, S * 0.86), (S * 0.44, S * 0.68)], fill=(228, 214, 186, 255), outline=(108, 78, 38, 255))
    for i in range(3):
        cx = S * (0.32 + i * 0.18)
        d.ellipse([cx - 14, S * 0.40, cx + 14, S * 0.50], fill=(120, 88, 48, 255))
    d.arc([S * 0.16, S * 0.22, S * 0.60, S * 0.60], 200, 300, fill=(255, 250, 235, 170), width=8)


def icon_mail(d, S):
    d.rectangle([S * 0.12, S * 0.24, S * 0.88, S * 0.78], fill=(232, 218, 190, 255), outline=(108, 78, 38, 255), width=8)
    d.line([(S * 0.14, S * 0.28), (S * 0.50, S * 0.56), (S * 0.86, S * 0.28)], fill=(120, 88, 44, 255), width=8)
    d.ellipse([S * 0.40, S * 0.50, S * 0.60, S * 0.68], fill=(156, 32, 40, 255), outline=(238, 204, 110, 255), width=5)


def avatar_frame():
    size = 96
    S = size * 4
    base = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    cx = S // 2
    d.ellipse([8, 12, S - 8, S - 4], fill=(0, 0, 0, 150))
    d.ellipse([6, 6, S - 10, S - 10], fill=(92, 66, 22, 255))
    d.ellipse([12, 12, S - 16, S - 16], fill=GOLD)
    inner = grad_rect(S - 60, S - 60, (26, 48, 76), (8, 16, 28), radius=300, alpha=255)
    mask = Image.new("L", (S - 60, S - 60), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, S - 61, S - 61], fill=255)
    inner.putalpha(mask)
    base.alpha_composite(inner, (30, 28))
    d.arc([18, 18, S - 22, S - 22], 200, 330, fill=GOLD_HI + (200,), width=6)
    for k in range(12):
        a = k * math.tau / 12
        x = cx + math.cos(a) * (S * 0.43)
        y = cx + math.sin(a) * (S * 0.43)
        d.ellipse([x - 10, y - 10, x + 10, y + 10], fill=GOLD_HI, outline=GOLD_DK, width=3)
    # top gem
    d.polygon([(cx, 24), (cx + 34, 62), (cx, 100), (cx - 34, 62)], fill=(54, 150, 156, 255), outline=GOLD_HI, width=7)
    d.ellipse([cx - 12, 48, cx + 2, 64], fill=(230, 255, 255, 200))
    out = base.resize((size, size), Image.LANCZOS)
    out.save(OUT / "avatar_frame.png", optimize=True)


def hud_bar():
    w, h = 256, 48
    S = 3
    base = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    W, H = w * S, h * S
    d.rounded_rectangle([0, 8, W, H - 2], radius=20, fill=(0, 0, 0, 140))
    d.rounded_rectangle([4, 2, W - 4, H - 8], radius=18, fill=(108, 78, 28, 255))
    d.rounded_rectangle([10, 8, W - 10, H - 14], radius=14, fill=GOLD)
    inner = grad_rect(W - 40, H - 44, (24, 44, 68), (8, 18, 32), radius=12, alpha=250)
    base.alpha_composite(inner, (20, 14))
    d.line([(30, 22), (W - 30, 22)], fill=(255, 240, 200, 70), width=4)
    for cx in (30, W - 30):
        d.ellipse([cx - 16, H // 2 - 16, cx + 16, H // 2 + 16], fill=GOLD_HI, outline=GOLD_DK, width=5)
        d.ellipse([cx - 8, H // 2 - 8, cx + 8, H // 2 + 8], fill=(54, 150, 156, 255))
    out = base.resize((w, h), Image.LANCZOS)
    out.save(OUT / "hud_bar.png", optimize=True)


def main():
    panel("panel_royal.png", NAVY_TOP, NAVY_BOT)
    panel("panel_crimson.png", CRIM_TOP, CRIM_BOT)
    button("button_gold.png", (34, 58, 86), (14, 26, 44), GOLD, gem=(54, 150, 156))
    button("button_gold_hover.png", (48, 80, 114), (20, 38, 62), GOLD_HI, gem=(94, 204, 204))
    button("button_gold_pressed.png", (18, 32, 50), (8, 16, 28), (168, 132, 58), gem=(36, 110, 116))
    button("button_crimson.png", CRIM_TOP, CRIM_BOT, GOLD, gem=(238, 204, 110))
    button("button_crimson_hover.png", (170, 44, 56), (96, 20, 30), GOLD_HI, gem=(255, 228, 150))
    button("button_crimson_pressed.png", (104, 22, 32), (56, 10, 16), (168, 132, 58), gem=(212, 172, 82))
    round_button("round_button.png", (36, 62, 92), (12, 24, 42), GOLD)
    round_button("round_button_hover.png", (58, 96, 136), (20, 40, 66), GOLD_HI)
    icon("icon_food.png", icon_food)
    icon("icon_wood.png", icon_wood)
    icon("icon_stone.png", icon_stone)
    icon("icon_gold.png", icon_gold)
    icon("icon_power.png", icon_power)
    icon("icon_vip.png", icon_vip)
    icon("icon_gem.png", icon_gem)
    icon("icon_quest.png", icon_quest)
    icon("icon_chat.png", icon_chat)
    icon("icon_mail.png", icon_mail)
    # pack all icons into one atlas for weak-phone batching (AtlasTexture regions)
    icon_names = ["icon_food", "icon_wood", "icon_stone", "icon_gold", "icon_power",
                  "icon_vip", "icon_gem", "icon_quest", "icon_chat", "icon_mail"]
    cols = 5
    rows = (len(icon_names) + cols - 1) // cols
    atlas = Image.new("RGBA", (cols * 48, rows * 48), (0, 0, 0, 0))
    meta = {"cell": 48, "icons": {}}
    for i, nm in enumerate(icon_names):
        im = Image.open(OUT / (nm + ".png")).convert("RGBA")
        cx, cy = (i % cols) * 48, (i // cols) * 48
        atlas.alpha_composite(im, (cx, cy))
        meta["icons"][nm] = [cx, cy, 48, 48]
    atlas.save(OUT / "icons_atlas.png", optimize=True)
    import json
    (OUT / "icons_atlas.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    avatar_frame()
    hud_bar()
    print("wrote royal UI ornaments + icons")


if __name__ == "__main__":
    main()
