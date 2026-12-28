#!/usr/bin/env python3
"""Integrate Khiyar's royal graphics pack into the Godot client.

Source pack: assets/khiyar/ (authored by Khiyar, project-owned original art).
Outputs:
  client/assets/khiyar/<name>            - originals copied as-is
  client/assets/khiyar/weak/<name>       - 256px weak-tier variants (portraits 512px)
  client/assets/khiyar/atlas/*.png+json  - sprite atlas (full + weak) for batched 2D draws
  client/assets/khiyar/ui9/<name>.png    - UI 9-slice pieces cropped to the main widget (pack as-is)
  client/assets/khiyar/city_ground_khiyar.png+json - city ground composed from tile2_* tiles
  client/assets/khiyar/khiyar_assets.json- dimensions, weak paths, SHA-256
  assets/khiyar/SHA256SUMS               - SHA-256 of the delivered pack
  SOURCES.md                             - provenance table (idempotent)
Run from repo root. Requires Pillow.
"""
from __future__ import annotations

import hashlib
import json
import shutil
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "khiyar"
DST = ROOT / "client" / "assets" / "khiyar"

PORTRAIT_WEAK = (512, 640)
SPRITE_WEAK_MAX = 256

ATLAS_WEAK_NAMES = [
    "city_small", "city_medium", "city_large", "barbarian_camp",
    "node_food", "node_wood", "node_stone", "node_gold",
    "trees", "mountain", "oasis", "watchtower",
    "infantry_idle", "infantry_march", "infantry_attack",
    "cavalry_idle", "cavalry_charge", "cavalry_attack",
    "archers_idle", "archers_shoot", "spearmen_idle", "spearmen_defend",
    "catapult", "siege_tower",
    "commander_march_1", "commander_march_2", "commander_march_3", "commander_march_4",
    "fx_fire", "fx_golden_lightning", "fx_march_dust", "fx_battle_impact",
    "fx_heal", "fx_arrow_rain", "fx_smoke", "fx_victory",
    # pass 02: city life
    "citizens", "cart", "fountain", "palm", "cypress", "street_lamp",
    "market_stall", "well", "lion_statue", "bunting", "crates", "brazier",
    # pass 02: barbarian frames
    "barbarian_idle", "barbarian_run", "barbarian_attack", "barbarian_chief",
    "barbarian_archers", "barbarian_spearmen", "barbarian_campfire", "barbarian_ram",
]

ATLAS_NAMES = [
    # map
    "city_small", "city_medium", "city_large", "barbarian_camp",
    "node_food", "node_wood", "node_stone", "node_gold",
    "trees", "mountain", "oasis", "watchtower",
    # units
    "infantry_idle", "infantry_march", "infantry_attack",
    "cavalry_idle", "cavalry_charge", "cavalry_attack",
    "archers_idle", "archers_shoot", "spearmen_idle", "spearmen_defend",
    "catapult", "siege_tower",
    # mounted commander march sprites
    "commander_march_1", "commander_march_2", "commander_march_3", "commander_march_4",
    # fx
    "fx_fire", "fx_golden_lightning", "fx_march_dust", "fx_battle_impact",
    "fx_heal", "fx_arrow_rain", "fx_smoke", "fx_victory",
    # ui
    "icon_food", "icon_wood", "icon_stone", "icon_gold",
    "commander_star", "alliance_emblem", "banner", "crown", "trophy", "key_lock",
    # buildings
    "keep", "wall_tower", "gate", "market", "barracks", "farm",
    "lumber", "quarry", "gold_mine", "hospital", "warehouse", "temple",
    # pass 02: city life
    "citizens", "cart", "fountain", "palm", "cypress", "street_lamp",
    "market_stall", "well", "lion_statue", "bunting", "crates", "brazier",
    # pass 02: barbarian frames
    "barbarian_idle", "barbarian_run", "barbarian_attack", "barbarian_chief",
    "barbarian_archers", "barbarian_spearmen", "barbarian_campfire", "barbarian_ram",
]

