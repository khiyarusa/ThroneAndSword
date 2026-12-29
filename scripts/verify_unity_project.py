#!/usr/bin/env python3
"""Static gate for the Unity client project (unity/ThroneAndSword).

Runs in CI without a Unity licence: verifies the project layout, that every
resource the C# loads exists and comes from project-owned originals, that the
HUD code carries the LAYOUT-SPEC dimensions (180x44 resource cells, 96px
portrait, 220x160 minimap, 72px round buttons sp 16, 640x56 chat bar, 120x120
switch button, 6 alliance tabs, 4 skills, 6 equipment slots), that the 3D
stages are real 3D (terrain mesh, sun with shadows, domes, water shader,
territory fill + border, ordered march), that the fa/en locales match, and that
the asset budget stays under the 500 MB cap.
Exit 0 = pass, 1 = fail.
"""
from __future__ import annotations

import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJECT = ROOT / "unity" / "ThroneAndSword"
ASSETS = PROJECT / "Assets"
RES = ASSETS / "Khiyar" / "Resources"
RUNTIME = ASSETS / "Khiyar" / "Runtime"
EDITOR = ASSETS / "Khiyar" / "Editor"

failures: list[str] = []
checks = 0


def check(cond: bool, message: str) -> None:
    global checks
    checks += 1
    if not cond:
        failures.append(message)


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8") if path.exists() else ""


