#!/usr/bin/env python3
"""Original painted royal iwan backdrops for the commander portrait scenes.

Procedurally painted (Pillow + numpy) at 1024x1024: stone ashlar wall, pointed
iwan arch with gold + glazed tile border, mashrabiya glow windows, carved
pilasters, heavy folded drapery, tiled dado, warm light rays, dust and grain.
Four variants share the composition but use distinct royal accent colours.
All original, no third-party or Lilith assets. Build-time only.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "client", "assets", "commanders")

VARIANTS = {
    "ardeshir": {"drapery": (112, 20, 24), "tile": (26, 112, 110), "accent": (236, 176, 92)},
    "shapur": {"drapery": (24, 36, 78), "tile": (22, 92, 122), "accent": (214, 170, 98)},
    "farrokh": {"drapery": (20, 74, 70), "tile": (26, 118, 104), "accent": (228, 186, 112)},
    "kianoush": {"drapery": (84, 48, 22), "tile": (28, 100, 116), "accent": (232, 182, 104)},
}


def clamp(c):
    return int(max(0, min(255, c)))


def lerp(a, b, t):
    return a + (b - a) * t


def lerp_col(a, b, t):
    return tuple(clamp(lerp(a[i], b[i], t)) for i in range(3))


def vertical_gradient(size, top, bottom):
    w, h = size
    arr = np.zeros((h, w, 3), dtype=np.float32)
    for y in range(h):
        t = y / max(1, h - 1)
        arr[y, :, :] = [lerp(top[i], bottom[i], t) for i in range(3)]
    return arr


def add_radial_glow(arr, cx, cy, radius, color, strength=1.0, power=1.7):
    h, w, _ = arr.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dx = (xx - cx * w) / (radius * w)
    dy = (yy - cy * h) / (radius * w)
    d = np.sqrt(dx * dx + dy * dy)
    g = np.clip(1.0 - d, 0.0, 1.0) ** power
    g = g[..., None] * strength
    arr[:] = np.clip(arr + g * np.array(color, dtype=np.float32), 0, 255)


def noise_layer(w, h, seed, scale=1.0):
    rng = np.random.default_rng(seed)
    small = rng.normal(0.0, 1.0, (max(2, int(h / scale)), max(2, int(w / scale))))
    img = Image.fromarray(((small - small.min()) / (small.max() - small.min()) * 255).astype(np.uint8))
    img = img.resize((w, h), Image.Resampling.BICUBIC)
    return np.asarray(img, dtype=np.float32) / 255.0


def arch_points(cx, half_w, base_y, spring_y, apex_y):
    # Pointed Persian iwan arch outline (left base -> left spring -> apex -> right spring -> right base).
    pts = [(cx - half_w, base_y), (cx - half_w, spring_y)]
    steps = 26
    for i in range(1, steps + 1):
        t = i / steps
        # gentle S curve to a pointed apex
        x = cx - half_w * (1.0 - t) ** 1.25
        y = spring_y - (spring_y - apex_y) * (t ** 1.55)
        pts.append((x, y))
    for i in range(steps - 1, -1, -1):
        t = i / steps
        x = cx + half_w * (1.0 - t) ** 1.25
        y = spring_y - (spring_y - apex_y) * (t ** 1.55)
        pts.append((x, y))
    pts.extend([(cx + half_w, base_y)])
    return pts


def draw_arch_curve_points(cx, half_w, spring_y, apex_y, steps=28):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        x = cx - half_w * (1.0 - t) ** 1.25
        y = spring_y - (spring_y - apex_y) * (t ** 1.55)
        pts.append((x, y))
    for i in range(steps - 1, -1, -1):
        t = i / steps
        x = cx + half_w * (1.0 - t) ** 1.25
        y = spring_y - (spring_y - apex_y) * (t ** 1.55)
        pts.append((x, y))
    return pts


def paint_variant(name, colors):
    W = H = SIZE
    drapery = colors["drapery"]
    tile = colors["tile"]
    accent = colors["accent"]
    rng = random.Random(hash(name) & 0xFFFF)

    # ---- Base wall: deep navy/charcoal stone with warm interior glow ----
    arr = vertical_gradient((W, H), (16, 20, 28), (8, 10, 14))
    add_radial_glow(arr, 0.50, 0.45, 0.72, (86, 48, 26), 0.55, 1.9)
    base = Image.fromarray(arr.astype(np.uint8), "RGB")
    d = ImageDraw.Draw(base)

    # Ashlar stone wall with mortar lines and stone tone variation.
    block_w, block_h = 132, 74
    for row in range(-1, H // block_h + 2):
        y0 = row * block_h
        off = (block_w // 2) if row % 2 else 0
        for col in range(-1, W // block_w + 2):
            x0 = col * block_w + off
            tone = rng.randint(-9, 9)
            base_c = (lerp_col((40, 36, 33), (58, 50, 42), rng.random()))
            base_c = tuple(clamp(c + tone) for c in base_c)
            d.rectangle([x0 + 2, y0 + 2, x0 + block_w - 2, y0 + block_h - 2], fill=base_c)
            # soft bevel highlight top-left, shadow bottom
            d.line([(x0 + 3, y0 + 3), (x0 + block_w - 3, y0 + 3)], fill=tuple(clamp(c + 14) for c in base_c), width=2)
            d.line([(x0 + 3, y0 + block_h - 3), (x0 + block_w - 3, y0 + block_h - 3)], fill=tuple(clamp(c - 16) for c in base_c), width=3)
    # mottle the wall
    mott = noise_layer(W, H, 11, scale=26.0)
    a = np.asarray(base, dtype=np.float32)
    a *= (0.86 + 0.24 * mott[..., None])
    base = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")
    d = ImageDraw.Draw(base)

    # ---- Central recessed iwan arch ----
    cx = W * 0.5
    arch_base = H * 0.90
    arch_spring = H * 0.40
    arch_apex = H * 0.055
    outer = arch_points(cx, W * 0.292, arch_base, arch_spring, arch_apex)
    inner = arch_points(cx, W * 0.238, arch_base, arch_spring + H * 0.012, arch_apex + H * 0.060)

    # Gold outer frame, then dark tile outer band, then inner gold fillet.
    d.polygon(outer, fill=(72, 54, 26))
    mid = arch_points(cx, W * 0.266, arch_base, arch_spring + H * 0.004, arch_apex + H * 0.030)
    d.polygon(mid, fill=tile)
    d.polygon(inner, fill=(30, 30, 34))

    # Interior: deep shadow with warm glow behind the sitter's head.
    interior = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    di = ImageDraw.Draw(interior)
    di.polygon(inner, fill=(16, 18, 22, 255))
    interior_arr = np.asarray(interior, dtype=np.float32)
    mask = (interior_arr[..., 3:4] / 255.0)
    interior_rgb = vertical_gradient((W, H), (26, 24, 26), (12, 12, 16))
    add_radial_glow(interior_rgb, 0.50, 0.38, 0.30, (150, 86, 36), 0.85, 1.5)
    add_radial_glow(interior_rgb, 0.50, 0.38, 0.17, (232, 168, 82), 0.55, 1.8)
    base_arr = np.asarray(base, dtype=np.float32)
    base_arr = base_arr * (1.0 - mask) + interior_rgb * mask
    base = Image.fromarray(np.clip(base_arr, 0, 255).astype(np.uint8), "RGB")
    d = ImageDraw.Draw(base)

    # Gold fillet + tile dots tracing the inner arch opening.
    inner_curve = draw_arch_curve_points(cx, W * 0.238, arch_spring + H * 0.012, arch_apex + H * 0.060)
    d.line(inner_curve, fill=(188, 148, 76), width=7)
    d.line(inner_curve, fill=(236, 196, 112), width=2)
    for k, (fx, fy) in enumerate(inner_curve):
        if k % 3 == 0:
            r = 4.5
            d.polygon([(fx, fy - r), (fx + r, fy), (fx, fy + r), (fx - r, fy)], fill=(18, 128, 124) if k % 6 == 0 else (196, 152, 76))
    for side in (-1, 1):
        for k in range(12):
            py = H * (0.43 + k * 0.040)
            px2 = cx + side * W * 0.238
            col = (20, 138, 132) if k % 2 == 0 else (196, 152, 76)
            r = 5.0
            d.polygon([(px2, py - r), (px2 + r, py), (px2, py + r), (px2 - r, py)], fill=col)

    # Muqarnas-ish ribbed honeycomb in the arch head: stacked rows of small pointed arches.
    for row in range(4):
        y_top = H * (0.085 + row * 0.042)
        half = W * (0.038 + row * 0.040)
        n = 3 + row
        for i in range(n):
            t = (i + 0.5) / n
            px = cx + (t - 0.5) * 2.0 * half
            w_small = W * 0.032
            h_small = H * 0.040
            col = lerp_col((34, 30, 28), (104, 78, 40), 0.35 + 0.15 * math.cos((t - 0.5) * math.pi))
            pts = [(px - w_small, y_top + h_small), (px - w_small, y_top + h_small * 0.35),
                   (px, y_top), (px + w_small, y_top + h_small * 0.35), (px + w_small, y_top + h_small)]
            d.polygon(pts, fill=col)
            d.line(pts + [pts[0]], fill=(128, 96, 48), width=2)
    d.rectangle([cx - W * 0.235, H * 0.245, cx + W * 0.235, H * 0.253], fill=(98, 74, 38))

    # Tile pattern strip on the outer frame band: alternating glazed tile + gold diamonds.
    frame_curve = draw_arch_curve_points(cx, W * 0.279, arch_spring + H * 0.002, arch_apex + H * 0.016)
    for i, (px, py) in enumerate(frame_curve):
        if i % 2 == 0:
            r = 7.5
            col = accent if i % 4 == 0 else (18, 144, 144)
            d.polygon([(px, py - r), (px + r, py), (px, py + r), (px - r, py)], fill=col)
            d.line([(px, py - r), (px + r, py), (px, py + r), (px - r, py), (px, py - r)], fill=(48, 34, 16), width=1)
    # vertical frame tile strips
    for side in (-1, 1):
        x0 = cx + side * W * 0.279
        for k in range(14):
            yy = H * (0.42 + k * 0.034)
            col = accent if k % 3 == 0 else (16, 126, 126)
            r = 6.5
            d.polygon([(x0, yy - r), (x0 + r, yy), (x0, yy + r), (x0 - r, yy)], fill=col)

    # ---- Carved spandrel arabesque rosettes above the arch shoulders ----
    for side in (-1, 1):
        sx = cx + side * W * 0.185
        sy = H * 0.255
        for ring_r, col, wd in [(30, (86, 64, 30), 3), (19, (120, 90, 44), 2), (9, (150, 112, 56), 2)]:
            d.ellipse([sx - ring_r, sy - ring_r, sx + ring_r, sy + ring_r], outline=col, width=wd)
        for a in range(8):
            ang = a * math.pi / 4.0 + 0.2
            x1 = sx + math.cos(ang) * 9
            y1 = sy + math.sin(ang) * 9
            x2 = sx + math.cos(ang) * 28
            y2 = sy + math.sin(ang) * 28
            d.line([(x1, y1), (x2, y2)], fill=(112, 84, 40), width=2)

    # ---- Side mashrabiya windows with warm glow ----
    for side in (-1, 1):
        wx = cx + side * W * 0.225
        wy = H * 0.47
        ww, wh = W * 0.070, H * 0.22
        x0, y0, x1, y1 = wx - ww / 2, wy - wh / 2, wx + ww / 2, wy + wh / 2
        # stone frame
        d.rectangle([x0 - 8, y0 - 8, x1 + 8, y1 + 8], fill=(52, 46, 40))
        # pointed arch top
        arch_pts = [(x0, y1), (x0, y0 + 14), (wx, y0 - 10), (x1, y0 + 14), (x1, y1)]
        d.polygon(arch_pts, fill=(drape_glow(accent)))
        # lattice bars
        lattice = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        dl = ImageDraw.Draw(lattice)
        for gx in range(int(x0) + 10, int(x1) - 4, 13):
            dl.line([(gx, y0 + 4), (gx, y1 - 4)], fill=(34, 24, 14, 235), width=3)
        for gy in range(int(y0) + 12, int(y1) - 4, 16):
            dl.line([(x0 + 3, gy), (x1 - 3, gy)], fill=(34, 24, 14, 235), width=3)
        d.line([(x0, y1), (x0, y0 + 14), (wx, y0 - 10), (x1, y0 + 14), (x1, y1)], fill=(92, 68, 34), width=4)
        base.paste(lattice, (0, 0), lattice)
        d = ImageDraw.Draw(base)

    # ---- Flanking stone pilasters with gold capitals + carved panels ----
    for side in (-1, 1):
        px = cx + side * W * 0.180
        pw = W * 0.036
        x0, x1 = px - pw / 2, px + pw / 2
        d.rectangle([x0, H * 0.06, x1, H * 0.92], fill=(64, 54, 44))
        d.rectangle([x0 + 4, H * 0.06, x0 + 12, H * 0.92], fill=(84, 70, 54))
        d.rectangle([x1 - 12, H * 0.06, x1 - 4, H * 0.92], fill=(42, 36, 30))
        # base, bands, capital
        for yy, hh, col in [(H * 0.055, H * 0.032, (94, 72, 36)), (H * 0.905, H * 0.035, (86, 66, 34)),
                             (H * 0.62, H * 0.012, (120, 92, 46)), (H * 0.63, H * 0.012, tile)]:
            d.rectangle([x0 - 8, yy, x1 + 8, yy + hh], fill=col)
        # small engraved chevrons on shaft
        for k in range(6):
            yy = H * (0.18 + k * 0.07)
            d.line([(x0 + 5, yy), (px, yy + 14), (x1 - 5, yy)], fill=(96, 74, 42), width=2)

    # ---- Hanging royal banner strips with gold trim and star ----
    for side, bx in [(-1, 0.168), (1, 0.832)]:
        bw = W * 0.046
        x0, x1 = W * bx - bw / 2, W * bx + bw / 2
        y0, y1 = H * 0.045, H * 0.235
        bc = lerp_col(drapery, (210, 170, 100), 0.10)
        d.polygon([(x0, y0), (x1, y0), (x1, y1 - 26), (W * bx, y1), (x0, y1 - 26)], fill=bc)
        d.line([(x0 + 5, y0 + 6), (W * bx, y0 - 6), (x1 - 5, y0 + 6)], fill=(150, 112, 52), width=5)
        d.line([(x0 + 5, y0 + 6), (x0 + 5, y1 - 26), (W * bx, y1 - 4), (x1 - 5, y1 - 26), (x1 - 5, y0 + 6)], fill=(182, 142, 70), width=4)
        # gold eight-point star emblem
        sy = H * 0.13
        sxc = W * bx
        pts = []
        for i in range(16):
            r = 22 if i % 2 == 0 else 9
            a = i * math.pi / 8.0
            pts.append((sxc + math.cos(a) * r, sy + math.sin(a) * r))
        d.polygon(pts, fill=(200, 160, 82))
        d.ellipse([sxc - 7, sy - 7, sxc + 7, sy + 7], fill=bc)

    # ---- Heavy folded side drapery (richest cloth + gold trim/tassels) ----
    drape = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(drape)
    for side, edge in [(-1, 0.150), (1, 0.850)]:
        x_inner = W * edge
        x_outer = 0 if side < 0 else W
        # main curtain polygon with curved inner edge
        pts = [(x_outer, 0), (x_inner + side * W * 0.02, 0), (x_inner, H * 0.24),
               (x_inner - side * W * 0.02, H * 0.6), (x_inner + side * W * 0.01, H)]
        pts_back = [(x_outer, H)]
        dd.polygon(pts + pts_back, fill=(*drapery, 255))
        # vertical folds
        n_folds = 8
        for fi in range(n_folds):
            t = (fi + 0.5) / n_folds
            fx = x_inner + (x_outer - x_inner) * t
            shade = 0.42 + 0.38 * (0.5 + 0.5 * math.sin(fi * 2.1 + 0.6))
            col = tuple(clamp(c * shade + 14) for c in drapery) + (255,)
            fw = abs(x_outer - x_inner) / n_folds * 0.55
            dd.line([(fx, 0), (fx + side * 10, H * 0.5), (fx + side * 4, H)], fill=col, width=int(fw))
            hi = tuple(clamp(c * (shade + 0.38) + 24) for c in drapery) + (220,)
            dd.line([(fx - side * fw * 0.28, 0), (fx - side * fw * 0.25 + side * 8, H * 0.5), (fx - side * fw * 0.2, H)], fill=hi, width=max(2, int(fw * 0.16)))
        # gold inner trim band
        trim_pts = [(x_inner + side * W * 0.02, 0), (x_inner, H * 0.24), (x_inner - side * W * 0.02, H * 0.6), (x_inner + side * W * 0.01, H)]
        dd.line(trim_pts, fill=(176, 138, 70, 255), width=10)
        dd.line(trim_pts, fill=(224, 184, 104, 200), width=3)
        # gold tie-back braid + tassel
        ty = H * 0.54
        dd.arc([x_inner - 60, ty - 26, x_inner + 60, ty + 26], 200 if side < 0 else 340, 20 if side < 0 else 160,
               fill=(198, 160, 84, 255), width=9)
        tx = x_inner - side * 14
        dd.line([(tx, ty + 18), (tx, ty + 74)], fill=(206, 168, 92, 255), width=5)
        dd.ellipse([tx - 9, ty + 65, tx + 9, ty + 84], fill=(226, 188, 108, 255))
        for k in range(5):
            dd.line([(tx - 6 + k * 3, ty + 80), (tx - 7 + k * 3.4, ty + 104)], fill=(186, 146, 74, 255), width=2)
    # soft blur drapery for painterly folds then composite
    drape = drape.filter(ImageFilter.GaussianBlur(1.2))
    base.paste(drape, (0, 0), drape)
    d = ImageDraw.Draw(base)

    # ---- Tiled dado band at the bottom ----
    dado_y = H * 0.86
    d.rectangle([0, dado_y, W, H], fill=(28, 32, 34))
    tile_w, tile_h = 64, 52
    for row in range(0, 3):
        for col in range(0, W // tile_w + 1):
            x0 = col * tile_w - (tile_w // 2 if row % 2 else 0)
            y0 = dado_y + row * tile_h
            col_t = tile if (row + col) % 2 == 0 else lerp_col(tile, (18, 42, 50), 0.45)
            d.polygon([(x0 + tile_w / 2, y0 + 3), (x0 + tile_w - 3, y0 + tile_h / 2),
                       (x0 + tile_w / 2, y0 + tile_h - 3), (x0 + 3, y0 + tile_h / 2)], fill=col_t)
            d.line([(x0 + tile_w / 2, y0 + 3), (x0 + tile_w - 3, y0 + tile_h / 2),
                    (x0 + tile_w / 2, y0 + tile_h - 3), (x0 + 3, y0 + tile_h / 2), (x0 + tile_w / 2, y0 + 3)],
                   fill=(146, 114, 58), width=2)
    d.line([(0, dado_y), (W, dado_y)], fill=(152, 116, 56), width=6)
    d.line([(0, dado_y + 6), (W, dado_y + 6)], fill=(216, 176, 100), width=2)

    # ---- Atmospheric light shaft + warm bokeh dust ----
    ray = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dr = ImageDraw.Draw(ray)
    dr.polygon([(W * 0.08, 0), (W * 0.28, 0), (W * 0.62, H * 0.78), (W * 0.38, H * 0.80)], fill=(255, 214, 150, 26))
    ray = ray.filter(ImageFilter.GaussianBlur(42))
    base = Image.alpha_composite(base.convert("RGBA"), ray).convert("RGB")
    d = ImageDraw.Draw(base)
    for _ in range(38):
        bx = rng.uniform(0.06, 0.94) * W
        by = rng.uniform(0.05, 0.9) * H
        br = rng.uniform(1.0, 2.8)
        al = rng.uniform(20, 70)
        d.ellipse([bx - br, by - br, bx + br, by + br], fill=(236, 198, 132, int(al)))

    # ---- Global painted grade: warm bloom, vignette, canvas grain ----
    arr = np.asarray(base, dtype=np.float32)
    add_radial_glow(arr, 0.5, 0.42, 0.55, (48, 28, 14), 0.35, 2.1)
    # vignette
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    nx = (xx / W - 0.5) * 2.0
    ny = (yy / H - 0.5) * 2.0
    vig = np.clip(1.0 - 0.42 * (nx * nx * 0.55 + ny * ny * 0.75), 0.35, 1.0)
    arr *= vig[..., None]
    # canvas/brush grain and subtle horizontal weave
    grain = noise_layer(W, H, 71, scale=3.0) - 0.5
    noise_fine = np.random.default_rng(5).normal(0, 1, (H, W)).astype(np.float32) * 0.020
    weave = (np.sin(xx * 1.9) * 0.008 + np.sin(yy * 2.2) * 0.008)
    arr *= (1.0 + grain[..., None] * 0.055 + (noise_fine + weave)[..., None])
    arr = np.clip(arr, 0, 255).astype(np.uint8)
    out = Image.fromarray(arr, "RGB").filter(ImageFilter.GaussianBlur(0.55))
    return out


def drape_glow(accent):
    return (int(accent[0] * 0.82), int(accent[1] * 0.68), int(accent[2] * 0.42))


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, colors in VARIANTS.items():
        img = paint_variant(name, colors)
        path = os.path.join(OUT_DIR, f"bg_{name}.png")
        img.save(path, "PNG", optimize=True)
        print("wrote", os.path.relpath(path), img.size)


if __name__ == "__main__":
    main()