UI9_NAMES = [
    "panel_large", "panel_small", "button_crimson", "button_gold", "progress_bar",
    "avatar_frame", "commander_card", "divider", "corner_ornament", "title_bar",
    "name_plate", "emblem_frame",
]

TILE2_NAMES = [
    "tile2_paving", "tile2_grass", "tile2_desert", "tile2_road",
    "tile2_plaza", "tile2_dirt", "tile2_sand", "tile2_water",
]

# City ground iso box (same convention as city_view.gd: iso=( (x-y)*64, (x+y+1)*32 ))
GROUND_ISO_MIN = (-1536.0, -288.0)
GROUND_ISO_SIZE = (3072.0, 1536.0)
GROUND_SCALE = 0.75  # image px per iso px -> 2304x1152
GROUND_TILE_PX = (98, 49)  # 1px overlap to hide antialias seams


def _hash01(a: int, b: int) -> float:
    h = (a * 73856093) ^ (b * 19349663)
    h = (h ^ (h >> 13)) * 1274126177
    h &= 0xFFFFFFFF
    return ((h >> 8) & 0xFFFF) / 65535.0


def _ground_kind(tx: int, ty: int) -> tuple[str, float]:
    """Returns (tile name, darken factor) for city ground tile (tx, ty)."""
    dx = tx - 5.5
    dy = ty - 5.5
    c = max(abs(dx), abs(dy))
    h = _hash01(tx, ty)
    blobby = _hash01(tx // 3 + 7, ty // 3 + 11)
    inside = abs(dx) <= 4.5 and abs(dy) <= 4.5
    gate_road = tx >= 10 and (tx - ty) in (0, 1)
    if inside:
        if abs(dx) + abs(dy) <= 2.4:
            return ("tile2_plaza", 0.0)
        if (tx == 5 and 2 <= ty <= 9) or (ty == 5 and 2 <= tx <= 9):
            return ("tile2_road", 0.0)
        if tx == ty and 6 <= tx <= 10:
            return ("tile2_road", 0.0)
        return ("tile2_paving", 0.0)
    if gate_road:
        return ("tile2_road", 0.10)
    if tx >= 9 and (tx - ty) in (-1, 2):
        return ("tile2_dirt", 0.12)
    if c <= 5.6:
        # packed-earth band hugging the city walls
        return ("tile2_dirt", 0.06 + h * 0.04) if h < 0.84 else ("tile2_sand", 0.08)
    if c <= 8.5:
        if h < 0.10:
            return ("tile2_dirt", 0.10 + h * 0.8)
        return ("tile2_grass", 0.06 + h * 0.10)
    if h > 0.988:
        return ("tile2_sand", 0.10 + (h - 0.988) * 6.0)
    if h < 0.012:
        return ("tile2_dirt", 0.12)
    return ("tile2_grass", 0.08 + h * 0.07)


def _paste_clip(dst: Image.Image, src: Image.Image, px: int, py: int) -> None:
    x0 = max(0, px)
    y0 = max(0, py)
    x1 = min(dst.width, px + src.width)
    y1 = min(dst.height, py + src.height)
    if x1 <= x0 or y1 <= y0:
        return
    part = src.crop((x0 - px, y0 - py, x1 - px, y1 - py))
    dst.alpha_composite(part, (x0, y0))


def compose_city_ground(tiles: dict[str, Image.Image]) -> Image.Image:
    """Tile the delivered tile2_* diamonds into one continuous city ground sheet."""
    w = int(round(GROUND_ISO_SIZE[0] * GROUND_SCALE))
    h = int(round(GROUND_ISO_SIZE[1] * GROUND_SCALE))
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cache: dict[tuple[str, float], Image.Image] = {}
    order = []
    for ty in range(-30, 34):
        for tx in range(-30, 34):
            cx = (tx - ty) * 64.0
            cy = (tx + ty + 1) * 32.0
            x0 = (cx - 64.0 - GROUND_ISO_MIN[0]) * GROUND_SCALE
            y0 = (cy - 32.0 - GROUND_ISO_MIN[1]) * GROUND_SCALE
            x1 = x0 + 128.0 * GROUND_SCALE
            y1 = y0 + 64.0 * GROUND_SCALE
            if x1 < 0 or y1 < 0 or x0 > w or y0 > h:
                continue
            order.append((tx + ty, tx, ty, x0, y0))
    order.sort()
    for _, tx, ty, x0, y0 in order:
        kind, dark = _ground_kind(tx, ty)
        dark = round(dark * 50.0) / 50.0
        key = (kind, dark)
        im = cache.get(key)
        if im is None:
            im = tiles[kind].resize(GROUND_TILE_PX, Image.LANCZOS)
            if dark > 0.0:
                im = Image.blend(im, Image.new("RGBA", im.size, (8, 10, 12, 255)), dark)
                # keep the source alpha (blend copied opaque dark rgb into transparent px)
                alpha = tiles[kind].resize(GROUND_TILE_PX, Image.LANCZOS).getchannel("A")
                im.putalpha(alpha)
            cache[key] = im
        _paste_clip(out, im, int(round(x0)) - 1, int(round(y0)) - 1)
    # Soft alpha fade at the sheet borders so the ground melts into the scene.
    fade = 120
    alpha = out.getchannel("A")
    apx = alpha.load()
    for y in range(h):
        fy = 1.0
        if y < fade:
            fy = y / fade
        elif y > h - fade:
            fy = (h - 1 - y) / fade
        for x in range(w):
            fx = 1.0
            if x < fade:
                fx = x / fade
            elif x > w - fade:
                fx = (w - 1 - x) / fade
            f = min(fx, fy)
            if f < 1.0:
                apx[x, y] = int(apx[x, y] * f)
    out.putalpha(alpha)
    return out


def nine_slice(img: Image.Image, w: int, h: int, ml: int, mr: int, mt: int, mb: int,
               dml: int | None = None, dmr: int | None = None,
               dmt: int | None = None, dmb: int | None = None) -> Image.Image:
    """Compose a 9-slice stretch of a delivered UI piece into a small raster.

    Source margins (ml/mr/mt/mb) cut the delivered sheet; destination margins
    (dml/dmr/dmt/dmb, default = source) size the corners in the baked raster.
    """
    sw, sh = img.size
    ml = min(ml, sw // 2)
    mr = min(mr, sw // 2)
    mt = min(mt, sh // 2)
    mb = min(mb, sh // 2)
    dml = ml if dml is None else min(dml, w // 2)
    dmr = mr if dmr is None else min(dmr, w // 2)
    dmt = mt if dmt is None else min(dmt, h // 2)
    dmb = mb if dmb is None else min(dmb, h // 2)
    xs = [0, ml, sw - mr, sw]
    ys = [0, mt, sh - mb, sh]
    tx = [0, dml, w - dmr, w]
    ty = [0, dmt, h - dmb, h]
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for j in range(3):
        for i in range(3):
            sw_i = xs[i + 1] - xs[i]
            sh_j = ys[j + 1] - ys[j]
            dw = tx[i + 1] - tx[i]
            dh = ty[j + 1] - ty[j]
            if sw_i <= 0 or sh_j <= 0 or dw <= 0 or dh <= 0:
                continue
            part = img.crop((xs[i], ys[j], xs[i + 1], ys[j + 1]))
            if part.size != (dw, dh):
                part = part.resize((dw, dh), Image.LANCZOS)
            out.alpha_composite(part, (tx[i], ty[j]))
    return out


UI9_FILL_NAMES = {"panel_large", "panel_small", "commander_card", "emblem_frame",
                  "progress_bar", "name_plate"}


def fill_panel_interior(im: Image.Image, color: tuple[int, int, int, int] = (9, 15, 26, 240)) -> Image.Image:
    """Give a semi-transparent delivered panel a solid royal-navy interior so HUD
    text stays readable over the live game scene (frame art untouched)."""
    w, h = im.size
    mask = Image.new("L", (w, h), 0)
    mpx = mask.load()
    apx = im.load()
    for y in range(h):
        for x in range(w):
            if apx[x, y][3] < 245:
                mpx[x, y] = 255
    seeds = [(w // 2, h // 2), (w // 4, h // 2), (3 * w // 4, h // 2),
             (w // 2, h // 4), (w // 2, 3 * h // 4), (w // 2, h // 3), (w // 2, 2 * h // 3)]
    for sx, sy in seeds:
        if 0 <= sx < w and 0 <= sy < h and mpx[sx, sy] == 255:
            ImageDraw.floodfill(mask, (sx, sy), 128)
    fill = Image.new("RGBA", (w, h), color)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(fill, mask=mask.point(lambda v: 255 if v == 128 else 0))
    out.alpha_composite(im)
    return out


def crop_main_piece(im: Image.Image) -> Image.Image:
    """Crop a UI9 sheet to its largest connected opaque component (the main widget)."""
    from collections import deque

    w, h = im.size
    px = im.load()
    seen = bytearray(w * h)
    best = None
    for sy in range(h):
        for sx in range(w):
            if seen[sy * w + sx] or px[sx, sy][3] <= 16:
                continue
            q = deque([(sx, sy)])
            seen[sy * w + sx] = 1
            count = 0
            x0 = x1 = sx
            y0 = y1 = sy
            while q:
                x, y = q.popleft()
                count += 1
                if x < x0:
                    x0 = x
                if x > x1:
                    x1 = x
                if y < y0:
                    y0 = y
                if y > y1:
                    y1 = y
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and px[nx, ny][3] > 16:
                        seen[ny * w + nx] = 1
                        q.append((nx, ny))
            if best is None or count > best[0]:
                best = (count, x0, y0, x1, y1)
    if best is None:
        return im
    _, x0, y0, x1, y1 = best
    return im.crop((x0, y0, x1 + 1, y1 + 1))


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 16), b""):
            h.update(chunk)
    return h.hexdigest()


def pack_shelf(images: dict[str, Image.Image], max_w: int = 4096, pad: int = 2):
    """Shelf-pack RGBA images. Returns (atlas Image, {name: [x,y,w,h]})."""
    order = sorted(images.keys(), key=lambda n: (-images[n].height, -images[n].width, n))
    x = y = row_h = 0
    placed = {}
    used_w = 0
    for name in order:
        im = images[name]
        w, h = im.size
        if x + w + pad > max_w and x > 0:
            x = 0
            y += row_h + pad
            row_h = 0
        placed[name] = [x, y, w, h]
        x += w + pad
        row_h = max(row_h, h)
        used_w = max(used_w, x)
    total_h = y + row_h
    # round atlas size up to sensible power-of-two-ish dimensions
    def pot(n: int) -> int:
        p = 64
        while p < n:
            p *= 2
        return p

    aw = min(max_w, pot(used_w))
    ah = pot(total_h)
    atlas = Image.new("RGBA", (aw, ah), (0, 0, 0, 0))
    for name in order:
        px, py, w, h = placed[name]
        atlas.paste(images[name], (px, py))
    return atlas, placed


def main() -> None:
    DST.mkdir(parents=True, exist_ok=True)
    weak_dir = DST / "weak"
    weak_dir.mkdir(exist_ok=True)
    atlas_dir = DST / "atlas"
    atlas_dir.mkdir(exist_ok=True)

    # 1. Copy delivered pack verbatim (originals stay untouched).
    copied = []
    for src in sorted(SRC.iterdir()):
        if src.is_dir() or src.name in {"SHA256SUMS"}:
            continue
        dst = DST / src.name
        shutil.copy2(src, dst)
        copied.append(src.name)

    # 1b. Filled royal panel derived from Khiyar panel_frame (frame as-is + dark
    # navy interior so text panels remain readable over live scenes).
    pf = Image.open(SRC / "panel_frame.png").convert("RGBA")
    pw, ph = pf.size
    mask = Image.new("L", (pw, ph), 0)
    mpx = mask.load()
    apx = pf.load()
    for yy in range(ph):
        for xx in range(pw):
            if apx[xx, yy][3] < 8:
                mpx[xx, yy] = 255
    ImageDraw.floodfill(mask, (pw // 2, ph // 2), 128)
    fill = Image.new("RGBA", (pw, ph), (10, 16, 27, 232))
    out = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    out.paste(fill, mask=mask.point(lambda v: 255 if v == 128 else 0))
    out.alpha_composite(pf)
    out.save(DST / "panel_frame_filled.png", "PNG", optimize=True)

    # 1c. UI 9-slice pieces: crop each delivered sheet to its main widget so it
    # can be stretched as a StyleBoxTexture (pack art as-is, no repaint).
    ui9_dir = DST / "ui9"
    ui9_dir.mkdir(exist_ok=True)
    ui9_sizes = {}
    for name in UI9_NAMES:
        srcp = SRC / f"{name}.png"
        if not srcp.exists():
            continue
        cropped = crop_main_piece(Image.open(srcp).convert("RGBA"))
        if name in UI9_FILL_NAMES:
            cropped = fill_panel_interior(cropped)
        cropped.save(ui9_dir / f"{name}.png", "PNG", optimize=True)
        ui9_sizes[name] = list(cropped.size)

    # 1c-bis. Small raster plates for canvas-drawn labels (city / map name plates)
    # baked from the delivered name_plate 9-slice (navy hex plate; single draw
    # call per label).
    def _ui9_src(name: str) -> Image.Image:
        return Image.open(ui9_dir / f"{name}.png").convert("RGBA")

    if "name_plate" in ui9_sizes:
        np_img = _ui9_src("name_plate")
        nine_slice(np_img, 192, 48, 90, 40, 30, 30, 40, 26, 14, 14).save(
            ui9_dir / "label_plate.png", "PNG", optimize=True)
        nine_slice(np_img, 340, 88, 90, 60, 36, 36, 90, 60, 34, 34).save(
            ui9_dir / "plate_medium.png", "PNG", optimize=True)

    # 1c-ter. Compact 9-slice bakes for HUD bars, cards, buttons and progress
    # bars (stretched widgets use these so border ornaments stay crisp at HUD
    # size and Godot's StyleBoxTexture minimum sizes stay small).
    u9_bakes = {
        "panel_bar": ("panel_small", 320, 72, (56, 56, 56, 56), (44, 44, 20, 20)),
        "panel_big": ("panel_large", 420, 224, (64, 64, 64, 64), (44, 44, 20, 20)),
        "panel_card": ("panel_small", 180, 72, (48, 48, 48, 48), (22, 22, 14, 14)),
        "card_frame": ("commander_card", 232, 104, (52, 52, 62, 62), (32, 32, 28, 28)),
        "btn_crimson": ("button_crimson", 200, 52, (112, 112, 72, 72), (34, 34, 16, 16)),
        "btn_gold": ("button_gold", 200, 56, (112, 112, 66, 66), (34, 34, 17, 17)),
        "bar_slot": ("progress_bar", 256, 24, (120, 120, 48, 48), (44, 44, 10, 10)),
        "divider_sm": ("divider", 320, 24, (150, 150, 24, 24), (112, 112, 6, 6)),
    }
    for out_name, (src_name, bw, bh, sm, dm) in u9_bakes.items():
        if src_name not in ui9_sizes:
            continue
        nine_slice(_ui9_src(src_name), bw, bh, *sm, *dm).save(ui9_dir / f"{out_name}.png", "PNG", optimize=True)
    if "avatar_frame" in ui9_sizes:
        _ui9_src("avatar_frame").resize((72, 72), Image.LANCZOS).save(ui9_dir / "avatar_ring.png", "PNG", optimize=True)

    # 1d. City ground composed from the delivered 2:1 tile2_* diamonds.
    tiles = {}
    for tname in TILE2_NAMES:
        tp = SRC / f"{tname}.png"
        if tp.exists():
            tiles[tname] = Image.open(tp).convert("RGBA")
    if len(tiles) == len(TILE2_NAMES):
        ground = compose_city_ground(tiles)
        ground.save(DST / "city_ground_khiyar.png", "PNG", optimize=True)
        (DST / "city_ground_khiyar.json").write_text(json.dumps({
            "image": "city_ground_khiyar.png",
            "pixel_size": list(ground.size),
            "iso_min": list(GROUND_ISO_MIN),
            "iso_size": list(GROUND_ISO_SIZE),
            "tiles": TILE2_NAMES,
        }, indent=1))

    # 2. Weak-tier 256px variants (portraits 512px) for every PNG.
    meta = {"source": "assets/khiyar", "weak_max_px": SPRITE_WEAK_MAX,
            "portrait_weak": list(PORTRAIT_WEAK), "files": {}, "atlas": {}}
    atlas_full: dict[str, Image.Image] = {}
    atlas_weak: dict[str, Image.Image] = {}
    for src in sorted(SRC.glob("*.png")):
        im = Image.open(src).convert("RGBA")
        name = src.stem
        if name.startswith("commander_") and not name.startswith("commander_march_"):
            w, h = PORTRAIT_WEAK
            ratio = min(w / im.width, h / im.height)
            size = (max(1, int(round(im.width * ratio))), max(1, int(round(im.height * ratio))))
        else:
            ratio = min(1.0, SPRITE_WEAK_MAX / max(im.size))
            size = (max(1, int(round(im.width * ratio))), max(1, int(round(im.height * ratio))))
        weak = im.resize(size, Image.LANCZOS) if size != im.size else im.copy()
        weak_path = weak_dir / src.name
        weak.save(weak_path, "PNG", optimize=True)
        meta["files"][name] = {
            "source": f"assets/khiyar/{src.name}",
            "size": list(im.size),
            "sha256": sha256(src),
            "weak": f"client/assets/khiyar/weak/{src.name}",
            "weak_size": list(weak.size),
        }
        if name in ATLAS_NAMES:
            atlas_full[name] = im
            if name in ATLAS_WEAK_NAMES:
                atlas_weak[name] = weak

    missing = [n for n in ATLAS_NAMES if n not in atlas_full]
    if missing:
        raise SystemExit(f"atlas sprites missing from pack: {missing}")

    # 3. Sprite atlas (full + weak) for batched 2D map/battle/march drawing.
    full_img, full_rects = pack_shelf(atlas_full, max_w=4096)
    weak_img, weak_rects = pack_shelf(atlas_weak, max_w=2048)
    full_img.save(atlas_dir / "khiyar_atlas.png", "PNG", optimize=True)
    weak_img.save(atlas_dir / "khiyar_atlas_weak.png", "PNG", optimize=True)
    atlas_meta = {
        "full": {"texture": "res://assets/khiyar/atlas/khiyar_atlas.png",
                 "size": list(full_img.size), "sprites": full_rects},
        "weak": {"texture": "res://assets/khiyar/atlas/khiyar_atlas_weak.png",
                 "size": list(weak_img.size), "sprites": weak_rects},
        "anchor": [0.5, 1.0],
    }
    (atlas_dir / "khiyar_atlas.json").write_text(json.dumps(atlas_meta, separators=(",", ":")))
    meta["atlas"] = {
        "full": "res://assets/khiyar/atlas/khiyar_atlas.png",
        "weak": "res://assets/khiyar/atlas/khiyar_atlas_weak.png",
        "full_size": list(full_img.size),
        "weak_size": list(weak_img.size),
        "sprites": len(ATLAS_NAMES),
    }
    meta["ui9"] = ui9_sizes
    meta["city_ground"] = "res://assets/khiyar/city_ground_khiyar.png" if (DST / "city_ground_khiyar.png").exists() else ""
    meta["weak_total_bytes"] = sum(p.stat().st_size for p in weak_dir.glob("*.png"))
    meta["atlas_full_bytes"] = (atlas_dir / "khiyar_atlas.png").stat().st_size
    meta["atlas_weak_bytes"] = (atlas_dir / "khiyar_atlas_weak.png").stat().st_size
    (DST / "khiyar_assets.json").write_text(json.dumps(meta, indent=1))

    # 4. SHA256SUMS of delivered pack.
    sums = []
    for src in sorted(SRC.glob("*")):
        if src.is_file() and src.name != "SHA256SUMS":
            sums.append(f"{sha256(src)}  {src.name}")
    (SRC / "SHA256SUMS").write_text("\n".join(sums) + "\n")

    # 5. Provenance in SOURCES.md (idempotent section, regenerated to include new pack files).
    sources = ROOT / "SOURCES.md"
    text = sources.read_text() if sources.exists() else "# SOURCES\n"
    marker = "## Khiyar royal graphics pack (2026-12-28, delivered as-is)"
    lines = [marker, "",
             "Author: Khiyar (project-owned original art, delivered 2026-12-28; pass 02 pack 2026-12-28). "
             "Source pack: `assets/khiyar/`. "
             "Original Mamluk/Persian royal art; no Lilith/Rise of Kingdoms assets copied. "
             "Licence: project-owned original work. "
             "Client copies: `client/assets/khiyar/` (originals as-is) + `client/assets/khiyar/weak/` "
             "(256px weak-tier variants, portraits 512px) + `client/assets/khiyar/atlas/` "
             f"(shelf-packed atlas full {full_img.size[0]}x{full_img.size[1]}, weak {weak_img.size[0]}x{weak_img.size[1]}) "
             "+ `client/assets/khiyar/ui9/` (UI 9-slice sheets cropped to the main widget) "
             "+ `client/assets/khiyar/city_ground_khiyar.png` (city ground composed from the delivered tile2_* diamonds).",
             "", "| Asset | Source / licence | Date | SHA-256 |", "|---|---|---|---|"]
    for src in sorted(SRC.glob("*")):
        if src.is_file() and src.name not in {"SHA256SUMS", "SOURCES.md"}:
            rel = f"client/assets/khiyar/{src.name}"
            lines.append(f"| `{rel}` | Khiyar original, project-owned (`assets/khiyar/{src.name}`) | 2026-12-28 | `{sha256(src)}` |")
    lines.append("")
    block = "\n".join(lines)
    if marker in text:
        start = text.index(marker)
        rest = text[start + len(marker):]
        nxt = rest.find("\n## ")
        tail = rest[nxt:] if nxt >= 0 else ""
        text = text[:start] + block + tail
    else:
        text = text.rstrip() + "\n" + block
    sources.write_text(text)

    print(f"KHIYAR_PREPARE_OK files={len(meta['files'])} atlas_full={full_img.size} atlas_weak={weak_img.size} "
          f"ui9={len(ui9_sizes)} ground={meta['city_ground']} "
          f"weak_bytes={meta['weak_total_bytes']} atlas_full_bytes={meta['atlas_full_bytes']} "
          f"atlas_weak_bytes={meta['atlas_weak_bytes']}")


if __name__ == "__main__":
    main()