def main() -> int:
    # ---- 1. project layout --------------------------------------------------
    manifest = read(PROJECT / "Packages" / "manifest.json")
    check("com.unity.ugui" in manifest, "manifest.json must reference com.unity.ugui")
    for module in ("com.unity.modules.ui", "com.unity.modules.audio", "com.unity.modules.particlesystem",
                   "com.unity.modules.screencapture", "com.unity.modules.imageconversion"):
        check(module in manifest, f"manifest.json missing {module}")
    version = read(PROJECT / "ProjectSettings" / "ProjectVersion.txt")
    check("m_EditorVersion: 6000.0.64f1" in version, "ProjectVersion.txt must pin Unity 6000.0.64f1")

    check((ASSETS / "Khiyar" / "Runtime" / "Khiyar.Runtime.asmdef").exists(), "Khiyar.Runtime.asmdef missing")
    check((ASSETS / "Khiyar" / "Editor" / "Khiyar.Editor.asmdef").exists(), "Khiyar.Editor.asmdef missing")
    runtime_asmdef = read(ASSETS / "Khiyar" / "Runtime" / "Khiyar.Runtime.asmdef")
    check("Unity.TextMeshPro" in runtime_asmdef and "UnityEngine.UI" in runtime_asmdef,
          "runtime asmdef must reference Unity.TextMeshPro and UnityEngine.UI")

    # TMP essentials (extracted from the editor's own package by the prep script)
    check((ASSETS / "TextMesh Pro" / "Resources" / "TMP Settings.asset").exists(), "TMP Settings.asset missing")
    check((ASSETS / "TextMesh Pro" / "Shaders" / "TMP_SDF.shader").exists(), "TMP_SDF shader missing")

    # scene + boot component GUID
    scene = read(ASSETS / "Scenes" / "Main.unity")
    boot_meta = read(ASSETS / "Khiyar" / "Runtime" / "KhiyarBoot.cs.meta")
    guid = re.search(r"guid: ([0-9a-f]{32})", boot_meta)
    check(guid is not None, "KhiyarBoot.cs.meta has no guid")
    if guid:
        check(f"guid: {guid.group(1)}" in scene, "Main.unity must reference KhiyarBoot.cs by its meta guid")
    check("KhiyarBoot" in scene, "Main.unity must contain the KhiyarBoot object")

    # ---- 2. resources the client loads --------------------------------------
    locales_dir = RES / "locales"
    keys = {}
    for lang in ("en", "fa"):
        text = read(locales_dir / f"{lang}.tsv")
        pair = [line.split("\t", 1) for line in text.splitlines() if "\t" in line]
        keys[lang] = {p[0] for p in pair}
        check(len(pair) >= 560, f"{lang}.tsv expected >= 560 locale keys, found {len(pair)}")
    check(keys.get("en") == keys.get("fa"), "fa.tsv and en.tsv key sets differ")
    client_en = json.loads((ROOT / "client" / "data" / "locales" / "en.json").read_text(encoding="utf-8"))
    check(keys.get("en") == set(client_en.keys()), "Unity en.tsv must match the client locale keys")

    world_path = RES / "world" / "world.json"
    check(world_path.exists(), "Resources/world/world.json missing")
    world = json.loads(world_path.read_text(encoding="utf-8")) if world_path.exists() else {}
    check(len(world.get("cities", [])) >= 20, "world.json should carry the full map city set")
    check(len(world.get("alliances", [])) == 5, "world.json should carry 5 alliances")
    check(len(world.get("roads", [])) >= 3, "world.json should carry the road splines")
    check(len(world.get("marches", [])) >= 2, "world.json should carry the ordered marches")
    for m in world.get("marches", []):
        check(set(m.get("troops", {}).keys()) == {"infantry", "archer", "cavalry", "siege"},
              "every march must list all four arms")

    for folder, minimum in (("fonts", 3), ("audio", 6), ("tex", 10), ("ui", 10), ("portraits", 6)):
        files = list((RES / folder).glob("*")) if (RES / folder).exists() else []
        check(len(files) >= minimum, f"Resources/{folder} expected >= {minimum} files, found {len(files)}")

    # custom shaders exist and are loaded from Resources
    for shader in ("KhiyarTerrain", "KhiyarWater", "KhiyarTerritory", "KhiyarBorder", "KhiyarBanner", "KhiyarVertex"):
        path = RES / "shaders" / f"{shader}.shader"
        check(path.exists(), f"Resources/shaders/{shader}.shader missing")
        code = read(path)
        check(f'Shader "Khiyar/{shader[6:]}"' in code, f"{shader}.shader must declare  Khiyar/{shader[6:]}")
    terrain_shader = read(RES / "shaders" / "KhiyarTerrain.shader")
    for prop in ("_TexA", "_TexB", "_TexC", "_TexD"):
        check(prop in terrain_shader, f"KhiyarTerrain.shader missing splat property {prop}")
    water_shader = read(RES / "shaders" / "KhiyarWater.shader")
    check("_Time.y" in water_shader and "tex2D" in water_shader, "water shader must animate over time")
    banner_shader = read(RES / "shaders" / "KhiyarBanner.shader")
    check("_Time.y" in banner_shader and "sin(" in banner_shader, "banner shader must wave the cloth")

    # ---- 3. C# source: no placeholders, LAYOUT-SPEC + real 3D coverage ------
    sources = list(RUNTIME.glob("*.cs")) + list(EDITOR.glob("*.cs"))
    check(len(sources) >= 18, f"expected the Unity client sources, found {len(sources)} files")
    all_code = "\n".join(read(p) for p in sources)
    for bad in ("TODO", "FIXME", "NotImplementedException", "placeholder art"):
        check(bad not in all_code, f"Unity client contains a placeholder marker: {bad}")

    runtime_code = "\n".join(read(p) for p in RUNTIME.glob("*.cs"))
    editor_code = "\n".join(read(p) for p in EDITOR.glob("*.cs"))

    # HUD layout (LAYOUT-SPEC, 1920x1080)
    hud = read(RUNTIME / "KhiyarHud.cs")
    check("cellW = 180f" in hud and "cellH = 44f" in hud, "resource cells must be 180x44 per LAYOUT-SPEC")
    check('"sim.resource_food", "sim.resource_wood", "sim.resource_stone", "sim.resource_gold", "hud.gems"'.replace("'", '"') in hud,
          "resource order must be food, wood, stone, gold, gem")
    check("new Vector2(26f, -22f), 96f" in hud, "portrait must be 96px top-left")
    check("new Vector2(220f, 160f), KhiyarMinimap.Build()" in hud, "minimap must be 220x160")
    check("y -= 72f + 16f" in hud, "side column buttons must be 72px with 16 spacing")
    check("new Vector2(640f, 56f)" in hud, "chat bar must be 640x56")
    check("new Vector2(120f, 120f)" in hud, "city/map switch button must be 120x120")
    check("hudRoot.SetActive(kind == ScreenKind.City || kind == ScreenKind.Map)" in hud,
          "panel screens must hide the HUD root")
    shaper = read(RUNTIME / "KhiyarPersianShaper.cs")
    check("class KhiyarPersianShaper" in shaper and "public static string Visual(" in shaper,
          "Persian shaper missing (TMP does not join Arabic letters)")
    check(shaper.count('"\\u') >= 60, "Persian shaper must carry the presentation-form tables")
    ui = read(RUNTIME / "KhiyarUi.cs")
    check("KhiyarPersianShaper.Visual(text)" in ui and "isRightToLeftText = false" in ui and "public static void SetText(" in ui,
          "labels must shape Persian text and lay it out visually")
    check("KhiyarUi.SetText(" in read(RUNTIME / "KhiyarHud.cs"), "dynamic HUD text must use KhiyarUi.SetText (Persian shaping)")

    panels = read(RUNTIME / "KhiyarPanels.cs")
    check(".text = " not in panels and "KhiyarUi.SetText(" in panels,
          "dynamic panel text must go through KhiyarUi.SetText (Persian shaping)")
    check(".text = " not in hud, "dynamic HUD text must go through KhiyarUi.SetText")
    check("for (int i = 0; i < 4; i++)" in panels and "SkillCard" in panels, "commander screen needs 4 skill cards")
    check("for (int i = 0; i < 6; i++)" in panels and "EquipSlot" in panels, "commander screen needs 6 equipment slots")
    check("TalentTree" in panels, "commander screen needs the talent tree on the right")
    check("RosterStrip" in panels, "commander screen needs the roster strip")
    check("for (int i = 0; i < 7; i++)" in panels and "Member" in panels, "alliance screen needs the member rows")
    tabs = re.search(r"string\[\] tabKeys = \{([^}]*)\}", panels)
    check(tabs is not None and tabs.group(1).count('"') == 12, "alliance screen needs 6 equal top tabs")
    check("AllianceTerritory" in panels and "AllianceChest" in panels, "alliance screen needs territory map + chest")

    court = read(RUNTIME / "KhiyarCourtPanel.cs")
    check(".text = " not in court and "KhiyarUi.SetText(" in court,
          "dynamic court text must go through KhiyarUi.SetText (Persian shaping)")
    check("class KhiyarCourtPanel" in court and "RefreshQuests(" in court and "RefreshEvents(" in court,
          "royal court panel must exist with quests and events")
    check("RefreshRankings(" in court and "RefreshNotifications(" in court and "RefreshVip(" in court and "RefreshCity(" in court,
          "royal court must cover rankings, notifications, VIP and city queues")
    check("for (int i = 0; i < 6; i++)" in court and "court.tab.quests" in court, "royal court needs 6 tabs")
    for intent in ("claim_quest", "claim_event", "train_troops", "start_upgrade"):
        check(f'"{intent}"' in court, f"royal court must emit the server intent {intent}")
    check("TickTimers(" in court and "TickTimers(" in read(RUNTIME / "KhiyarBoot.cs"), "event timers must tick every frame")

    chat = read(RUNTIME / "KhiyarChatPanel.cs")
    check(".text = " not in chat.replace("_input.text = ", "") and "KhiyarUi.SetText(" in chat,
          "dynamic chat text must go through KhiyarUi.SetText (Persian shaping)")
    check("class KhiyarChatPanel" in chat and "send_chat" in chat and "KhiyarChatPanel.Refresh(" in read(RUNTIME / "KhiyarBoot.cs"),
          "chat panel must send send_chat intents and receive snapshot chats")
    check("ally.channel.kingdom" in chat and "ally.channel.alliance" in chat, "chat panel needs kingdom and alliance channels")
    check("TMP_InputField" in chat and "onSubmit" in chat, "chat panel needs a real free-text input field")
    check('"star_upgrade_commander"' in panels, "commander screen must emit star_upgrade_commander")
    check("KhiyarChatPanel.Build(this, _root, Rtl)" in hud and "ScreenKind.Chat" in hud,
          "HUD must build the chat panel and open it from the chat bar")
    check("KhiyarChatPanel.Show(" in panels, "screen switching must toggle the chat panel")
    check("KeyCode.Alpha6" in read(RUNTIME / "KhiyarBoot.cs"), "key 6 must open the chat panel")

    menu = read(RUNTIME / "KhiyarMenuPanel.cs")
    check(".text = " not in menu and "KhiyarUi.SetText(" in menu,
          "dynamic menu text must go through KhiyarUi.SetText (Persian shaping)")
    check("class KhiyarMenuPanel" in menu and "MenuOrbit(" in menu and "MenuOrbit(" in read(RUNTIME / "KhiyarCityStage.cs"),
          "living title menu must orbit the 3D city camera")
    check("shell.settings_title" in menu and "ToggleQualityProfile" in menu and "ReloadWithLanguage" in menu and "ToggleMusic" in menu,
          "menu settings must cover quality, language and music")
    check("MenuNav" in menu and "nav.court" in menu and "hud.chat_title" in menu,
          "menu must give one-click entry to every screen")
    check("OpenMenu(" in read(RUNTIME / "KhiyarBoot.cs") and "LeaveMenu(" in read(RUNTIME / "KhiyarBoot.cs"),
          "boot must open/leave the title menu")
    mp = read(RUNTIME / "KhiyarMarchPanel.cs")
    check(".text = " not in mp and "class KhiyarMarchPanel" in mp and "start_march" in read(RUNTIME / "KhiyarBoot.cs"),
          "march troop picker must send the real start_march intent")
    check("KhiyarMarchPanel.Open(" in read(RUNTIME / "KhiyarBoot.cs") and "SendMarch(" in mp,
          "map click must open the troop picker and send the picked army")
    research = read(RUNTIME / "KhiyarResearchPanel.cs")
    check(".text = " not in research and "class KhiyarResearchPanel" in research, "research panel must exist and use SetText")
    check("for (int r = 0; r < techs.Length; r++)" in research and "EconomyTech" in research and "MilitaryTech" in research,
          "research panel must lay out the economy + military branches")
    check('"start_research"' in research and '"speed_up"' in research and "TickTimers(" in research,
          "research panel must start research and offer gem speed-ups")
    check("KhiyarResearchPanel.Build(this, _root, Rtl)" in hud and "ScreenKind.Research" in hud,
          "HUD must build the research panel and map its button")
    hospital = read(RUNTIME / "KhiyarHospitalPanel.cs")
    check(".text = " not in hospital and "class KhiyarHospitalPanel" in hospital, "hospital panel must exist and use SetText")
    check('"heal_troops"' in hospital and '"heal"' in hospital and "hospital.wounded" in hospital,
          "hospital panel must heal wounded and offer a gem speed-up")
    check("KhiyarHospitalPanel.Build(this, _root, Rtl)" in hud and "ScreenKind.Hospital" in hud,
          "HUD must build the hospital panel and map its button")
    panels_code = read(RUNTIME / "KhiyarPanels.cs")
    check('"propose_pact"' in panels_code and '"break_pact"' in panels_code and "RefreshDiplomacy(" in panels_code,
          "alliance screen must propose and break real server pacts")
    check('"diplomacy"' in read(RUNTIME / "KhiyarBoot.cs") and "RefreshDiplomacy(" in read(RUNTIME / "KhiyarBoot.cs"),
          "snapshot diplomacy must feed the alliance screen")
    court_code = read(RUNTIME / "KhiyarCourtPanel.cs")
    check("court.tab.reports" in court_code and "RefreshReports(" in court_code and '"battle_reports"' in read(RUNTIME / "KhiyarBoot.cs"),
          "court panel must show battle reports from the snapshot")
    check('"speed_up"' in court_code and '"gems"' in read(RUNTIME / "KhiyarBoot.cs"),
          "court city queues must offer gem speed-ups and show snapshot gems")
    check("KeyCode.Alpha7" in read(RUNTIME / "KhiyarBoot.cs") and "KeyCode.Alpha8" in read(RUNTIME / "KhiyarBoot.cs"),
          "keys 7 and 8 must open research and hospital")
    locale_all = read(RES / "locales" / "en.tsv") + read(RES / "locales" / "fa.tsv")
    for key in ("research.title", "research.tech.medicine.desc", "hospital.heal", "diplo.military_desc", "notify.pact_signed", "court.report.loot"):
        check(key in locale_all, f"locale must carry the new system copy: {key}")
    check("TimerChip" in hud and "SetTimerChip(" in hud and "SetTimerChip(" in read(RUNTIME / "KhiyarBoot.cs"),
          "HUD must show a live build/training timer chip")
    check("RefreshTimerChip(" in read(RUNTIME / "KhiyarBoot.cs") and "_buildRemain" in read(RUNTIME / "KhiyarBoot.cs"),
          "snapshot queues must seed a countdown on the HUD")
    check("MenuShot(" in read(RUNTIME / "KhiyarCapture.cs") and "_menu" in read(RUNTIME / "KhiyarCapture.cs") and "frames_menu" in read(RUNTIME / "KhiyarCapture.cs"),
          "capture must include the living menu screenshot and orbit motion frames")
    check("frames_menu" in read(ROOT / "scripts" / "unity_capture.sh"), "capture pipeline must assemble the menu orbit GIF")

    # real 3D city
    city = read(RUNTIME / "KhiyarCityStage.cs")
    for token, label in [("BuildTerrain", "terrain mesh"), ("BuildWalls", "city walls"), ("BuildPalace", "palace"),
                         ("Minaret", "minarets"), ("turquoise", "turquoise dome material"), ("Dome(", "dome geometry"),
                         ("LightShadows.Soft", "soft sun shadows"), ("Skybox/Procedural", "procedural sky"),
                         ("RenderSettings.fog = true", "distance haze"), ("BuildWater", "river water"),
                         ("AppendCloth(", "batched waving banners"), ("MakeParticles", "particles"),
                         ("KhiyarCitizens.Attach", "city life agents"), ("KhiyarCamera" if False else "CityCamera", "camera")]:
        check(token in city, f"city stage missing {label} ({token})")

    # real 3D map, territory, ordered march
    wm = read(RUNTIME / "KhiyarWorldMapStage.cs")
    for token, label in [("BuildTerrain", "terrain mesh"), ("BuildWater", "river"), ("BuildRoads", "roads"),
                         ("BuildTerritory", "alliance territory"), ("TerritoryFill_", "ground territory fill"),
                         ("TerritoryBorder_", "glowing border ribbon"), ("BorderSegment", "border ribbon builder"),
                         ("BuildCities", "3D cities"), ("royal_city", "royal city"), ("KhiyarMarchColumn.Create", "ordered marches"),
                         ("KhiyarCityTags.Attach", "city nameplates"), ("LightShadows.Soft", "soft shadows")]:
        check(token in wm, f"world map stage missing {label} ({token})")
    check("TerritoryOwner" in wm and "GroundQuad" in wm, "territory must be a ground-conforming mesh")
    march = read(RUNTIME / "KhiyarMarchColumn.cs")
    for token, label in [("HorseRider(Info.commander, true)", "commander at the front"), ("Infantry", "infantry block"),
                         ("Archer", "archer block"), ("Cavalry", "cavalry block"), ("Catapult", "siege engine"),
                         ("-3.6f - rank * 2.15f", "troops ranked behind the commander"),
                         ("CanEnter", "alliance territory rule in the march")]:
        check(token in march, f"march column missing {label} ({token})")

    # systems reuse: Rust server protocol client + intent wiring from the screens
    api = read(RUNTIME / "KhiyarApi.cs")
    boot = read(RUNTIME / "KhiyarBoot.cs")
    for token in ('"register"', '"intent"', '"sync"', "protocol_version"):
        check(token in api or token in boot, f"server protocol client missing {token}")
    for intent in ("upgrade_skill", "forge_equipment", "train_commander", "unlock_talent",
                   "set_active_commander", "donate_alliance", "upgrade_alliance_tech",
                   "plant_alliance_flag", "leave_alliance", "help_alliance"):
        check(f'"{intent}"' in panels, f"panel buttons must emit the server intent {intent}")
    check("public void SendIntent(" in boot, "boot must route UI intents to the server")
    check('"start_march"' in boot, "world map selection must be able to send a march intent")
    check("HandlePicking" in wm and "OnCitySelected" in wm and "ShowSelection" in wm,
          "world map must pick cities on click and show a selection ring")
    check("ApplyQuality" in boot and "-khiyarQuality" in boot, "client must expose weak/high quality profiles")
    check("WeakProfile" in city and "WeakProfile" in wm, "3D stages must honour the weak quality profile")
    check("CreateServerMarch" in march and "SyncServerMarches" in boot and "ServerMarchRoot" in wm,
          "snapshot marches must render as server-driven columns on the 3D map")
    check("TileToWorld" in wm and "progress_milli" in boot, "server marches must map tile coordinates and progress")
    battle = read(RUNTIME / "KhiyarBattleMarker.cs")
    check("class KhiyarBattleMarker" in battle and "KhiyarBattleMarker.Create" in boot, "snapshot battles must render as live markers")
    check("BattleRoot" in wm and "SyncServerBattles" in boot and "attacker_total" in boot, "battle sync must use snapshot battle totals")
    check("KhiyarFigures.Person" in battle and "Khiyar/Border" not in battle, "battle marker must build facing formations in code")
    check('type == "response"' in boot and "needs.sync" not in boot, "boot must handle server intent responses")
    check("RefreshCommander()" in boot and "RefreshAlliance(" in boot, "snapshot must refresh the commander and alliance screens")
    check("RefreshRoster(" in boot and "RefreshAllianceMembers(" in boot, "snapshot must fill the roster strip and member rows")
    check("CommanderName(" in boot and '"members"' in boot, "snapshot must map commander templates and alliance members")

    # editor build pipeline
    check("BuildPipeline.BuildPlayer" in editor_code, "editor build script must build the player")
    check("KHIYAR_BUILD_OK" in editor_code, "editor build script must log the build result")
    check("PlayerSettings.SetGraphicsAPIs" in editor_code, "editor build must configure the graphics API for headless capture")

    # ---- 4. original art only + budget -------------------------------------
    for p in list(ASSETS.rglob("*.cs")) + list((RES / "shaders").glob("*.shader")):
        text = read(p)
        check("lilith" not in text.lower(), f"third-party (Lilith) reference in {p.relative_to(ROOT)}")

    # every binary resource in the prepared folders must come from the Khiyar pack / project audio/fonts
    sys.path.insert(0, str(ROOT / "scripts"))
    import prepare_unity_project as prep  # noqa: E402
    expected_tex = {v[2] for v in prep.TEXTURES.values()}
    found_tex = {p.name for p in (RES / "tex").glob("*") if p.is_file()}
    check(found_tex == expected_tex, f"Resources/tex mismatch: extra={sorted(found_tex - expected_tex)} missing={sorted(expected_tex - found_tex)}")
    expected_ui = set(prep.ICONS.values()) | {"panel_large.png", "panel_small.png", "frame_corner_gold.png",
                                                "portrait_frame_gold.png", "button_gold.png", "button_state_normal.png",
                                                "divider.png", "ribbon_gold.png", "title_bar.png", "skill_card_frame.png",
                                                "talent_tree_frame.png", "equipment_grid.png", "commander_card_clean.png",
                                                "alliance_member_frame.png", "alliance_panel_bright.png",
                                                "alliance_chest.png", "minimap_frame.png"}
    found_ui = {p.name for p in (RES / "ui").glob("*") if p.is_file()}
    missing_ui = sorted(expected_ui - found_ui)
    check(not missing_ui, f"Resources/ui missing Khiyar pieces: {missing_ui[:6]}")
    check({p.name for p in (RES / "audio").glob("*")} == set(prep.MUSIC.values()), "Resources/audio must be the bundled project WAVs")
    check({p.name for p in (RES / "fonts").glob("*")} == set(prep.FONTS), "Resources/fonts must be the project fonts")

    # ---- 5. weak-phone lightness (AGENT-SIGNAL v23) -------------------------
    from PIL import Image  # Pillow is installed by the CI job / prep tooling
    oversized = []
    for png in (RES).rglob("*.png"):
        w, h = Image.open(png).size
        if max(w, h) > 256:
            oversized.append(f"{png.name} {w}x{h}")
    check(not oversized, f"textures must stay <= 256 px for weak phones: {oversized[:4]}")

    figures = read(RUNTIME / "KhiyarFigures.cs")
    capture = read(RUNTIME / "KhiyarCapture.cs")
    citizens = read(RUNTIME / "KhiyarCitizens.cs")
    check("public static void Append(" in figures and "AppendCloth(" in figures, "batching helpers missing in KhiyarFigures")
    check("KhiyarFigures.Append(" in city and "KhiyarFigures.Append(" in wm, "scenery/forest trees must be merged into shared meshes")
    check("AppendCloth(" in city and '"Banners"' in city, "city banners must be batched per colour")
    check("bank.Flush(life.transform, \"Cities\")" in wm, "map cities must share one mesh bank")
    check("enableInstancing = true" in read(RUNTIME / "KhiyarMaterials.cs"), "vertex-colour materials must enable GPU instancing")
    check("KhiyarBoot.WeakProfile" in citizens and "parity" in citizens, "weak profile must throttle city life updates")
    check("int strollers = weak ?" in citizens and "int birds = weak ?" in citizens, "weak profile must spawn a lighter crowd")
    check("KhiyarBoot.WeakProfile ? rate * 0.5f : rate" in city, "weak profile must halve particle emission")
    check("forestTarget = KhiyarBoot.WeakProfile" in wm, "weak profile must thin the map forest")
    check("SetVisible(" in read(RUNTIME / "KhiyarCityTags.cs") and "_lifeHost.SetActive(near)" in city,
          "distance culling must drop nameplates / city life when zoomed out")
    for banned in ("OnRenderImage", "PostProcessLayer", "Bloom", "DepthOfField", "MotionBlur"):
        check(banned not in runtime_code, f"no heavy post-processing allowed ({banned})")
    for field in ('"quality_profile"', '"draw_calls_profiler"', '"texture_memory_mb_estimate"', '"memory_total_allocated_mb"', '"fps_avg"'):
        check(field in capture, f"capture perf report missing {field}")

    check("Mathf.SmoothStep" not in runtime_code, "use KhiyarWorld.Smooth (HLSL smoothstep) instead of Mathf.SmoothStep")
    check("public static float Smooth(" in read(RUNTIME / "KhiyarWorld.cs"), "KhiyarWorld.Smooth helper missing")
    check("smoothstep(1.0, 0.94" not in read(RES / "shaders" / "KhiyarBanner.shader"), "banner hem must not use reversed smoothstep edges")

    total_bytes = sum(f.stat().st_size for f in ASSETS.rglob("*") if f.is_file())
    total_mb = total_bytes / 1048576
    check(total_mb <= 500, f"Unity project assets {total_mb:.1f} MB exceed the 500 MB budget")

    print(f"verify_unity_project: {checks} checks, assets {total_mb:.1f} MB, "
          f"{len(list(RUNTIME.glob('*.cs')))} runtime scripts, {len(list(EDITOR.glob('*.cs')))} editor scripts")
    if failures:
        print(f"UNITY_VERIFY_FAIL ({len(failures)}):")
        for f in failures:
            print("  - " + f)
        return 1
    print("UNITY_VERIFY_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
