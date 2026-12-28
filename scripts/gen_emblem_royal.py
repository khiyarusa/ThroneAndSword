#!/usr/bin/env python3
"""Paint the original royal crest emblem for the main menu (Art Pass 6).

A serious antique-gold double-ring medallion with deep navy enamel, engraved
girih star lattice, crimson banner ribbon and an upright curved royal shamshir
with turquoise jewel. Original procedural art (Pillow + numpy, 3x supersample),
no third-party or Lilith assets. Output: client/assets/theme/emblem_royal.png
"""
from pathlib import Path
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "client" / "assets" / "theme" / "emblem_royal.png"

S = 1536  # 3x supersample for 512 output
CX = CY = S // 2


def gold_gradient(shape, y0, y1, lightx=0.35):
    h, w = shape
    yy = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    xx = np.linspace(0, 1, w, dtype=np.float32)[None, :]
    g = np.clip(yy * 0.8 + xx * 0.25 * (1.0 - lightx), 0, 1)
    c0 = np.array([0.96, 0.86, 0.58])  # pale antique gold highlight
    c1 = np.array([0.78, 0.61, 0.29])
    c2 = np.array([0.44, 0.31, 0.12])
    lo = np.clip(g * 2.0, 0, 1)[..., None]
    hi = np.clip((g - 0.5) * 2.0, 0, 1)[..., None]
    col = c0 * (1 - lo) + c1 * lo
    col = col * (1 - hi) + c2 * hi
    return col


