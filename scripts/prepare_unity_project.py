#!/usr/bin/env python3
"""Prepare the Unity client project (unity/ThroneAndSword) from project-owned data.

Everything this script copies in comes from this repo only:
  * Khiyar art pack (assets/khiyar/) - original project art, no third-party assets
  * bundled locales (client/data/locales/{en,fa}.json)
  * the map data (client/data/map_demo.json) + bundled audio (client/assets/audio)
  * the fonts shipped with the Godot client (client/assets/fonts)

It also extracts Unity's own TextMeshPro Essential Resources (shaders + TMP
Settings) out of the locally installed Unity Editor when one is present, so the
project opens with TMP configured without a manual "Import TMP Essentials" step.

Idempotent. Run from the repo root:  python3 scripts/prepare_unity_project.py
"""
from __future__ import annotations

import io
import json
import os
import shutil
import tarfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "khiyar"
CLIENT = ROOT / "client"
UNITY = ROOT / "unity" / "ThroneAndSword"
RES = UNITY / "Assets" / "Khiyar" / "Resources"

# ---------------------------------------------------------------------------
# Asset selection: name -> (max side px, res-relative subdir, out name)
# Only what the 3D stages + HUD actually load at runtime. Keeps the player
# build well under the 500 MB budget and texture memory under 256 MB.
# ---------------------------------------------------------------------------
TEXTURES = {
    # terrain + ground materials (tiling)
    "seamless_grass.png": (512, "tex", "terrain_grass.png"),
    "seamless_grass_dark.png": (512, "tex", "terrain_grass_dark.png"),
    "seamless_dry_earth.png": (512, "tex", "terrain_earth.png"),
    "rocky_ground.png": (512, "tex", "terrain_rock.png"),
    "seamless_beach_sand.png": (512, "tex", "terrain_sand.png"),
    "seamless_snow.png": (512, "tex", "terrain_snow.png"),
    "seamless_paving.png": (512, "tex", "city_paving.png"),
    "seamless_desert.png": (512, "tex", "city_plaster.png"),
    "seamless_scorched.png": (512, "tex", "city_brick.png"),
    "tile2_road.png": (512, "tex", "road_stone.png"),
    "seamless_shallow_water.png": (512, "tex", "water_shallow.png"),
    "seamless_deep_water.png": (512, "tex", "water_deep.png"),
    "fx_smoke_light.png": (256, "tex", "fx_smoke.png"),
    "fountain_spray.png": (256, "tex", "fx_spray.png"),
}
ICONS = {
    "icon_food.png": "icon_food.png",
    "icon_wood.png": "icon_wood.png",
    "icon_stone.png": "icon_stone.png",
    "icon_gold.png": "icon_gold.png",
    "commander_star.png": "commander_star.png",
    "crown.png": "crown.png",
    "trophy.png": "trophy.png",
    "key_lock.png": "key_lock.png",
    "alliance_emblem.png": "alliance_emblem.png",
    "banner.png": "banner.png",
    "mail_icon.png": "mail_icon.png",
    "skill_sword.png": "skill_sword.png",
    "skill_shield.png": "skill_shield.png",
    "skill_bow.png": "skill_bow.png",
    "skill_spear.png": "skill_spear.png",
    "skill_book.png": "skill_book.png",
    "equip_helmet.png": "equip_helmet.png",
    "equip_armor.png": "equip_armor.png",
    "equip_boots.png": "equip_boots.png",
    "equip_gloves.png": "equip_gloves.png",
    "equip_necklace.png": "equip_necklace.png",
    "equip_ring.png": "equip_ring.png",
    "hp_bar_green.png": "hp_bar_green.png",
    "xp_bar.png": "xp_bar.png",
    "progress_bar.png": "progress_bar.png",
    "star_row.png": "star_row.png",
    "reward_chest.png": "reward_chest.png",
    "army_banner_turquoise.png": "army_banner_turquoise.png",
    "army_banner_crimson.png": "army_banner_crimson.png",
    "army_flag_turquoise.png": "army_flag_turquoise.png",
    "army_flag_crimson.png": "army_flag_crimson.png",
    "selection_ring_gold.png": "selection_ring_gold.png",
    "notification_badge.png": "notification_badge.png",
}
MUSIC = {
    "music_city.wav": "music_city.wav",
    "music_map.wav": "music_map.wav",
    "music_menu.wav": "music_menu.wav",
    "sfx_click.wav": "sfx_click.wav",
    "sfx_bell.wav": "sfx_bell.wav",
    "sfx_trumpet.wav": "sfx_trumpet.wav",
    "sfx_panel_open.wav": "sfx_panel_open.wav",
    "sfx_panel_close.wav": "sfx_panel_close.wav",
    "sfx_skill.wav": "sfx_skill.wav",
    "victory.wav": "victory.wav",
}
FONTS = ["Vazirmatn-Regular.ttf", "Vazirmatn-Bold.ttf", "Cinzel.ttf"]

