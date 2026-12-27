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
    """Painted royal backdrop: sky glow, distant citadel, banners, dust."""
    arr = np.zeros((W, W, 4), dtype=np.float32)
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / W
    top = np.array(pal["bg_top"], dtype=np.float32)
    bot = np.array(pal["bg_bot"], dtype=np.float32)
    t = np.clip(yy * 1.15, 0, 1)[..., None]
    col = top * (1 - t) + bot * t
    # warm sun glow upper-left
    gx, gy = 0.22, 0.18
    g = np.exp(-(((xx - gx) * 1.1) ** 2 + ((yy - gy) * 1.4) ** 2) * 7.5)[..., None]
    col = col + np.array(pal["glow"], dtype=np.float32) * g * 0.95
    # secondary crimson glow right
    g2 = np.exp(-(((xx - 0.86) * 1.3) ** 2 + ((yy - 0.55) * 1.5) ** 2) * 6.0)[..., None]
    col = col + np.array(pal["rim"], dtype=np.float32) * g2 * 0.35
    arr[..., :3] = col
    arr[..., 3] = 255
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")

    # distant citadel silhouette (domes, minarets, arches)
    far = layer()
    d = ImageDraw.Draw(far)
    sil = (18, 16, 22, 190)
    # wall
    poly(d, [(0, 360), (512, 340), (512, 512), (0, 512)], sil)
    # domes & towers
    for (bx, by, bw, bh) in [(70, 330, 54, 58), (350, 318, 64, 74), (430, 300, 36, 96), (150, 320, 34, 84)]:
        d.rectangle([P(bx - bw / 2, by - bh * 0.3), P(bx + bw / 2, by + bh)], fill=sil)
        ellipse(d, bx, by - bh * 0.3, bw * 0.5, bh * 0.42, sil)
        if bx in (430, 150):  # minaret
            d.rectangle([P(bx - 5, by - bh - 60), P(bx + 5, by - bh * 0.3)], fill=sil)
            ellipse(d, bx, by - bh - 62, 7, 9, sil)
    # distant banners on poles
    for (px, py, bw, bh) in [(46, 250, 26, 40), (400, 232, 30, 46), (300, 262, 22, 33)]:
        d.line([P(px, py), P(px, py + 120)], fill=(24, 18, 18, 220), width=int(2 * S))
        wave = [(px, py), (px + bw, py + bh * 0.25), (px + bw * 0.85, py + bh * 0.6), (px + bw, py + bh), (px, py + bh * 0.92)]
        poly(d, wave, (pal["banner"][0], pal["banner"][1], pal["banner"][2], 185))
    composite(img, far, blur=1.1, alpha=0.85)

    # warm bokeh / dust particles
    rnd = random.Random(pal["seed"])
    dust = layer()
    d = ImageDraw.Draw(dust)
    for _ in range(46):
        x = rnd.uniform(10, 502)
        y = rnd.uniform(30, 480)
        r = rnd.uniform(0.8, 2.8)
        a = rnd.randint(35, 120)
        col = (255, 214, 140, a) if rnd.random() < 0.7 else (190, 215, 255, a // 2)
        ellipse(d, x, y, r, r, col)
    composite(img, dust, blur=0.6)
    return img


def draw_body(base, pal):
    """Broad shoulders, draped cloak, overlapping lamellar, ornate gold trim."""
    # --- cloak with fabric folds and light ---
    l = layer()
    d = ImageDraw.Draw(l)
    cloak_pts = curve_pts([(22, 512), (52, 442), (120, 372), (196, 342), (256, 334), (316, 342), (392, 372), (460, 442), (490, 512)], 20)
    poly(d, cloak_pts, c(pal["cloak"]))
    # cloak fold shadows/highlights as curved strips clipped by cloak
    fold_layer = layer()
    dfold = ImageDraw.Draw(fold_layer)
    for i, (x0, w) in enumerate([(70, 20), (112, 17), (160, 14), (350, 15), (398, 18), (436, 20)]):
        fold = curve_pts([(x0, 380), (x0 - 8, 430), (x0 - 3, 512), (x0 + w - 6, 512), (x0 + w - 10, 430), (x0 + w * 0.8, 390)], 12)
        poly(dfold, fold, c(pal["cloak_dark"], 165))
        hl = curve_pts([(x0 + 7, 392), (x0 + 2, 450), (x0 + 6, 512)], 10)
        dfold.line([P(x, y) for x, y in hl], fill=c(pal["cloak"], 235), width=int(5 * S), joint="curve")
    composite(base, l, blur=0.5)
    # clip folds to cloak silhouette roughly by erasing outside after? keep within curves via blur
    composite(base, fold_layer, blur=3.0, alpha=0.85)

    # --- torso under armor ---
    t = layer()
    dt = ImageDraw.Draw(t)
    torso = curve_pts([(150, 512), (160, 404), (200, 348), (256, 334), (312, 348), (352, 404), (362, 512)], 20)
    poly(dt, torso, c(pal["armor_dark"]))
    composite(base, t, blur=0.5)

    # --- overlapping lamellar scales (staggered, rounded bottoms, gold edge) ---
    arm = layer()
    da = ImageDraw.Draw(arm)
    torso_mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(torso_mask).polygon([P(x, y) for x, y in torso], fill=255)
    tm = np.asarray(torso_mask, dtype=np.float32) / 255.0
    scale_layer = layer()
    ds = ImageDraw.Draw(scale_layer)
    rows = 9
    for r in range(rows):
        y = 360 + r * 18
        offset = 12 if (r % 2) else 0
        for k in range(-6, 7):
            x = 256 + k * 23 + offset
            w = 22
            h = 20
            # shield-like lamellar plate
            pts = [(x - w / 2, y), (x + w / 2, y), (x + w / 2, y + h * 0.62), (x + w * 0.28, y + h), (x - w * 0.28, y + h), (x - w / 2, y + h * 0.62)]
            tone = 0.78 + 0.12 * math.sin((k + r * 0.7) * 1.3)
            base_rgb = c(pal["armor"])[:3]
            col = (int(base_rgb[0] * tone), int(base_rgb[1] * tone * 0.96), int(base_rgb[2] * tone * 0.9), 255)
            poly(ds, pts, col)
            # shadow under plate rim
            ds.line([P(x - w * 0.46, y + h * 0.66), P(x - w * 0.26, y + h - 1.4), P(x + w * 0.26, y + h - 1.4), P(x + w * 0.46, y + h * 0.66)], fill=(18, 14, 12, 170), width=int(1.6 * S), joint="curve")
            # gold beaded edge
            ds.line([P(x - w * 0.48, y + 1.2), P(x + w * 0.48, y + 1.2)], fill=c(pal["gold_dark"], 200), width=int(1.3 * S))
            ds.line([P(x - w * 0.34, y + 4.5), P(x + w * 0.34, y + 4.5)], fill=(255, 240, 205, 70), width=int(1.1 * S))
            ellipse(ds, x, y + 10, 1.7, 1.7, c(pal["gold"], 220))
    # light across chest from upper-left, deep shade to the right
    arr = np.asarray(scale_layer, dtype=np.float32).copy()
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / W
    light = np.clip(1.28 - ((xx - 0.33) * 1.35 + (yy - 0.62) * 0.3), 0.42, 1.18)[..., None]
    arr[..., :3] *= light
    # orange bounce from crimson cloak low on chest
    arr[..., :3] += np.array([120, 30, 26], dtype=np.float32) * np.exp(-(((xx - 0.5) ** 2) * 12 + ((yy - 0.97) ** 2) * 30))[..., None] * 0.3
    scale_layer = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    sa = np.asarray(scale_layer, dtype=np.float32).copy()
    sa[..., 3] *= tm
    scale_layer = Image.fromarray(sa.astype(np.uint8), "RGBA")
    composite(base, scale_layer, blur=0.35)

    # --- ornate central placket with embossed medallion and knotwork ---
    pl = layer()
    dp = ImageDraw.Draw(pl)
    plack = [(238, 356), (274, 356), (284, 512), (228, 512)]
    poly(dp, plack, c(pal["gold_dark"]))
    plack_in = [(243, 360), (269, 360), (277, 512), (235, 512)]
    poly(dp, plack_in, c(pal["gold"]))
    # knotwork diamonds
    for gy in (398, 438, 478):
        dia = [(256, gy - 13), (269, gy), (256, gy + 13), (243, gy)]
        poly(dp, dia, c(pal["gold_dark"]))
        dia2 = [(256, gy - 8), (263, gy), (256, gy + 8), (249, gy)]
        poly(dp, dia2, c(pal["accent"]))
        ellipse(dp, 253, gy - 2, 2.0, 2.0, (255, 255, 255, 150))
    composite(base, pl, blur=0.35)

    # --- chainmail collar under gorget ---
    ch = layer()
    dch = ImageDraw.Draw(ch)
    collar_outer = curve_pts([(168, 356), (204, 330), (256, 318), (308, 330), (344, 356), (318, 388), (256, 402), (194, 388)], 18)
    poly(dch, collar_outer, c(pal["armor_dark"]))
    rnd = random.Random(pal["seed"] + 55)
    for _ in range(240):
        mx = rnd.uniform(176, 336)
        my = rnd.uniform(324, 398)
        col_a = rnd.randint(95, 175)
        dch.ellipse([P(mx - 3.2, my - 3.2), P(mx + 3.2, my + 3.2)], outline=(col_a, col_a - 12, col_a - 28, 190), width=int(1.3 * S))
    composite(base, ch, blur=0.45)
    g = layer()
    dg = ImageDraw.Draw(g)
    gorget = curve_pts([(184, 360), (220, 342), (256, 334), (292, 342), (328, 360), (314, 386), (288, 378), (256, 388), (224, 378), (198, 386)], 18)
    poly(dg, gorget, c(pal["gold"]), outline=c(pal["gold_dark"]), width=2.4)
    inner = curve_pts([(200, 362), (228, 348), (256, 342), (284, 348), (312, 362), (300, 376), (256, 366), (212, 376)], 16)
    poly(dg, inner, c(pal["gold_dark"]))
    for i in range(7):
        x = 200 + i * 18.6
        y = 362 - abs(i - 3) * 3.0
        ellipse(dg, x, y, 3.0, 3.0, c(pal["accent"]), outline=c(pal["gold_dark"]), width=1.0)
    composite(base, g, blur=0.35)

    # --- pauldrons: layered curved steel lames with gold edging and filigree ---
    sh = layer()
    dsh = ImageDraw.Draw(sh)
    for side in (-1, 1):
        cx = 256 + side * 134
        for k in range(3):
            cy = 350 + k * 28
            rx = 72 - k * 9
            ry = 27 - k * 2
            pts = []
            for a in range(0, 181, 8):
                ang = math.radians(180 + a) if side < 0 else math.radians(360 - a)
                pts.append((cx + side * k * 2 + math.cos(ang) * rx, cy + math.sin(ang) * ry))
            # outer plate body
            ellipse(dsh, cx + side * k * 2, cy, rx, ry, c(pal["armor"]), outline=c(pal["gold_dark"]), width=3.6)
            ellipse(dsh, cx + side * k * 2, cy - 2, rx * 0.94, ry * 0.88, c(pal["armor"]))
            # curved highlight
            dsh.arc([P(cx + side * k * 2 - rx * 0.78, cy - ry * 0.72), P(cx + side * k * 2 + rx * 0.78, cy + ry * 0.55)], 200, 305, fill=(255, 235, 200, 120), width=int(3.0 * S))
            # gold rim
            dsh.arc([P(cx + side * k * 2 - rx, cy - ry), P(cx + side * k * 2 + rx, cy + ry)], 185 if side < 0 else 340, 355 if side < 0 else 190, fill=c(pal["gold"]), width=int(4.0 * S))
            # filigree engraving
            for j in range(3):
                ax = cx + side * k * 2 + side * (-24 + j * 24)
                dsh.arc([P(ax - 12, cy - 8), P(ax + 12, cy + 12)], 190, 350, fill=c(pal["gold_dark"], 185), width=int(2.0 * S))
            # top crest ridge
            if k == 0:
                crest = curve_pts([(cx - side * 20, cy - 24), (cx + side * 26, cy - 32), (cx + side * 54, cy - 18), (cx + side * 20, cy - 14)], 12)
                poly(dsh, crest, c(pal["gold"]))
                ellipse(dsh, cx + side * 20, cy - 22, 5.5, 5.5, c(pal["accent"]), outline=c(pal["gold_dark"]), width=1.5)
    composite(base, sh, blur=0.45)

    # cloak shoulder drape across left shoulder for asymmetry
    dr = layer()
    dd = ImageDraw.Draw(dr)
    drape = curve_pts([(66, 430), (118, 380), (168, 352), (190, 388), (150, 432), (112, 486), (78, 512), (40, 512)], 16)
    poly(dd, drape, c(pal["cloak"]), outline=c(pal["gold_dark"]), width=3.0)
    for i in range(3):
        hl = curve_pts([(92 + i * 18, 410 + i * 12), (78 + i * 16, 462 + i * 10), (64 + i * 14, 510)], 10)
        dd.line([P(x, y) for x, y in hl], fill=c(pal["cloak_dark"], 150), width=int(4 * S), joint="curve")
    composite(base, dr, blur=0.8)


def draw_neck_head(base, pal):
    # neck
    n = layer()
    dn = ImageDraw.Draw(n)
    neck = curve_pts([(222, 306), (218, 360), (256, 380), (294, 360), (290, 306)], 12)
    poly(dn, neck, c(pal["skin_dark"]))
    ellipse(dn, 256, 360, 42, 20, c(pal["skin_shadow"], 150))
    composite(base, n, blur=0.8)

    # ears
    e = layer()
    de = ImageDraw.Draw(e)
    for side in (-1, 1):
        ex = 256 + side * 72
        ellipse(de, ex, 226, 12, 24, c(pal["skin_dark"]), outline=c(pal["skin_line"]), width=1.6)
        ellipse(de, ex + side * 2, 226, 5, 12, c(pal["skin_shadow"], 170))
    composite(base, e, blur=0.6)

    # face mask shape (classical royal proportions, defined jaw)
    face_pts = curve_pts([
        (256, 122), (304, 138), (330, 188), (328, 244), (312, 290),
        (284, 328), (256, 342), (228, 328), (200, 290), (184, 244), (182, 188), (208, 138),
    ], 22)
    fm = layer()
    df = ImageDraw.Draw(fm)
    poly(df, face_pts, c(pal["skin"]))
    composite(base, fm)

    # smooth face shading with clipped numpy gradients + painterly light form
    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).polygon([P(x, y) for x, y in face_pts], fill=255)
    m = np.asarray(mask, dtype=np.float32) / 255.0
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / W
    base_col = np.array(c(pal["skin"])[:3], dtype=np.float32)
    shade_col = np.array(c(pal["skin_shadow"])[:3], dtype=np.float32)
    dark_col = np.array(c(pal["skin_dark"])[:3], dtype=np.float32)
    hi_col = np.array(c(pal["skin_hi"])[:3], dtype=np.float32)
    # key light from upper-left, deep shadow on right side of face
    side_shadow = np.clip((xx - 0.47) * 2.6 + (yy - 0.34) * 0.6, 0, 1)[..., None]
    face_rgb = base_col * (1 - side_shadow * 0.72) + dark_col * (side_shadow * 0.72)
    # eye socket + brow ridge shadow
    for sx in (0.37, 0.63):
        sock = np.exp(-(((xx - sx) ** 2) * 190 + ((yy - 0.435) ** 2) * 520))[..., None]
        face_rgb = face_rgb * (1 - sock * 0.42) + shade_col * sock * 0.42
    # temple / under-turban shadow
    top_sh = np.clip((0.30 - yy) * 3.2, 0, 1)[..., None]
    face_rgb = face_rgb * (1 - top_sh * 0.30) + shade_col * top_sh * 0.30
    # cheek and forehead highlight from key light
    hi_mask = (np.exp(-(((xx - 0.315) ** 2) * 95 + ((yy - 0.31) ** 2) * 130))
               + np.exp(-(((xx - 0.34) ** 2) * 130 + ((yy - 0.50) ** 2) * 220)) * 0.8
               + np.exp(-(((xx - 0.50) ** 2) * 300 + ((yy - 0.265) ** 2) * 500)) * 0.45)[..., None]
    face_rgb = face_rgb * (1 - np.clip(hi_mask, 0, 1) * 0.34) + hi_col * np.clip(hi_mask, 0, 1) * 0.34
    # cheek hollow + jaw shade
    hollow = np.exp(-(((np.abs(xx - 0.5) - 0.085) ** 2) * 280 + ((yy - 0.545) ** 2) * 190))[..., None]
    face_rgb = face_rgb * (1 - hollow * 0.24) + shade_col * hollow * 0.24
    # warm bounce light on jaw edge
    bounce = np.exp(-(((np.abs(xx - 0.5) - 0.115) ** 2) * 420 + ((yy - 0.60) ** 2) * 170))[..., None]
    face_rgb = face_rgb + np.array(c(pal["blush"])[:3], dtype=np.float32) * bounce * 0.16
    arr = np.asarray(base, dtype=np.float32).copy()
    arr[..., :3] = arr[..., :3] * (1 - m[..., None]) + face_rgb * m[..., None]
    base.paste(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA"))

    # nose bridge light plan and brow highlight
    soft_ellipse(base, 210, 258, 22, 12, c(pal["blush"], 42), blur=8)
    soft_ellipse(base, 302, 258, 22, 12, c(pal["blush"], 34), blur=8)
    soft_ellipse(base, 236, 164, 42, 15, c(pal["skin_hi"], 52), blur=9)
    soft_ellipse(base, 256, 343, 26, 13, c(pal["skin_shadow"], 110), blur=5)


def draw_eyes(base, pal):
    l = layer()
    d = ImageDraw.Draw(l)
    eye_y = 224
    for side in (-1, 1):
        cx = 256 + side * 35
        # deep eye socket and upper-lid shadow
        ellipse(d, cx + side * 2, eye_y - 3, 27, 14, c(pal["skin_shadow"], 120))
        ellipse(d, cx + side * 2, eye_y - 8, 25, 8, c(pal["skin_shadow"], 95))
    composite(base, l, blur=2.7)
    e = layer()
    de = ImageDraw.Draw(e)
    for side in (-1, 1):
        cx = 256 + side * 35
        # narrow almond eye shape
        eye_pts = curve_pts([(cx - 21, eye_y + 2), (cx - 9, eye_y - 6.5), (cx + 8, eye_y - 6), (cx + 20, eye_y + 2.5), (cx + 8, eye_y + 6), (cx - 9, eye_y + 6)], 12)
        poly(de, eye_pts, c(pal["sclera"]))
        # soft shadow from upper lid across the sclera
        ellipse(de, cx, eye_y - 5, 19, 4.5, c(pal["skin_shadow"], 90))
        # iris (partly tucked under upper lid, focused gaze)
        ix = cx - side * 1.5
        ellipse(de, ix, eye_y, 7.0, 7.2, c(pal["iris"]), outline=c(pal["iris_dark"]), width=1.4)
        ellipse(de, ix, eye_y, 3.1, 3.5, (12, 9, 8, 255))
        ellipse(de, ix - 2.2, eye_y - 2.2, 1.7, 1.7, (255, 248, 232, 215))
        # iris warm lower rim
        de.arc([P(ix - 5.5, eye_y - 5.5), P(ix + 5.5, eye_y + 5.5)], 25, 155, fill=c(pal["gold"], 120), width=int(1.2 * S))
        # heavy upper eyelid + lashes
        top = curve_pts([(cx - 23, eye_y + 2.5), (cx - 10, eye_y - 8.5), (cx + 9, eye_y - 8), (cx + 23, eye_y + 3)], 14)
        de.line([P(x, y) for x, y in top], fill=c(pal["line"]), width=int(3.1 * S), joint="curve")
        # upper lid crease
        crease = curve_pts([(cx - 18, eye_y - 10), (cx - 4, eye_y - 14.5), (cx + 12, eye_y - 13), (cx + 21, eye_y - 8)], 12)
        de.line([P(x, y) for x, y in crease], fill=c(pal["skin_line"], 160), width=int(1.4 * S), joint="curve")
        # lower lid line and subtle bag shadow
        bottom = curve_pts([(cx - 18, eye_y + 5), (cx, eye_y + 8.2), (cx + 18, eye_y + 4.5)], 10)
        de.line([P(x, y) for x, y in bottom], fill=c(pal["skin_line"], 180), width=int(1.1 * S), joint="curve")
        bag = curve_pts([(cx - 15, eye_y + 12), (cx, eye_y + 14.5), (cx + 15, eye_y + 11)], 10)
        de.line([P(x, y) for x, y in bag], fill=c(pal["skin_shadow"], 100), width=int(1.4 * S), joint="curve")
        # inner corner tear duct
        ellipse(de, cx - side * 20, eye_y + 3, 2.2, 1.8, c(pal["skin_dark"], 190))
        # thick expressive eyebrow with hair strokes
        by = eye_y - 20 - (3 if side < 0 else 0)
        brow_pts = [(cx - 25, by + 5), (cx - 11, by - 3), (cx + 10, by - 5), (cx + 26, by + 2), (cx + 25, by + 8), (cx + 9, by + 3), (cx - 10, by + 3), (cx - 24, by + 11)]
        poly(de, brow_pts, c(pal["brow"]))
        rnd = random.Random(pal["seed"] + 90 + side)
        for _ in range(14):
            bx = cx + rnd.uniform(-20, 18)
            de.line([P(bx, by + rnd.uniform(0, 5)), P(bx + side * rnd.uniform(2, 5), by - rnd.uniform(3, 6))], fill=c(pal["beard_hi"], 120), width=int(1.0 * S))
    composite(base, e, blur=0.28)


def draw_nose_lips(base, pal):
    l = layer()
    d = ImageDraw.Draw(l)
    # side-plane shadow of the nose, broader on the right
    poly(d, curve_pts([(260, 214), (267, 246), (274, 262), (270, 270), (258, 273), (248, 268), (250, 250), (254, 214)], 14), c(pal["skin_shadow"], 135))
    poly(d, curve_pts([(248, 264), (243, 268), (245, 272), (252, 272)], 8), c(pal["skin_shadow"], 140))
    ellipse(d, 258, 271, 16, 6.5, c(pal["skin_shadow"], 130))
    composite(base, l, blur=1.7)
    hi = layer()
    dh = ImageDraw.Draw(hi)
    dh.line([P(249, 208), P(247, 244), P(250, 256)], fill=c(pal["skin_hi"], 200), width=int(4.2 * S))
    ellipse(dh, 252, 263, 6.5, 5.5, c(pal["skin_hi"], 205))
    ellipse(dh, 247, 259, 3.0, 2.4, (255, 240, 220, 140))
    composite(base, hi, blur=1.1)
    # nostril wings and dark nostrils
    nl = layer()
    dn = ImageDraw.Draw(nl)
    ellipse(dn, 241, 268, 6.5, 5.0, c(pal["skin_dark"], 210))
    ellipse(dn, 271, 267, 6.5, 5.0, c(pal["skin_dark"], 230))
    ellipse(dn, 243, 270, 3.4, 2.2, c(pal["nose_dark"], 235))
    ellipse(dn, 268, 270, 3.4, 2.2, c(pal["nose_dark"], 235))
    # nasolabial folds
    dn.line([P(230, 274), P(222, 294)], fill=c(pal["skin_shadow"], 110), width=int(2.2 * S))
    dn.line([P(284, 274), P(292, 294)], fill=c(pal["skin_shadow"], 140), width=int(2.2 * S))
    ellipse(dn, 256, 282, 3.2, 6.0, c(pal["skin_shadow"], 100))
    composite(base, nl, blur=0.7)

    # stern lips with cupid's bow
    lp = layer()
    dl = ImageDraw.Draw(lp)
    upper = curve_pts([(232, 297), (244, 289), (252, 291), (256, 290), (260, 291), (268, 289), (280, 297), (268, 301), (256, 299), (244, 301)], 10)
    lower = curve_pts([(237, 299), (256, 301), (275, 299), (267, 309), (256, 312), (245, 309)], 10)
    poly(dl, upper, c(pal["lip_upper"]))
    poly(dl, lower, c(pal["lip_lower"]))
    ellipse(dl, 256, 306, 10, 2.4, c(pal["skin_hi"], 85))
    dl.line([P(233, 297), P(245, 299), P(256, 298), P(267, 299), P(279, 297)], fill=c(pal["line"], 205), width=int(2.1 * S), joint="curve")
    composite(base, lp, blur=0.3)
    # chin shadow under lower lip
    soft_ellipse(base, 256, 317, 20, 5, c(pal["skin_shadow"], 125), blur=2.0)


def draw_hair_beard(base, pal):
    """Layered full beard/moustache: shaded mass, strand strokes, sheen."""
    long_beard = pal["beard_len"] > 0.5
    l = layer()
    d = ImageDraw.Draw(l)
    beard_col = c(pal["beard"])
    # sideburns framing the face
    for side in (-1, 1):
        poly(d, curve_pts([(256 + side * 64, 226), (256 + side * 75, 244), (256 + side * 72, 286), (256 + side * 58, 304), (256 + side * 54, 260)], 12), beard_col)
    # jaw beard: covers lower jaw, joins moustache; fuller for long style
    if long_beard:
        pts = curve_pts([(190, 262), (203, 294), (226, 305), (244, 293), (256, 289), (268, 293), (286, 305), (309, 294), (322, 262),
                         (320, 300), (302, 334), (278, 360), (256, 382), (234, 360), (210, 334), (192, 300)], 16)
    else:
        pts = curve_pts([(192, 262), (204, 292), (228, 303), (245, 293), (256, 289), (267, 293), (284, 303), (308, 292), (320, 262),
                         (316, 298), (296, 326), (274, 344), (256, 352), (238, 344), (216, 326), (196, 298)], 16)
    poly(d, pts, beard_col)
    composite(base, l, blur=0.6)

    # beard form shading (angled light from upper-left, darker edges/right)
    bm = Image.new("L", (W, W), 0)
    ImageDraw.Draw(bm).polygon([P(x, y) for x, y in pts], fill=255)
    bm_arr = np.asarray(bm, dtype=np.float32) / 255.0
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32) / W
    bcol = np.array(c(pal["beard"])[:3], dtype=np.float32)
    bhi = np.array(c(pal["beard_hi"])[:3], dtype=np.float32)
    bdk = np.array(c(pal["beard_dark"])[:3], dtype=np.float32)
    lit = np.clip(1.0 - ((xx - 0.37) * 2.6 + (yy - 0.56) * 1.2), 0, 1)[..., None]
    brgb = bdk * (1 - lit) + bcol * lit
    sheen = np.exp(-(((xx - 0.40) ** 2) * 60 + ((yy - 0.655) ** 2) * 260))[..., None]
    brgb = brgb * (1 - sheen * 0.45) + bhi * sheen * 0.45
    arr = np.asarray(base, dtype=np.float32).copy()
    arr[..., :3] = arr[..., :3] * (1 - bm_arr[..., None]) + brgb * bm_arr[..., None]
    base.paste(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA"))

    # moustache swept out over the beard, with falloff at corners
    m = layer()
    dm = ImageDraw.Draw(m)
    for side in (-1, 1):
        mp = [(256, 281), (256 + side * 20, 282), (256 + side * 36, 292), (256 + side * 40, 301), (256 + side * 28, 302), (256 + side * 10, 294), (256, 290)]
        poly(dm, curve_pts(mp, 12), c(pal["mustache"]))
    ellipse(dm, 256, 320, 12, 10, c(pal["mustache"]))
    composite(base, m, blur=0.45)

    # layered strand strokes over the whole beard
    st = layer()
    ds = ImageDraw.Draw(st)
    rnd = random.Random(pal["seed"] + 7)
    y_bottom = 380 if long_beard else 350
    for _ in range(210):
        x = rnd.uniform(194, 318)
        y = rnd.uniform(286, y_bottom)
        # keep near jaw silhouette
        if abs(x - 256) > 62 - (y - 300) * 0.28:
            continue
        length = rnd.uniform(5, 18)
        dx = (x - 256) / 55.0 * 5.0 + rnd.uniform(-3, 3)
        col = bhi if rnd.random() < 0.32 else bdk
        a = rnd.randint(60, 165)
        ds.line([P(x, y), P(x + dx, y + length)], fill=(int(col[0]), int(col[1]), int(col[2]), a), width=int(rnd.uniform(1.0, 2.2) * S))
    # moustache hair strokes
    for side in (-1, 1):
        for _ in range(26):
            t = rnd.random()
            x = 256 + side * (4 + t * 34)
            y = 284 + t * 14 + rnd.uniform(-2, 2)
            ds.line([P(x, y), P(x + side * rnd.uniform(2, 5), y + rnd.uniform(3, 8))], fill=(int(bhi[0]), int(bhi[1]), int(bhi[2]), rnd.randint(50, 130)), width=int(1.1 * S))
    composite(base, st, blur=0.2)

    if pal.get("grey", 0) > 0:
        gr = layer()
        dg = ImageDraw.Draw(gr)
        rnd = random.Random(pal["seed"] + 21)
        for _ in range(int(95 * pal["grey"])):
            x = rnd.uniform(204, 308)
            y = rnd.uniform(294, y_bottom - 4)
            if abs(x - 256) > 58 - (y - 300) * 0.25:
                continue
            dg.line([P(x, y), P(x + rnd.uniform(-3, 3), y + rnd.uniform(5, 15))], fill=(218, 212, 200, rnd.randint(55, 150)), width=int(1.25 * S))
        composite(base, gr, blur=0.2)
    # temple hair shadow under headwear
    soft_ellipse(base, 256, 150, 72, 20, c(pal["hair"], 145), blur=5)


def draw_turban(base, pal):
    """Layered royal turban with wraps, jewel, aigrette/crest."""
    l = layer()
    d = ImageDraw.Draw(l)
    tc = c(pal["turban"])
    td = c(pal["turban_dark"])
    th = c(pal["turban_hi"])
    if pal["headwear"] == "helmet":
        # iron helmet dome with gold rim and nasal
        dome = curve_pts([(180, 188), (186, 132), (226, 96), (286, 96), (326, 132), (332, 188), (256, 176)], 16)
        poly(d, dome, c(pal["helmet"]), outline=c(pal["gold"]), width=3.0)
        ellipse(d, 240, 130, 34, 18, (225, 228, 232, 60))
        # gold brow band + nasal guard
        poly(d, curve_pts([(180, 186), (256, 172), (332, 186), (330, 202), (256, 188), (182, 202)], 12), c(pal["gold"]), outline=c(pal["gold_dark"]), width=1.6)
        poly(d, [(252, 184), (260, 184), (259, 232), (256, 240), (253, 232)], c(pal["gold"]), outline=c(pal["gold_dark"]), width=1.2)
        ellipse(d, 256, 180, 8, 8, c(pal["accent"]), outline=c(pal["gold_dark"]), width=1.4)
        # fur mantle around helmet/neck
        fur = curve_pts([(150, 240), (168, 306), (200, 330), (256, 342), (312, 330), (344, 306), (362, 240), (330, 300), (256, 316), (182, 300)], 14)
        poly(d, fur, c(pal["fur"]))
        rnd = random.Random(pal["seed"] + 3)
        for _ in range(130):
            fx = rnd.uniform(156, 356)
            fy = rnd.uniform(256, 334)
            if abs(fx - 256) > 70 and fy > 315:
                continue
            fl = rnd.uniform(5, 12)
            fc = (215, 202, 180, rnd.randint(90, 180)) if rnd.random() < 0.4 else (70, 56, 44, rnd.randint(80, 150))
            d.line([P(fx, fy), P(fx + rnd.uniform(-2, 2), fy + fl)], fill=fc, width=int(1.4 * S))
    else:
        # turban volume: stacked wraps leaning right
        base_pts = curve_pts([(256, 68), (322, 88), (346, 140), (336, 184), (286, 170), (226, 170), (176, 184), (166, 140), (190, 88)], 18)
        poly(d, base_pts, td)
        wraps = [
            [(170, 150), (198, 106), (268, 92), (334, 124), (340, 158), (292, 136), (226, 136)],
            [(174, 124), (208, 84), (282, 72), (336, 104), (322, 126), (272, 102), (216, 110)],
            [(190, 98), (224, 66), (288, 58), (328, 84), (302, 98), (258, 84), (216, 90)],
        ]
        for i, wp in enumerate(wraps):
            pts = curve_pts(wp, 16)
            col = tc if i % 2 == 0 else td
            poly(d, pts, col)
            # cloth fold highlight line
            hl = curve_pts([(wp[1][0] + 10, wp[1][1] + 6), (wp[2][0], wp[2][1] + 8), (wp[3][0] - 10, wp[3][1] + 4)], 12)
            d.line([P(x, y) for x, y in hl], fill=(th[0], th[1], th[2], 150), width=int(2.4 * S), joint="curve")
        # turban lower band with gold embroidery
        band = curve_pts([(178, 168), (256, 152), (334, 168), (332, 186), (256, 172), (180, 186)], 14)
        poly(d, band, c(pal["gold"]), outline=c(pal["gold_dark"]), width=1.6)
        for i in range(7):
            x = 190 + i * 22
            y = 178 - math.sin((i / 6.0) * math.pi) * 8
            ellipse(d, x, y, 2.2, 2.2, c(pal["accent"]))
        # jewel at center front
        ellipse(d, 256, 176, 11, 12, c(pal["accent"]), outline=c(pal["gold"]), width=3.0)
        ellipse(d, 252, 172, 3.2, 3.2, (255, 255, 255, 200))
        # aigrette / plume crest
        if pal.get("crest", True):
            crest = curve_pts([(252, 66), (266, 34), (290, 26), (300, 40), (282, 56), (266, 76)], 10)
            poly(d, crest, c(pal["plume"]))
            ellipse(d, 290, 36, 5, 5, c(pal["gold"]))
            d.line([P(256, 66), P(262, 28)], fill=c(pal["gold"]), width=int(2.6 * S))
    composite(base, l, blur=0.4)
    # painterly rim light along headwear top-left
    r = layer()
    dr = ImageDraw.Draw(r)
    dr.arc([P(176, 74), P(336, 214)], 200, 300, fill=(255, 218, 150, 130), width=int(3.5 * S))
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
    blended = Image.blend(small.convert("RGB"), oil, 0.62)
    # fine painterly strokes: directional noise stretched diagonally
    arr = np.asarray(blended, dtype=np.float32).copy()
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
    grain = (n_coarse * 22.0 + n_fine * 6.0 + streak * 20.0)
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
    arr = np.clip((arr - 118.0) * 1.10 + 126.0, 0, 255)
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


def paint(name, pal):
    img = make_background(pal)
    draw_body(img, pal)
    # cloak clasp medallion (sun-lion stylised royal seal)
    clasp = layer()
    dc = ImageDraw.Draw(clasp)
    ellipse(dc, 256, 386, 26, 26, c(pal["gold"]), outline=c(pal["gold_dark"]), width=3.2)
    ellipse(dc, 256, 386, 19, 19, c(pal["gold_dark"]))
    ellipse(dc, 256, 386, 13, 13, c(pal["accent"]), outline=c(pal["gold"]), width=2.2)
    for a in range(12):
        ang = a * math.pi / 6
        x1 = 256 + math.cos(ang) * 13
        y1 = 386 + math.sin(ang) * 13
        x2 = 256 + math.cos(ang) * 19
        y2 = 386 + math.sin(ang) * 19
        dc.line([P(x1, y1), P(x2, y2)], fill=c(pal["gold"]), width=int(2.0 * S))
    ellipse(dc, 251, 380, 4.5, 4.5, (255, 250, 230, 185))
    composite(img, clasp, blur=0.3)

    draw_neck_head(img, pal)
    draw_eyes(img, pal)
    draw_nose_lips(img, pal)
    draw_hair_beard(img, pal)
    draw_turban(img, pal)
    # small rim-light accents on shoulders and hair
    rim = layer()
    dr = ImageDraw.Draw(rim)
    dr.arc([P(140, 342), P(260, 452)], 190, 285, fill=(255, 208, 132, 110), width=int(4 * S))
    composite(img, rim, blur=2.4)
    pal = dict(pal)
    pal["name"] = name
    finish(img, pal)


def main():
    for nm, pal in PALETTES.items():
        paint(nm, pal)


if __name__ == "__main__":
    main()
