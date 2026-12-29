#!/usr/bin/env python3
"""Paint the alliance territory overlay for the world map.

Reads the authoritative kingdom snapshot + locale alliance tags, assigns each
governor city to its alliance, and renders the alliance territories into a
single RGBA overlay drawn over the painted ground with one texture rect (weak-
phone friendly): inside each territory Khiyar's delivered tileable
`territory_fill_crimson` / `territory_fill_turquoise` damask is tiled, and the
frontier is traced tile-by-tile and lined with Khiyar's delivered tileable
`border_ribbon_tile` / `border_stone_tile` strips (ribbon on iso-x runs, stone
on iso-y runs) so the border follows the real iso tile path. Output:
client/assets/map/territory_overlay.png + json metadata.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
KHIYAR = ROOT / "assets" / "khiyar"
MAP_JSON = ROOT / "client" / "data" / "map_demo.json"
LOCALE_EN = ROOT / "client" / "data" / "locales" / "en.json"
OUT = ROOT / "client" / "assets" / "map" / "territory_overlay.png"
META = ROOT / "client" / "assets" / "map" / "territory_overlay.json"

SCALE = 0.44  # overlay pixels per iso pixel
ALLIANCE_COLORS = {
    "Lions": (0.80, 0.24, 0.20),
    "Eagles": (0.26, 0.52, 0.86),
    "Sun Shield": (0.90, 0.72, 0.32),
    "Crown": (0.62, 0.38, 0.80),
    "Star": (0.26, 0.72, 0.64),
}
# Khiyar pass-04 tileable territory fills (delivered as-is, 256x256 RGB).
# Pass 11: dotted frontier line colours per alliance, sampled from Khiyar's
# delivered alliance_border_red / alliance_border_blue glow (shadow, bead rim,
# bead, highlight). The red and blue lines read as alliance borders now.
ALLIANCE_BORDER = {
    "Lions": ((0.12, 0.03, 0.015), (0.46, 0.12, 0.06), (0.88, 0.29, 0.17), (1.0, 0.62, 0.46)),
    "Eagles": ((0.01, 0.05, 0.12), (0.07, 0.20, 0.44), (0.24, 0.50, 0.90), (0.66, 0.84, 1.0)),
    "Sun Shield": ((0.05, 0.04, 0.025), (0.33, 0.19, 0.04), (0.95, 0.73, 0.27), (1.0, 0.90, 0.55)),
    "Crown": ((0.05, 0.02, 0.08), (0.30, 0.14, 0.44), (0.66, 0.40, 0.86), (0.90, 0.74, 1.0)),
    "Star": ((0.015, 0.05, 0.05), (0.10, 0.30, 0.28), (0.28, 0.76, 0.68), (0.64, 0.96, 0.90)),
}
ALLIANCE_FILL = {
    "Lions": "territory_fill_crimson",
    "Eagles": "territory_fill_turquoise",
    "Sun Shield": "territory_fill_crimson",
    "Crown": "territory_fill_crimson",
    "Star": "territory_fill_turquoise",
}
FILL_PERIOD = 144.0  # overlay px per fill tile (delivered 256 tile scaled to map)
# Pass 05: the delivered strips are painted on a grass ground; extract only the
# wall/flags (border_stone_tile) and the red carpet ribbon (border_ribbon_tile)
# so the band sits ON the terrain instead of smearing grass along the border.
BAND_W = int(round(256 * SCALE))  # 113 overlay px per delivered strip width
RIBBON_ROWS = (25, 38)   # red carpet strip rows in border_ribbon_tile
WALL_ROWS = (20, 38)     # flags + stone wall + base shadow rows in border_stone_tile
RIBBON_H = 8             # overlay px (slightly bolder than 1:1 for map legibility)
WALL_H = 11
# subtle per-alliance tint of the delivered damask so neighbouring realms of the
# same pattern still read as separate realms (hues stay Khiyar's own).
ALLIANCE_TINT = {
    "Lions": (1.06, 0.94, 0.94),
    "Eagles": (0.90, 0.96, 1.10),
    "Sun Shield": (1.10, 1.04, 0.74),
    "Crown": (1.02, 0.88, 1.08),
    "Star": (0.92, 1.08, 0.96),
}


def load_band(name: str) -> Image.Image:
    """Extract the painted border (wall/flags or red ribbon) from a delivered
    tileable strip and return it at overlay scale with transparent grass."""
    if name == "border_ribbon_tile":
        y0, y1, th = RIBBON_ROWS[0], RIBBON_ROWS[1], RIBBON_H
    else:
        y0, y1, th = WALL_ROWS[0], WALL_ROWS[1], WALL_H
    arr = np.asarray(Image.open(KHIYAR / f"{name}.png").convert("RGB"), dtype=np.float32) / 255.0
    arr = arr[y0:y1].copy()
    ge = arr[..., 1] - np.maximum(arr[..., 0], arr[..., 2])
    alpha = np.clip((-ge - 0.02) / 0.05, 0.0, 1.0)
    if name != "border_ribbon_tile":
        # below the flags the wall + contact shadow are solid ground contact.
        solid_from = 30 - y0
        alpha[solid_from:, :] = 1.0
    alpha[-1, :] *= 0.72
    rgba = np.dstack([arr, alpha])
    im = Image.fromarray(np.clip(rgba * 255.0, 0, 255).astype(np.uint8), "RGBA")
    return im.resize((BAND_W, th), Image.LANCZOS)


def stamp_band(layer: Image.Image, shadow: Image.Image, band: Image.Image, p0, p1, extend: float = 3.0):
    """Paste a tiled band strip (plus a soft contact shadow under it) along p0->p1."""
    dx = p1[0] - p0[0]
    dy = p1[1] - p0[1]
    length = math.hypot(dx, dy)
    if length < 3.0:
        return
    strip_w = int(round(length + 2.0 * extend))
    strip = Image.new("RGBA", (strip_w, band.height), (0, 0, 0, 0))
    x = 0
    while x < strip_w:
        strip.paste(band, (x, 0))
        x += band.width
    sh = Image.new("RGBA", (strip_w, band.height), (0, 0, 0, 0))
    sh_a = strip.split()[3].point(lambda v: int(v * 0.55))
    sh = Image.merge("RGBA", (
        Image.new("L", (strip_w, band.height), 14),
        Image.new("L", (strip_w, band.height), 11),
        Image.new("L", (strip_w, band.height), 8),
        sh_a,
    ))
    ang = math.degrees(math.atan2(dy, dx))
    rot = strip.rotate(-ang, expand=True, resample=Image.BICUBIC)
    rot_sh = sh.rotate(-ang, expand=True, resample=Image.BICUBIC)
    mx = 0.5 * (p0[0] + p1[0])
    my = 0.5 * (p0[1] + p1[1])
    shadow.paste(rot_sh, (int(round(mx - rot.width * 0.5)), int(round(my - rot.height * 0.5 + 1.4))), rot_sh)
    layer.paste(rot, (int(round(mx - rot.width * 0.5)), int(round(my - rot.height * 0.5))), rot)


def band_slice(band: Image.Image, start: float, width: int) -> Image.Image:
    """Wrapped horizontal slice of a tileable band strip."""
    sw = band.width
    out = Image.new("RGBA", (max(1, int(width)), band.height), (0, 0, 0, 0))
    x = 0
    s = int(round(start)) % sw
    while x < out.width:
        w = min(sw - s, out.width - x)
        piece = band.crop((s, 0, s + w, band.height))
        out.paste(piece, (x, 0))
        x += w
        s = (s + w) % sw
    return out


def stamp_curved(layer: Image.Image, shadow: Image.Image, band: Image.Image,
                 pts: list, alpha_scale: float = 1.0) -> None:
    """Stamp a tileable band along a curved polyline (pass 07): each short slice
    of the painted strip is rotated to the local tangent so the royal wall bends
    organically along the terrain instead of running in straight tile lines."""
    if len(pts) < 2:
        return
    arclen = 0.0
    for i in range(len(pts) - 1):
        x0, y0 = pts[i]
        x1, y1 = pts[i + 1]
        dx, dy = x1 - x0, y1 - y0
        seg = math.hypot(dx, dy)
        if seg < 0.4:
            continue
        slice_w = int(math.ceil(seg)) + 2
        sl = band_slice(band, arclen, slice_w)
        ang = math.degrees(math.atan2(dy, dx))
        rot = sl.rotate(-ang, expand=True, resample=Image.BICUBIC)
        ra = rot.split()[3]
        if alpha_scale < 1.0:
            ra = ra.point(lambda v: int(v * alpha_scale))
        sh = Image.merge("RGBA", (
            Image.new("L", rot.size, 14),
            Image.new("L", rot.size, 11),
            Image.new("L", rot.size, 8),
            ra.point(lambda v: int(v * 0.16)),
        ))
        mx = 0.5 * (x0 + x1)
        my = 0.5 * (y0 + y1)
        px = int(round(mx - rot.width * 0.5))
        py = int(round(my - rot.height * 0.5))
        shadow.paste(sh, (px, py + 1), sh)
        layer.paste(rot, (px, py), rot)
        arclen += seg


def load_straight_strip(name: str, out_thick: int = 26) -> Image.Image:
    """Pass 08: Khiyar's `border_strip_crimson/turquoise` carries a wavy royal
    carpet ribbon painted diagonally across a square tile. Straighten only its
    centreline (no repainting: every pixel is resampled from the delivered strip)
    so it can be laid along the real frontier path as one continuous band."""
    src = np.asarray(Image.open(KHIYAR / f"{name}.png").convert("RGBA"), dtype=np.float32) / 255.0
    h, w = src.shape[:2]
    alpha = src[..., 3]
    # keep the main ribbon: flood the solid ribbon from its middle, dropping the
    # small corner fragments that tile the sheet.
    mask = alpha > 0.04
    seed_y, seed_x = h // 2, w // 2
    for dy in range(0, h // 2):
        found = False
        for yy in (seed_y + dy, seed_y - dy):
            xs = np.where(alpha[yy] > 0.5)[0]
            if len(xs):
                seed_x = int(xs[len(xs) // 2])
                seed_y = yy
                found = True
                break
        if found:
            break
    lab = np.zeros((h, w), dtype=bool)
    lab[seed_y, seed_x] = True
    while True:
        grow = lab.copy()
        grow[1:, :] |= lab[:-1, :]
        grow[:-1, :] |= lab[1:, :]
        grow[:, 1:] |= lab[:, :-1]
        grow[:, :-1] |= lab[:, 1:]
        grow &= mask
        if np.array_equal(grow, lab):
            break
        lab = grow
    cx = np.zeros(h, dtype=np.float32)
    cw = np.zeros(h, dtype=np.float32)
    for y in range(h):
        xs = np.where(lab[y])[0]
        if len(xs) < 6:
            continue
        wgt = alpha[y, xs]
        cx[y] = float((xs * wgt).sum() / max(1e-6, wgt.sum()))
        cw[y] = float(len(xs))
    ys = np.where(cw > 0)[0]
    y0, y1 = int(ys.min()), int(ys.max())
    ys_all = np.arange(y0, y1 + 1)
    cx = np.interp(ys_all, ys, cx[ys])
    cw = np.interp(ys_all, ys, cw[ys])
    # smooth the centreline so the sampled ribbon has clean edges
    k = 17
    pad = np.pad(cx, (k // 2, k // 2), mode="edge")
    cx = np.convolve(pad, np.ones(k) / k, mode="valid")
    src_thick = float(np.percentile(cw, 60))
    # arc length along the centreline
    dx = np.diff(cx)
    dy = np.diff(ys_all.astype(np.float32))
    seg = np.sqrt(dx * dx + dy * dy)
    s = np.concatenate([[0.0], np.cumsum(seg)])
    total = float(s[-1])
    out_len = max(32, int(round(total * out_thick / max(8.0, src_thick))))
    out = np.zeros((out_thick, out_len, 4), dtype=np.float32)
    sample_s = np.linspace(0.0, total, out_len)
    px = np.interp(sample_s, s, cx)
    py = np.interp(sample_s, s, ys_all)
    tx = np.gradient(np.interp(sample_s, s, cx))
    ty = np.gradient(np.interp(sample_s, s, ys_all.astype(np.float32)))
    tn = np.sqrt(tx * tx + ty * ty) + 1e-6
    nx = -ty / tn
    ny = tx / tn
    scale_n = src_thick / float(out_thick)
    for i in range(out_len):
        for j in range(out_thick):
            off = (j - (out_thick - 1) * 0.5) * scale_n
            sx = float(np.clip(px[i] + nx[i] * off, 0, w - 1.001))
            sy = float(np.clip(py[i] + ny[i] * off, 0, h - 1.001))
            x0 = int(sx)
            y0i = int(sy)
            fx = sx - x0
            fy = sy - y0i
            c = (src[y0i, x0] * (1 - fx) * (1 - fy) + src[y0i, x0 + 1] * fx * (1 - fy)
                 + src[y0i + 1, x0] * (1 - fx) * fy + src[y0i + 1, x0 + 1] * fx * fy)
            out[j, i, :3] = c[:3] * 0.70
            out[j, i, 3] = c[3]
    return Image.fromarray(np.clip(out * 255.0, 0, 255).astype(np.uint8), "RGBA")


def wobble_path(p0, p1, n0: float, n1: float, amp: float = 11.0, step: float = 9.0) -> list:
    """Subdivide a straight frontier run into a gently curved polyline whose
    ends stay pinned on the tile corners (so adjacent runs join cleanly)."""
    x0, y0 = p0
    x1, y1 = p1
    dx, dy = x1 - x0, y1 - y0
    length = math.hypot(dx, dy)
    if length < 2.0:
        return [p0, p1]
    nx, ny = -dy / length, dx / length
    n = max(2, int(round(length / step)))
    pts = []
    for i in range(n + 1):
        t = i / float(n)
        env = math.sin(math.pi * t) ** 0.65
        noise = (n0 + (n1 - n0) * t)  # blend two noise samples along the run
        off = amp * env * noise
        # second harmonic so the curve reads organic, never a single bulge
        off += amp * 0.30 * env * math.sin(t * math.pi * 2.0 + n0 * 5.0)
        pts.append((x0 + dx * t + nx * off, y0 + dy * t + ny * off))
    return pts


def smooth_noise(seed, shape, freq):
    rng = np.random.default_rng(seed)
    h, w = shape
    gh = max(2, int(freq[0]) + 2)
    gw = max(2, int(freq[1]) + 2)
    grid = rng.random((gh, gw), dtype=np.float32)
    ys = np.linspace(0, gh - 1.001, h, dtype=np.float32)
    xs = np.linspace(0, gw - 1.001, w, dtype=np.float32)
    y0 = np.floor(ys).astype(np.int32)
    x0 = np.floor(xs).astype(np.int32)
    fy = (ys - y0)[:, None]
    fx = (xs - x0)[None, :]
    fy = fy * fy * (3.0 - 2.0 * fy)
    fx = fx * fx * (3.0 - 2.0 * fx)
    a = grid[y0[:, None], x0[None, :]]
    b = grid[y0[:, None], x0[None, :] + 1]
    c = grid[y0[:, None] + 1, x0[None, :]]
    d = grid[y0[:, None] + 1, x0[None, :] + 1]
    top = a + (b - a) * fx
    bot = c + (d - c) * fx
    return top + (bot - top) * fy


def main():
    data = json.loads(MAP_JSON.read_text())
    en = json.loads(LOCALE_EN.read_text())
    W = int(data["width"])
    H = int(data["height"])
    terrain = np.array(data["terrain"], dtype=np.int32).reshape(H, W)

    min_x = -(H - 1) * 64.0 - 64.0
    max_x = (W - 1) * 64.0 + 64.0
    min_y = -32.0
    max_y = (W + H - 2) * 32.0 + 96.0
    out_w = int(round((max_x - min_x) * SCALE))
    out_h = int(round((max_y - min_y) * SCALE))
    px = np.arange(out_w, dtype=np.float32) + 0.5
    py = np.arange(out_h, dtype=np.float32) + 0.5
    iso_x = (px / SCALE + min_x)[None, :]
    iso_y = (py / SCALE + min_y)[:, None]
    a = iso_x / 64.0
    b = iso_y / 32.0
    X = 0.5 * (a + b)
    Y = 0.5 * (b - a)

    alliance_names = list(ALLIANCE_COLORS.keys())
    owned = np.full((out_h, out_w), -1, dtype=np.int16)
    strength = np.zeros((out_h, out_w), dtype=np.float32)
    for feat in data.get("features", []):
        if feat.get("kind") != "player_city":
            continue
        label = en.get(str(feat.get("name_key", "")), "")
        tag = ""
        if "[" in label and "]" in label:
            tag = label[label.index("[") + 1 : label.index("]")]
        if tag not in ALLIANCE_COLORS:
            continue
        aid = alliance_names.index(tag)
        cxp = float(feat["x"]) + 0.5
        cyp = float(feat["y"]) + 0.5
        radius = 2.5 + float(int(feat.get("level", 3))) * 0.17
        # Organic round realms (Euclidean, later quantised to real iso tiles).
        d = np.sqrt((X - cxp) ** 2 + (Y - cyp) ** 2)
        f = np.clip(1.0 - d / radius, 0.0, 1.0)
        take = f > strength
        owned[take] = aid
        strength[take] = f[take]

    # Natural frontiers: a low-frequency warp of the ownership space turns each
    # territory into an organic shape (later quantised to real tiles), and the
    # territory is cut over deep water / mountain.
    warp_x = (smooth_noise(501, (out_h, out_w), (14, 22)) - 0.5) * 2.0 + (smooth_noise(503, (out_h, out_w), (40, 60)) - 0.5) * 0.8
    warp_y = (smooth_noise(502, (out_h, out_w), (14, 22)) - 0.5) * 2.0 + (smooth_noise(504, (out_h, out_w), (40, 60)) - 0.5) * 0.8
    strength_w = np.zeros((out_h, out_w), dtype=np.float32)
    owned_w = np.full((out_h, out_w), -1, dtype=np.int16)
    for aid, aname in enumerate(alliance_names):
        for feat in data.get("features", []):
            if feat.get("kind") != "player_city":
                continue
            label = en.get(str(feat.get("name_key", "")), "")
            tag = label[label.index("[") + 1 : label.index("]")] if "[" in label and "]" in label else ""
            if tag != aname:
                continue
            cxp = float(feat["x"]) + 0.5
            cyp = float(feat["y"]) + 0.5
            radius = 2.5 + float(int(feat.get("level", 3))) * 0.17
            d = np.sqrt((X + warp_x - cxp) ** 2 + (Y + warp_y - cyp) ** 2)
            f = np.clip(1.0 - d / radius, 0.0, 1.0)
            take = f > strength_w
            owned_w[take] = aid
            strength_w[take] = f[take]
    xi = np.clip((X + warp_x).astype(np.int32), 0, W - 1)
    yi = np.clip((Y + warp_y).astype(np.int32), 0, H - 1)
    terr_s = terrain[yi, xi]
    land_ok = (terr_s >= 3) & (terr_s != 6)
    owned = np.where(land_ok & (owned_w >= 0), owned_w, -1)
    strength = np.where(land_ok, strength_w, 0.0)

    # --- Tile ownership: sample the organic raster at every tile centre so the
    # frontier follows real iso tile edges (no smooth polygon line anywhere).
    owner_tile = np.full((H, W), -1, dtype=np.int16)
    for ty in range(H):
        for tx in range(W):
            ipx = int(round(((tx - ty) * 64.0 - min_x) * SCALE))
            ipy = int(round(((tx + ty + 2) * 32.0 - min_y) * SCALE))
            ipx = min(max(ipx, 0), out_w - 1)
            ipy = min(max(ipy, 0), out_h - 1)
            owner_tile[ty, tx] = owned[ipy, ipx]
    # Fill raster follows the tile ownership (1 px per overlay pixel lookup via
    # the tile grid, bilinear-free: scanlines of the owned tile mask in iso space).
    # Build tile-space lookup per overlay pixel: invert iso -> tile centre index.
    # tile (tx,ty) spans X in [tx+0.5, tx+1.5], Y in [ty+0.5, ty+1.5] in this
    # (X,Y) space (its centre is at (tx+1, ty+1), top vertex at (tx+0.5, ty+0.5)).
    xf = X - 0.5
    yf = Y - 0.5
    in_bounds = (xf >= 0) & (xf < W) & (yf >= 0) & (yf < H)
    tx_px = np.clip(np.floor(xf).astype(np.int32), 0, W - 1)
    ty_px = np.clip(np.floor(yf).astype(np.int32), 0, H - 1)
    # chunky organic territories: drop 1-neighbour spurs and fill 3-neighbour notches
    for _pass in range(3):
        own = owner_tile
        pad = np.pad(own, 1, mode="constant", constant_values=-1)
        up = pad[:-2, 1:-1]
        dn = pad[2:, 1:-1]
        lf = pad[1:-1, :-2]
        rg = pad[1:-1, 2:]
        n_same = (up == own).astype(np.int8) + (dn == own).astype(np.int8) + (lf == own).astype(np.int8) + (rg == own).astype(np.int8)
        spur = (own >= 0) & (n_same <= 1)
        # fill a notch: empty tile whose land neighbours triple-share one owner
        cand = (own < 0)
        fill_a_tile = np.full((H, W), -1, dtype=np.int16)
        for nb in (up, dn, lf, rg):
            ok = cand & (nb >= 0)
            same = ok & (fill_a_tile == nb)
            first = ok & (fill_a_tile < 0)
            fill_a_tile[first] = nb[first]
            fill_a_tile[ok & ~same] = -2
        cnt = (
            ((up == fill_a_tile) & cand & (fill_a_tile >= 0)).astype(np.int8)
            + ((dn == fill_a_tile) & cand & (fill_a_tile >= 0)).astype(np.int8)
            + ((lf == fill_a_tile) & cand & (fill_a_tile >= 0)).astype(np.int8)
            + ((rg == fill_a_tile) & cand & (fill_a_tile >= 0)).astype(np.int8)
        )
        notch = cand & (fill_a_tile >= 0) & (cnt >= 3)
        own = np.where(spur, -1, own)
        own = np.where(notch, fill_a_tile, own)
        owner_tile = own.astype(np.int16)
    owned_t = np.where(in_bounds, owner_tile[ty_px, tx_px], -1)
    strength_t = np.where(owned_t >= 0, 1.0, 0.0).astype(np.float32)
    has = owned_t >= 0

    grain = 0.86 + 0.28 * smooth_noise(505, (out_h, out_w), (90, 150))
    rgba = np.zeros((out_h, out_w, 4), dtype=np.float32)
    fill_rgb = np.zeros((out_h, out_w, 3), dtype=np.float32)
    fill_a = np.zeros((out_h, out_w), dtype=np.float32)
    # The delivered fill tiles carry a darker 1px seam row/column at their outer
    # edge; crop 4px inside before tiling so no repeating line crosses the realm.
    FILL_CROP = 4
    FILL_SIZE = 256 - 2 * FILL_CROP
    px_s = (np.arange(out_w, dtype=np.float32) * (FILL_SIZE / FILL_PERIOD)).astype(np.int32) % FILL_SIZE
    py_s = (np.arange(out_h, dtype=np.float32) * (FILL_SIZE / FILL_PERIOD)).astype(np.int32) % FILL_SIZE
    fill_cache = {}
    for aid, aname in enumerate(alliance_names):
        mask = owned_t == aid
        if not mask.any():
            continue
        fname = ALLIANCE_FILL.get(aname, "territory_fill_crimson")
        if fname not in fill_cache:
            arr_f = np.asarray(
                Image.open(KHIYAR / f"{fname}.png").convert("RGB"), dtype=np.float32) / 255.0
            fill_cache[fname] = arr_f[FILL_CROP:FILL_CROP + FILL_SIZE, FILL_CROP:FILL_CROP + FILL_SIZE]
        tile = fill_cache[fname]
        sample = tile[py_s[:, None], px_s[None, :]]
        tint = np.array(ALLIANCE_TINT.get(aname, (1.0, 1.0, 1.0)), dtype=np.float32)
        acol = np.array(ALLIANCE_COLORS.get(aname, (1.0, 1.0, 1.0)), dtype=np.float32)
        fill_rgb[mask] = sample[mask] * tint * 0.78 + acol * 0.22
        # heraldic fill: the delivered damask tiled inside the territory, a
        # clear realm wash (pass 15: ~0.18 alpha) so alliance territory reads
        # at a glance RoK-style while the living terrain still shows through.
        fill_a[mask] = (0.16 + 0.05 * grain[mask])
    # inward fade over the 6 tiles nearest the frontier
    pad_own = np.pad(owner_tile, 1, mode="constant", constant_values=-1)
    edge_t = np.zeros((out_h, out_w), dtype=np.float32)
    for r in range(1, 7):
        nb = np.zeros((H, W), dtype=bool)
        nb[:-r, :] |= owner_tile[r:, :] != owner_tile[:-r, :]
        nb[r:, :] |= owner_tile[:-r, :] != owner_tile[r:, :]
        nb[:, :-r] |= owner_tile[:, r:] != owner_tile[:, :-r]
        nb[:, r:] |= owner_tile[:, :-r] != owner_tile[:, r:]
        bt = nb[ty_px, tx_px]
        edge_t = np.maximum(edge_t, np.where(bt, float(7 - r) / 7.0, 0.0))
    fill_a *= (0.68 + 0.32 * edge_t)
    # keep the delivered heraldic hues true (crimson reads crimson, turquoise reads teal)
    fill_rgb = np.clip(fill_rgb * 1.06, 0.0, 1.0)
    rgba[..., :3] = fill_rgb
    rgba[..., 3] = fill_a

    # --- Frontier: pass 07 v5 paints the border with Khiyar's curved natural
    # border pack (border_curve_crimson/gold, border_flags_row, border_fence_curve,
    # border_torches_row, border_stone_marker, border_alliance_plaque) placed
    # along the real tile path and drawn live by world_map_view.gd so flags sway,
    # torches flicker and the border stays readable over the living terrain. The
    # overlay image itself carries only the subtle heraldic fill (no baked line).
    base_img = Image.fromarray(np.clip(rgba * 255.0, 0, 255).astype(np.uint8), "RGBA")
    out_img = base_img

    def land_border(tx: int, ty: int, aid: int) -> bool:
        if tx < 0 or ty < 0 or tx >= W or ty >= H:
            return False
        other = int(owner_tile[ty, tx])
        if other == aid:
            return False
        # No border pieces floating over water; inter-alliance cliffs still get one.
        return other >= 0 or int(terrain[ty, tx]) >= 3

    roads = {(int(r[0]), int(r[1])) for r in data.get("road_tiles", [])}
    runs: list = []  # (axis, aid, a0, a1, line) : axis 0 = iso-x run, 1 = iso-y run
    for aid in range(len(alliance_names)):
        # iso-x runs (top / bottom edges of owned tiles)
        for ty in range(H):
            for side in (0, 1):
                nb_ty = ty - 1 if side == 0 else ty + 1
                row = owner_tile[ty]
                tx = 0
                while tx < W:
                    ok = (row[tx] == aid) and (0 <= nb_ty < H and land_border(tx, nb_ty, aid))
                    if not ok:
                        tx += 1
                        continue
                    tx0 = tx
                    while tx < W and row[tx] == aid and (0 <= nb_ty < H and land_border(tx, nb_ty, aid)):
                        tx += 1
                    ey = ty + side
                    runs.append((0, aid, tx0, tx, ey))
        # iso-y runs (left / right edges of owned tiles)
        for tx in range(W):
            for side in (0, 1):
                nb_tx = tx - 1 if side == 0 else tx + 1
                ty = 0
                while ty < H:
                    ok = (owner_tile[ty, tx] == aid) and (0 <= nb_tx < W and land_border(nb_tx, ty, aid))
                    if not ok:
                        ty += 1
                        continue
                    ty0 = ty
                    while ty < H and owner_tile[ty, tx] == aid and (0 <= nb_tx < W and land_border(nb_tx, ty, aid)):
                        ty += 1
                    ex = tx + side
                    runs.append((1, aid, ty0, ty, ex))

    # --- Pass 10: subtle dotted-gold royal frontier (the garish crimson /
    # turquoise lava ribbon is gone). Along every real frontier run a fine
    # dotted gold bead line is baked into the overlay (zero draw calls), styled
    # after Khiyar's delivered border_dotted_gold beads: small gold beads with
    # a dark contact shadow and every Nth bead a brighter gem bead with a
    # highlight. The delivered loop sprite itself is drawn live around each
    # alliance capital and flags mark the frontier at intervals.
    def tile_to_overlay(gx: float, gy: float):
        ix = (gx - gy) * 64.0
        iy = (gx + gy) * 32.0
        return ((ix - min_x) * SCALE, (iy - min_y) * SCALE)

    border_arr = np.asarray(base_img, dtype=np.float32) / 255.0

    def blend_disc(cx: float, cy: float, radius: float, col, alpha: float = 1.0, soft: float = 0.55):
        R = radius + 1.0
        x0 = max(0, int(cx - R))
        x1 = min(out_w, int(cx + R) + 2)
        y0 = max(0, int(cy - R))
        y1 = min(out_h, int(cy + R) + 2)
        if x1 <= x0 or y1 <= y0:
            return
        xs = np.arange(x0, x1, dtype=np.float32) + 0.5 - cx
        ys = np.arange(y0, y1, dtype=np.float32) + 0.5 - cy
        d = np.sqrt(xs[None, :] ** 2 + ys[:, None] ** 2)
        cov = np.clip((radius + soft - d) / max(soft, 1e-3), 0.0, 1.0) * alpha
        sub = border_arr[y0:y1, x0:x1]
        sa = sub[..., 3]
        oa = cov + sa * (1.0 - cov)
        den = np.maximum(oa, 1e-6)
        for ci in range(3):
            sub[..., ci] = (col[ci] * cov + sub[..., ci] * sa * (1.0 - cov)) / den
        sub[..., 3] = oa

    def dotted_run(pts: list, pal):
        # pal = (shadow, rim, bead, highlight) for this alliance's border line.
        spacing = 6.4
        acc = spacing * 0.42
        bead_i = 0
        for i in range(len(pts) - 1):
            x0, y0 = pts[i]
            x1, y1 = pts[i + 1]
            seg = math.hypot(x1 - x0, y1 - y0)
            if seg < 1e-4:
                continue
            t = acc
            while t <= seg:
                f = t / seg
                cx = x0 + (x1 - x0) * f
                cy = y0 + (y1 - y0) * f
                gem = (bead_i % 7 == 3)
                blend_disc(cx + 0.6, cy + 0.9, 2.0 if gem else 1.5, pal[0], 0.40, 0.9)
                if gem:
                    blend_disc(cx, cy, 1.42, pal[1], 0.92, 0.40)
                    blend_disc(cx, cy, 1.00, pal[2], 0.97, 0.45)
                    blend_disc(cx - 0.30, cy - 0.34, 0.42, pal[3], 0.92, 0.35)
                else:
                    blend_disc(cx, cy, 0.92, pal[1], 0.88, 0.36)
                    blend_disc(cx, cy, 0.60, pal[2], 0.95, 0.40)
                    blend_disc(cx - 0.18, cy - 0.20, 0.25, pal[3], 0.82, 0.30)
                bead_i += 1
                t += spacing
            acc = t - seg

    # Pass 15: the giant pass-12 walls stay retired. Khiyar's delivered thin
    # ground-level border strips are baked ONTO the terrain overlay (zero
    # runtime draw cost): every frontier run gets ONE continuous sheared band
    # tiled from the delivered strip (never chunked — no gaps), the delivered
    # flag motif of the same sprite stands upright along the line at intervals,
    # and the three smaller realms get the delivered gold bead line tiled the
    # same continuous way. Red band = Lions, blue band = Eagles, gold beads =
    # Sun Shield / Crown / Star.
    base_img = Image.fromarray(np.clip(border_arr * 255.0, 0, 255).astype(np.uint8), "RGBA")
    thin_layer = Image.new("RGBA", (out_w, out_h), (0, 0, 0, 0))
    TL = 128.0 * SCALE            # overlay px per iso tile
    STRIP_TILES = 2.4             # delivered thin strip spans ~2.4 tiles
    FLAG_TILES = 2.6              # one delivered flag every ~2.6 tiles
    thin_for = {"Lions": "border_red_thin", "Eagles": "border_blue_thin"}
    raw: dict = {}
    for nm in ("border_red_thin", "border_blue_thin", "border_gold_dotted_thin"):
        fp = KHIYAR / f"{nm}.png"
        if fp.exists():
            raw[nm] = Image.open(fp).convert("RGBA")

    def paste_alpha(dst: Image.Image, src: Image.Image, x: int, y: int) -> None:
        x0 = max(0, x)
        y0 = max(0, y)
        x1 = min(dst.width, x + src.width)
        y1 = min(dst.height, y + src.height)
        if x1 <= x0 or y1 <= y0:
            return
        sub = dst.crop((x0, y0, x1, y1))
        piece = src.crop((x0 - x, y0 - y, x1 - x, y1 - y))
        dst.paste(Image.alpha_composite(sub, piece), (x0, y0))

    def prep_band(nm: str):
        """Scaled base band strip + core-centre row + upright flag motif."""
        spr = raw[nm]
        arr = np.asarray(spr, dtype=np.float32) / 255.0
        a = arr[..., 3]
        ih, iw = a.shape
        full = (a > 0.18).mean(axis=1)
        core = [y for y in range(ih // 2, ih) if full[y] >= 0.90]
        if not core:
            return None
        ct, cb = min(core), max(core)
        y0 = max(0, ct - 14)
        y1 = min(ih, cb + 15)
        band = spr.crop((0, y0, iw, y1))
        sc = (STRIP_TILES * TL) / float(iw)
        bw = max(8, int(round(iw * sc)))
        bh = max(4, int(round((y1 - y0) * sc)))
        band_s = band.resize((bw, bh), Image.LANCZOS)
        bc = ((ct + cb) * 0.5 - y0) * sc
        colcov = (a[:max(1, ct - 16)] > 0.18).mean(axis=0)
        cols = np.where(colcov > 0.02)[0]
        segs = []
        if cols.size:
            s0 = int(cols[0])
            p0 = s0
            for xv in cols[1:]:
                xv = int(xv)
                if xv != p0 + 1:
                    segs.append((s0, p0))
                    s0 = xv
                p0 = xv
            segs.append((s0, p0))
        flag_s = None
        if segs:
            fx0, fx1 = segs[0]
            pad = 10
            fx0 = max(0, fx0 - pad)
            fx1 = min(iw, fx1 + pad)
            fc = spr.crop((fx0, 0, fx1, min(ih, ct + 2)))
            fsc = sc * 1.30
            fw = max(4, int(round(fc.width * fsc)))
            fh = max(4, int(round(fc.height * fsc)))
            flag_s = fc.resize((fw, fh), Image.LANCZOS)
        return band_s, bc, flag_s

    def prep_gold():
        spr = raw["border_gold_dotted_thin"]
        arr = np.asarray(spr, dtype=np.float32) / 255.0
        a = arr[..., 3]
        ys, xs = np.nonzero(a > 0.3)
        if xs.size == 0:
            return None
        kx, _bx = np.polyfit(xs.astype(np.float32), ys.astype(np.float32), 1)
        ang = math.degrees(math.atan(float(kx)))
        rot = spr.rotate(ang, resample=Image.BICUBIC, expand=True)
        ra = np.asarray(rot, dtype=np.float32)[..., 3] / 255.0
        rows = np.where((ra > 0.25).sum(axis=1) > 4)[0]
        cols = np.where((ra > 0.25).sum(axis=0) > 2)[0]
        if rows.size == 0 or cols.size == 0:
            return None
        ry0, ry1 = max(0, int(rows.min()) - 4), min(rot.height, int(rows.max()) + 5)
        cx0, cx1 = max(0, int(cols.min()) - 4), min(rot.width, int(cols.max()) + 5)
        band = rot.crop((cx0, ry0, cx1, ry1))
        gold_tiles = 2.8
        sc = (gold_tiles * TL) / float(band.width)
        bw = max(8, int(round(band.width * sc)))
        bh = max(4, int(round(band.height * sc)))
        return band.resize((bw, bh), Image.LANCZOS)

    bands: dict = {}
    for nm in ("border_red_thin", "border_blue_thin"):
        if nm in raw:
            pr = prep_band(nm)
            if pr is not None:
                bands[nm] = pr
    gold_band = prep_gold() if "border_gold_dotted_thin" in raw else None

    def run_points(axis, a0, a1, line):
        ga = (a0, float(line)) if axis == 0 else (float(line), a0)
        gb = (a1, float(line)) if axis == 0 else (float(line), a1)
        return tile_to_overlay(*ga), tile_to_overlay(*gb)

    def shear_stamp(dst: Image.Image, strip: Image.Image, bc: float, pa, pb) -> None:
        """Tile `strip` along pa->pb (pa left of pb), sheared onto the iso slope,
        with the strip row `bc` lying exactly on the line."""
        if pb[0] < pa[0]:
            pa, pb = pb, pa
        dx = pb[0] - pa[0]
        if dx < 2.0:
            return
        s = (pb[1] - pa[1]) / dx
        w_px = int(math.ceil(dx)) + 1
        tiled = Image.new("RGBA", (w_px, strip.height), (0, 0, 0, 0))
        x = 0
        while x < w_px:
            tiled.paste(strip, (x, 0))
            x += strip.width
        canvas_h = int(math.ceil(strip.height + abs(s) * w_px)) + 2
        shift = abs(s) * w_px if s < 0.0 else 0.0
        she = tiled.transform((w_px, canvas_h), Image.AFFINE,
                              (1.0, 0.0, 0.0, -s, 1.0, -shift), resample=Image.BICUBIC)
        py = pa[1] - bc - shift
        paste_alpha(dst, she, int(round(pa[0])), int(round(py)))

    for axis, aid, a0, a1, line in runs:
        length = float(a1 - a0)
        if length < 0.45:
            continue
        aname = alliance_names[aid]
        p_a0, p_a1 = run_points(axis, a0, a1, line)
        pa, pb = (p_a0, p_a1) if p_a0[0] <= p_a1[0] else (p_a1, p_a0)
        nm = thin_for.get(aname, "")
        if nm in bands:
            strip, bc, flag_s = bands[nm]
            shear_stamp(thin_layer, strip, bc, pa, pb)
            if flag_s is not None and length >= 1.6 and pb[0] - pa[0] > 4.0:
                nfl = max(1, int(round(length / FLAG_TILES)))
                dx_line = pb[0] - pa[0]
                for fi in range(nfl):
                    ft = a0 + (fi + 0.5) * (length / float(nfl))
                    fx = p_a0[0] + ((ft - a0) / max(1e-4, length)) * (p_a1[0] - p_a0[0])
                    fy = pa[1] + ((fx - pa[0]) / max(1e-4, dx_line)) * (pb[1] - pa[1])
                    paste_alpha(thin_layer, flag_s, int(round(fx - flag_s.width * 0.5)),
                                int(round(fy - flag_s.height * 0.90)))
        elif gold_band is not None:
            # subtle dark seam under the gold beads so the minor frontier reads
            # on bright grass, then the delivered bead line tiled continuously.
            from PIL import ImageDraw
            drw = ImageDraw.Draw(thin_layer)
            drw.line([tuple(pa), tuple(pb)], fill=(24, 16, 8, 150), width=2)
            shear_stamp(thin_layer, gold_band, gold_band.height * 0.5, pa, pb)
    out_img = Image.alpha_composite(base_img, thin_layer)

    # Capital plaque: one small alliance_plaque_small per realm at its strongest
    # city (the realm's capital) over the subtle red/blue ground seal.
    borders = []
    for aname in alliance_names:
        best_city = None
        for feat in data.get("features", []):
            if feat.get("kind") != "player_city":
                continue
            label = en.get(str(feat.get("name_key", "")), "")
            tag = label[label.index("[") + 1 : label.index("]")] if "[" in label else ""
            if tag == aname and (best_city is None or int(feat.get("level", 1)) > int(best_city.get("level", 1))):
                best_city = feat
        if best_city is not None:
            borders.append({"alliance": aname, "sprite": "alliance_plaque_small",
                            "x": float(best_city["x"]) + 0.5, "y": float(best_city["y"]) + 1.35,
                            "flip": False})
            seal = {"Lions": "alliance_border_red", "Eagles": "alliance_border_blue"}.get(aname, "border_dotted_gold_loop")
            borders.append({"alliance": aname, "sprite": seal,
                            "x": float(best_city["x"]) + 0.5, "y": float(best_city["y"]) + 0.5,
                            "flip": False})

    # Frontier turns: the delivered thin corner caps the line where the realm
    # edge bends (iso-x and iso-y runs meet).
    corner_flags: dict = {}
    for axis, aid, a0, a1, line in runs:
        pts = [(a0, line), (a1, line)] if axis == 0 else [(line, a0), (line, a1)]
        for (tx, ty) in pts:
            cf = corner_flags.setdefault((int(tx), int(ty)), [False, False])
            cf[axis] = True
    turn_corners = sorted(k for k, v in corner_flags.items() if v[0] and v[1])

    def thin(items: list, cap: int) -> list:
        if len(items) <= cap:
            return items
        step = len(items) / float(cap)
        return [items[int(i * step)] for i in range(cap)]

    thin_corner = {"Lions": "border_red_thin_corner", "Eagles": "border_blue_thin_corner"}
    for (tx, ty) in thin(turn_corners, 10):
        oid = int(owner_tile[int(ty), int(tx)]) if (0 <= tx < W and 0 <= ty < H) else -1
        aname = alliance_names[oid] if oid >= 0 else "Lions"
        spr = thin_corner.get(aname)
        if spr and (KHIYAR / f"{spr}.png").exists():
            borders.append({"sprite": spr, "alliance": aname,
                            "x": float(tx), "y": float(ty), "flip": False})

    # Small frontier set pieces: the delivered tiny stones and tiny torches
    # spaced along the line so the thin border reads alive at a glance.
    tiny_cycle = [n for n in ("border_stone_tiny", "border_torch_tiny") if (KHIYAR / f"{n}.png").exists()]
    if tiny_cycle:
        deco_i = 0
        for axis, aid, a0, a1, line in runs:
            length = float(a1 - a0)
            if length < 3.0:
                continue
            aname = alliance_names[aid]
            n = max(1, int(round(length / 7.5)))
            for ci in range(n):
                mid = a0 + (ci + 0.5) * (length / float(n))
                gx, gy = (mid, float(line)) if axis == 0 else (float(line), mid)
                borders.append({"sprite": tiny_cycle[deco_i % len(tiny_cycle)], "alliance": aname,
                                "x": gx, "y": gy, "flip": False})
                deco_i += 1

    out_img.save(OUT, optimize=True)
    META.write_text(json.dumps({
        "image": "territory_overlay.png",
        "pixel_size": [out_w, out_h],
        "iso_min": [min_x, min_y],
        "iso_size": [max_x - min_x, max_y - min_y],
        "alliances": alliance_names,
        "borders": borders,
    }, indent=2) + "\n")
    owned_tiles = int((owner_tile >= 0).sum())
    kinds: dict = {}
    for b in borders:
        kinds[b["sprite"]] = kinds.get(b["sprite"], 0) + 1
    print(f"wrote {OUT.name} {out_w}x{out_h}, owned tiles: {owned_tiles}, border props: {kinds}")


if __name__ == "__main__":
    main()