# 5 alliances in the world; colour + crest per alliance (original, project palette)
ALLIANCES = [
    {"id": 0, "name_key": "alliance.lions.name", "tag_key": "alliance.lions.name", "en": "Lions", "fa": "شیران", "color": "#e0483e"},
    {"id": 1, "name_key": "alliance.eagles.name", "tag_key": "alliance.eagles.name", "en": "Eagles", "fa": "عقاب‌ها", "color": "#3f9be0"},
    {"id": 2, "name_key": "alliance.sun_shield.name", "tag_key": "alliance.sun_shield.name", "en": "Sun Shield", "fa": "سپر آفتاب", "color": "#d9a441"},
    {"id": 3, "name_key": "alliance.crown.name", "tag_key": "alliance.crown.name", "en": "Crown", "fa": "تاج", "color": "#8b5fd6"},
    {"id": 4, "name_key": "alliance.star.name", "tag_key": "alliance.star.name", "en": "Star", "fa": "ستاره", "color": "#3fc79a"},
]


def ensure_dir(path: Path) -> None:
    path.mkdir(parents=True, exist_ok=True)


def save_resized(src: Path, dst: Path, max_side: int) -> None:
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    scale = min(1.0, max_side / float(max(w, h)))
    if scale < 1.0:
        im = im.resize((max(1, int(round(w * scale))), max(1, int(round(h * scale)))), Image.LANCZOS)
    ensure_dir(dst.parent)
    im.save(dst, "PNG", optimize=True)


def prepare_textures(report: dict) -> None:
    for name, (side, sub, out) in TEXTURES.items():
        src = SRC / name
        if not src.exists():
            report["missing"].append(name)
            continue
        save_resized(src, RES / sub / out, side)
        report["copied"] += 1
    for name, out in ICONS.items():
        src = SRC / name
        if not src.exists():
            report["missing"].append(name)
            continue
        save_resized(src, RES / "ui" / out, 160)
        report["copied"] += 1
    # Portraits: Khiyar's joined full-frame hero portraits (commanders 1-4), plus
    # the 8 individual 1408x1760 commander portraits scaled for cards.
    hero_src = [SRC / f"commander_full_{i}.png" for i in (1, 2, 3, 4)]
    if all(p.exists() for p in hero_src):
        cols = [Image.open(p).convert("RGBA") for p in hero_src]
        for idx, (ci, y0, y1) in enumerate([(0, 0, 800), (2, 0, 800), (0, 800, 1600), (2, 800, 1600)], start=1):
            left = cols[ci].crop((0, y0, 400, y1))
            right = cols[ci + 1].crop((0, y0, 400, y1))
            full = Image.new("RGBA", (800, y1 - y0))
            full.paste(left, (0, 0))
            full.paste(right, (400, 0))
            full = full.resize((360, 360), Image.LANCZOS)
            dst = RES / "portraits" / f"hero_{idx}.png"
            ensure_dir(dst.parent)
            full.save(dst, "PNG", optimize=True)
            report["copied"] += 1
    for i in range(1, 9):
        src = SRC / f"commander_{i}.png"
        if not src.exists():
            report["missing"].append(src.name)
            continue
        save_resized(src, RES / "portraits" / f"commander_{i}.png", 360)
        report["copied"] += 1
    # Khiyar UI chrome (9-slice friendly pieces)
    for name in ["panel_large.png", "panel_small.png", "frame_corner_gold.png", "portrait_frame_gold.png",
                 "button_gold.png", "button_state_normal.png", "divider.png", "ribbon_gold.png", "title_bar.png",
                 "skill_card_frame.png", "talent_tree_frame.png", "equipment_grid.png", "commander_card_clean.png",
                 "alliance_member_frame.png", "alliance_panel_bright.png", "alliance_chest.png", "minimap_frame.png"]:
        src = SRC / name
        if not src.exists():
            report["missing"].append(name)
            continue
        save_resized(src, RES / "ui" / name, 256)
        report["copied"] += 1