def main():
    base = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    # ---- medallion enamel disc ----
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    dx = (xx - CX) / (S * 0.43)
    dy = (yy - CY) / (S * 0.43)
    rr = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)
    disc = rr <= 1.0
    rad = np.clip(rr, 0, 1)[..., None]
    c_in = np.array([0.075, 0.135, 0.205])
    c_mid = np.array([0.045, 0.080, 0.130])
    c_out = np.array([0.018, 0.032, 0.055])
    disc_col = c_in * (1 - rad) ** 1.6 + c_mid * (1 - np.abs(rad - 0.55) * 1.8).clip(0, 1) + c_out * rad ** 1.2
    disc_col = np.clip(disc_col, 0, 1)
    arr = np.zeros((S, S, 4), dtype=np.float32)
    arr[disc, :3] = disc_col[disc]
    arr[disc, 3] = 1.0
    base = Image.fromarray((arr * 255).astype(np.uint8), "RGBA")

    # ---- subtle deep radial rays + girih lattice clipped to disc ----
    ov = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    for i in range(16):
        a = i * math.pi / 8
        r0 = S * 0.16
        r1 = S * 0.36
        d.line(
            [(CX + math.cos(a) * r0, CY + math.sin(a) * r0), (CX + math.cos(a) * r1, CY + math.sin(a) * r1)],
            fill=(206, 164, 78, 34),
            width=max(2, S // 220),
        )
    # two rotated squares = 8-point girih star + inner rotated square
    for rot, rad_f, a in [(math.pi / 4, 0.335, 92), (0.0, 0.300, 70), (math.pi / 4, 0.235, 60)]:
        pts = []
        for i in range(4):
            t = rot + i * math.pi / 2
            pts.append((CX + math.cos(t) * S * rad_f, CY + math.sin(t) * S * rad_f))
        d.polygon(pts, outline=(210, 170, 86, a), width=max(2, S // 300))
    # small corner rosettes
    for i in range(8):
        a = i * math.pi / 4 + math.pi / 8
        px = CX + math.cos(a) * S * 0.305
        py = CY + math.sin(a) * S * 0.305
        r = S * 0.014
        d.ellipse((px - r, py - r, px + r, py + r), fill=(196, 154, 70, 120))
    mask = Image.new("L", (S, S), 0)
    dm = ImageDraw.Draw(mask)
    dm.ellipse((CX - S * 0.425, CY - S * 0.425, CX + S * 0.425, CY + S * 0.425), fill=255)
    # clip overlay to inner disc
    ov_alpha = np.asarray(ov, dtype=np.float32)
    mk = np.asarray(mask, dtype=np.float32)[..., None] / 255.0
    ov_alpha[..., 3] *= mk[..., 0]
    ov = Image.fromarray(np.clip(ov_alpha, 0, 255).astype(np.uint8), "RGBA")
    base = Image.alpha_composite(base, ov)
    d = ImageDraw.Draw(base)

    # ---- crimson banner ribbon behind the sword ----
    rib = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(rib)
    x0, x1 = S * 0.30, S * 0.70
    y0, y1 = S * 0.565, S * 0.745
    notch = S * 0.055
    pts = [
        (x0, y0), (x1, y0), (x1, y1), (x1 - notch, y1 - S * 0.055),
        (x1 - notch * 2.0, y1), (x0 + notch * 2.0, y1), (x0 + notch, y1 - S * 0.055), (x0, y1),
    ]
    dr.polygon(pts, fill=(112, 20, 30, 255), outline=(58, 10, 16, 255))
    # cloth folds shading
    for fx in [0.38, 0.5, 0.62]:
        fx0 = S * fx
        dr.line([(fx0, y0 + 4), (fx0 - S * 0.015, y1 - 4)], fill=(60, 8, 14, 110), width=max(3, S // 90))
        dr.line([(fx0 + S * 0.015, y0 + 4), (fx0 + S * 0.002, y1 - 4)], fill=(176, 48, 46, 70), width=max(2, S // 130))
    # gold ribbon trim
    dr.line([(x0 + 4, y0 + S * 0.014), (x1 - 4, y0 + S * 0.014)], fill=(212, 168, 78, 230), width=max(3, S // 100))
    dr.line([(x0 + notch + 4, y1 - S * 0.018), (x1 - notch - 4, y1 - S * 0.018)], fill=(186, 140, 56, 210), width=max(3, S // 110))
    # small gold star-dots on the banner wings
    for sx in [x0 + S * 0.055, x1 - S * 0.055]:
        sy = (y0 + y1) * 0.5 + S * 0.008
        r = S * 0.016
        star = []
        for k in range(16):
            rr2 = r if k % 2 == 0 else r * 0.46
            a = k * math.pi / 8 - math.pi / 2
            star.append((sx + math.cos(a) * rr2, sy + math.sin(a) * rr2))
        dr.polygon(star, fill=(224, 184, 96, 235))
    base = Image.alpha_composite(base, rib)
    d = ImageDraw.Draw(base)

    # ---- upright curved shamshir (gold blade, steel highlight, jewel guard) ----
    blade = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    db = ImageDraw.Draw(blade)
    top_y = S * 0.175
    base_y = S * 0.565
    outer = []
    inner = []
    steps = 40
    for i in range(steps + 1):
        t = i / steps
        y = top_y + (base_y - top_y) * t
        curve = math.sin(t * math.pi * 0.92) * S * 0.045 + t * S * 0.018
        half_w = S * (0.010 + 0.022 * t ** 0.85)
        outer.append((CX + curve + half_w, y))
        inner.append((CX + curve - half_w, y))
    poly = outer + inner[::-1]
    db.polygon(poly, fill=(0, 0, 0, 0))
    # For clean metallic shading, draw blade mask then fill with gradient.
    bm = Image.new("L", (S, S), 0)
    ImageDraw.Draw(bm).polygon(poly, fill=255)
    h = S
    gy = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    gx = np.linspace(0, 1, h, dtype=np.float32)[None, :]
    g = np.clip(0.20 + gy * 0.55 + np.abs(gx - 0.5) * 0.10, 0, 1)[..., None]
    c_hi = np.array([0.98, 0.90, 0.66])
    c_md = np.array([0.84, 0.68, 0.34])
    c_dk = np.array([0.48, 0.34, 0.14])
    lo = np.clip((g - 0.25) * 2.0, 0, 1)
    hi = np.clip((g - 0.65) * 2.2, 0, 1)
    bcol = (c_hi * (1 - lo) + c_md * lo) * (1 - hi) + c_hi * hi
    b_rgba = np.zeros((S, S, 4), dtype=np.float32)
    b_rgba[..., :3] = bcol
    b_rgba[..., 3] = np.asarray(bm, dtype=np.float32) / 255.0
    base = Image.alpha_composite(base, Image.fromarray((b_rgba * 255).astype(np.uint8), "RGBA"))
    d = ImageDraw.Draw(base)
    # blade edges + fuller highlight + centre ridge
    edge_pts = [(CX + math.sin((i / 20) * math.pi * 0.92) * S * 0.045 + (i / 20) * S * 0.018 + S * (0.010 + 0.022 * (i / 20) ** 0.85), top_y + (base_y - top_y) * (i / 20)) for i in range(21)]
    d.line(edge_pts, fill=(255, 240, 196, 190), width=max(2, S // 230))
    ridge = [(CX + math.sin((i / 20) * math.pi * 0.92) * S * 0.045 + (i / 20) * S * 0.018, top_y + S * 0.03 + (base_y - top_y - S * 0.05) * (i / 20)) for i in range(21)]
    d.line(ridge, fill=(88, 62, 26, 130), width=max(2, S // 220))
    d.line([(p[0] - S * 0.006, p[1]) for p in ridge], fill=(255, 238, 186, 130), width=max(2, S // 300))

    # ---- ornate crossguard with curved quillons + turquoise jewel ----
    gy0 = base_y - S * 0.004
    guard = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dg = ImageDraw.Draw(guard)
    gw = S * 0.155
    q_pts = []
    for side in (-1, 1):
        q_pts = []
        for i in range(13):
            t = i / 12.0
            px = CX + side * t * gw
            py = gy0 + math.sin(t * math.pi * 0.85) * S * 0.026 - t * S * 0.030
            q_pts.append((px, py))
        dg.line(q_pts, fill=(196, 154, 72, 255), width=max(6, S // 32), joint="curve")
        dg.line([(p[0], p[1] - S * 0.004) for p in q_pts], fill=(246, 218, 150, 220), width=max(2, S // 120), joint="curve")
        tipx, tipy = q_pts[-1]
        r = S * 0.020
        dg.ellipse((tipx - r, tipy - r, tipx + r, tipy + r), fill=(212, 170, 82, 255), outline=(96, 68, 28, 255), width=max(2, S // 300))
        r2 = S * 0.008
        dg.ellipse((tipx - r2, tipy - r2, tipx + r2, tipy + r2), fill=(244, 214, 142, 255))
    # central guard block
    gb = S * 0.055
    dg.ellipse((CX - gb, gy0 - S * 0.036, CX + gb, gy0 + S * 0.048), fill=(198, 156, 72, 255), outline=(84, 58, 22, 255), width=max(3, S // 180))
    dg.ellipse((CX - gb * 0.72, gy0 - S * 0.028, CX + gb * 0.62, gy0 + S * 0.015), fill=(238, 206, 130, 255))
    # turquoise jewel in the guard
    jr = S * 0.028
    dg.ellipse((CX - jr, gy0 - jr + S * 0.004, CX + jr, gy0 + jr + S * 0.004), fill=(16, 112, 112, 255), outline=(232, 196, 112, 255), width=max(3, S // 170))
    dg.ellipse((CX - jr * 0.55, gy0 - jr * 0.65, CX + jr * 0.15, gy0 + jr * 0.10), fill=(86, 206, 194, 255))
    dg.ellipse((CX + jr * 0.15, gy0 + jr * 0.18, CX + jr * 0.55, gy0 + jr * 0.58), fill=(10, 72, 76, 200))
    base = Image.alpha_composite(base, guard)
    d = ImageDraw.Draw(base)

    # ---- grip + pommel ----
    grip_w = S * 0.026
    gy1 = gy0 + S * 0.044
    gy2 = gy0 + S * 0.180
    d.rounded_rectangle((CX - grip_w, gy1, CX + grip_w, gy2), radius=int(S * 0.014), fill=(58, 34, 20, 255), outline=(140, 104, 48, 255), width=max(2, S // 260))
    for i in range(5):
        yy0 = gy1 + (gy2 - gy1) * (i + 0.5) / 5.0
        d.line([(CX - grip_w, yy0), (CX + grip_w, yy0 + S * 0.010)], fill=(168, 126, 58, 220), width=max(4, S // 120))
    pr = S * 0.046
    pyc = gy2 + pr * 0.55
    d.ellipse((CX - pr, pyc - pr, CX + pr, pyc + pr), fill=(190, 148, 68, 255), outline=(78, 54, 20, 255), width=max(3, S // 170))
    d.ellipse((CX - pr * 0.72, pyc - pr * 0.78, CX + pr * 0.30, pyc + pr * 0.10), fill=(242, 212, 140, 230))
    jr2 = S * 0.020
    d.ellipse((CX - jr2, pyc - jr2, CX + jr2, pyc + jr2), fill=(18, 116, 114, 255), outline=(240, 208, 128, 255), width=max(2, S // 260))
    d.ellipse((CX - jr2 * 0.45, pyc - jr2 * 0.55, CX + jr2 * 0.20, pyc + jr2 * 0.05), fill=(104, 220, 204, 235))

    # ---- double antique-gold rim with bevel + bead ring ----
    rim = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    drim = ImageDraw.Draw(rim)
    for r_out, r_in, light in [(0.458, 0.425, 1.0), (0.425, 0.404, 0.72)]:
        box = (CX - S * r_out, CY - S * r_out, CX + S * r_out, CY + S * r_out)
        drim.ellipse(box, outline=(196, 156, 76, 255), width=max(4, int(S * (r_out - r_in))))
    # metallic bevel overlay: top-left arc highlight, bottom-right shade
    for rr_f, col, w in [(0.451, (252, 228, 170, 180), 0.010), (0.432, (84, 58, 22, 160), 0.008), (0.407, (246, 218, 152, 140), 0.006)]:
        drim.arc((CX - S * rr_f, CY - S * rr_f, CX + S * rr_f, CY + S * rr_f), start=196, end=330, fill=col, width=max(2, int(S * w)))
        drim.arc((CX - S * rr_f, CY - S * rr_f, CX + S * rr_f, CY + S * rr_f), start=20, end=150, fill=(70, 48, 18, 140), width=max(2, int(S * w)))
    # bead ring between the two rims
    for i in range(48):
        a = i * math.tau / 48.0
        bx = CX + math.cos(a) * S * 0.4145
        by = CY + math.sin(a) * S * 0.4145
        rb = S * (0.0075 if i % 2 == 0 else 0.0052)
        drim.ellipse((bx - rb, by - rb, bx + rb, by + rb), fill=(228, 190, 108, 245) if i % 2 == 0 else (150, 112, 54, 235))
        if i % 2 == 0:
            drim.ellipse((bx - rb * 0.45, by - rb * 0.55, bx + rb * 0.25, by + rb * 0.15), fill=(255, 240, 196, 200))
    base = Image.alpha_composite(base, rim)
    d = ImageDraw.Draw(base)
    # outer thin gold hairline + dark outline for crisp silhouette on bright city
    d.ellipse((CX - S * 0.458, CY - S * 0.458, CX + S * 0.458, CY + S * 0.458), outline=(26, 17, 7, 220), width=max(3, S // 170))
    d.ellipse((CX - S * 0.470, CY - S * 0.470, CX + S * 0.470, CY + S * 0.470), outline=(142, 104, 46, 230), width=max(3, S // 150))

    # subtle top-left sheen across whole disc
    sheen = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ds = ImageDraw.Draw(sheen)
    ds.ellipse((CX - S * 0.34, CY - S * 0.44, CX + S * 0.10, CY + S * 0.06), fill=(255, 244, 210, 18))
    sheen_arr = np.asarray(sheen.filter(ImageFilter.GaussianBlur(S * 0.05)), dtype=np.float32)
    sheen_arr[..., 3] *= mk[..., 0]
    base = Image.alpha_composite(base, Image.fromarray(np.clip(sheen_arr, 0, 255).astype(np.uint8), "RGBA"))

    # final downsample + subtle grain
    out = base.resize((512, 512), Image.LANCZOS)
    arr = np.asarray(out, dtype=np.float32)
    rng = np.random.default_rng(42)
    grain = rng.normal(0.0, 2.4, (512, 512, 1)).astype(np.float32)
    arr[..., :3] = np.clip(arr[..., :3] + grain, 0, 255)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(OUT, optimize=True)
    print(f"wrote {OUT.relative_to(ROOT)} 512x512")


if __name__ == "__main__":
    main()
