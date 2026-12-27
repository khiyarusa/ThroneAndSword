#!/usr/bin/env python3
"""Original painted-illustration royal commander portraits (procedural 2D).

Builds four original Persian royal commanders from layered vector shapes,
soft skin/cloth shading, fine facial features (eyes, brows, nose, lips, beard,
armor, turban/helmet, ornaments), rim lighting, painted citadel backdrop and
canvas grain. 100% original project-owned art, no third-party or game likeness.

Usage: scripts/paint_commanders.py [out_dir]
Requires Pillow + numpy (build-time only; not shipped in client).
Output: 512x512 PNG portraits in client/assets/commanders/.
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "client" / "assets" / "commanders"
S = 3  # supersample factor
W = 512 * S


def c(hexstr, a=255):
    hexstr = hexstr.lstrip("#")
    return (int(hexstr[0:2], 16), int(hexstr[2:4], 16), int(hexstr[4:6], 16), a)


def lerp(a, b, t):
    return a + (b - a) * t


def layer():
    return Image.new("RGBA", (W, W), (0, 0, 0, 0))


def P(x, y):
    return (x * S, y * S)


def ellipse(draw, cx, cy, rx, ry, fill, outline=None, width=0):
    draw.ellipse([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], fill=fill, outline=outline, width=int(width * S))


def poly(draw, pts, fill, outline=None, width=0):
    pp = [P(x, y) for x, y in pts]
    draw.polygon(pp, fill=fill)
    if outline is not None:
        draw.line(pp + [pp[0]], fill=outline, width=int(width * S), joint="curve")


def curve_pts(pts, n=24):
    """Catmull-Rom smooth closed/open curve through control points."""
    out = []
    m = len(pts)
    for i in range(m - 1):
        p0 = pts[max(i - 1, 0)]
        p1 = pts[i]
        p2 = pts[i + 1]
        p3 = pts[min(i + 2, m - 1)]
        for k in range(n):
            t = k / n
            t2 = t * t
            t3 = t2 * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            out.append((x, y))
    out.append(pts[-1])
    return out


def blur_layer(img, radius):
    return img.filter(ImageFilter.GaussianBlur(radius * S))


def composite(base, top, blur=0.0, alpha=1.0):
    if blur > 0:
        top = blur_layer(top, blur)
    if alpha < 1.0:
        a = top.getchannel("A").point(lambda v: int(v * alpha))
        top.putalpha(a)
    base.alpha_composite(top)


def soft_ellipse(base, cx, cy, rx, ry, color, blur=8.0, alpha=1.0):
    l = layer()
    d = ImageDraw.Draw(l)
    ellipse(d, cx, cy, rx, ry, color)
    composite(base, l, blur, alpha)


def make_background(pal):
    """Painted royal dusk scene: citadel, banners, cavalry and torchlight."""
    arr = np.zeros((W, W, 4), dtype=np.float32)
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / W
    top = np.array(pal["bg_top"], dtype=np.float32)
    bot = np.array(pal["bg_bot"], dtype=np.float32)
    t = np.clip(yy * 1.25, 0, 1)[..., None]
    col = top * (1 - t) + bot * t
    gx, gy = 0.20, 0.16
    g = np.exp(-(((xx - gx) * 1.05) ** 2 + ((yy - gy) * 1.35) ** 2) * 5.0)[..., None]
    col = col + np.array(pal["glow"], dtype=np.float32) * g * 1.05
    g2 = np.exp(-(((xx - 0.82) * 1.2) ** 2 + ((yy - 0.55) * 1.5) ** 2) * 5.5)[..., None]
    col = col + np.array(pal["rim"], dtype=np.float32) * g2 * 0.55
    band = 0.5 + 0.5 * np.sin(yy * 22.0 + np.sin(xx * 7.0) * 1.7 + pal["seed"])
    cloud = np.exp(-(((yy - 0.22) * 6.5) ** 2)) * band
    col = col + np.array([160, 128, 112], dtype=np.float32) * cloud[..., None] * 0.25
    arr[..., :3] = col
    arr[..., 3] = 255
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")

    # distant mountain ranges (two hazy layers)
    for layer_i, (yb, amp, colr, alpha) in enumerate([
            (0.60, 0.075, (46, 48, 64), 210), (0.68, 0.055, (30, 28, 36), 235)]):
        m = layer()
        dm = ImageDraw.Draw(m)
        rnd = random.Random(pal["seed"] + layer_i * 17)
        pts = [(0, 512)]
        x = 0
        while x <= 512:
            y = (yb - rnd.uniform(0.0, 1.0) * amp * 3.0 + math.sin(x * 0.03 + layer_i) * amp * 2.2) * 512
            pts.append((x, y))
            x += rnd.uniform(14, 34)
        pts += [(512, 512)]
        poly(dm, pts, colr + (alpha,))
        for i in range(1, len(pts) - 2, 2):
            if pts[i][1] < yb * 512:
                dm.line([P(pts[i][0], pts[i][1]), P(pts[i][0] - 12, pts[i][1] + 14)], fill=(226, 150, 92, 90), width=int(2.0 * S))
        composite(img, m, blur=2.2 + layer_i)

    # grand Persian palace / citadel skyline + framing arches
    far = layer()
    d = ImageDraw.Draw(far)
    sil = (20, 16, 22, 235)
    poly(d, [(0, 512), (0, 290), (288, 300), (276, 512)], (24, 18, 24, 225))
    poly(d, [(20, 330), (35, 210), (150, 190), (190, 320), (150, 512), (60, 512)], (30, 22, 28, 245))
    arch = curve_pts([(105, 510), (100, 350), (116, 300), (150, 282), (184, 300), (200, 350), (195, 510)], 16)
    poly(d, arch, (74, 38, 24, 245))
    poly(d, [(122, 500), (120, 356), (150, 330), (180, 356), (178, 500)], (150, 78, 32, 200))
    for k in range(8):
        ellipse(d, 116 + k * 11, 304 - abs(k - 3.5) * 2, 2.2, 2.2, (54, 150, 156, 220))
    for (bx, by, bw, bh) in [(392, 318, 62, 66), (448, 288, 40, 98), (330, 330, 46, 52)]:
        d.rectangle([P(bx - bw / 2, by), P(bx + bw / 2, by + bh)], fill=sil)
        ellipse(d, bx, by, bw * 0.52, bh * 0.42, sil)
        ellipse(d, bx - bw * 0.12, by - bh * 0.08, bw * 0.34, bh * 0.22, (pal["banner"][0] // 2, pal["banner"][1] // 2, pal["banner"][2] // 2, 200))
        d.line([P(bx, by - bh * 0.4), P(bx, by - bh * 0.4 - 26)], fill=(196, 156, 74, 230), width=int(2.2 * S))
        ellipse(d, bx, by - bh * 0.4 - 28, 3.4, 4.2, (228, 190, 96, 235))
    for (mx, my, mh) in [(306, 240, 170), (474, 232, 180), (54, 220, 150)]:
        d.rectangle([P(mx - 7, my), P(mx + 7, my + mh)], fill=(26, 20, 26, 240))
        ellipse(d, mx, my - 4, 10, 12, (26, 20, 26, 240))
        d.line([P(mx, my - 16), P(mx, my - 34)], fill=(212, 172, 82, 230), width=int(2.0 * S))
        d.rectangle([P(mx - 10, my + 46), P(mx + 10, my + 54)], fill=(80, 56, 30, 240))
        for wy in range(int(my + 70), int(my + 210), 34):
            ellipse(d, mx, wy, 2.4, 3.6, (255, 190, 92, 220))
    for k in range(10):
        wx = 58 + k * 42
        wy = 312 + (k % 3) * 26
        if 150 < wx < 330:
            continue
        ellipse(d, wx, wy, 2.0, 3.2, (255, 178, 78, 190))
    composite(img, far, blur=1.5, alpha=0.9)

    # hanging royal banners on poles behind subject
    ban = layer()
    db = ImageDraw.Draw(ban)
    for (px, py, bw, bh, sway) in [(70, 190, 34, 88, 0.2), (432, 176, 40, 104, -0.16), (112, 230, 24, 62, 0.16), (382, 220, 26, 66, -0.1)]:
        db.line([P(px, py - 20), P(px, py + 190)], fill=(52, 38, 22, 240), width=int(3.0 * S))
        ellipse(db, px, py - 22, 4.0, 4.0, (224, 186, 96, 240))
        wave = [(px, py), (px + bw, py + bh * 0.22), (px + bw * (0.86 + sway), py + bh * 0.55),
                (px + bw, py + bh * 0.92), (px + bw * 0.52, py + bh * 1.06), (px, py + bh)]
        poly(db, wave, (pal["banner"][0], pal["banner"][1], pal["banner"][2], 215), outline=(214, 174, 86, 200), width=1.6)
        ellipse(db, px + bw * 0.48, py + bh * 0.42, bw * 0.20, bw * 0.22, (228, 190, 96, 220))
        ellipse(db, px + bw * 0.48, py + bh * 0.42, bw * 0.11, bw * 0.12, (90, 22, 26, 230))
    composite(img, ban, blur=0.8)

    # distant army / cavalry silhouettes on the right ridge
    army = layer()
    da = ImageDraw.Draw(army)
    rnd = random.Random(pal["seed"] + 4)
    for k in range(9):
        ax = 300 + k * 19 + rnd.uniform(-3, 3)
        ay = 352 + rnd.uniform(-6, 8)
        ellipse(da, ax, ay, 13, 5.5, (18, 14, 16, 230))
        ellipse(da, ax - 9, ay - 16, 4.0, 5.0, (18, 14, 16, 230))
        da.line([P(ax - 9, ay - 12), P(ax - 13, ay - 32)], fill=(18, 14, 16, 230), width=int(2.0 * S))
        da.line([P(ax + 2, ay - 12), P(ax + 5, ay - 46)], fill=(32, 24, 18, 235), width=int(1.8 * S))
        if k % 3 == 0:
            poly(da, [(ax + 5, ay - 46), (ax + 21, ay - 39), (ax + 6, ay - 30)], (pal["banner"][0], pal["banner"][1], pal["banner"][2], 220))
    composite(img, army, blur=1.0)

    # braziers / torches glow at lower left and right
    fire = layer()
    df = ImageDraw.Draw(fire)
    for (fx, fy) in [(46, 450), (466, 440)]:
        ellipse(df, fx, fy, 42, 52, (255, 128, 40, 80))
        ellipse(df, fx, fy, 20, 30, (255, 176, 70, 130))
        ellipse(df, fx, fy + 14, 10, 16, (255, 226, 140, 180))
        df.line([P(fx - 16, fy + 34), P(fx - 18, fy + 62)], fill=(34, 26, 20, 240), width=int(4.0 * S))
        df.line([P(fx + 16, fy + 34), P(fx + 18, fy + 62)], fill=(34, 26, 20, 240), width=int(4.0 * S))
        ellipse(df, fx, fy + 36, 20, 6, (38, 28, 20, 245))
    composite(img, fire, blur=4.5)

    # warm light shaft cutting diagonally from upper-left
    shaft = layer()
    ds = ImageDraw.Draw(shaft)
    poly(ds, [(30, 0), (196, 0), (330, 512), (104, 512)], (255, 206, 128, 26))
    poly(ds, [(96, 0), (150, 0), (254, 512), (176, 512)], (255, 220, 156, 20))
    composite(img, shaft, blur=14.0)

    # embers / dust bokeh
    rnd = random.Random(pal["seed"] + 8)
    dust = layer()
    dd = ImageDraw.Draw(dust)
    for _ in range(70):
        x = rnd.uniform(8, 504)
        y = rnd.uniform(24, 490)
        r = rnd.uniform(0.7, 2.6)
        a = rnd.randint(35, 130)
        col = (255, 204, 126, a) if rnd.random() < 0.72 else (176, 208, 255, a // 2)
        ellipse(dd, x, y, r, r, col)
    composite(img, dust, blur=0.5)
    return img

def draw_body(base, pal):
    """Asymmetric royal torso: flowing cloak, painted lamellar, ornate right spaulder, spear arm."""
    l = layer()
    d = ImageDraw.Draw(l)
    cloak_pts = curve_pts([(4, 512), (34, 438), (102, 368), (184, 330), (256, 322), (328, 330), (410, 362), (482, 420), (512, 512)], 22)
    poly(d, cloak_pts, c(pal["cloak_dark"]))
    panel_l = curve_pts([(4, 512), (30, 430), (96, 364), (170, 334), (214, 346), (190, 412), (150, 476), (112, 512)], 18)
    poly(d, panel_l, c(pal["cloak"]))
    panel_r = curve_pts([(300, 342), (376, 350), (456, 392), (512, 452), (512, 512), (392, 512), (356, 430), (320, 380)], 18)
    poly(d, panel_r, c(pal["cloak_dark"]))
    poly(d, curve_pts([(320, 348), (392, 362), (466, 408), (506, 464), (470, 470), (402, 420), (334, 384)], 14), c(pal["cloak"]))
    composite(base, l, blur=0.5)

    folds = layer()
    dfold = ImageDraw.Draw(folds)
    fold_specs = [(58, 430, 12, 0.1), (96, 396, 15, 0.05), (134, 368, 17, 0.02),
                  (352, 366, 14, -0.04), (392, 386, 16, -0.08), (442, 416, 18, -0.12)]
    for fx, fy, w, lean in fold_specs:
        dark = curve_pts([(fx, fy), (fx - 14 + lean * 20, fy + 58), (fx - 22, 512)], 10)
        dfold.line([P(x, y) for x, y in dark], fill=c(pal["cloak_dark"], 190), width=int(w * 0.95 * S), joint="curve")
        hi = curve_pts([(fx + w * 0.75, fy + 8), (fx - 8 + lean * 20 + w * 0.6, fy + 64), (fx - 14 + w * 0.6, 512)], 10)
        dfold.line([P(x, y) for x, y in hi], fill=c(pal["cloak"], 200), width=int(w * 0.38 * S), joint="curve")
        hi2 = curve_pts([(fx + w * 0.2, fy + 16), (fx - 12 + lean * 20, fy + 80), (fx - 16, 512)], 10)
        dfold.line([P(x, y) for x, y in hi2], fill=(255, 170, 120, 52), width=int(w * 0.16 * S), joint="curve")
    composite(base, folds, blur=2.2)

    hem = layer()
    dh = ImageDraw.Draw(hem)
    hem_pts = curve_pts([(20, 500), (52, 470), (120, 504), (156, 480)], 14)
    dh.line([P(x, y) for x, y in hem_pts], fill=c(pal["gold"], 220), width=int(4.0 * S), joint="curve")
    hem_pts2 = curve_pts([(28, 508), (58, 482), (118, 512)], 12)
    dh.line([P(x, y) for x, y in hem_pts2], fill=c(pal["gold_dark"], 200), width=int(2.2 * S), joint="curve")
    for k in range(5):
        tx = 44 + k * 22
        ty = 486 + (k % 2) * 6
        dh.line([P(tx, ty), P(tx - 2, ty + 20)], fill=c(pal["gold"], 210), width=int(2.4 * S))
        ellipse(dh, tx - 2, ty + 22, 2.6, 3.2, c(pal["gold"], 230))
    composite(base, hem, blur=0.5)

    t = layer()
    dt = ImageDraw.Draw(t)
    torso = curve_pts([(128, 512), (142, 426), (178, 356), (226, 334), (288, 334), (340, 356), (372, 424), (384, 512)], 18)
    poly(dt, torso, c(pal["armor_dark"]))
    composite(base, t, blur=0.5)

    scale = layer()
    ds = ImageDraw.Draw(scale)
    for r in range(10):
        y = 352 + r * 17
        offset = 11 if (r % 2) else 0
        for k in range(-7, 8):
            x = 256 + k * 22 + offset
            w, h = 23, 21
            pts = [(x - w / 2, y), (x + w / 2, y), (x + w / 2, y + h * 0.60), (x + w * 0.28, y + h), (x - w * 0.28, y + h), (x - w / 2, y + h * 0.60)]
            tone = 0.80 + 0.14 * math.sin((k + r * 0.6) * 1.25) + 0.08 * math.sin(r * 0.9)
            base_rgb = c(pal["armor"])[:3]
            col = (int(base_rgb[0] * tone), int(base_rgb[1] * tone * 0.95), int(base_rgb[2] * tone * 0.88), 255)
            poly(ds, pts, col)
            ds.line([P(x - w * 0.46, y + h * 0.64), P(x - w * 0.26, y + h - 1.2), P(x + w * 0.26, y + h - 1.2), P(x + w * 0.46, y + h * 0.64)], fill=(14, 11, 10, 185), width=int(1.7 * S), joint="curve")
            ds.line([P(x - w * 0.48, y + 1.4), P(x + w * 0.48, y + 1.4)], fill=c(pal["gold_dark"], 220), width=int(1.5 * S))
            ds.line([P(x - w * 0.36, y + 4.8), P(x + w * 0.36, y + 4.8)], fill=(255, 238, 198, 80), width=int(1.1 * S))
            ellipse(ds, x, y + 10.5, 1.8, 1.8, c(pal["gold"], 230))
            if (k + r) % 5 == 0:
                ellipse(ds, x, y + 10.5, 1.1, 1.1, c(pal["accent"], 240))
    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).polygon([P(x, y) for x, y in torso], fill=255)
    tm = np.asarray(mask, dtype=np.float32) / 255.0
    arr = np.asarray(scale, dtype=np.float32).copy()
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / W
    light = np.clip(1.34 - ((xx - 0.30) * 1.55 + (yy - 0.66) * 0.25), 0.36, 1.20)[..., None]
    arr[..., :3] *= light
    arr[..., :3] += np.array([130, 32, 24], dtype=np.float32) * np.exp(-(((xx - 0.52) ** 2) * 10 + ((yy - 0.98) ** 2) * 26))[..., None] * 0.26
    arr[..., :3] += np.array([38, 54, 82], dtype=np.float32) * np.clip(xx - 0.68, 0, 1)[..., None] * 0.35
    arr[..., 3] *= tm
    composite(base, Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA"), blur=0.25)

    bal = layer()
    dba = ImageDraw.Draw(bal)
    strap = [(168, 366), (184, 352), (336, 512), (306, 512)]
    poly(dba, strap, (58, 34, 20, 255), outline=c(pal["gold_dark"], 220), width=2.4)
    for k in range(6):
        t2 = k / 6.0
        bx = 174 + (318 - 174) * t2
        by = 358 + (508 - 358) * t2
        ellipse(dba, bx, by, 4.2, 4.2, c(pal["gold"], 230), outline=c(pal["gold_dark"]), width=1.0)
        ellipse(dba, bx, by, 1.8, 1.8, c(pal["accent"], 230))
    composite(base, bal, blur=0.35)

    pl = layer()
    dp = ImageDraw.Draw(pl)
    poly(dp, [(236, 350), (276, 350), (288, 512), (224, 512)], c(pal["gold_dark"]))
    poly(dp, [(242, 354), (270, 354), (279, 512), (233, 512)], c(pal["gold"]))
    for gy in (392, 430, 468, 506):
        poly(dp, [(256, gy - 13), (270, gy), (256, gy + 13), (242, gy)], c(pal["gold_dark"]))
        poly(dp, [(256, gy - 8), (264, gy), (256, gy + 8), (248, gy)], c(pal["accent"]))
        ellipse(dp, 253, gy - 2, 2.2, 2.2, (255, 255, 255, 170))
    composite(base, pl, blur=0.3)

    ch = layer()
    dch = ImageDraw.Draw(ch)
    collar = curve_pts([(158, 358), (198, 326), (256, 314), (314, 326), (354, 358), (322, 390), (256, 404), (190, 390)], 18)
    poly(dch, collar, c(pal["armor_dark"]))
    rnd = random.Random(pal["seed"] + 55)
    for _ in range(300):
        mx = rnd.uniform(166, 346)
        my = rnd.uniform(322, 400)
        if abs(mx - 256) > 92:
            continue
        col_a = rnd.randint(95, 178)
        dch.ellipse([P(mx - 3.2, my - 3.2), P(mx + 3.2, my + 3.2)], outline=(col_a, col_a - 12, col_a - 30, 200), width=int(1.3 * S))
    composite(base, ch, blur=0.4)

    g = layer()
    dg = ImageDraw.Draw(g)
    gorget = curve_pts([(182, 360), (220, 340), (256, 332), (292, 340), (330, 360), (316, 388), (288, 380), (256, 390), (224, 380), (196, 388)], 18)
    poly(dg, gorget, c(pal["gold"]), outline=c(pal["gold_dark"]), width=2.6)
    inner = curve_pts([(200, 362), (228, 347), (256, 341), (284, 347), (312, 362), (300, 377), (256, 367), (212, 377)], 16)
    poly(dg, inner, c(pal["gold_dark"]))
    for i in range(7):
        x = 200 + i * 18.6
        y = 362 - abs(i - 3) * 3.0
        ellipse(dg, x, y, 3.2, 3.2, c(pal["accent"]), outline=c(pal["gold_dark"]), width=1.1)
        ellipse(dg, x - 1, y - 1, 1.1, 1.1, (255, 255, 255, 180))
    composite(base, g, blur=0.3)

    sh = layer()
    dsh = ImageDraw.Draw(sh)
    # Sculpted layered royal spaulder: fur mantle -> large top plate -> two lames -> gold rim + rivets
    for k in range(2):
        cx = 352 + k * 6
        cy = 348 + k * 26
        rx = 70 - k * 6
        ry = 25 - k * 2
        plate = curve_pts([(cx - rx, cy + ry * 0.35), (cx - rx * 0.72, cy - ry * 0.75), (cx - rx * 0.1, cy - ry * 1.05),
                           (cx + rx * 0.6, cy - ry * 0.72), (cx + rx, cy + ry * 0.1), (cx + rx * 0.72, cy + ry * 0.95),
                           (cx, cy + ry * 1.12), (cx - rx * 0.72, cy + ry * 0.9)], 14)
        poly(dsh, plate, c(pal["armor_dark"]) if k else c(pal["armor_dark"]), outline=c(pal["gold_dark"]), width=2.8)
        inner_plate = curve_pts([(cx - rx * 0.88, cy + ry * 0.18), (cx - rx * 0.62, cy - ry * 0.55), (cx - rx * 0.05, cy - ry * 0.82),
                                 (cx + rx * 0.52, cy - ry * 0.52), (cx + rx * 0.84, cy + ry * 0.02), (cx + rx * 0.58, cy + ry * 0.72),
                                 (cx, cy + ry * 0.86), (cx - rx * 0.62, cy + ry * 0.68)], 14)
        tone = c(pal["armor"]) if k == 0 else (int(c(pal["armor"])[0] * 0.9), int(c(pal["armor"])[1] * 0.88), int(c(pal["armor"])[2] * 0.86), 255)
        poly(dsh, inner_plate, tone)
        # top-light arc + bottom reflected crimson bounce
        dsh.arc([P(cx - rx * 0.72, cy - ry * 0.72), P(cx + rx * 0.56, cy + ry * 0.42)], 198, 304, fill=(255, 240, 210, 160), width=int(3.0 * S))
        dsh.arc([P(cx - rx * 0.86, cy - ry * 0.62), P(cx + rx * 0.86, cy + ry * 0.82)], 12, 168, fill=(130, 34, 26, 110), width=int(2.6 * S))
        # gold edge band
        dsh.arc([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], 190, 350, fill=c(pal["gold_dark"]), width=int(3.4 * S))
        dsh.arc([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], 205, 335, fill=c(pal["gold"]), width=int(2.0 * S))
        # embossed palmette / rivets along the plate
        for j in range(5):
            ax = cx - 34 + j * 17
            ay = cy + 2 + math.sin(j * 0.9) * 3 - k * 2
            ellipse(dsh, ax, ay, 3.4, 3.4, c(pal["gold"]), outline=c(pal["gold_dark"]), width=1.2)
            ellipse(dsh, ax - 1.0, ay - 1.0, 1.1, 1.1, (255, 246, 214, 190))
        if k < 1:
            dsh.line([P(cx - rx * 0.5, cy + ry * 0.86), P(cx, cy + ry * 1.04), P(cx + rx * 0.5, cy + ry * 0.84)], fill=(16, 12, 10, 185), width=int(2.2 * S), joint="curve")
    ellipse(dsh, 366, 344, 15, 14, c(pal["gold"]), outline=c(pal["gold_dark"]), width=2.0)
    for a in range(10):
        ang = a * math.tau / 10
        dsh.line([P(366 + math.cos(ang) * 12, 344 + math.sin(ang) * 11), P(366 + math.cos(ang) * 19, 344 + math.sin(ang) * 18)], fill=c(pal["gold"], 230), width=int(2.2 * S))
    ellipse(dsh, 366, 344, 5.5, 5.5, c(pal["accent"]))
    ellipse(dsh, 150, 372, 46, 20, c(pal["armor_dark"]), outline=c(pal["gold_dark"]), width=3.0)
    ellipse(dsh, 146, 369, 38, 15, c(pal["armor"]))
    dsh.arc([P(108, 355), P(184, 390)], 195, 345, fill=c(pal["gold"]), width=int(3.6 * S))
    ellipse(dsh, 132, 372, 4.0, 4.0, c(pal["accent"]), outline=c(pal["gold_dark"]), width=1.0)
    composite(base, sh, blur=0.45)

    clasp = layer()
    dc = ImageDraw.Draw(clasp)
    ellipse(dc, 256, 384, 25, 25, c(pal["gold"]), outline=c(pal["gold_dark"]), width=3.0)
    ellipse(dc, 256, 384, 18, 18, c(pal["gold_dark"]))
    ellipse(dc, 256, 384, 12, 12, c(pal["accent"]), outline=c(pal["gold"]), width=2.0)
    for a in range(12):
        ang = a * math.pi / 6
        dc.line([P(256 + math.cos(ang) * 12, 384 + math.sin(ang) * 12), P(256 + math.cos(ang) * 18, 384 + math.sin(ang) * 18)], fill=c(pal["gold"]), width=int(2.0 * S))
    ellipse(dc, 251, 378, 4.0, 4.0, (255, 250, 230, 190))
    composite(base, clasp, blur=0.3)

    arm = layer()
    dar = ImageDraw.Draw(arm)
    dar.line([P(430, 512), P(458, 160)], fill=(82, 56, 30, 255), width=int(9.0 * S))
    dar.line([P(434, 500), P(460, 176)], fill=(148, 108, 62, 170), width=int(2.6 * S))
    poly(dar, [(458, 160), (446, 118), (458, 62), (470, 118)], (198, 204, 214, 255), outline=(76, 82, 96, 255), width=2.4)
    dar.line([P(458, 156), P(458, 74)], fill=(244, 246, 250, 170), width=int(2.0 * S))
    dar.line([P(448, 150), P(470, 152)], fill=c(pal["gold"]), width=int(5.0 * S))
    poly(dar, [(462, 140), (508, 162), (486, 186), (462, 174)], (pal["banner"][0], pal["banner"][1], pal["banner"][2], 245), outline=c(pal["gold"], 200), width=2.0)
    poly(dar, curve_pts([(352, 438), (408, 426), (432, 444), (424, 486), (382, 500), (348, 476)], 12), c(pal["armor_dark"]), outline=c(pal["gold_dark"]), width=2.6)
    for k in range(4):
        fx = 372 + k * 13
        ellipse(dar, fx, 452 + k * 2, 8, 11, c(pal["armor"]), outline=c(pal["gold_dark"]), width=1.8)
    ellipse(dar, 420, 452, 7, 13, c(pal["gold"]), outline=c(pal["gold_dark"]), width=1.6)
    composite(base, arm, blur=0.4)

def draw_neck(base, pal):
    n = layer()
    dn = ImageDraw.Draw(n)
    neck = curve_pts([(210, 302), (204, 366), (244, 394), (272, 392), (306, 360), (300, 300)], 12)
    poly(dn, neck, c(pal["skin_dark"]))
    ellipse(dn, 250, 368, 44, 22, c(pal["skin_shadow"], 165))
    # tendon highlights
    dn.line([P(226, 330), P(222, 376)], fill=c(pal["skin"]), width=int(4.0 * S))
    dn.line([P(282, 326), P(286, 372)], fill=c(pal["skin_shadow"], 180), width=int(5.0 * S))
    composite(base, n, blur=0.8)


def draw_neck_head(base, pal, with_neck=True):
    if with_neck:
        draw_neck(base, pal)
    e = layer()
    de = ImageDraw.Draw(e)
    for side in (-1, 1):
        ex = 256 + side * (70 if side < 0 else 67)
        ey = 228 + (2 if side > 0 else 0)
        ellipse(de, ex, ey, 10, 21, c(pal["skin_dark"]), outline=c(pal["skin_line"]), width=1.5)
        ellipse(de, ex + side * 1.5, ey, 4, 10, c(pal["skin_shadow"], 185))
    composite(base, e, blur=0.6)

    face_pts = curve_pts([
        (250, 116), (290, 126), (316, 160), (324, 208), (318, 254), (302, 294),
        (282, 330), (256, 344), (232, 332), (209, 308), (188, 274), (176, 230),
        (182, 182), (206, 138),
    ], 22)
    fm = layer()
    df = ImageDraw.Draw(fm)
    poly(df, face_pts, c(pal["skin"]))
    composite(base, fm)

    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).polygon([P(x, y) for x, y in face_pts], fill=255)
    m = np.asarray(mask, dtype=np.float32) / 255.0
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / W
    base_col = np.array(c(pal["skin"])[:3], dtype=np.float32)
    shade_col = np.array(c(pal["skin_shadow"])[:3], dtype=np.float32)
    dark_col = np.array(c(pal["skin_dark"])[:3], dtype=np.float32)
    hi_col = np.array(c(pal["skin_hi"])[:3], dtype=np.float32)
    side_shadow = np.clip((xx - 0.43) * 3.4 + (yy - 0.34) * 0.55, 0, 1)[..., None]
    face_rgb = base_col * (1 - side_shadow * 0.86) + dark_col * (side_shadow * 0.86)
    # warm key light sweeping across the lit left cheek / brow
    key_warm = np.exp(-(((xx - 0.30) ** 2) * 34 + ((yy - 0.44) ** 2) * 28))[..., None]
    face_rgb = face_rgb * (1 - key_warm * 0.30) + hi_col * key_warm * 0.30
    for sx in (0.365, 0.625):
        sock = np.exp(-(((xx - sx) ** 2) * 210 + ((yy - 0.438) ** 2) * 560))[..., None]
        face_rgb = face_rgb * (1 - sock * 0.46) + shade_col * sock * 0.46
    top_sh = np.clip((0.295 - yy) * 3.4, 0, 1)[..., None]
    face_rgb = face_rgb * (1 - top_sh * 0.34) + shade_col * top_sh * 0.34
    hi_mask = (np.exp(-(((xx - 0.305) ** 2) * 85 + ((yy - 0.305) ** 2) * 120))
               + np.exp(-(((xx - 0.33) ** 2) * 120 + ((yy - 0.505) ** 2) * 210)) * 0.85
               + np.exp(-(((xx - 0.50) ** 2) * 260 + ((yy - 0.255) ** 2) * 460)) * 0.50
               + np.exp(-(((xx - 0.285) ** 2) * 420 + ((yy - 0.61) ** 2) * 130)) * 0.35)[..., None]
    hi_mask = np.clip(hi_mask, 0, 1)
    face_rgb = face_rgb * (1 - hi_mask * 0.40) + hi_col * hi_mask * 0.40
    hollow = np.exp(-(((np.abs(xx - 0.5) - 0.088) ** 2) * 260 + ((yy - 0.555) ** 2) * 180))[..., None]
    face_rgb = face_rgb * (1 - hollow * 0.30) + shade_col * hollow * 0.30
    bounce = np.exp(-(((np.abs(xx - 0.5) - 0.112) ** 2) * 420 + ((yy - 0.61) ** 2) * 170))[..., None]
    face_rgb = face_rgb + np.array(c(pal["blush"])[:3], dtype=np.float32) * bounce * 0.18
    # warm/red cheeks + nose + forehead cooler highlight
    cheek_glow = np.exp(-(((np.abs(xx - 0.5) - 0.065) ** 2) * 320 + ((yy - 0.535) ** 2) * 300))[..., None]
    face_rgb = face_rgb * (1 - cheek_glow * 0.18) + np.array(c(pal["blush"])[:3], dtype=np.float32) * cheek_glow * 0.18
    # skin micro-texture / pores
    rng = np.random.default_rng(pal["seed"] + 3)
    pores = rng.normal(0, 1, (W, W)).astype(np.float32)
    pores = np.asarray(Image.fromarray(((pores * 24) + 128).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)), dtype=np.float32) / 255.0 - 0.5
    face_rgb = face_rgb + pores[..., None] * 5.0 * m[..., None]
    # jaw stubble tint
    stubble = (np.clip((yy - 0.575) * 9.0, 0, 1) * np.exp(-(((xx - 0.5) ** 2) * 22)))[..., None]
    face_rgb = face_rgb * (1 - stubble * 0.22) + np.array([64, 58, 62], dtype=np.float32) * stubble * 0.22
    arr = np.asarray(base, dtype=np.float32).copy()
    arr[..., :3] = arr[..., :3] * (1 - m[..., None]) + face_rgb * m[..., None]
    base.paste(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA"))

    soft_ellipse(base, 206, 262, 22, 12, c(pal["blush"], 46), blur=8)
    soft_ellipse(base, 300, 260, 22, 12, c(pal["blush"], 34), blur=8)
    soft_ellipse(base, 232, 166, 42, 14, c(pal["skin_hi"], 50), blur=9)
    soft_ellipse(base, 256, 344, 26, 13, c(pal["skin_shadow"], 120), blur=5)

def draw_eyes(base, pal):
    l = layer()
    d = ImageDraw.Draw(l)
    eye_y = 228
    for side in (-1, 1):
        cx = 256 + side * 31
        ellipse(d, cx + side, eye_y - 2, 24, 12, c(pal["skin_shadow"], 140))
        ellipse(d, cx + side * 3, eye_y - 8, 22, 7, c(pal["skin_shadow"], 110))
        d.line([P(cx + side * 22, eye_y - 2), P(cx + side * 29, eye_y - 4)], fill=c(pal["skin_shadow"], 110), width=int(1.6 * S))
        d.line([P(cx + side * 22, eye_y + 2), P(cx + side * 29, eye_y + 4)], fill=c(pal["skin_shadow"], 90), width=int(1.4 * S))
    composite(base, l, blur=2.4)
    e = layer()
    de = ImageDraw.Draw(e)
    for side in (-1, 1):
        cx = 256 + side * 33
        sq = 0.96 if side > 0 else 1.0
        eye_pts = curve_pts([(cx - 15.0, eye_y + 1.6), (cx - 7.0, eye_y - 4.2 * sq), (cx + 6.0, eye_y - 4.8 * sq),
                             (cx + 15.0, eye_y + 1.4), (cx + 6.5, eye_y + 4.2), (cx - 7.0, eye_y + 4.4)], 12)
        poly(de, eye_pts, c(pal["sclera"]))
        ellipse(de, cx, eye_y - 3.6, 14.0, 3.2, c(pal["skin_shadow"], 120))
        ellipse(de, cx - side * 9, eye_y + 1.2, 4.6, 3.0, (96, 60, 44, 100))
        ix = cx - side * 1.8 - 0.6
        ellipse(de, ix, eye_y - 0.4, 5.0, 5.2, c(pal["iris"]), outline=c(pal["iris_dark"]), width=1.3)
        ellipse(de, ix, eye_y - 0.4, 2.4, 2.8, (10, 8, 7, 255))
        ellipse(de, ix - 1.6, eye_y - 1.9, 1.25, 1.25, (255, 248, 230, 230))
        de.arc([P(ix - 4.0, eye_y - 4.0), P(ix + 4.0, eye_y + 3.8)], 20, 160, fill=c(pal["gold"], 110), width=int(0.9 * S))
        top = curve_pts([(cx - 16.0, eye_y + 1.8), (cx - 7.5, eye_y - 5.6 * sq), (cx + 6.5, eye_y - 5.8 * sq), (cx + 16.5, eye_y + 1.5)], 14)
        de.line([P(x, y) for x, y in top], fill=c(pal["line"]), width=int(3.0 * S), joint="curve")
        crease = curve_pts([(cx - 14, eye_y - 9.0), (cx - 3, eye_y - 12.5), (cx + 11, eye_y - 11.0), (cx + 17, eye_y - 6.0)], 12)
        de.line([P(x, y) for x, y in crease], fill=c(pal["skin_line"], 175), width=int(1.5 * S), joint="curve")
        bottom = curve_pts([(cx - 14, eye_y + 4.5), (cx, eye_y + 6.8), (cx + 14, eye_y + 4.0)], 10)
        de.line([P(x, y) for x, y in bottom], fill=c(pal["skin_line"], 185), width=int(1.1 * S), joint="curve")
        bag = curve_pts([(cx - 13, eye_y + 10.5), (cx, eye_y + 12.4), (cx + 13, eye_y + 9.6)], 10)
        de.line([P(x, y) for x, y in bag], fill=c(pal["skin_shadow"], 120), width=int(1.5 * S), joint="curve")
        ellipse(de, cx - side * 16.0, eye_y + 2.2, 2.1, 1.7, c(pal["skin_dark"], 200))
        by = eye_y - 19 - (2 if side > 0 else 0)
        inner = cx - side * 24
        outer = cx + side * 24
        brow_pts = [(inner, by + 8), (inner + side * 8, by + 1), (cx, by - 3), (outer - side * 6, by - 1),
                    (outer, by + 5), (outer - side * 5, by + 7), (cx, by + 3), (inner + side * 9, by + 7)]
        poly(de, brow_pts, c(pal["brow"]))
        rnd = random.Random(pal["seed"] + 90 + side)
        for _ in range(18):
            bx = inner + rnd.uniform(0, 46)
            de.line([P(bx, by + rnd.uniform(0, 5)), P(bx + side * rnd.uniform(2, 5), by - rnd.uniform(3, 6))], fill=c(pal["beard_hi"], 125), width=int(0.9 * S))
    composite(base, e, blur=0.3)

def draw_nose_lips(base, pal):
    l = layer()
    d = ImageDraw.Draw(l)
    poly(d, curve_pts([(261, 208), (269, 242), (277, 260), (271, 270), (259, 274), (250, 268), (254, 246), (256, 208)], 14), c(pal["skin_shadow"], 125))
    poly(d, curve_pts([(273, 220), (280, 248), (286, 264), (277, 272), (271, 262), (269, 242), (264, 220)], 12), c(pal["skin_dark"], 95))
    poly(d, curve_pts([(247, 265), (241, 269), (243, 273), (251, 273)], 8), c(pal["skin_shadow"], 155))
    ellipse(d, 258, 272, 17, 6.8, c(pal["skin_shadow"], 140))
    composite(base, l, blur=1.6)
    hi = layer()
    dh = ImageDraw.Draw(hi)
    dh.line([P(249, 206), P(247, 236), P(251, 252)], fill=c(pal["skin_hi"], 120), width=int(3.2 * S))
    ellipse(dh, 252, 262, 5.0, 4.2, c(pal["skin_hi"], 150))
    ellipse(dh, 246, 256, 2.2, 2.0, (255, 242, 224, 110))
    composite(base, hi, blur=1.8)
    nl = layer()
    dn = ImageDraw.Draw(nl)
    ellipse(dn, 243, 268, 5.0, 3.6, c(pal["skin_dark"], 150))
    ellipse(dn, 270, 267, 5.6, 3.8, c(pal["skin_dark"], 170))
    ellipse(dn, 243, 270, 2.4, 1.5, c(pal["nose_dark"], 205))
    ellipse(dn, 268, 270, 2.6, 1.6, c(pal["nose_dark"], 215))
    ellipse(dn, 256, 272, 13, 3.6, c(pal["skin_shadow"], 90))
    # nasolabial folds + cheek crease
    dn.line([P(232, 274), P(222, 294)], fill=c(pal["skin_shadow"], 85), width=int(1.8 * S))
    dn.line([P(283, 274), P(294, 294)], fill=c(pal["skin_shadow"], 110), width=int(1.8 * S))
    composite(base, nl, blur=1.15)

    # stern thin lips
    lp = layer()
    dl = ImageDraw.Draw(lp)
    upper = curve_pts([(231, 298), (244, 292), (252, 294), (256, 293), (260, 294), (268, 292), (281, 298), (268, 302), (256, 301), (244, 302)], 10)
    lower = curve_pts([(238, 300), (256, 302), (274, 300), (266, 307), (256, 309), (246, 307)], 10)
    poly(dl, upper, c(pal["lip_upper"]))
    poly(dl, lower, c(pal["lip_lower"]))
    ellipse(dl, 256, 305, 9, 1.8, c(pal["skin_hi"], 90))
    dl.line([P(234, 298), P(245, 300), P(256, 299), P(267, 300), P(278, 298)], fill=c(pal["line"], 180), width=int(1.7 * S), joint="curve")
    composite(base, lp, blur=0.25)
    soft_ellipse(base, 256, 315, 18, 4.5, c(pal["skin_shadow"], 130), blur=1.8)
    # chin cleft + highlight
    soft_ellipse(base, 250, 330, 12, 7, c(pal["skin_hi"], 42), blur=4.0)
    ImageDraw.Draw(base).line([P(256, 320), P(256, 332)], fill=c(pal["skin_shadow"], 110), width=int(1.6 * S))

def draw_hair_beard(base, pal):
    """Layered beard/moustache with wavy locks, hundreds of strands and sheen."""
    long_beard = pal["beard_len"] > 0.5
    l = layer()
    d = ImageDraw.Draw(l)
    beard_col = c(pal["beard"])
    for side in (-1, 1):
        pts = curve_pts([(256 + side * 60, 220), (256 + side * 73, 240), (256 + side * 72, 286), (256 + side * 55, 310),
                         (256 + side * 50, 262), (256 + side * 54, 238)], 12)
        poly(d, pts, beard_col)
    if long_beard:
        pts = curve_pts([(192, 258), (204, 292), (227, 306), (244, 295), (256, 289), (268, 295), (285, 306), (308, 292), (320, 258),
                         (321, 302), (307, 340), (288, 370), (270, 387), (256, 396), (242, 387), (224, 370), (205, 340), (191, 302)], 18)
    else:
        pts = curve_pts([(194, 258), (207, 292), (230, 305), (245, 295), (256, 290), (267, 295), (282, 305), (305, 292), (318, 258),
                         (317, 298), (301, 330), (278, 350), (256, 357), (234, 350), (211, 330), (195, 298)], 18)
    poly(d, pts, beard_col)
    composite(base, l, blur=0.6)

    bm = Image.new("L", (W, W), 0)
    ImageDraw.Draw(bm).polygon([P(x, y) for x, y in pts], fill=255)
    bm_arr = np.asarray(bm, dtype=np.float32) / 255.0
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / W
    bcol = np.array(c(pal["beard"])[:3], dtype=np.float32)
    bhi = np.array(c(pal["beard_hi"])[:3], dtype=np.float32)
    bdk = np.array(c(pal["beard_dark"])[:3], dtype=np.float32)
    lit = np.clip(1.15 - ((xx - 0.36) * 2.8 + (yy - 0.56) * 1.3), 0, 1)[..., None]
    brgb = bdk * (1 - lit) + bcol * lit
    sheen = np.exp(-(((xx - 0.39) ** 2) * 55 + ((yy - 0.65) ** 2) * 240))[..., None]
    brgb = brgb * (1 - sheen * 0.50) + bhi * sheen * 0.50
    rim = np.clip((xx - 0.63) * 6.0, 0, 1)[..., None]
    brgb += np.array([120, 58, 30], dtype=np.float32) * rim * 0.25
    arr = np.asarray(base, dtype=np.float32).copy()
    arr[..., :3] = arr[..., :3] * (1 - bm_arr[..., None]) + brgb * bm_arr[..., None]
    base.paste(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA"))

    m = layer()
    dm = ImageDraw.Draw(m)
    for side in (-1, 1):
        mp = [(256, 282), (256 + side * 21, 283), (256 + side * 38, 293), (256 + side * 43, 303),
              (256 + side * 29, 304), (256 + side * 10, 296), (256, 291)]
        poly(dm, curve_pts(mp, 12), c(pal["mustache"]))
    ellipse(dm, 256, 321, 12, 10, c(pal["mustache"]))
    composite(base, m, blur=0.45)

    st = layer()
    ds = ImageDraw.Draw(st)
    rnd = random.Random(pal["seed"] + 7)
    y_bottom = 392 if long_beard else 354
    for _ in range(430):
        x = rnd.uniform(188, 324)
        y = rnd.uniform(282, y_bottom)
        if abs(x - 256) > 68 - (y - 300) * 0.29:
            continue
        length = rnd.uniform(6, 22)
        dx = (x - 256) / 55.0 * 6.0 + math.sin(y * 0.09 + _ * 0.7) * 2.6 + rnd.uniform(-3, 3)
        col = bhi if rnd.random() < 0.30 else bdk
        a = rnd.randint(40, 135)
        ds.line([P(x, y), P(x + dx * 0.5, y + length * 0.55), P(x + dx, y + length)],
                fill=(int(col[0]), int(col[1]), int(col[2]), a), width=int(rnd.uniform(0.9, 2.1) * S), joint="curve")
    for side in (-1, 1):
        for _ in range(34):
            tt = rnd.random()
            x = 256 + side * (4 + tt * 38)
            y = 285 + tt * 16 + rnd.uniform(-2, 2)
            ds.line([P(x, y), P(x + side * rnd.uniform(2, 5), y + rnd.uniform(3, 9))],
                    fill=(int(bhi[0]), int(bhi[1]), int(bhi[2]), rnd.randint(50, 140)), width=int(1.1 * S))
    composite(base, st, blur=0.2)

    if pal.get("grey", 0) > 0:
        gr = layer()
        dg = ImageDraw.Draw(gr)
        rnd = random.Random(pal["seed"] + 21)
        for _ in range(int(150 * pal["grey"])):
            x = rnd.uniform(200, 312)
            y = rnd.uniform(292, y_bottom - 4)
            if abs(x - 256) > 58 - (y - 300) * 0.25:
                continue
            dg.line([P(x, y), P(x + rnd.uniform(-4, 4), y + rnd.uniform(5, 17))], fill=(224, 218, 206, rnd.randint(60, 160)), width=int(1.3 * S))
        composite(base, gr, blur=0.2)
    soft_ellipse(base, 256, 150, 72, 20, c(pal["hair"], 155), blur=5)

def draw_turban(base, pal):
    """Ornate royal headwear: layered turban with brocade, jewel, plume; or steel helmet with coif."""
    l = layer()
    d = ImageDraw.Draw(l)
    tc = c(pal["turban"])
    td = c(pal["turban_dark"])
    th = c(pal["turban_hi"])
    if pal["headwear"] == "helmet":
        # chainmail aventail behind helmet
        coif = curve_pts([(150, 246), (156, 312), (196, 352), (256, 368), (316, 352), (356, 312), (362, 246), (330, 300), (256, 316), (182, 300)], 14)
        poly(d, coif, c(pal["armor_dark"]))
        rnd = random.Random(pal["seed"] + 19)
        for _ in range(260):
            mx = rnd.uniform(152, 360)
            my = rnd.uniform(250, 360)
            if abs(mx - 256) > 108 - (my - 260) * 0.4:
                continue
            a = rnd.randint(90, 170)
            d.ellipse([P(mx - 3.2, my - 3.2), P(mx + 3.2, my + 3.2)], outline=(a + 36, a + 30, a + 12, 190), width=int(1.3 * S))
        dome = curve_pts([(176, 188), (184, 128), (224, 92), (288, 92), (330, 126), (336, 188), (256, 174)], 16)
        poly(d, dome, c(pal["helmet"]), outline=c(pal["gold"]), width=3.4)
        ellipse(d, 236, 128, 36, 18, (232, 236, 240, 70))
        dome_shade = curve_pts([(262, 96), (300, 104), (330, 130), (336, 186), (300, 176), (282, 132)], 12)
        poly(d, dome_shade, (18, 20, 26, 95))
        # damascened gold calligraphy band + brow band
        band = curve_pts([(178, 178), (256, 162), (334, 178), (332, 198), (256, 182), (180, 198)], 12)
        poly(d, band, c(pal["gold"]), outline=c(pal["gold_dark"]), width=1.8)
        for i in range(11):
            x = 190 + i * 13
            y = 180 - math.sin((i / 10.0) * math.pi) * 10
            d.line([P(x, y - 4), P(x + 5, y + 1), P(x, y + 5)], fill=c(pal["gold_dark"]), width=int(1.4 * S))
        # nasal guard + brow gem
        poly(d, [(252, 182), (261, 182), (260, 232), (256, 242), (253, 232)], c(pal["gold"]), outline=c(pal["gold_dark"]), width=1.3)
        ellipse(d, 256, 178, 9, 9, c(pal["accent"]), outline=c(pal["gold_dark"]), width=1.6)
        ellipse(d, 253, 175, 2.2, 2.2, (255, 255, 255, 200))
        # spike & crimson horsehair crest
        d.line([P(256, 92), P(256, 58)], fill=c(pal["gold"]), width=int(3.0 * S))
        crest = curve_pts([(256, 62), (282, 38), (318, 42), (304, 66), (280, 78), (266, 94)], 10)
        poly(d, crest, c(pal["plume"]), outline=c(pal["gold_dark"]), width=1.6)
        ellipse(d, 256, 56, 4.0, 4.0, c(pal["gold"]))
        # rich fur collar around neck
        fur = curve_pts([(142, 258), (164, 326), (200, 350), (256, 362), (312, 350), (348, 326), (370, 258), (332, 314), (256, 330), (180, 314)], 14)
        poly(d, fur, c(pal["fur"]))
        rnd = random.Random(pal["seed"] + 3)
        for _ in range(210):
            fx = rnd.uniform(148, 364)
            fy = rnd.uniform(262, 354)
            if abs(fx - 256) > 86 and fy > 322:
                continue
            fl = rnd.uniform(5, 13)
            fc = (222, 208, 184, rnd.randint(90, 190)) if rnd.random() < 0.42 else (66, 52, 40, rnd.randint(80, 160))
            d.line([P(fx, fy), P(fx + rnd.uniform(-2, 2), fy + fl)], fill=fc, width=int(1.5 * S))
    else:
        base_pts = curve_pts([(256, 62), (324, 82), (350, 138), (338, 184), (286, 168), (226, 168), (174, 184), (162, 138), (188, 82)], 18)
        poly(d, base_pts, td)
        wraps = [
            [(164, 152), (192, 104), (266, 88), (336, 120), (342, 158), (292, 134), (224, 134)],
            [(170, 126), (204, 82), (280, 68), (338, 100), (324, 124), (272, 100), (214, 108)],
            [(184, 100), (218, 66), (284, 56), (328, 80), (304, 96), (258, 82), (214, 88)],
            [(202, 78), (234, 48), (278, 40), (304, 54), (286, 70), (252, 66), (224, 74)],
        ]
        for i, wp in enumerate(wraps):
            pts = curve_pts(wp, 16)
            col = tc if i % 2 == 0 else td
            poly(d, pts, col)
            hl = curve_pts([(wp[1][0] + 10, wp[1][1] + 6), (wp[2][0], wp[2][1] + 8), (wp[3][0] - 10, wp[3][1] + 4)], 12)
            d.line([P(x, y) for x, y in hl], fill=(th[0], th[1], th[2], 165), width=int(2.6 * S), joint="curve")
            # woven gold stripe along lower edge of some wraps
            if i in (0, 2):
                gl = curve_pts([(wp[0][0] + 14, wp[0][1] + 4), (wp[2][0], wp[2][1] - 10), (wp[3][0] - 14, wp[3][1] + 2)], 12)
                d.line([P(x, y) for x, y in gl], fill=c(pal["gold"], 180), width=int(1.8 * S), joint="curve")
        band = curve_pts([(174, 166), (256, 148), (338, 166), (336, 188), (256, 172), (176, 188)], 14)
        poly(d, band, c(pal["gold"]), outline=c(pal["gold_dark"]), width=1.8)
        for i in range(9):
            x = 186 + i * 17.5
            y = 177 - math.sin((i / 8.0) * math.pi) * 9
            ellipse(d, x, y, 2.4, 2.4, c(pal["accent"]) if i % 2 else c(pal["gold_dark"]))
        # central jewel in ornate gold setting
        ellipse(d, 256, 174, 13, 14, c(pal["gold_dark"]))
        ellipse(d, 256, 174, 10.5, 11.5, c(pal["accent"]), outline=c(pal["gold"]), width=2.4)
        ellipse(d, 252, 170, 3.0, 3.0, (255, 255, 255, 210))
        # aigrette / plume + pearl chain
        if pal.get("crest", True):
            for k, off in enumerate((0, 8, -7)):
                crest = curve_pts([(254 + off * 0.4, 60), (270 + off, 26 + abs(off)), (296 + off, 18 + abs(off) * 2),
                                   (304 + off, 34 + abs(off)), (282 + off, 52), (266 + off * 0.5, 74)], 10)
                pc = c(pal["plume"])
                col = pc if k == 0 else (pc[0] // 2, pc[1] // 2, pc[2] // 2, 230)
                poly(d, crest, col, outline=c(pal["gold_dark"], 200), width=1.2)
            ellipse(d, 296, 30, 5, 5, c(pal["gold"]))
            d.line([P(256, 62), P(262, 22)], fill=c(pal["gold"]), width=int(2.8 * S))
        # side tassel & chain
        for k in range(4):
            d.line([P(330, 168 + k * 3), P(342 + k * 2, 192 + k * 7)], fill=c(pal["gold"], 220), width=int(2.4 * S))
            ellipse(d, 342 + k * 2, 194 + k * 7, 2.6, 3.0, c(pal["accent"]))
    composite(base, l, blur=0.4)
    r = layer()
    dr = ImageDraw.Draw(r)
    dr.arc([P(172, 70), P(338, 214)], 200, 300, fill=(255, 218, 150, 140), width=int(3.6 * S))
    composite(base, r, blur=1.8)


def kuwahara(img, radius=2):
    """Numpy Kuwahara oil-paint filter (4-quadrant min-variance mean)."""
    arr = np.asarray(img, dtype=np.float32)[..., :3]
    h, w, _ = arr.shape
    r = radius
    k = r + 1
    padded = np.pad(arr, ((r, r), (r, r), (0, 0)), mode="edge")

    def box_stats(sub):
        cs = np.cumsum(np.cumsum(sub, axis=0), axis=1)
        cs = np.pad(cs, ((1, 0), (1, 0), (0, 0)))
        total = cs[k:, k:] - cs[:-k, k:] - cs[k:, :-k] + cs[:-k, :-k]
        mean = total / (k * k)
        cs2 = np.cumsum(np.cumsum(sub * sub, axis=0), axis=1)
        cs2 = np.pad(cs2, ((1, 0), (1, 0), (0, 0)))
        tot2 = cs2[k:, k:] - cs2[:-k, k:] - cs2[k:, :-k] + cs2[:-k, :-k]
        m2 = tot2 / (k * k)
        var = np.maximum(m2 - mean * mean, 0).sum(axis=2, keepdims=True)
        return mean[:h, :w], var[:h, :w]

    best_var = None
    best_mean = None
    for oy in (0, r):
        for ox in (0, r):
            sub = padded[oy:oy + h + r, ox:ox + w + r]
            m, var = box_stats(sub)
            if best_var is None:
                best_var = var
                best_mean = m
            else:
                mask = var < best_var
                best_mean = np.where(mask, m, best_mean)
                best_var = np.where(mask, var, best_var)
    return Image.fromarray(np.clip(best_mean, 0, 255).astype(np.uint8), "RGB")


def finish(img, pal):
    """Painterly grade: oil filter, brush grain, warm rim light, vignette."""
    small = img.resize((512, 512), Image.LANCZOS)
    oil = kuwahara(small, 2)
    blended = Image.blend(small.convert("RGB"), oil, 0.56)
    # local contrast (oil-paint edge definition) + soft glow around warm highlights
    arr = np.asarray(blended, dtype=np.float32).copy()
    soft = np.asarray(blended.filter(ImageFilter.GaussianBlur(2.2)), dtype=np.float32)
    arr = arr + (arr - soft) * 0.22
    lum = arr.mean(axis=2, keepdims=True)
    hi_glow = np.clip((lum - 170.0) / 85.0, 0.0, 1.0)
    arr = arr + hi_glow * np.array([28.0, 18.0, 4.0], dtype=np.float32)
    # deeper cloth/fur shadows: crush low-mid tones into rich royal darks
    shadow = np.clip((110.0 - lum) / 110.0, 0.0, 1.0)
    arr = arr * (1.0 - shadow * 0.14) + np.array([8.0, 12.0, 22.0], dtype=np.float32) * shadow * 0.14
    rng = np.random.default_rng(pal["seed"])
    # coarse + fine canvas noise
    n_coarse = rng.normal(0, 1, (128, 128)).astype(np.float32)
    n_coarse = np.asarray(Image.fromarray(((n_coarse * 32) + 128).clip(0, 255).astype(np.uint8)).resize((512, 512), Image.BICUBIC), dtype=np.float32) / 255.0 - 0.5
    n_fine = rng.normal(0, 1, (512, 512)).astype(np.float32) * 0.5
    # diagonal brush streaks
    streak = rng.normal(0, 1, (512, 512)).astype(np.float32)
    streak = np.asarray(Image.fromarray(((streak * 26) + 128).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.1)), dtype=np.float32) / 255.0 - 0.5
    # direction stretch: average along diagonal
    streak = (streak + np.roll(np.roll(streak, 1, axis=0), 1, axis=1) + np.roll(np.roll(streak, -1, axis=0), -1, axis=1)) / 3.0
    grain = (n_coarse * 8.0 + n_fine * 2.2 + streak * 9.0)
    arr += grain[..., None]
    # warm rim light top-left and cool fill bottom-right
    yy, xx = np.mgrid[0:512, 0:512].astype(np.float32) / 512.0
    rim = np.exp(-(((xx - 0.08) ** 2) * 4.5 + ((yy - 0.06) ** 2) * 4.5))[..., None]
    arr += np.array([255, 188, 108], dtype=np.float32) * rim * 0.20
    cool = np.exp(-(((xx - 0.92) ** 2) * 4.0 + ((yy - 0.92) ** 2) * 4.0))[..., None]
    arr += np.array([70, 96, 140], dtype=np.float32) * cool * 0.10
    # lens vignette
    vig = np.clip(1.0 - ((((xx - 0.5) * 1.22) ** 2 + ((yy - 0.48) * 1.18) ** 2) ** 0.5 - 0.40) * 0.95, 0.52, 1.0)[..., None]
    arr *= vig
    # rich filmic contrast curve
    arr = np.clip((arr - 118.0) * 1.06 + 124.0, 0, 255)
    # subtle painterly warm-cool split tone
    arr[..., 0] += 4.0
    arr[..., 2] -= 3.0
    out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    path = OUT_DIR / f"{pal['name']}.png"
    out.save(path, optimize=True)
    print(f"PAINTED {path.name} {out.size[0]}x{out.size[1]}")


PALETTES = {
    "ardeshir": {
        "seed": 11, "headwear": "turban", "beard_len": 1.0, "grey": 0.85, "crest": True,
        "bg_top": (26, 36, 62), "bg_bot": (54, 28, 22), "glow": (150, 96, 44), "rim": (140, 32, 30), "banner": (150, 30, 36),
        "cloak": "#5a1018", "cloak_dark": "#2c060c",
        "armor": "#8d8f96", "armor_dark": "#3a3d46",
        "gold": "#d9ae45", "gold_dark": "#7d5a17",
        "accent": "#2fb3b6",
        "skin": "#c68c5e", "skin_hi": "#efc08e", "skin_dark": "#9c6540", "skin_shadow": "#5f3620", "skin_line": "#7a4a2c",
        "blush": "#b8503a", "brow": "#211512", "line": "#140d0b", "iris": "#6d4a24", "iris_dark": "#2a1a0d",
        "sclera": "#efe6d6", "nose_dark": "#3c2214",
        "lip_upper": "#7c3a30", "lip_lower": "#9c4c3c",
        "beard": "#2a201c", "beard_hi": "#7d6a58", "beard_dark": "#120d0b", "mustache": "#231a16", "hair": "#211712",
        "turban": "#1d2c4a", "turban_dark": "#111b31", "turban_hi": "#4d6a9c", "plume": "#a61f2a", "helmet": "#555b66", "fur": "#5a4a3a",
    },
    "shapur": {
        "seed": 23, "headwear": "turban", "beard_len": 0.85, "grey": 0.0, "crest": True,
        "bg_top": (46, 20, 24), "bg_bot": (24, 16, 26), "glow": (168, 86, 38), "rim": (170, 40, 34), "banner": (168, 32, 36),
        "cloak": "#7a1420", "cloak_dark": "#3c0810",
        "armor": "#a07a3e", "armor_dark": "#44321a",
        "gold": "#e2b54a", "gold_dark": "#805a18",
        "accent": "#34b8ba",
        "skin": "#a8714a", "skin_hi": "#dfa878", "skin_dark": "#7d4c2d", "skin_shadow": "#4b2a17", "skin_line": "#5e3a22",
        "blush": "#a84834", "brow": "#17100d", "line": "#100a08", "iris": "#3b2513", "iris_dark": "#170d06",
        "sclera": "#ece1cf", "nose_dark": "#2f1a0f",
        "lip_upper": "#6e3028", "lip_lower": "#8c4234",
        "beard": "#1a1412", "beard_hi": "#55463a", "beard_dark": "#0b0807", "mustache": "#150f0d", "hair": "#15100d",
        "turban": "#8e1c28", "turban_dark": "#520d16", "turban_hi": "#cf5460", "plume": "#e0b24a", "helmet": "#555b66", "fur": "#5a4a3a",
    },
    "farrokh": {
        "seed": 37, "headwear": "helmet", "beard_len": 1.05, "grey": 0.15, "crest": False,
        "bg_top": (30, 32, 44), "bg_bot": (44, 26, 20), "glow": (140, 100, 58), "rim": (120, 36, 30), "banner": (120, 28, 32),
        "cloak": "#3c2e22", "cloak_dark": "#1c140e",
        "armor": "#9a7a4a", "armor_dark": "#3e2e1c",
        "gold": "#d6a844", "gold_dark": "#785418",
        "accent": "#2f9fa2",
        "skin": "#bd8258", "skin_hi": "#e8b588", "skin_dark": "#8e5937", "skin_shadow": "#55301b", "skin_line": "#704327",
        "blush": "#b1523c", "brow": "#3a2016", "line": "#150c09", "iris": "#4a6a52", "iris_dark": "#1d2c1f",
        "sclera": "#ece2d0", "nose_dark": "#381f12",
        "lip_upper": "#74362c", "lip_lower": "#944838",
        "beard": "#5a3520", "beard_hi": "#a9744a", "beard_dark": "#2a170c", "mustache": "#4d2c1a", "hair": "#3a2214",
        "turban": "#1d2c4a", "turban_dark": "#111b31", "turban_hi": "#4d6a9c", "plume": "#a61f2a",
        "helmet": "#5c626e", "fur": "#6a5744",
    },
    "kianoush": {
        "seed": 51, "headwear": "turban", "beard_len": 0.42, "grey": 0.0, "crest": False,
        "bg_top": (18, 40, 46), "bg_bot": (20, 24, 34), "glow": (110, 118, 64), "rim": (120, 44, 34), "banner": (26, 110, 112),
        "cloak": "#123c3c", "cloak_dark": "#082020",
        "armor": "#8a8472", "armor_dark": "#3c3a32",
        "gold": "#dcb24a", "gold_dark": "#7e5b19",
        "accent": "#2fc2c0",
        "skin": "#c08c60", "skin_hi": "#ecc091", "skin_dark": "#91613e", "skin_shadow": "#593722", "skin_line": "#754a2e",
        "blush": "#b4553e", "brow": "#1b1310", "line": "#120b09", "iris": "#5a4524", "iris_dark": "#241a0c",
        "sclera": "#f0e7d8", "nose_dark": "#3a2114",
        "lip_upper": "#7e3c32", "lip_lower": "#9e4e3e",
        "beard": "#221a17", "beard_hi": "#5e4d40", "beard_dark": "#0e0a08", "mustache": "#1c1512", "hair": "#1a1310",
        "turban": "#114a52", "turban_dark": "#0a2a30", "turban_hi": "#3f9aa2", "plume": "#d9b34c", "helmet": "#555b66", "fur": "#5a4a3a",
    },
}


HEAD_POSE = {
    "ardeshir": (-5.5, 19.0, -2.0),
    "shapur": (4.5, -15.0, -1.0),
    "farrokh": (-3.5, 12.0, -3.0),
    "kianoush": (4.8, -13.0, -2.0),
}




def paint(name, pal):
    img = make_background(pal)
    draw_body(img, pal)
    draw_neck(img, pal)
    head = layer()
    draw_neck_head(head, pal, False)
    draw_eyes(head, pal)
    draw_nose_lips(head, pal)
    draw_hair_beard(head, pal)
    draw_turban(head, pal)
    tilt, shiftx, shifty = HEAD_POSE.get(name, (-4.0, 12.0, -2.0))
    if tilt != 0.0:
        head = head.rotate(tilt, resample=Image.BICUBIC, center=(256 * S, 330 * S))
    if shiftx != 0.0 or shifty != 0.0:
        head = head.transform(head.size, Image.AFFINE, (1, 0, -shiftx * S, 0, 1, -shifty * S), resample=Image.BICUBIC)
    img.alpha_composite(head)
    # foreground rim light on shoulder/spear + drifting embers
    rim = layer()
    dr = ImageDraw.Draw(rim)
    dr.arc([P(140, 342), P(260, 452)], 190, 285, fill=(255, 208, 132, 130), width=int(4.2 * S))
    composite(img, rim, blur=2.4)
    pal = dict(pal)
    pal["name"] = name
    finish(img, pal)

def main():
    for nm, pal in PALETTES.items():
        paint(nm, pal)


if __name__ == "__main__":
    main()