def prepare_audio() -> None:
    dst = RES / "audio"
    ensure_dir(dst)
    for name, out in MUSIC.items():
        src = CLIENT / "assets" / "audio" / name
        if src.exists():
            shutil.copyfile(src, dst / out)


def prepare_fonts() -> None:
    dst = RES / "fonts"
    ensure_dir(dst)
    for name in FONTS:
        src = CLIENT / "assets" / "fonts" / name
        if src.exists():
            shutil.copyfile(src, dst / name)


def prepare_locales() -> int:
    """Convert the bundled {key: value} locale JSON into TSV the Unity client loads."""
    dst = RES / "locales"
    ensure_dir(dst)
    count = 0
    for lang in ("en", "fa"):
        data = json.loads((CLIENT / "data" / "locales" / f"{lang}.json").read_text(encoding="utf-8"))
        lines = []
        for key, value in data.items():
            text = str(value).replace("\\", "\\\\").replace("\n", "\\n").replace("\t", " ")
            lines.append(f"{key}\t{text}")
        (dst / f"{lang}.tsv").write_text("\n".join(lines) + "\n", encoding="utf-8")
        count = len(lines)
    return count


def prepare_world() -> dict:
    """Build the 3D world description from the bundled map data + locale city names."""
    map_data = json.loads((CLIENT / "data" / "map_demo.json").read_text(encoding="utf-8"))
    en = json.loads((CLIENT / "data" / "locales" / "en.json").read_text(encoding="utf-8"))
    fa = json.loads((CLIENT / "data" / "locales" / "fa.json").read_text(encoding="utf-8"))
    width = int(map_data["width"])
    height = int(map_data["height"])
    # World units: the map is 40x40 tiles -> 300x300 world units, centred on the royal city.
    tile = 7.5
    cx, cy = map_data["city_x"], map_data["city_y"]

    def to_world(x: float, y: float) -> tuple[float, float]:
        return (round((x - cx) * tile, 2), round((y - cy) * tile, 2))

    tag_to_alliance = {}
    for a in ALLIANCES:
        tag_to_alliance[a["en"].lower()] = a["id"]

    def split_city(key: str, lang: str) -> tuple[str, str]:
        raw = en.get(key, key) if lang == "en" else fa.get(key, key)
        if " — [" in raw and raw.endswith("]"):
            name, tag = raw.split(" — [", 1)
            return name, tag[:-1]
        return raw, ""

    cities = []
    for f in map_data["features"]:
        kind = f["kind"]
        if kind not in ("player_city", "royal_city", "barbarian_camp", "merchant_village"):
            continue
        x, z = to_world(f["x"], f["y"])
        name_key = f.get("name_key", "")
        name_en, tag_en = split_city(name_key, "en")
        name_fa, tag_fa = split_city(name_key, "fa")
        alliance = tag_to_alliance.get(tag_en.lower(), -1) if kind == "player_city" else -1
        if kind == "barbarian_camp":
            alliance = -2
        cities.append({
            "id": int(f["id"]),
            "kind": kind,
            "x": x,
            "z": z,
            "level": int(f.get("level", 1)),
            "alliance": alliance,
            "name_en": name_en,
            "name_fa": name_fa,
            "tag_en": tag_en,
            "tag_fa": tag_fa,
        })
    # Deterministic resource fields scattered on the map for the HUD/economy layer.
    fields = []
    for f in map_data["features"]:
        if f["kind"] in ("farm_estate", "lumber_camp", "stone_outcrop", "gold_vein", "oasis"):
            x, z = to_world(f["x"], f["y"])
            fields.append({"kind": f["kind"], "x": x, "z": z, "level": int(f.get("level", 1))})

    # River + main road splines (world space) - the Unity terrain carves the river,
    # builds bridges where the road crosses it, and marches follow the road.
    river = [(-150, 46), (-104, 30), (-62, 38), (-24, 18), (8, 30), (44, 12), (86, 22), (128, 4), (150, 10)]
    roads = [
        [(-140, -96), (-92, -62), (-48, -40), (-6, -18), (10, 4), (44, 40), (82, 78), (120, 118)],
        [(0, -150), (-4, -96), (-2, -52), (4, -14), (10, 4)],
        [(-140, 70), (-84, 44), (-30, 22), (10, 4), (58, -8), (104, -30), (146, -44)],
    ]
    marches = [
        {"id": 1, "alliance": 2, "commander": 1, "road": 0, "from": 0.18, "to": 0.72,
         "troops": {"infantry": 24, "archer": 12, "cavalry": 12, "siege": 1}},
        {"id": 2, "alliance": 0, "commander": 5, "road": 2, "from": 0.80, "to": 0.26,
         "troops": {"infantry": 18, "archer": 9, "cavalry": 6, "siege": 1}},
    ]
    world = {
        "width": 300,
        "depth": 300,
        "tile_count_x": width,
        "tile_count_y": height,
        "alliances": ALLIANCES,
        "cities": cities,
        "fields": fields,
        "river": river,
        "roads": roads,
        "marches": marches,
        "territory_radius": 46.0,
        "territory_cell": 5.0,
    }
    dst = RES / "world"
    ensure_dir(dst)
    (dst / "world.json").write_text(json.dumps(world, ensure_ascii=False, indent=1), encoding="utf-8")
    return world


