#!/usr/bin/env python3
"""Integrate Khiyar's royal graphics pack into the Godot client.

Source pack: assets/khiyar/ (authored by Khiyar, project-owned original art).
Outputs:
  client/assets/khiyar/<name>            - originals copied as-is
  client/assets/khiyar/weak/<name>       - 256px weak-tier variants (portraits 512px)
  client/assets/khiyar/atlas/*.png+json  - sprite atlas (full + weak) for batched 2D draws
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
]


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

    # 5. Provenance in SOURCES.md (idempotent section).
    sources = ROOT / "SOURCES.md"
    text = sources.read_text() if sources.exists() else "# SOURCES\n"
    marker = "## Khiyar royal graphics pack (2026-12-28, delivered as-is)"
    if marker not in text:
        lines = ["", marker, "",
                 "Author: Khiyar (project-owned original art, delivered 2026-12-28). "
                 "Source pack: `assets/khiyar/` (84 files + MANIFEST.md). "
                 "Original Mamluk/Persian royal art; no Lilith/Rise of Kingdoms assets copied. "
                 "Licence: project-owned original work. "
                 "Client copies: `client/assets/khiyar/` (originals as-is) + `client/assets/khiyar/weak/` "
                 "(256px weak-tier variants, portraits 512px) + `client/assets/khiyar/atlas/` "
                 f"(shelf-packed atlas full {full_img.size[0]}x{full_img.size[1]}, weak {weak_img.size[0]}x{weak_img.size[1]}).",
                 "", "| Asset | Source / licence | Date | SHA-256 |", "|---|---|---|---|"]
        for src in sorted(SRC.glob("*")):
            if src.is_file() and src.name not in {"SHA256SUMS", "SOURCES.md"}:
                rel = f"client/assets/khiyar/{src.name}"
                lines.append(f"| `{rel}` | Khiyar original, project-owned (`assets/khiyar/{src.name}`) | 2026-12-28 | `{sha256(src)}` |")
        lines.append("")
        text = text.rstrip() + "\n" + "\n".join(lines)
        sources.write_text(text)

    print(f"KHIYAR_PREPARE_OK files={len(meta['files'])} atlas_full={full_img.size} atlas_weak={weak_img.size} "
          f"weak_bytes={meta['weak_total_bytes']} atlas_full_bytes={meta['atlas_full_bytes']} "
          f"atlas_weak_bytes={meta['atlas_weak_bytes']}")


if __name__ == "__main__":
    main()