def extract_tmp_essentials(report: dict) -> None:
    """Extract Unity's built-in TMP Essential Resources package into Assets/TextMesh Pro."""
    editor = Path(os.environ.get("UNITY_EDITOR_DIR", "/opt/unity/Editor"))
    pkg = editor / "Data/Resources/PackageManager/BuiltInPackages/com.unity.ugui/Package Resources/TMP Essential Resources.unitypackage"
    if not pkg.exists():
        report["tmp"] = "unity editor not installed - skipped"
        return
    with tarfile.open(pkg, "r:gz") as tar:
        entries = {}
        for member in tar.getmembers():
            if not member.isfile():
                continue
            parts = member.name.lstrip("./").split("/")
            if len(parts) != 2:
                continue
            guid, kind = parts
            f = tar.extractfile(member)
            if f is None:
                continue
            entries.setdefault(guid, {})[kind] = f.read()
    count = 0
    for guid, files in entries.items():
        path_raw = files.get("pathname", b"").decode("utf-8").splitlines()
        if not path_raw:
            continue
        rel = path_raw[0].strip()
        if not rel.startswith("Assets/"):
            continue
        target = UNITY / rel
        if "asset" in files:
            ensure_dir(target.parent)
            target.write_bytes(files["asset"])
            if "asset.meta" in files:
                (target.parent / (target.name + ".meta")).write_bytes(files["asset.meta"])
            count += 1
        elif "asset.meta" in files:
            ensure_dir(target.parent)
            (target.parent / (target.name + ".meta")).write_bytes(files["asset.meta"])
    report["tmp"] = f"extracted {count} TMP essential asset files"


def main() -> None:
    ensure_dir(RES)
    report = {"copied": 0, "missing": [], "tmp": ""}
    prepare_textures(report)
    prepare_audio()
    prepare_fonts()
    keys = prepare_locales()
    world = prepare_world()
    extract_tmp_essentials(report)
    print(f"prepare_unity_project: copied {report['copied']} Khiyar files, {keys} locale keys, "
          f"{len(world['cities'])} cities / {len(world['alliances'])} alliances, {report['tmp']}")
    if report["missing"]:
        print("missing Khiyar assets: " + ", ".join(sorted(report["missing"])))


if __name__ == "__main__":
    main()
