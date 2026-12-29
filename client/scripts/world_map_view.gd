extends Control
## Stage 03 isometric world map renderer. Pure rendering + camera overlay:
## authoritative map data comes from the Rust server snapshot (map_demo.json).
## Weak-phone design: one canvas item, atlas-batched draws, off-screen culling,
## zoom-based LOD, pooled precomputed draw order, no per-frame allocations.

signal tile_selected(tile: Vector2i)

const TERRAIN_ATLAS := "res://assets/map/terrain_atlas.png"
const TERRAIN_META := "res://assets/map/terrain_atlas.json"
const SPRITES_ATLAS := "res://assets/map/sprites_atlas.png"
const SPRITES_META := "res://assets/map/sprites_atlas.json"
const SCENE_ATLAS := "res://assets/map/scene_atlas.png"
const SCENE_META := "res://assets/map/scene_atlas.json"
const GROUND_IMAGE := "res://assets/map/world_ground.png"
const GROUND_META := "res://assets/map/world_ground.json"
const TERRITORY_IMAGE := "res://assets/map/territory_overlay.png"
const TERRITORY_META := "res://assets/map/territory_overlay.json"
const PROPS_ATLAS := "res://assets/map/props_atlas.png"
const PROPS_META := "res://assets/map/props_atlas.json"
const BATTLE_ATLAS := "res://assets/map/battle_atlas.png"
const BATTLE_META := "res://assets/map/battle_atlas.json"

const TILE_W := 128.0
const TILE_H := 64.0
const Royal3DStage = preload("res://scripts/royal3d_stage.gd")
const Royal3DScenes = preload("res://scripts/royal3d_scenes.gd")
const CaptureFreeze = preload("res://scripts/capture_freeze.gd")
const KhiyarAssets = preload("res://scripts/khiyar_assets.gd")
var _khiyar_mode: bool = false
var _khiyar_weak: bool = true
# Khiyar delivered map sprites: kind -> [sprite, display width in px at zoom 1.0]
const KHIYAR_FEATURES := {
    # Pass 10: features scaled down again so cities sit small in the terrain and
    # never crowd each other or their crown name plates.
    "royal_city": ["city_large", 82.0],
    "oasis": ["oasis", 74.0],
    "farm_estate": ["node_food", 70.0],
    "lumber_camp": ["node_wood", 70.0],
    "stone_outcrop": ["node_stone", 70.0],
    "gold_vein": ["node_gold", 70.0],
    "barbarian_camp": ["barbarian_camp", 86.0],
    "pass_watchtower": ["watchtower", 68.0],
    "merchant_village": ["city_small", 68.0],
    "scout_camp": ["watchtower", 60.0],
    "player_city": ["city_medium", 74.0],
}
var stage3d = null
var use_3d: bool = true
var _3d_ready: bool = false
var _amb_routes: Array = []
const ZOOM_MIN := 0.55
const ZOOM_MAX := 1.85
const TERRAIN_NAMES := [
    "deep_water", "shallow_water", "river", "sand", "grass", "rock", "mountain"
]
const FEATURE_SPRITES := {
    "royal_city": "royal_city",
    "oasis": "oasis",
    "farm_estate": "farm_estate",
    "lumber_camp": "lumber_camp",
    "stone_outcrop": "stone_outcrop",
    "gold_vein": "gold_vein",
    "barbarian_camp": "barbarian_camp",
    "pass_watchtower": "pass_watchtower",
    "merchant_village": "merchant_village",
    "scout_camp": "scout_camp",
    "player_city": "royal_city",
}
const FEATURE_SCALES := {
    "royal_city": 1.04,
    "oasis": 0.86,
    "farm_estate": 0.84,
    "lumber_camp": 0.84,
    "stone_outcrop": 0.82,
    "gold_vein": 0.84,
    "barbarian_camp": 0.92,
    "pass_watchtower": 0.92,
    "merchant_village": 0.90,
    "scout_camp": 0.86,
    "player_city": 0.84,
}

var map_width: int = 0
var map_height: int = 0
var terrain: PackedInt32Array = PackedInt32Array()
var variant: PackedInt32Array = PackedInt32Array()
var elevation: PackedInt32Array = PackedInt32Array()
var explored: PackedInt32Array = PackedInt32Array()
var road_mask: PackedByteArray = PackedByteArray()
var feature_at: PackedInt32Array = PackedInt32Array()
var features: Array = []
var draw_order: PackedInt32Array = PackedInt32Array()
var water_indices: PackedInt32Array = PackedInt32Array()
var river_path: Array = []
var caravan_routes: Array = []
var cloud_phase: float = 0.0

var terrain_tex: Texture2D
var terrain_rects: Dictionary = {}
var sprites_tex: Texture2D
var sprite_rects: Dictionary = {}
var sprite_anchor: Vector2 = Vector2(160, 238)

# Painted continuous ground layer + dense prop atlas (art pass 1).
var ground_tex: Texture2D = null
var ground_iso_min: Vector2 = Vector2.ZERO
var ground_iso_size: Vector2 = Vector2(5120, 2624)
var territory_tex: Texture2D = null
var territory_iso_min: Vector2 = Vector2.ZERO
var territory_iso_size: Vector2 = Vector2(5120, 2624)
var territory_borders: Array = []
var props_tex: Texture2D = null
var props_rects: Dictionary = {}
var props_anchor: Vector2 = Vector2(64, 108)
var last_prop_draws: int = 0

# Painted battle/march sprite atlas (one texture -> batched draw calls).
var battle_tex: Texture2D = null
var battle_rects: Dictionary = {}
var battle_anchors: Dictionary = {}

# Art pass 1 battle/march presentation state.
var ui_font: Font = null
var bold_font: Font = null
var commander_templates: Dictionary = {}
var commander_3d_portraits: Dictionary = {}
var server_nodes: Array = []
var server_flags: Array = []
var player_city_info: Dictionary = {}

var city_x: int = 0
var city_y: int = 0
var cam_iso: Vector2 = Vector2.ZERO
var zoom: float = 1.12
var mouse_world_iso: Vector2 = Vector2.ZERO
var hover_tile: Vector2i = Vector2i(-1, -1)
var selected_tile: Vector2i = Vector2i(-1, -1)
var dragging: bool = false
var _drag_last: Vector2 = Vector2.ZERO
var elapsed: float = 0.0
var quality_tier: String = "weak"
var rtl: bool = true
var strings: Dictionary = {}
var reduced_motion: bool = false

# Metrics (exposed for tests / perf report)
var last_visible_tiles: int = 0
var last_chunks_visible: int = 0
var last_sprite_draws: int = 0
var last_lod: int = 0
var last_water_glints: int = 0

# Stage 07 live world state (authoritative snapshot)
var server_camps: Array = []
var live_marches: Array = []
var live_battles: Array = []
var _cover_rects: Array = []
var _dim_feature: float = 0.0
var live_reports: Array = []
var _march_interp: Dictionary = {}
var _report_seen: Dictionary = {}
var _report_flash: Dictionary = {}

var _glints: Array = []
var _birds: Array = []
var _alive_forests: Array = []
var _alive_mists: Array = []
var _alive_volcano_tile: Vector2 = Vector2.ZERO
var _smoke: Array = []
var _caravans: Array = []
var _patrols: Array = []
var _plates: Array = []
var _auras: Array = []


func setup(map_data: Dictionary, all_strings: Dictionary, is_rtl: bool) -> void:
    strings = all_strings
    rtl = is_rtl
    mouse_filter = Control.MOUSE_FILTER_STOP
    clip_contents = true
    _khiyar_mode = KhiyarAssets.available()
    _khiyar_weak = KhiyarAssets.weak_for_tier(quality_tier)
    if _khiyar_mode:
        use_3d = false
    terrain_tex = load(TERRAIN_ATLAS)
    sprites_tex = load(SPRITES_ATLAS)
    var tmeta = JSON.parse_string(FileAccess.get_file_as_string(TERRAIN_META))
    if tmeta is Dictionary:
        terrain_rects = tmeta.get("tiles", tmeta)
    else:
        terrain_rects = {}
    if ResourceLoader.exists(SCENE_ATLAS) and FileAccess.file_exists(SCENE_META):
        # Combined scene atlas: features + painted props share one texture (batched).
        sprites_tex = load(SCENE_ATLAS)
        var smeta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SCENE_META))
        sprite_rects = smeta.get("sprites", {})
        var anchor_arr = smeta.get("anchor", [160, 238])
        sprite_anchor = Vector2(float(anchor_arr[0]), float(anchor_arr[1]))
        props_rects = smeta.get("props", {})
        var panchor: Array = smeta.get("props_anchor", [64, 108])
        props_anchor = Vector2(float(panchor[0]), float(panchor[1]))
        props_tex = sprites_tex
    else:
        var smeta2: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SPRITES_META))
        sprite_rects = smeta2.get("sprites", {})
        var anchor_arr2 = smeta2.get("anchor", [160, 238])
        sprite_anchor = Vector2(float(anchor_arr2[0]), float(anchor_arr2[1]))
        if ResourceLoader.exists(PROPS_ATLAS) and FileAccess.file_exists(PROPS_META):
            props_tex = load(PROPS_ATLAS)
            var pmeta = JSON.parse_string(FileAccess.get_file_as_string(PROPS_META))
            if pmeta is Dictionary:
                props_rects = pmeta.get("sprites", {})
                var panchor2: Array = pmeta.get("anchor", [64, 108])
                props_anchor = Vector2(float(panchor2[0]), float(panchor2[1]))
    if ResourceLoader.exists(GROUND_IMAGE) and FileAccess.file_exists(GROUND_META):
        ground_tex = load(GROUND_IMAGE)
        var gmeta = JSON.parse_string(FileAccess.get_file_as_string(GROUND_META))
        if gmeta is Dictionary:
            var gmin: Array = gmeta.get("iso_min", [-2560, -32])
            var gsize: Array = gmeta.get("iso_size", [5120, 2624])
            ground_iso_min = Vector2(float(gmin[0]), float(gmin[1]))
            ground_iso_size = Vector2(float(gsize[0]), float(gsize[1]))
    if ResourceLoader.exists(TERRITORY_IMAGE) and FileAccess.file_exists(TERRITORY_META):
        territory_tex = load(TERRITORY_IMAGE)
        var trmeta = JSON.parse_string(FileAccess.get_file_as_string(TERRITORY_META))
        if trmeta is Dictionary:
            var tmin: Array = trmeta.get("iso_min", [-2560, -32])
            var tsize: Array = trmeta.get("iso_size", [5120, 2624])
            territory_iso_min = Vector2(float(tmin[0]), float(tmin[1]))
            territory_iso_size = Vector2(float(tsize[0]), float(tsize[1]))
            var tb = trmeta.get("borders", [])
            if tb is Array:
                territory_borders = tb
    if ResourceLoader.exists(BATTLE_ATLAS) and FileAccess.file_exists(BATTLE_META):
        battle_tex = load(BATTLE_ATLAS)
        var bmeta = JSON.parse_string(FileAccess.get_file_as_string(BATTLE_META))
        if bmeta is Dictionary:
            battle_rects = bmeta.get("sprites", {})
            battle_anchors = bmeta.get("anchors", {})
    if ResourceLoader.exists("res://assets/fonts/Vazirmatn-Regular.ttf"):
        ui_font = load("res://assets/fonts/Vazirmatn-Regular.ttf")
    if ResourceLoader.exists("res://assets/fonts/Vazirmatn-Bold.ttf"):
        bold_font = load("res://assets/fonts/Vazirmatn-Bold.ttf")
    _load_map(map_data)
    _build_motion_pools()
    focus_on_city()
    _pending_map_data = map_data


var _pending_map_data: Dictionary = {}


func ensure_3d() -> void:
    # Lazy 3D build so hidden map overlay never costs draw calls/memory/startup.
    if _3d_ready or not use_3d:
        return
    _setup_3d(_pending_map_data)


func _setup_3d(map_data: Dictionary) -> void:
    stage3d = Royal3DStage.new()
    stage3d.name = "RoyalWorld3D"
    add_child(stage3d)
    stage3d.setup(Vector2i(1280, 720), "weak")
    Royal3DScenes.build_map(stage3d, map_data)
    # Ambient 3D life: camel caravans on trade routes + royal patrol columns.
    _amb_routes.clear()
    var ci := 0
    for cr in caravan_routes:
        if cr.size() >= 2 and ci < 8:
            _amb_routes.append({"a": cr[0], "b": cr[1], "phase": float(ci) * 0.137, "speed": 0.032 + float(ci % 3) * 0.008, "kind": "caravan"})
            ci += 1
    var pairs := [
        [Vector2(city_x + 0.5, city_y + 0.5), Vector2(city_x + 4.5, city_y - 1.5)],
        [Vector2(city_x + 0.5, city_y + 0.5), Vector2(city_x - 2.5, city_y + 4.5)],
        [Vector2(city_x + 0.5, city_y + 0.5), Vector2(city_x + 1.5, city_y - 4.5)],
        [Vector2(city_x + 0.5, city_y + 0.5), Vector2(city_x - 4.5, city_y - 1.5)],
    ]
    for pi in pairs.size():
        _amb_routes.append({"a": pairs[pi][0], "b": pairs[pi][1], "phase": float(pi) * 0.27, "speed": 0.028 + float(pi) * 0.004, "kind": "patrol"})
    _3d_ready = true
    _sync_3d_camera()
    _update_3d_life(0.0)


func _sync_3d_camera() -> void:
    if not _3d_ready or stage3d == null:
        return
    stage3d.set_iso_camera(cam_iso, zoom, 0.0)


func _screen_off_to_tile(off: Vector2) -> Vector2:
    # Convert screen-space isometric pixel offsets to tile-space (x, z) offsets.
    var a := off.x / 64.0
    var b := off.y / 32.0
    return Vector2((a + b) * 0.5, (b - a) * 0.5)


func _update_3d_life(_delta: float) -> void:
    if not _3d_ready or stage3d == null or stage3d.units == null:
        return
    var lists := {"soldier": [], "archer": [], "cavalry": [], "barbarian": [], "camel": [], "commander": []}
    # 1. Ambient caravans / patrols.
    for ri in _amb_routes.size():
        var r: Dictionary = _amb_routes[ri]
        var a: Vector2 = r["a"]
        var b: Vector2 = r["b"]
        var t := fposmod(elapsed * float(r["speed"]) + float(r["phase"]), 2.0)
        var u := t if t <= 1.0 else 2.0 - t
        var dirv := (b - a).normalized()
        var heading := atan2(dirv.y, dirv.x) + (0.0 if t <= 1.0 else PI)
        var base := a.lerp(b, clampf(u, 0.0, 1.0))
        var kind := str(r["kind"])
        if kind == "caravan":
            for k in 3:
                var off := -dirv * (0.40 * float(k))
                lists["camel"].append({"pos": Vector3(base.x + off.x, 0.0, base.y + off.y), "heading": heading, "phase": float(ri) * 0.8 + float(k) * 0.7, "scale": 0.44, "moving": 1.0})
        else:
            var straight := Vector2(-dirv.y, dirv.x)
            for k in 4:
                var col := k / 2
                var lat := -0.11 if k % 2 == 0 else 0.11
                var off2 := -dirv * (0.34 * float(col)) + straight * lat
                lists["soldier"].append({"pos": Vector3(base.x + off2.x, 0.0, base.y + off2.y), "heading": heading, "phase": float(ri) * 0.5 + float(k) * 0.75, "scale": 0.42 if k > 0 else 0.46, "moving": 1.0})
    # 2. Marches (3D columns advancing along authoritative progress).
    for m in live_marches:
        var state := str(m.get("state", "outbound"))
        if state == "at_battle":
            continue
        var from_d: Dictionary = m.get("from", {})
        var to_d: Dictionary = m.get("to", {})
        var from_t := Vector2(float(from_d.get("x", 0)) + 0.5, float(from_d.get("y", 0)) + 0.5)
        var to_t := Vector2(float(to_d.get("x", 0)) + 0.5, float(to_d.get("y", 0)) + 0.5)
        var prog := 0.0
        var recv := float(m.get("recv_at", elapsed))
        var f := 1.0 if CaptureFreeze.enabled else clampf((elapsed - recv) / 0.75, 0.0, 1.0)
        var prev_p := float(m.get("prev", 0))
        var targ_p := int(m.get("target", 0))
        var cur := lerpf(prev_p, float(targ_p), f)
        m["current"] = cur
        prog = cur / 1000.0
        if prog > 0.02 and prog < 0.08 and float(m.get("prev", 0)) <= 0.0:
            pass
        var p := from_t.lerp(to_t, clampf(prog, 0.0, 1.0))
        var dirv2 := (to_t - from_t).normalized()
        if dirv2.length_squared() < 0.001:
            dirv2 = Vector2(1, 0)
        var heading2 := atan2(dirv2.y, dirv2.x)
        var straight2 := Vector2(-dirv2.y, dirv2.x)
        var troops: Dictionary = m.get("troops", {})
        var has_cav := int(troops.get("cavalry", 0)) >= 10
        for k2 in 6:
            var col2 := k2 / 2
            var lat2 := 0.0 if k2 in [0, 5] else (-0.13 if k2 % 2 == 1 else 0.13)
            var off3 := -dirv2 * (0.36 * float(col2)) + straight2 * lat2
            var kind3 := "soldier"
            if k2 == 0 and has_cav:
                kind3 = "cavalry"
            elif k2 == 3:
                kind3 = "archer"
            lists[kind3].append({"pos": Vector3(p.x + off3.x, 0.0, p.y + off3.y), "heading": heading2, "phase": float(k2) * 1.1, "scale": 0.52 if k2 == 0 else 0.46, "moving": 1.0, "strike": 0.16 * sin(elapsed * 6.0 + float(k2))})
        if m.get("commander", null) != null:
            lists["commander"].append({"pos": Vector3(p.x - dirv2.x * 0.95, 0.0, p.y - dirv2.y * 0.95), "heading": heading2, "phase": 0.3, "scale": 0.34, "moving": 1.0})
    # 3. Real-time battles: two 3D formations clashing with lunge motion.
    for b in live_battles:
        if not b is Dictionary:
            continue
        var cx := float(b.get("x", 0)) + 0.5
        var cy := float(b.get("y", 0)) + 0.5
        var s := 1.45
        var atk_back := ["soldier", "archer", "soldier", "soldier"]
        var atk_front := ["soldier", "cavalry", "soldier", "archer"]
        var def_rank := ["barbarian", "barbarian", "barbarian", "barbarian"]
        for side_i in 2:
            var is_royal := side_i == 0
            var heading3 := 0.0 if is_royal else PI
            var face := 1.0 if is_royal else -1.0
            for col in 4:
                var py := (float(col) - 1.5) * 23.0 * s - 4.0 * s + 8.0 * s
                var px := float((-82.0 if is_royal else 82.0) + (float(col) - 1.5) * 7.0) * s
                var offb := _screen_off_to_tile(Vector2(px, py))
                var kindb: String = (atk_back if is_royal else def_rank)[col]
                var phase := elapsed * 4.2 + float(col) * 1.05 + (0.0 if is_royal else 1.7) + (2.0 if side_i == 0 else 0.0)
                var lunge := maxf(0.0, sin(phase))
                lists[kindb].append({"pos": Vector3(cx + offb.x, 0.0, cy + offb.y), "heading": heading3, "phase": float(col) * 0.9 + float(side_i) * 2.0, "scale": 0.42, "moving": 0.8, "strike": 0.55 * lunge})
        for side_j in 2:
            var is_royal2 := side_j == 0
            var heading4 := 0.0 if is_royal2 else PI
            for col2 in 4:
                var py2 := (float(col2) - 1.5) * 23.0 * s + 8.0 * s
                var px2 := float((-44.0 if is_royal2 else 44.0) + (float(col2) - 1.5) * 5.0) * s
                var offf := _screen_off_to_tile(Vector2(px2, py2))
                var kindf: String = (atk_front if is_royal2 else def_rank)[col2]
                var phase2 := elapsed * 4.6 + float(col2) * 0.85 + (0.0 if is_royal2 else 1.7)
                var lunge2 := maxf(0.0, sin(phase2))
                lists[kindf].append({"pos": Vector3(cx + offf.x, 0.0, cy + offf.y), "heading": heading4, "phase": float(col2) * 0.8 + float(side_j) * 1.5, "scale": 0.52, "moving": 0.8, "strike": 0.72 * lunge2})
        # 3D mounted royal commander leading the charge + barbarian chieftain
        if not bool(b.get("defeated", false)):
            var cmdr_off := _screen_off_to_tile(Vector2(-150.0 * s, 36.0 * s))
            lists["commander"].append({"pos": Vector3(cx + cmdr_off.x, 0.0, cy + cmdr_off.y), "heading": 0.0, "phase": 0.2, "scale": 0.44, "moving": 0.8, "strike": 0.35 * maxf(0.0, sin(elapsed * 4.4))})
            var chief_off := _screen_off_to_tile(Vector2(140.0 * s, 18.0 * s))
            lists["barbarian"].append({"pos": Vector3(cx + chief_off.x, 0.0, cy + chief_off.y), "heading": PI, "phase": 1.4, "scale": 0.72, "moving": 0.8, "strike": 0.5 * maxf(0.0, sin(elapsed * 4.0 + 1.2))})
    for k in lists.keys():
        stage3d.units.set_instances(k, lists[k])


func update_world_state(snap: Dictionary) -> void:
    if snap.is_empty():
        return
    server_camps = snap.get("camps", [])
    server_nodes = snap.get("resource_nodes", [])
    server_flags = snap.get("alliance_flags", [])
    player_city_info = snap.get("player_city", {}) if snap.get("player_city") is Dictionary else {}
    commander_templates.clear()
    for c in snap.get("commanders", []):
        if c is Dictionary:
            commander_templates[int(c.get("id", 0))] = str(c.get("template", "ardeshir"))
    live_battles = snap.get("battles", [])
    live_reports = snap.get("reports_placeholder", snap.get("battle_reports", []))
    var active_m: Array = []
    var seen_ids: Dictionary = {}
    for m in snap.get("marches", []):
        if not m is Dictionary:
            continue
        var st := str(m.get("state", "outbound"))
        if st != "outbound" and st != "at_battle":
            continue
        var mid := int(m.get("id", 0))
        seen_ids[mid] = true
        var target_p := int(m.get("progress_milli", 0))
        var prev_p := target_p
        if _march_interp.has(mid):
            var old: Dictionary = _march_interp[mid]
            prev_p = int(old.get("current", old.get("target", target_p)))
            old["prev"] = prev_p
            old["current"] = prev_p
            old["target"] = target_p
            old["recv_at"] = elapsed
            old["from"] = m.get("from", old.get("from", {}))
            old["to"] = m.get("to", old.get("to", {}))
            old["state"] = st
            old["troops"] = m.get("troops", {})
            old["commander"] = m.get("commander", null)
            _march_interp[mid] = old
        else:
            _march_interp[mid] = {
                "id": mid,
                "from": m.get("from", {}),
                "to": m.get("to", {}),
                "state": st,
                "troops": m.get("troops", {}),
                "commander": m.get("commander", null),
                "prev": target_p,
                "current": target_p,
                "target": target_p,
                "recv_at": elapsed,
            }
        active_m.append(_march_interp[mid])
    for mid in _march_interp.keys():
        if not seen_ids.has(mid):
            _march_interp.erase(mid)
    live_marches = active_m
    for r in live_reports:
        if r is Dictionary:
            var rid := int(r.get("battle_id", 0))
            if not _report_seen.has(rid):
                _report_seen[rid] = true
                _report_flash[rid] = {"pos": Vector2(float(r.get("x", 0)) + 0.5, float(r.get("y", 0)) + 0.5), "at": elapsed, "victory": bool(r.get("victory", false))}
    queue_redraw()


func set_locale_data(all_strings: Dictionary, is_rtl: bool) -> void:
    strings = all_strings
    rtl = is_rtl
    queue_redraw()


func set_quality_tier(tier: String) -> void:
    quality_tier = tier
    _khiyar_weak = KhiyarAssets.weak_for_tier(tier)
    queue_redraw()


func _load_map(data: Dictionary) -> void:
    map_width = int(data.get("width", 40))
    map_height = int(data.get("height", 40))
    city_x = int(data.get("city_x", map_width / 2))
    city_y = int(data.get("city_y", map_height / 2))
    terrain = PackedInt32Array(data.get("terrain", []))
    variant = PackedInt32Array(data.get("variant", []))
    elevation = PackedInt32Array(data.get("elevation", []))
    explored = PackedInt32Array(data.get("explored", []))
    var total := map_width * map_height
    road_mask = PackedByteArray()
    road_mask.resize(total)
    road_mask.fill(0)
    for rt in data.get("road_tiles", []):
        var rx := int(rt[0])
        var ry := int(rt[1])
        if rx >= 0 and ry >= 0 and rx < map_width and ry < map_height:
            road_mask[ry * map_width + rx] = 1
    feature_at = PackedInt32Array()
    feature_at.resize(total)
    feature_at.fill(-1)
    features = data.get("features", [])
    for i in features.size():
        var f: Dictionary = features[i]
        var idx := int(f.get("y", 0)) * map_width + int(f.get("x", 0))
        if idx >= 0 and idx < total:
            feature_at[idx] = i

    # Precompute back-to-front draw order (diagonal x+y ascending).
    draw_order = PackedInt32Array()
    draw_order.resize(total)
    var pos := 0
    for s in range(map_width + map_height - 1):
        var x0: int = max(0, s - (map_height - 1))
        var x1: int = min(map_width - 1, s)
        for x in range(x0, x1 + 1):
            var y: int = s - x
            draw_order[pos] = y * map_width + x
            pos += 1
    water_indices = PackedInt32Array()
    for idx in total:
        var t := terrain[idx] if idx < terrain.size() else 4
        if t <= 2:
            water_indices.append(idx)
    # River route for the animated boat: follow river tiles by row.
    river_path.clear()
    var last_x := -1
    for y in range(0, map_height, 2):
        var found := -1
        for x in range(map_width):
            if terrain[y * map_width + x] == 2:
                if last_x < 0 or abs(x - last_x) <= 3:
                    found = x
                    break
        if found >= 0:
            river_path.append(Vector2(found + 0.5, y + 0.5))
            last_x = found
    # Caravan routes between royal city and key features.
    caravan_routes.clear()
    var city_tile := Vector2(city_x + 0.5, city_y + 0.5)
    var targets := ["merchant_village", "pass_watchtower", "oasis", "farm_estate", "gold_vein"]
    for target_kind in targets:
        for f in features:
            if str(f.get("kind", "")) == target_kind:
                var dest := Vector2(float(f["x"]) + 0.5, float(f["y"]) + 0.5)
                caravan_routes.append([dest, city_tile])
                break
    var city_routes := 0
    for f2 in features:
        if str(f2.get("kind", "")) == "player_city" and city_routes < 10:
            caravan_routes.append([Vector2(float(f2["x"]) + 0.5, float(f2["y"]) + 0.5), city_tile])
            city_routes += 1


func _build_motion_pools() -> void:
    # Deterministic pooled glints on water tiles (no per-frame allocation).
    _glints.clear()
    var n := 0
    for idx in water_indices:
        if n >= 64:
            break
        if explored[idx] == 0:
            continue
        if idx % 7 == 0:
            var x := idx % map_width
            var y := idx / map_width
            _glints.append({"tile": Vector2(x + 0.35 + float(idx % 5) * 0.06, y + 0.4 + float(idx % 3) * 0.07), "phase": float(idx) * 0.37, "size": 0.035 + float(idx % 4) * 0.012})
            n += 1
    _birds.clear()
    for i in range(5):
        _birds.append({"phase": float(i) * 1.9, "speed": 0.045 + float(i) * 0.012, "yoff": 0.14 + float(i) * 0.06, "amp": 0.05})
    # pass 11 liveliness pack: living-map pools (dense forest groves, mountain
    # mist and the distant volcano) built once from the explored terrain.
    _alive_forests.clear()
    _alive_mists.clear()
    _alive_volcano_tile = Vector2.ZERO
    var far_mtn := -1.0
    for idx in terrain.size():
        if explored[idx] == 0:
            continue
        var mx := idx % map_width
        var my := idx / map_width
        if terrain[idx] == 4 and _alive_forests.size() < 16 and ((mx * 31 + my * 17) % 47) == 0:
            _alive_forests.append({"tile": Vector2(mx + 0.5, my + 0.5), "phase": float(idx) * 0.7, "size": 0.86 + float(idx % 5) * 0.09})
        elif terrain[idx] == 6 and _alive_mists.size() < 14 and ((mx * 13 + my * 29) % 31) == 0:
            _alive_mists.append({"tile": Vector2(mx + 0.5, my + 0.5), "phase": float(idx) * 0.9})
        if terrain[idx] == 6:
            var dcity := float(mx - city_x) * float(mx - city_x) + float(my - city_y) * float(my - city_y)
            if dcity > far_mtn:
                far_mtn = dcity
                _alive_volcano_tile = Vector2(mx + 0.5, my + 0.5)
    _smoke.clear()
    for f in features:
        var kind := str(f.get("kind", ""))
        if kind == "royal_city" or kind == "player_city" or kind == "barbarian_camp" or kind == "pass_watchtower" or kind == "merchant_village":
            _smoke.append({"pos": Vector2(float(f["x"]) + 0.5, float(f["y"]) + 0.5), "phase": float(int(f.get("id", 1))) * 1.7, "height": 1.1 if kind == "royal_city" else (0.8 if kind == "player_city" else 0.6)})
    _caravans.clear()
    for i in caravan_routes.size():
        _caravans.append({"route": caravan_routes[i], "speed": 0.055 + float(i) * 0.012, "offset": float(i) * 0.23})
    # Ambient royal patrol columns marching the roads between governor cities.
    _patrols.clear()
    for i in mini(5, caravan_routes.size()):
        _patrols.append({
            "route": caravan_routes[caravan_routes.size() - 1 - i],
            "speed": 0.030 + float(i) * 0.006,
            "offset": float(i) * 0.19 + 0.07,
        })


func focus_on_city() -> void:
    cam_iso = Vector2((float(city_x) - float(city_y)) * TILE_W * 0.5, (float(city_x) + float(city_y) + 1.0) * TILE_H * 0.5)
    cam_iso.y -= 40.0
    queue_redraw()


func zoom_by(factor: float, around: Vector2 = Vector2(-1, -1)) -> void:
    var old_zoom := zoom
    zoom = clampf(zoom * factor, ZOOM_MIN, ZOOM_MAX)
    if around.x >= 0.0 and zoom != old_zoom:
        var vp_center := size * 0.5
        var before := (around - vp_center) / old_zoom + cam_iso
        cam_iso = before - (around - vp_center) / zoom
    _clamp_camera()
    queue_redraw()


func pan_by(screen_delta: Vector2) -> void:
    cam_iso -= screen_delta / zoom
    _clamp_camera()
    queue_redraw()


func _clamp_camera() -> void:
    var half_w := (float(map_width) + float(map_height)) * TILE_W * 0.25
    cam_iso.x = clampf(cam_iso.x, -half_w, half_w)
    var max_y := (float(map_width) + float(map_height)) * TILE_H * 0.5
    cam_iso.y = clampf(cam_iso.y, 0.0, max_y)


func iso_to_screen(iso: Vector2) -> Vector2:
    return size * 0.5 + (iso - cam_iso) * zoom


func screen_to_tile(screen_pos: Vector2) -> Vector2i:
    var iso := (screen_pos - size * 0.5) / zoom + cam_iso
    var a := iso.x / (TILE_W * 0.5)
    var b := iso.y / (TILE_H * 0.5)
    var wx := (a + b) * 0.5
    var wy := (b - a) * 0.5
    return Vector2i(int(floor(wx)), int(floor(wy)))


func tile_to_screen_center(x: int, y: int) -> Vector2:
    var iso := Vector2((float(x) - float(y)) * TILE_W * 0.5, (float(x) + float(y) + 1.0) * TILE_H * 0.5)
    return iso_to_screen(iso)


func _process(delta: float) -> void:
    if not is_visible_in_tree():
        if stage3d != null and _3d_ready:
            stage3d.set_active(false)
        return
    if CaptureFreeze.enabled:
        elapsed = CaptureFreeze.fixed_time
    else:
        elapsed += delta
    if use_3d and not _3d_ready:
        ensure_3d()
    if _3d_ready:
        stage3d.set_active(is_visible_in_tree())
        _sync_3d_camera()
        _update_3d_life(delta)
        if CaptureFreeze.enabled:
            stage3d.freeze_at(CaptureFreeze.fixed_time)
    # Keyboard pan (WASD / arrows) while the map is visible.
    if is_visible_in_tree():
        var pan_speed := 420.0
        var move := Vector2.ZERO
        if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
            move.x -= 1.0
        if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
            move.x += 1.0
        if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
            move.y -= 1.0
        if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
            move.y += 1.0
        if move.length_squared() > 0.0:
            pan_by(move.normalized() * pan_speed * delta)
    queue_redraw()


func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
            zoom_by(1.12, mb.position)
        elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
            zoom_by(1.0 / 1.12, mb.position)
        elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE:
            if mb.pressed:
                dragging = true
                _drag_last = mb.position
            else:
                dragging = false
                if mb.button_index == MOUSE_BUTTON_LEFT:
                    var tile := screen_to_tile(mb.position)
                    if tile.x >= 0 and tile.y >= 0 and tile.x < map_width and tile.y < map_height:
                        selected_tile = tile
                        emit_signal("tile_selected", tile)
            accept_event()
        elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
            selected_tile = Vector2i(-1, -1)
            emit_signal("tile_selected", selected_tile)
    elif event is InputEventMouseMotion:
        var mm := event as InputEventMouseMotion
        mouse_world_iso = mm.position
        if dragging:
            var d := mm.position - _drag_last
            _drag_last = mm.position
            pan_by(d)
        else:
            var tile := screen_to_tile(mm.position)
            if tile != hover_tile:
                hover_tile = tile
                queue_redraw()


func get_tile_info(tile: Vector2i) -> Dictionary:
    if tile.x < 0 or tile.y < 0 or tile.x >= map_width or tile.y >= map_height:
        return {}
    var idx := tile.y * map_width + tile.x
    var t := terrain[idx] if idx < terrain.size() else 4
    var info := {
        "tile": tile,
        "terrain_idx": t,
        "terrain_key": TERRAIN_NAMES[t] if t >= 0 and t < TERRAIN_NAMES.size() else "grass",
        "explored": idx < explored.size() and explored[idx] != 0,
        "x": tile.x,
        "y": tile.y,
    }
    if feature_at.size() > idx and feature_at[idx] >= 0:
        info["feature"] = features[feature_at[idx]]
    return info


func _pick_tile_rect(name: String) -> Rect2:
    var r = terrain_rects.get(name, null)
    if r == null:
        return Rect2(0, 0, 256, 128)
    return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


func _terrain_rect_for(t: int, v: int) -> Rect2:
    match t:
        0:
            return _pick_tile_rect("deep_water_0")
        1:
            return _pick_tile_rect("shallow_water_0")
        2:
            return _pick_tile_rect("river_1" if (v % 2) == 1 else "river_0")
        3:
            return _pick_tile_rect("sand_%d" % (v % 3))
        4:
            return _pick_tile_rect("grass_%d" % (v % 4))
        5:
            return _pick_tile_rect("rock_%d" % (v % 3))
        _:
            return _pick_tile_rect("rock_%d" % ((v + 1) % 3))


func _draw_3d_frame() -> void:
    # Real 3D rendered kingdom (terrain, water, mountains, 3D cities, props,
    # 3D units) + 2D royal HUD overlays (territory pulse, plates, battle UI).
    var vp_size := size
    _cover_rects.clear()
    draw_rect(Rect2(0, 0, vp_size.x, vp_size.y), Color(0.035, 0.07, 0.09), true)
    draw_texture_rect(stage3d.get_texture(), Rect2(Vector2.ZERO, vp_size), false)
    if territory_tex != null:
        var t_tl := iso_to_screen(territory_iso_min)
        var t_size := territory_iso_size * zoom
        var t_pulse := 0.92 + 0.04 * sin(elapsed * 1.7)
        draw_texture_rect(territory_tex, Rect2(t_tl, t_size), false, Color(1.0, 1.0, 1.0, t_pulse))
    _draw_khiyar_territory_borders(vp_size)
    _plates.clear()
    _auras.clear()
    last_lod = 0
    # Populate city plates (name + alliance tag + level crest) over 3D cities.
    for f in features:
        if not f is Dictionary:
            continue
        var fk := str(f.get("kind", ""))
        if fk != "royal_city" and fk != "player_city":
            continue
        var f_use: Dictionary = f
        if fk == "royal_city" and not player_city_info.is_empty():
            var pname := str(player_city_info.get("name", ""))
            if pname == "" or pname == "chat.governor":
                pname = str(strings.get("map.your_city", strings.get("map.player_city_dynamic", "")))
            else:
                pname = _dictionary_localize_name(pname)
            var ptag := str(player_city_info.get("alliance_tag", "—"))
            strings["__player_city__"] = "%s — [%s]" % [pname, ptag]
            f_use = f.duplicate()
            f_use["name_key"] = "__player_city__"
            f_use["level"] = int(player_city_info.get("level", f.get("level", 10)))
        var tx := float(f.get("x", 0)) + 0.5
        var ty := float(f.get("y", 0)) + 0.5
        var cen := _tile_center_screen(tx, ty)
        if cen.x < -160.0 or cen.y < -160.0 or cen.x > vp_size.x + 160.0 or cen.y > vp_size.y + 160.0:
            continue
        _plates.append({"anchor": cen + Vector2(0, 4.0 * zoom), "feat": f_use, "royal": fk == "royal_city"})
    _draw_world_markers(vp_size)
    _draw_camp_status(vp_size, 0)
    for b in live_battles:
        if b is Dictionary and _khiyar_mode:
            _cover_rects.append(_khiyar_battle_cover(b, vp_size))
    _draw_battles(vp_size)
    _draw_marches(vp_size)
    _draw_report_flashes(vp_size)
    # Plates on top of every sprite/march/battle layer (never sliced by a column).
    _draw_city_plates(vp_size)
    # Royal selection ring only (no raw yellow tile-diamond outline). Pass 10:
    # skipped when a clash / marching column covers the tile so the ring never
    # floats over the battlefield or commander.
    if selected_tile.x >= 0 and selected_tile.x < map_width and selected_tile.y >= 0 and selected_tile.y < map_height:
        var sel_c := _tile_center_screen(float(selected_tile.x) + 0.5, float(selected_tile.y) + 0.5)
        var sel_p := 0.5 + 0.5 * sin(elapsed * 3.2)
        if not _under_cover(sel_c):
            _bsp("ring_gold", sel_c + Vector2(0.0, 4.0 * zoom), (56.0 + sel_p * 6.0) * zoom, Color(1.0, 0.84, 0.44, 0.62 + sel_p * 0.22))
    # Report real 3D visible-area coverage in the map HUD (tile footprint of
    # the orthographic camera frustum / explored grid), not stale 2D counts.
    var ax := (vp_size.x * 0.5) / maxf(zoom, 0.05)
    var ay := (vp_size.y * 0.5) / maxf(zoom, 0.05)
    var area_tiles := int(round((2.0 * ax * 2.0 * ay) / 4096.0))
    last_visible_tiles = clampi(area_tiles, 1, map_width * map_height)
    last_chunks_visible = maxi(1, int(ceil(float(last_visible_tiles) / 64.0)))
    last_sprite_draws = 0
    last_prop_draws = 0
    last_water_glints = 0


func _draw() -> void:
    if _3d_ready and stage3d != null and stage3d.get_texture() != null:
        _draw_3d_frame()
        return
    if terrain_tex == null or sprites_tex == null or map_width == 0:
        return
    _cover_rects.clear()
    var vp_size := size
    draw_rect(Rect2(0, 0, vp_size.x, vp_size.y), Color(0.035, 0.07, 0.09), true)
    var half_tile := Vector2(TILE_W * 0.5, TILE_H * 0.5) * zoom
    var tile_size := Vector2(TILE_W + 2.0, TILE_H + 1.0) * zoom
    var lod := 0
    if zoom < 0.72:
        lod = 1
    if zoom < 0.60:
        lod = 2
    last_lod = lod
    var visible_tiles := 0
    var sprite_draws := 0
    var prop_draws := 0
    var seen_chunks: Dictionary = {}
    var fog_rect := _pick_tile_rect("fog_0")
    var road_rect := _pick_tile_rect("road_0")
    var draw_motion := not reduced_motion
    _plates.clear()
    _auras.clear()
    var draw_full_detail := lod == 0
    var battle_tiles: Dictionary = {}
    for b in live_battles:
        if b is Dictionary:
            battle_tiles[Vector2i(int(b.get("x", 0)), int(b.get("y", 0)))] = true
            if _khiyar_mode:
                _cover_rects.append(_khiyar_battle_cover(b, vp_size))

    # One painted continuous ground texture replaces per-tile terrain quads
    # (no checkerboard grid; rich blended biomes for a single draw).
    if ground_tex != null:
        var g_tl := iso_to_screen(ground_iso_min)
        var g_size := ground_iso_size * zoom
        draw_texture_rect(ground_tex, Rect2(g_tl, g_size), false)
    # Alliance territory fill + glowing borders over the ground (one draw call, pulsing).
    if territory_tex != null:
        var t_tl := iso_to_screen(territory_iso_min)
        var t_size := territory_iso_size * zoom
        var t_pulse := 0.92 + 0.04 * sin(elapsed * 1.7)
        draw_texture_rect(territory_tex, Rect2(t_tl, t_size), false, Color(1.0, 1.0, 1.0, t_pulse))
    _draw_khiyar_territory_ground_borders(vp_size)

    # Precomputed back-to-front order; off-screen tiles culled before drawing.
    for order_i in draw_order.size():
        var idx := draw_order[order_i]
        var x := idx % map_width
        var y := idx / map_width
        var iso := Vector2((float(x) - float(y)) * TILE_W * 0.5, (float(x) + float(y) + 1.0) * TILE_H * 0.5)
        var center := iso_to_screen(iso)
        if center.x + half_tile.x < -4.0 or center.x - half_tile.x > vp_size.x + 4.0:
            continue
        if center.y + half_tile.y < -4.0 or center.y - half_tile.y > vp_size.y + 4.0:
            continue
        visible_tiles += 1
        var chunk_id := (x / 8) + (y / 8) * 16
        seen_chunks[chunk_id] = true
        var dest := Rect2(center - half_tile - Vector2(1.0, 0.5) * zoom, tile_size)
        var t := terrain[idx] if idx < terrain.size() else 4
        var v := variant[idx] if idx < variant.size() else 0
        var is_explored := explored[idx] != 0
        if ground_tex == null:
            # Fallback tile atlas path.
            draw_texture_rect_region(terrain_tex, dest, _terrain_rect_for(t, v), Color(0.92, 0.92, 0.92, 1.0) if lod < 2 else Color(0.88, 0.88, 0.88, 1.0))
            if not is_explored:
                draw_texture_rect_region(terrain_tex, dest, fog_rect)
            elif road_mask[idx] != 0 and lod <= 1:
                draw_texture_rect_region(terrain_tex, dest, road_rect, Color(0.92, 0.88, 0.78, 0.72))
        elif not is_explored:
            draw_texture_rect_region(terrain_tex, dest, fog_rect)

        # Painted props + feature sprites at this tile (depth-correct order).
        if _khiyar_mode:
            if is_explored and lod <= 1 and feature_at[idx] < 0:
                sprite_draws += _draw_khiyar_flora(x, y, t, center, idx)
                sprite_draws += _draw_khiyar_ring_scenery(x, y, t, center)
        elif is_explored and props_tex != null and lod <= 1:
            var pd := _draw_tile_props(x, y, t, center)
            prop_draws += pd
        if feature_at[idx] >= 0 and explored[idx] != 0:
            var feat: Dictionary = features[feature_at[idx]]
            var kind := str(feat.get("kind", ""))
            if _khiyar_mode and kind == "barbarian_camp" and battle_tiles.has(Vector2i(x, y)):
                # Live battle at this camp: the battle lines replace the camp
                # art so the clash stays readable (camp art returns afterwards).
                pass
            elif _khiyar_mode and kind == "barbarian_camp" and _camp_defeated_at(x, y):
                # Cleared camp shows Khiyar's delivered razed-camp ruins.
                var rd := center + Vector2(0.0, 18.0 * zoom)
                _bsp("scorch", rd + Vector2(0, -6.0 * zoom), 150.0 * zoom, Color(0.34, 0.30, 0.26, 0.38))
                KhiyarAssets.draw_sprite(self, "barbarian_camp_ruins", rd, 156.0 * zoom, _khiyar_weak, false, Color(1, 1, 1, 1), Vector2(0.5, 1.0))
                _auras.append({"center": center, "kind": kind, "feat": feat, "full": draw_full_detail})
                sprite_draws += 1
            else:
                # Pass 08: no city inside the battle frame — a city under the
                # clash cover is hidden while the battle is live; other nearby
                # scenery recedes so the two armies stay the focus of the screen.
                _dim_feature = 0.0
                var hide_under_battle := false
                if _khiyar_mode and _under_cover(center):
                    if kind == "royal_city" or kind == "player_city":
                        hide_under_battle = true
                    elif kind == "barbarian_camp":
                        _dim_feature = 0.30
                    else:
                        _dim_feature = 0.40
                if not hide_under_battle:
                    _draw_feature(center, kind, feat, draw_full_detail)
                    _auras.append({"center": center, "kind": kind, "feat": feat, "full": draw_full_detail})
                    sprite_draws += 1
                _dim_feature = 0.0

    _draw_feature_auras()

    # Mountain crags on explored mountain tiles (LOD 0/1 only).
    if lod <= 1 and _khiyar_mode:
        sprite_draws += _draw_khiyar_mountains(vp_size, lod, draw_full_detail)
    elif lod <= 1:
        for idx in terrain.size():
            if terrain[idx] != 6:
                continue
            if explored[idx] == 0:
                continue
            var x := idx % map_width
            var y := idx / map_width
            var iso := Vector2((float(x) - float(y)) * TILE_W * 0.5, (float(x) + float(y) + 1.0) * TILE_H * 0.5)
            var center := iso_to_screen(iso)
            if center.x < -120.0 or center.x > vp_size.x + 120.0 or center.y < -100.0 or center.y > vp_size.y + 120.0:
                continue
            var variant_crag := "mountain_crag_b" if ((idx + elevation[idx]) % 2) == 1 else "mountain_crag"
            var scale_f := 0.56 * zoom * (0.88 + float(elevation[idx] % 24) * 0.005)
            var d := _feature_dest(center, variant_crag, scale_f)
            draw_texture_rect_region(sprites_tex, d, _sprite_rect(variant_crag))
            sprite_draws += 1
            if lod == 0 and (idx % 3 == 0):
                var pscale := 0.40 * zoom
                draw_texture_rect_region(sprites_tex, _feature_dest(center + Vector2(26.0, 8.0) * zoom, "palm_cluster", pscale), _sprite_rect("palm_cluster"))
                sprite_draws += 1
    # Scattered steppe palms and scrub near water for map density (LOD 0).
    if lod == 0 and not _khiyar_mode:
        for idx2 in terrain.size():
            if terrain[idx2] != 4 or explored[idx2] == 0 or feature_at[idx2] >= 0:
                continue
            var dx2 := idx2 % map_width
            var dy2 := idx2 / map_width
            if (dx2 * 7 + dy2 * 13) % 5 != 0:
                continue
            var has_water := false
            if dx2 + 1 < map_width and terrain[idx2 + 1] <= 2:
                has_water = true
            elif dx2 > 0 and terrain[idx2 - 1] <= 2:
                has_water = true
            elif dy2 + 1 < map_height and terrain[idx2 + map_width] <= 2:
                has_water = true
            elif dy2 > 0 and terrain[idx2 - map_width] <= 2:
                has_water = true
            if not has_water:
                continue
            var isox := Vector2((float(dx2) - float(dy2)) * TILE_W * 0.5, (float(dx2) + float(dy2) + 1.0) * TILE_H * 0.5)
            var cx := iso_to_screen(isox)
            var sscale := (0.26 + float((dx2 + dy2) % 3) * 0.035) * zoom
            draw_texture_rect_region(sprites_tex, _feature_dest(cx, "palm_cluster", sscale), _sprite_rect("palm_cluster"))
            sprite_draws += 1

    # Pass 05: slow drifting cloud shadows sweep across the kingdom (weak atlas
    # fx_smoke blobs, same batch as the other map sprites, no extra draw call).
    if _khiyar_mode and draw_motion and lod <= 1 and KhiyarAssets.has_atlas_sprite("fx_smoke", _khiyar_weak):
        for ci in 3:
            var cspan := vp_size.x + 620.0
            var cloud_x := fposmod(elapsed * (9.0 + float(ci) * 3.5) + float(ci) * cspan * 0.39, cspan) - 310.0
            var cloud_y := vp_size.y * (0.20 + 0.27 * float(ci)) + sin(elapsed * 0.23 + float(ci) * 1.7) * 26.0
            var cloud_w := (560.0 + float(ci) * 140.0) * (0.72 + 0.28 * zoom)
            KhiyarAssets.draw_sprite(self, "fx_smoke", Vector2(cloud_x, cloud_y), cloud_w, _khiyar_weak, false, Color(0.14, 0.13, 0.12, 0.085), Vector2(0.5, 0.5))

    # Pass 08: the living royal frontier (baked Khiyar border_strip ribbons on the
    # ground + swaying flags/torches/plaques from the atlas) paints over the
    # terrain and scenery so the realm border reads at a glance.
    _draw_khiyar_territory_borders(vp_size)

    # Stage 07: marching columns, real-time battles and camp status overlays.
    if draw_full_detail or lod == 1:
        _draw_camp_status(vp_size, lod)
        if draw_full_detail:
            _draw_battles(vp_size)
            _draw_marches(vp_size)
            _draw_report_flashes(vp_size)

    # City plates are painted last (over marches/battles) so a passing column
    # never slices a name plate in half.
    if lod <= 1:
        _draw_city_plates(vp_size)

    # Living map motion: water glints, boats, caravans, smoke, banners, birds.
    if draw_motion and lod <= 1:
        last_water_glints = _draw_water_life(vp_size, lod)
        _draw_river_boat(lod)
        _draw_caravans(lod)
        _draw_smoke(lod)
        if lod == 0:
            _draw_patrols(vp_size)
            _draw_city_banner()
            _draw_resource_sparkles()
            _draw_birds(vp_size)
        _draw_khiyar_map_alive(vp_size, lod)
    else:
        last_water_glints = 0

    # Royal selection ring only (no raw yellow tile-diamond outline).
    if selected_tile.x >= 0 and selected_tile.x < map_width and selected_tile.y >= 0 and selected_tile.y < map_height:
        var sel_c2 := _tile_center_screen(float(selected_tile.x) + 0.5, float(selected_tile.y) + 0.5)
        var sel_p2 := 0.5 + 0.5 * sin(elapsed * 3.2)
        if not _under_cover(sel_c2):
            _bsp("ring_gold", sel_c2 + Vector2(0.0, 4.0 * zoom), (56.0 + sel_p2 * 6.0) * zoom, Color(1.0, 0.84, 0.44, 0.62 + sel_p2 * 0.22))

    last_visible_tiles = visible_tiles
    last_chunks_visible = seen_chunks.size()
    last_sprite_draws = sprite_draws
    last_prop_draws = prop_draws


func _sprite_rect(name: String) -> Rect2:
    var r = sprite_rects.get(name, null)
    if r == null:
        return Rect2(0, 0, 320, 320)
    return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


func _prop_rect(name: String) -> Rect2:
    var r = props_rects.get(name, null)
    if r == null:
        return Rect2(0, 0, 128, 128)
    return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


func _draw_prop(center: Vector2, name: String, scale_f: float) -> void:
    if props_tex == null:
        return
    var eff := scale_f * zoom
    var sz := Vector2(128.0, 128.0) * eff
    draw_texture_rect_region(props_tex, Rect2(center - props_anchor * eff, sz), _prop_rect(name))


func _hash01(a: int, b: int, seed: int = 0) -> float:
    var h := (a * 374761393 + b * 668265263 + seed * 2147483647) & 0x7fffffff
    h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
    return float((h ^ (h >> 16)) & 0xffff) / 65535.0


func _draw_tile_props(x: int, y: int, t: int, center: Vector2) -> int:
    """Dense deterministic painted props: forests, palms, scrub, rocks, wildflowers."""
    if props_tex == null:
        return 0
    var idx := y * map_width + x
    var draws := 0
    # Low-frequency forest clusters so trees gather into painterly groves instead of noise.
    var fv := sin(float(x) * 0.62 + float(y) * 0.27) + cos(float(x) * 0.19 - float(y) * 0.53) + (_hash01(x / 3, y / 3, 9) - 0.5) * 0.8
    var near_water := false
    if x + 1 < map_width and terrain[idx + 1] <= 2:
        near_water = true
    elif x > 0 and terrain[idx - 1] <= 2:
        near_water = true
    elif y + 1 < map_height and terrain[idx + map_width] <= 2:
        near_water = true
    elif y > 0 and terrain[idx - map_width] <= 2:
        near_water = true
    if has_feature(idx):
        # flourishes around significant places
        if t == 4:
            if _hash01(x, y, 3) > 0.35:
                _draw_prop(center + Vector2(-20.0, 8.0) * zoom, "flowers" if _hash01(x, y, 4) > 0.5 else "grass_tuft", 0.42)
                draws += 1
            if _hash01(x, y, 2) > 0.55:
                _draw_prop(center + Vector2(21.0, -5.0) * zoom, "bush" if _hash01(x, y, 1) > 0.5 else "flowers", 0.38)
                draws += 1
        return draws
    if t == 4:
        if near_water:
            if _hash01(x, y, 5) > 0.22:
                var ox := 0.25 + _hash01(x, y, 6) * 0.5
                var oy := 0.25 + _hash01(x, y, 7) * 0.5
                _draw_prop(_tile_center_screen(float(x) + ox, float(y) + oy) + Vector2(0, 6), "reeds", 0.40 + _hash01(x, y, 8) * 0.12)
                draws += 1
            if _hash01(x, y, 12) > 0.42:
                _draw_prop(_tile_center_screen(float(x) + 0.62, float(y) + 0.36), "palm", 0.50)
                draws += 1
            return draws
        if fv > 0.70:
            # grove: 1-2 trees + undergrowth
            var n := 2 + int(_hash01(x, y, 21) * 2.0)
            for k in n:
                var tx := 0.28 + _hash01(x, y, 30 + k) * 0.44
                var ty := 0.30 + _hash01(x, y, 40 + k) * 0.40
                var tree_sel := _hash01(x, y, 50 + k)
                var tname := "tree_oak"
                if tree_sel > 0.72:
                    tname = "tree_pine"
                elif tree_sel > 0.56:
                    tname = "cypress"
                _draw_prop(_tile_center_screen(float(x) + tx, float(y) + ty) + Vector2(0, 4), tname, 0.46 + _hash01(x, y, 60 + k) * 0.12)
                draws += 1
            if _hash01(x, y, 70) > 0.5:
                _draw_prop(_tile_center_screen(float(x) + 0.70, float(y) + 0.68), "bush" if _hash01(x, y, 71) > 0.5 else "flowers", 0.42)
                draws += 1
            return draws
        var r := _hash01(x, y, 80)
        if r > 0.40:
            var names := ["bush", "flowers", "grass_tuft", "grass_tuft"]
            var nm: String = names[int(_hash01(x, y, 81) * 3.99)]
            _draw_prop(center + Vector2((_hash01(x, y, 82) - 0.5) * 48.0, (_hash01(x, y, 83) - 0.5) * 20.0 + 6.0) * zoom, nm, 0.36 + _hash01(x, y, 84) * 0.10)
            draws += 1
            if r > 0.78 and _hash01(x, y, 85) > 0.45:
                _draw_prop(center + Vector2(22.0, -6.0) * zoom, "tree_oak" if _hash01(x, y, 86) > 0.5 else "cypress", 0.44)
                draws += 1
        if _hash01(x, y, 88) > 0.935:
            _draw_prop(center + Vector2((_hash01(x, y, 89) - 0.5) * 30.0, 4.0) * zoom, "deer", 0.40)
            draws += 1
        elif _hash01(x, y, 87) > 0.944:
            _draw_prop(center + Vector2(0, 4.0) * zoom, "ruins" if _hash01(x, y, 86) > 0.5 else "well", 0.40)
            draws += 1
        return draws
    if t == 3:
        if _hash01(x, y, 90) > 0.52 and not near_water:
            _draw_prop(center + Vector2(0, 4.0) * zoom, "rock" if _hash01(x, y, 91) > 0.4 else "bush", 0.40)
            return 1
        if near_water and _hash01(x, y, 92) > 0.55:
            _draw_prop(center + Vector2(0, 5.0) * zoom, "reeds", 0.42)
            return 1
        return 0
    if t == 5:
        if _hash01(x, y, 95) > 0.58:
            var rn := "rock" if _hash01(x, y, 96) > 0.45 else "boulder"
            _draw_prop(center + Vector2(0, 5.0) * zoom, rn, 0.44 + _hash01(x, y, 97) * 0.16)
            draws += 1
            if _hash01(x, y, 98) > 0.7:
                _draw_prop(center + Vector2(-18.0, 9.0) * zoom, "grass_tuft", 0.34)
                draws += 1
        return draws
    if t == 6 and _hash01(x, y, 99) > 0.86:
        _draw_prop(center + Vector2(6.0, 8.0) * zoom, "tree_pine", 0.42)
        return 1
    return 0


func has_feature(idx: int) -> bool:
    return idx >= 0 and idx < feature_at.size() and feature_at[idx] >= 0


func _feature_dest(center: Vector2, sprite_name: String, extra_scale: float) -> Rect2:
    var scale_f := extra_scale * zoom
    var src := _sprite_rect(sprite_name)
    var size_px := Vector2(src.size.x, src.size.y) * scale_f
    var anchor := sprite_anchor * scale_f
    return Rect2(center - anchor, size_px)


const ALLIANCE_PALETTE := [
    Color(0.80, 0.24, 0.20),  # Lions crimson
    Color(0.26, 0.52, 0.86),  # Eagles azure
    Color(0.90, 0.72, 0.32),  # Sun Shield gold
    Color(0.62, 0.38, 0.80),  # Crown violet
    Color(0.26, 0.72, 0.64),  # Star teal
]
# Governor city id -> alliance palette index (matches locale tags / territory overlay).
const ALLIANCE_BY_CITY := {
    1: 0, 2: 1, 3: 4, 4: 2, 5: 3, 6: 0, 7: 1, 8: 4, 9: 2, 10: 3,
    11: 0, 12: 0, 13: 2, 14: 4, 15: 3, 16: 1, 17: 0, 18: 4, 19: 2,
}


func _alliance_color(feat: Dictionary) -> Color:
    var key := str(feat.get("name_key", ""))
    var idx := 1
    if key.begins_with("map.city."):
        idx = int(key.trim_prefix("map.city."))
    var pidx: int = int(ALLIANCE_BY_CITY.get(idx, (idx - 1) % ALLIANCE_PALETTE.size()))
    return ALLIANCE_PALETTE[pidx]


func _draw_feature_auras() -> void:
    var k := 1.32 if _khiyar_mode else 1.0
    var base_y := 8.0 if _khiyar_mode else 0.0
    for entry in _auras:
        var center: Vector2 = entry["center"]
        var kind: String = entry["kind"]
        var feat: Dictionary = entry["feat"]
        var full_detail: bool = bool(entry["full"])
        var base_scale: float = float(FEATURE_SCALES.get(kind, 0.68))
        if kind == "player_city":
            base_scale = 0.58 + float(int(feat.get("level", 3))) * 0.036
        var faction := int(feat.get("faction", 1))
        if kind == "royal_city":
            # Pass 09: small soft hearth glow, scaled with the smaller city.
            var pulse := 0.5 + 0.5 * sin(elapsed * 1.8)
            _bsp("glow", center + Vector2(0, (-4.0 + base_y * 0.5) * zoom), (116.0 + pulse * 10.0) * k * zoom, Color(1.0, 0.82, 0.42, 0.14 + pulse * 0.07))
            _plates.append({"anchor": center + Vector2(0, (15.0 + base_y) * zoom), "feat": feat, "royal": true})
        elif kind == "player_city":
            # Alliance-tinted low glow shows allegiance on the living terrain;
            # the border itself is painted by the territory ribbon.
            var pulse_c := 0.5 + 0.5 * sin(elapsed * 2.1 + float(int(feat.get("id", 1))) * 0.7)
            var acl2 := _alliance_color(feat)
            var ring_r := (24.0 + float(int(feat.get("level", 3))) * 1.2) * zoom
            _bsp("glow", center + Vector2(0, (3.0 + base_y * 0.5) * zoom), ring_r * 2.2 * k, Color(acl2.r, acl2.g, acl2.b, 0.14 + pulse_c * 0.06))
            _plates.append({"anchor": center + Vector2(0, (12.0 + base_y) * zoom), "feat": feat, "royal": false})
        elif kind == "barbarian_camp":
            _bsp("glow", center + Vector2(0, base_y * 0.5 * zoom), 86.0 * k * zoom, Color(0.80, 0.18, 0.16, 0.15))
        elif kind == "pass_watchtower":
            _bsp("glow", center + Vector2(0, base_y * 0.5 * zoom), 78.0 * k * zoom, Color(0.92, 0.76, 0.36, 0.13))
        elif faction == 1 and base_scale > 0.0:
            var pulse2 := 0.5 + 0.5 * sin(elapsed * 2.4 + float(int(feat.get("id", 1))))
            if pulse2 > 0.78:
                _bsp("spark", center + Vector2(12.0, -18.0) * zoom, 14.0 * zoom, Color(1.0, 0.90, 0.52, 0.85))


func _khiyar_feature_spec(kind: String, feat: Dictionary) -> Array:
    if kind == "player_city":
        var lvl := int(feat.get("level", 3))
        # pass 10: smaller governor cities (small, non-overlapping footprints)
        var growth := 0.86 + minf(float(lvl), 10.0) * 0.012
        if lvl <= 2:
            return ["city_small", 62.0 * growth]
        if lvl <= 5:
            return ["city_medium", 70.0 * growth]
        return ["city_large", 78.0 * growth]
    var spec = KHIYAR_FEATURES.get(kind, ["city_small", 150.0])
    return spec


func _draw_khiyar_feature(center: Vector2, kind: String, feat: Dictionary, full_detail: bool) -> void:
    var spec := _khiyar_feature_spec(kind, feat)
    var spr := str(spec[0])
    var w := float(spec[1]) * zoom
    var tint := Color(1.0, 1.0, 1.0, 1.0)
    if kind == "player_city":
        var acl := _alliance_color(feat)
        tint = Color(1.0, 0.96, 0.90).lerp(acl, 0.10)
    if _dim_feature > 0.0:
        tint.a = _dim_feature
    KhiyarAssets.draw_sprite(self, spr, center + Vector2(0.0, 20.0 * zoom), w, _khiyar_weak, false, tint, Vector2(0.5, 1.0))
    if full_detail and kind == "player_city":
        # subtle golden crest glint above growing governor cities
        var pulse3 := 0.5 + 0.5 * sin(elapsed * 2.0 + float(int(feat.get("id", 1))) * 0.5)
        if pulse3 > 0.55:
            draw_rect(Rect2(center + Vector2(-1.5, -26.0 - pulse3 * 5.0) * zoom, Vector2(3.0, 10.0) * zoom), Color(1.0, 0.86, 0.42, 0.35 + (pulse3 - 0.55) * 0.9), true)


func _draw_khiyar_flora(x: int, y: int, t: int, center: Vector2, idx: int) -> int:
    if t != 4:
        return 0
    var near_water := false
    if x + 1 < map_width and terrain[idx + 1] <= 2:
        near_water = true
    elif x > 0 and terrain[idx - 1] <= 2:
        near_water = true
    elif y + 1 < map_height and terrain[idx + map_width] <= 2:
        near_water = true
    elif y > 0 and terrain[idx - map_width] <= 2:
        near_water = true
    var fv := sin(float(x) * 0.62 + float(y) * 0.27) + cos(float(x) * 0.19 - float(y) * 0.53) + (_hash01(x / 3, y / 3, 9) - 0.5) * 0.8
    var draw_tree := false
    var w := 0.0
    if near_water:
        if _hash01(x, y, 12) > 0.60:
            draw_tree = true
            w = (92.0 + _hash01(x, y, 14) * 26.0)
    elif fv > 0.95:
        draw_tree = true
        w = (88.0 + _hash01(x, y, 22) * 34.0)
    if not draw_tree:
        return 0
    var tint := Color(0.90, 0.95, 0.88).lerp(Color(1.06, 1.0, 0.90), _hash01(x, y, 23))
    var ox := (_hash01(x, y, 25) - 0.5) * 34.0
    KhiyarAssets.draw_sprite(self, "trees", center + Vector2(ox * zoom, 14.0 * zoom), w * zoom, _khiyar_weak, false, tint, Vector2(0.5, 1.0))
    return 1


func _draw_khiyar_ring_scenery(x: int, y: int, t: int, center: Vector2) -> int:
    # Delivered Khiyar scenery scattered on empty explored tiles (sparse,
    # deterministic, weak-atlas batched): pass-04 forest edge / rocky ridge /
    # large oasis plus the pass-05 map extras — walled pass, abandoned mine,
    # caravan camp, road segment, great bridge, ford, lighthouse and an
    # alliance banner structure — so the living map reads as a real kingdom.
    var spr := ""
    var w := 0.0
    var grounded := false
    var idx2 := y * map_width + x
    var on_road := idx2 >= 0 and idx2 < road_mask.size() and road_mask[idx2] != 0
    if t == 4 and _hash01(x, y, 41) > 0.952:
        spr = "forest_edge"
        w = 196.0
    elif t == 5 and _hash01(x, y, 43) > 0.950:
        spr = "rocky_ridge"
        w = 190.0
    elif t == 3 and _hash01(x, y, 45) > 0.975:
        spr = "oasis_large"
        w = 204.0
    elif t == 5 and _hash01(x, y, 51) > 0.976:
        spr = "abandoned_mine"
        w = 190.0
        grounded = true
    elif t == 5 and _hash01(x, y, 52) > 0.986:
        spr = "walled_pass"
        w = 210.0
        grounded = true
    elif t == 3 and _hash01(x, y, 53) > 0.964:
        spr = "caravan_camp"
        w = 188.0
        grounded = true
    elif t == 4 and on_road and _hash01(x, y, 54) > 0.976:
        spr = "road_segment"
        w = 196.0
    elif (t == 1 or t == 2) and _hash01(x, y, 55) > 0.984:
        spr = "great_bridge"
        w = 214.0
    elif (t == 1 or t == 2) and _hash01(x, y, 56) > 0.972:
        spr = "ford"
        w = 184.0
    elif t == 1 and _hash01(x, y, 57) > 0.984:
        spr = "lighthouse"
        w = 180.0
        grounded = true
    elif t == 4 and _hash01(x, y, 58) > 0.982:
        spr = "alliance_banner_structure"
        w = 176.0
        grounded = true
    if spr == "" or not KhiyarAssets.has_atlas_sprite(spr, _khiyar_weak):
        return 0
    var ox := (_hash01(x, y, 47) - 0.5) * 22.0
    var tint := Color(0.94, 0.96, 0.92).lerp(Color(1.05, 1.0, 0.92), _hash01(x, y, 48))
    if grounded:
        _bsp("scorch", center + Vector2(ox + 3.0, 22.0) * zoom, w * 0.86 * zoom, Color(0.12, 0.10, 0.08, 0.30))
    KhiyarAssets.draw_sprite(self, spr, center + Vector2(ox, 20.0) * zoom, w * zoom, _khiyar_weak, _hash01(x, y, 49) > 0.5, tint, Vector2(0.5, 1.0))
    return 1


func _camp_defeated_at(x: int, y: int) -> bool:
    for c in server_camps:
        if c is Dictionary and bool(c.get("defeated", false)) and int(c.get("x", -1)) == x and int(c.get("y", -1)) == y:
            return true
    return false


func _draw_khiyar_mountains(vp_size: Vector2, lod: int, full_detail: bool) -> int:
    var draws := 0
    for idx in terrain.size():
        if terrain[idx] != 6 or explored[idx] == 0:
            continue
        var x := idx % map_width
        var y := idx / map_width
        # one mountain per 2x2 block so the ridge reads as peaks, not a wall of sprites
        if (x % 2) != 0 or (y % 2) != 0:
            continue
        var iso := Vector2((float(x) - float(y)) * TILE_W * 0.5, (float(x) + float(y) + 1.0) * TILE_H * 0.5)
        var center := iso_to_screen(iso)
        if center.x < -160.0 or center.x > vp_size.x + 160.0 or center.y < -140.0 or center.y > vp_size.y + 160.0:
            continue
        var elev := float(elevation[idx] % 32)
        var w := (150.0 + elev * 2.2) * zoom
        var tint := Color(0.88, 0.92, 0.98).lerp(Color(1.06, 1.02, 0.96), _hash01(x, y, 17))
        var ox := (_hash01(x, y, 18) - 0.5) * 26.0
        KhiyarAssets.draw_sprite(self, "mountain", center + Vector2(ox, 18.0 + elev * 0.25) * zoom, w, _khiyar_weak, false, tint, Vector2(0.5, 1.0))
        draws += 1
        if full_detail and _hash01(x, y, 19) > 0.58:
            KhiyarAssets.draw_sprite(self, "trees", center + Vector2(ox + 34.0, 18.0) * zoom, 74.0 * zoom, _khiyar_weak, true, Color(0.86, 0.92, 0.86), Vector2(0.5, 1.0))
            draws += 1
    return draws


func _draw_feature(center: Vector2, kind: String, feat: Dictionary, full_detail: bool) -> void:
    if _khiyar_mode:
        _draw_khiyar_feature(center, kind, feat, full_detail)
        return
    var sprite_name := str(FEATURE_SPRITES.get(kind, "merchant_village"))
    var base_scale: float = float(FEATURE_SCALES.get(kind, 0.68))
    if kind == "player_city":
        base_scale = 0.58 + float(int(feat.get("level", 3))) * 0.036
    var rect := _feature_dest(center, sprite_name, base_scale)
    if kind == "player_city":
        var acl := _alliance_color(feat)
        draw_texture_rect_region(sprites_tex, rect, _sprite_rect(sprite_name), Color(1.0, 0.96, 0.90).lerp(acl, 0.10))
    else:
        draw_texture_rect_region(sprites_tex, rect, _sprite_rect(sprite_name))
    if full_detail and kind == "player_city":
        # subtle golden crest glint above growing governor cities
        var pulse3 := 0.5 + 0.5 * sin(elapsed * 2.0 + float(int(feat.get("id", 1))) * 0.5)
        if pulse3 > 0.55:
            draw_rect(Rect2(center + Vector2(-1.5, -26.0 - pulse3 * 5.0) * zoom, Vector2(3.0, 10.0) * zoom), Color(1.0, 0.86, 0.42, 0.35 + (pulse3 - 0.55) * 0.9), true)

func _plate_metrics(pos: Vector2, feat: Dictionary, royal: bool) -> Dictionary:
    var key := str(feat.get("name_key", ""))
    var text := str(strings.get(key, key))
    if text == "" or text == key:
        text = key
    var font := bold_font if bold_font != null else ui_font
    if font == null:
        return {}
    var name_part := text
    var tag_part := ""
    var dash_i := text.find("—")
    if dash_i >= 0:
        name_part = text.substr(0, dash_i).strip_edges()
        tag_part = text.substr(dash_i + 1).strip_edges()
    var acl := Color(1.0, 0.80, 0.36) if royal else _alliance_color(feat)
    var zoom_f := clampf(zoom, 0.72, 1.25)
    var fs_name := clampi(int(round((11.5 if royal else 10.5) * zoom_f)), 9, 15)
    var fs_tag := clampi(int(round(8.0 * zoom_f)), 7, 10)
    var nsize := font.get_string_size(name_part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_name)
    var tsize := font.get_string_size(tag_part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_tag) if tag_part != "" else Vector2.ZERO
    var crest_w := 10.0 * zoom_f
    var level_txt := ""
    if not royal:
        var lvl := int(feat.get("level", 1))
        level_txt = _s("map.level_short", "Lv %s") % str(lvl)
    var lsize := font.get_string_size(level_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_tag) if level_txt != "" else Vector2.ZERO
    var pw := crest_w + maxf(nsize.x, tsize.x) + (lsize.x + 8.0 * zoom_f if level_txt != "" else 0.0) + 12.0 * zoom_f
    var ph := (float(fs_name) + float(fs_tag) + 8.0 * zoom_f) if tag_part != "" else (float(fs_name) + 8.0 * zoom_f)
    # Pass 10: Khiyar's delivered crown plate frames the city name (the level is
    # folded into the tag line so the small plate stays compact and readable).
    var kplate := KhiyarAssets.has_atlas_sprite("city_plate_khiyar", true)
    if kplate:
        var sub_w := tsize.x
        if level_txt != "":
            sub_w = tsize.x + lsize.x + (8.0 * zoom_f if tag_part != "" else 0.0)
        pw = maxf(nsize.x, sub_w) + 26.0 * zoom_f
        ph = ((float(fs_name) + float(fs_tag) + 7.0 * zoom_f) if (tag_part != "" or level_txt != "") else (float(fs_name) + 9.0 * zoom_f))
    return {
        "font": font, "name_part": name_part, "tag_part": tag_part, "acl": acl,
        "zoom_f": zoom_f, "fs_name": fs_name, "fs_tag": fs_tag, "crest_w": crest_w,
        "level_txt": level_txt, "lsize": lsize, "pw": pw, "ph": ph, "kplate": kplate,
        "px": pos.x - pw * 0.5, "py": pos.y - ph * 0.5,
    }


func _paint_plate_rects(m: Dictionary) -> void:
    var zoom_f: float = m["zoom_f"]
    var acl: Color = m["acl"]
    var crest_w: float = m["crest_w"]
    var level_txt: String = m["level_txt"]
    var lsize: Vector2 = m["lsize"]
    var pw: float = m["pw"]
    var ph: float = m["ph"]
    var px: float = m["px"]
    var py: float = m["py"]
    var fs_tag: int = m["fs_tag"]
    var royal: bool = bool(m.get("royal", false))
    if bool(m.get("kplate", false)):
        # Pass 10: Khiyar's delivered crown plate (city_name_plate_small split)
        # replaces the flat rect plate; scaled so its navy body frames the text.
        var reg := KhiyarAssets.region_exact("city_plate_khiyar", true)
        var aspect := maxf(0.4, reg.size.x / maxf(1.0, reg.size.y))
        var sw := (pw + 6.0 * zoom_f) / 0.80
        var sh := sw / aspect
        KhiyarAssets.draw_sprite(self, "city_plate_khiyar", Vector2(px + pw * 0.5, py + ph * 0.5 - 0.11 * sh), sw, true, false, Color(1.0, 1.0, 1.0, 0.98), Vector2(0.5, 0.5))
        return
    draw_rect(Rect2(px - 3.0 * zoom_f, py - 1.0 * zoom_f, pw + 6.0 * zoom_f, ph + 6.0 * zoom_f), Color(0.0, 0.0, 0.0, 0.35), true)
    draw_rect(Rect2(px - 2.0 * zoom_f, py - 2.0 * zoom_f, pw + 4.0 * zoom_f, ph + 4.0 * zoom_f), Color(0.95, 0.78, 0.36, 0.98) if royal else Color(acl.r, acl.g, acl.b, 0.95), true)
    draw_rect(Rect2(px - 0.8 * zoom_f, py - 0.8 * zoom_f, pw + 1.6 * zoom_f, ph + 1.6 * zoom_f), Color(0.30, 0.22, 0.10, 0.95), true)
    draw_rect(Rect2(px, py, pw, ph), Color(0.045, 0.075, 0.145, 0.95), true)
    draw_rect(Rect2(px, py, pw, ph * 0.44), Color(0.16, 0.24, 0.40, 0.45), true)
    draw_rect(Rect2(px + 1.0, py + 1.0, pw - 2.0, 1.2), Color(1.0, 0.88, 0.52, 0.55), true)
    var cx := px + 3.0 * zoom_f
    var cy := py + 3.0 * zoom_f
    var cw := crest_w - 4.0 * zoom_f
    var ch := ph - 6.0 * zoom_f
    draw_rect(Rect2(cx - 1.0 * zoom_f, cy - 1.0 * zoom_f, cw + 2.0 * zoom_f, ch + 2.0 * zoom_f), Color(0.92, 0.78, 0.40, 0.95), true)
    draw_rect(Rect2(cx, cy, cw, ch), acl.darkened(0.18), true)
    draw_rect(Rect2(cx + cw * 0.28, cy + ch * 0.24, cw * 0.44, ch * 0.46), Color(1.0, 0.95, 0.80, 0.88), true)
    if level_txt != "":
        var chip_w := lsize.x + 8.0 * zoom_f
        var chip_x := px + pw - chip_w - 3.0 * zoom_f
        var chip_y := py + 3.0 * zoom_f
        draw_rect(Rect2(chip_x, chip_y, chip_w, float(fs_tag) + 4.0 * zoom_f), Color(0.92, 0.76, 0.34, 0.92), true)
        draw_rect(Rect2(chip_x + 1.0 * zoom_f, chip_y + 1.0 * zoom_f, chip_w - 2.0 * zoom_f, float(fs_tag) + 2.0 * zoom_f), Color(0.10, 0.08, 0.06, 0.95), true)


func _paint_plate_texts(m: Dictionary) -> void:
    var font: Font = m["font"]
    var zoom_f: float = m["zoom_f"]
    var acl: Color = m["acl"]
    var name_part: String = m["name_part"]
    var tag_part: String = m["tag_part"]
    var fs_name: int = m["fs_name"]
    var fs_tag: int = m["fs_tag"]
    var crest_w: float = m["crest_w"]
    var level_txt: String = m["level_txt"]
    var lsize: Vector2 = m["lsize"]
    var pw: float = m["pw"]
    var ph: float = m["ph"]
    var px: float = m["px"]
    var py: float = m["py"]
    var royal: bool = bool(m.get("royal", false))
    if bool(m.get("kplate", false)):
        # centred name + alliance tag · level inside the crown plate
        var inner_w: float = pw - 20.0 * zoom_f
        var ccx := px + pw * 0.5
        draw_string(font, Vector2(ccx - inner_w * 0.5, py + float(fs_name) + 0.5 * zoom_f), name_part, HORIZONTAL_ALIGNMENT_CENTER, inner_w, fs_name, Color(1.0, 0.95, 0.80) if royal else Color(0.99, 0.95, 0.86))
        var sub := tag_part
        if level_txt != "":
            sub = ("%s · %s" % [tag_part, level_txt]) if tag_part != "" else level_txt
        if sub != "":
            draw_string(font, Vector2(ccx - inner_w * 0.5, py + ph - 3.0 * zoom_f), sub, HORIZONTAL_ALIGNMENT_CENTER, inner_w, fs_tag, Color(1.0, 0.88, 0.56) if royal else acl.lightened(0.42))
        return
    var tx := px + crest_w + 4.0 * zoom_f
    draw_string(font, Vector2(tx, py + float(fs_name) + 2.5 * zoom_f), name_part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_name, Color(1.0, 0.94, 0.74) if royal else Color(0.98, 0.94, 0.84))
    if tag_part != "":
        draw_string(font, Vector2(tx, py + ph - 4.0 * zoom_f), tag_part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_tag, Color(acl.lightened(0.35) if not royal else Color(1.0, 0.88, 0.56)))
    if level_txt != "":
        var chip_w := lsize.x + 8.0 * zoom_f
        var chip_x := px + pw - chip_w - 3.0 * zoom_f
        var chip_y := py + 3.0 * zoom_f
        draw_string(font, Vector2(chip_x + 4.0 * zoom_f, chip_y + float(fs_tag) + 1.5 * zoom_f), level_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_tag, Color(1.0, 0.88, 0.52))


func _dictionary_localize_name(name: String) -> String:
    if name.begins_with("npc.") or name.begins_with("chat.") or name.begins_with("map."):
        return str(strings.get(name, name))
    return name


func _alliance_tag_color(tag: String) -> Color:
    var pal := ALLIANCE_PALETTE
    if pal.is_empty():
        return Color(0.85, 0.65, 0.25)
    var h := 0
    for i in tag.length():
        h = (h * 31 + tag.unicode_at(i)) % 9973
    return pal[h % pal.size()]


func _draw_world_markers(vp_size: Vector2) -> void:
    # Resource nodes (gatherable) and alliance territory flags from snapshot.
    for n in server_nodes:
        if not n is Dictionary:
            continue
        var nx := float(n.get("x", 0)) + 0.5
        var ny := float(n.get("y", 0)) + 0.5
        var cen := _tile_center_screen(nx, ny)
        if cen.x < -40.0 or cen.y < -40.0 or cen.x > vp_size.x + 40.0 or cen.y > vp_size.y + 40.0:
            continue
        var kind := str(n.get("kind", "food"))
        var kcol := Color(0.45, 0.86, 0.36)
        if kind == "wood":
            kcol = Color(0.55, 0.72, 0.28)
        elif kind == "stone":
            kcol = Color(0.78, 0.80, 0.84)
        elif kind == "gold":
            kcol = Color(1.0, 0.80, 0.28)
        var rem := float(n.get("remaining", 0))
        var mx := maxf(1.0, float(n.get("max", 1)))
        var frac := clampf(rem / mx, 0.0, 1.0)
        var pulse := 0.5 + 0.5 * sin(elapsed * 2.6 + nx * 1.3 + ny * 0.7)
        var r := (18.0 + pulse * 2.5) * zoom
        draw_arc(cen, r, 0.0, TAU, 20, Color(kcol.r, kcol.g, kcol.b, 0.35 + 0.25 * pulse), 2.0 * zoom)
        draw_circle(cen, 5.0 * zoom, Color(kcol.r, kcol.g, kcol.b, 0.95 if rem > 0 else 0.35))
        # depletion arc + bar
        draw_arc(cen, r + 3.0 * zoom, -PI * 0.5, -PI * 0.5 + TAU * frac, 22, Color(1.0, 0.88, 0.45, 0.95), 2.4 * zoom)
        var bw := 34.0 * zoom
        draw_rect(Rect2(cen + Vector2(-bw * 0.5, r + 8.0 * zoom), Vector2(bw, 4.0 * zoom)), Color(0.04, 0.06, 0.10, 0.85), true)
        draw_rect(Rect2(cen + Vector2(-bw * 0.5, r + 8.0 * zoom), Vector2(bw * frac, 4.0 * zoom)), kcol, true)
    for f in server_flags:
        if not f is Dictionary:
            continue
        var fx := float(f.get("x", 0)) + 0.5
        var fy := float(f.get("y", 0)) + 0.5
        var cen2 := _tile_center_screen(fx, fy)
        if cen2.x < -60.0 or cen2.y < -60.0 or cen2.x > vp_size.x + 60.0 or cen2.y > vp_size.y + 60.0:
            continue
        var tag := str(f.get("alliance_tag", ""))
        var fcol := _alliance_tag_color(tag)
        var wave := sin(elapsed * 4.2 + fx * 0.9) * 2.4 * zoom
        var pole_h := 42.0 * zoom
        draw_line(cen2, cen2 + Vector2(0, -pole_h), Color(0.30, 0.20, 0.12, 0.95), 2.4 * zoom)
        var p0 := cen2 + Vector2(0, -pole_h)
        var p1 := cen2 + Vector2(25.0 * zoom, -pole_h + 9.0 * zoom + wave)
        var p2 := cen2 + Vector2(0, -pole_h + 19.0 * zoom)
        draw_colored_polygon(PackedVector2Array([p0, p1, p2]), fcol)
        draw_polyline(PackedVector2Array([p0, p1, p2, p0]), Color(0.98, 0.82, 0.40, 0.9), 1.4 * zoom)
        var pr := (16.0 + 3.0 * sin(elapsed * 2.2)) * zoom
        draw_arc(cen2, pr, 0.0, TAU, 18, Color(fcol.r, fcol.g, fcol.b, 0.62), 1.8 * zoom)


func _draw_city_plates(vp_size: Vector2) -> void:
    if _plates.is_empty():
        return
    var queue := _plates.duplicate()
    queue.sort_custom(func(a, b):
        if bool(a["royal"]) != bool(b["royal"]):
            return bool(a["royal"])
        return int(a["feat"].get("level", 1)) > int(b["feat"].get("level", 1)))
    # Bottom HUD panel top edge sits ~116 px above the viewport bottom in Khiyar
    # mode: keep plates clear of it so no name plate is ever cut in half.
    var safe := Rect2(10.0, 104.0, vp_size.x - 20.0, vp_size.y - 104.0 - 132.0)
    var obstacles: Array = [Rect2(10.0, 94.0, 214.0, 280.0)]
    if _khiyar_mode:
        # the royal minimap sits top-right in en (top-left in fa): keep city
        # name plates out from under it so no plate is ever cut in half
        obstacles.append(Rect2(vp_size.x - 228.0, 94.0, 220.0, 282.0))
        # battles and marching columns claim their screen box: city name plates
        # relocate out of the clash / column (never cover it) or hide.
        for cr in _cover_rects:
            obstacles.append(cr)
    var placed: Array = []
    var chosen_list: Array = []
    for entry in queue:
        var feat: Dictionary = entry["feat"]
        var royal: bool = bool(entry["royal"])
        var anchor: Vector2 = entry["anchor"]
        var base := _plate_metrics(anchor, feat, royal)
        if base.is_empty():
            continue
        var pw: float = base["pw"]
        var ph: float = base["ph"]
        var gap_y := ph + 10.0
        var gap_x := pw * 0.5 + 16.0
        var candidates := [
            Vector2.ZERO, Vector2(0, gap_y), Vector2(0, -gap_y),
            Vector2(gap_x, 0), Vector2(-gap_x, 0),
            Vector2(gap_x, gap_y), Vector2(-gap_x, gap_y),
            Vector2(gap_x, -gap_y), Vector2(-gap_x, -gap_y),
            Vector2(0, gap_y * 2.0), Vector2(0, -gap_y * 2.0),
        ]
        if _khiyar_mode:
            candidates = [
                Vector2.ZERO, Vector2(0, gap_y), Vector2(gap_x, gap_y), Vector2(-gap_x, gap_y),
                Vector2(0, gap_y * 2.0), Vector2(gap_x, gap_y * 2.0), Vector2(-gap_x, gap_y * 2.0),
                Vector2(gap_x, 0), Vector2(-gap_x, 0), Vector2(0, -gap_y),
                Vector2(gap_x, -gap_y), Vector2(-gap_x, -gap_y),
            ]
        var chosen: Dictionary = {}
        for off in candidates:
            var m := _plate_metrics(anchor + off, feat, royal)
            m["royal"] = royal
            var r := Rect2(float(m["px"]) - 3.0, float(m["py"]) - 3.0, pw + 6.0, ph + 6.0)
            if bool(m.get("kplate", false)):
                # crown protrudes above the text body of the delivered plate
                var crown_h := 0.22 * pw
                r.position.y -= crown_h
                r.size.y += crown_h * 1.35
            if not safe.encloses(r):
                continue
            var hit := false
            for ob in obstacles:
                if r.intersects(ob):
                    hit = true
                    break
            if hit:
                continue
            for pr in placed:
                if r.intersects(pr):
                    hit = true
                    break
            if hit:
                continue
            chosen = m
            placed.append(r)
            break
        if not chosen.is_empty():
            chosen_list.append(chosen)
    for m in chosen_list:
        _paint_plate_rects(m)
    for m in chosen_list:
        _paint_plate_texts(m)


func _draw_city_plate(pos: Vector2, feat: Dictionary, royal: bool) -> void:
    var m := _plate_metrics(pos, feat, royal)
    if m.is_empty():
        return
    m["royal"] = royal
    _paint_plate_rects(m)
    _paint_plate_texts(m)

func _tile_center_screen(x: float, y: float) -> Vector2:
    var iso := Vector2((x - y) * TILE_W * 0.5, (x + y + 1.0) * TILE_H * 0.5)
    return iso_to_screen(iso)


func _battle_region(name: String) -> Rect2:
    var r = battle_rects.get(name, null)
    if r == null:
        return Rect2(0, 0, 256, 256)
    return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


func _battle_anchor(name: String) -> Vector2:
    var a = battle_anchors.get(name, null)
    if a == null:
        return Vector2(0.5, 0.5)
    return Vector2(float(a[0]), float(a[1]))


func _bsp(name: String, pos: Vector2, size_px: float, tint: Color = Color(1, 1, 1, 1)) -> void:
    if battle_tex == null:
        return
    var sz := Vector2(size_px, size_px)
    var anc := _battle_anchor(name)
    draw_texture_rect_region(battle_tex, Rect2(pos - anc * sz, sz), _battle_region(name), tint)


func _bsolid(pos: Vector2, sz: Vector2, color: Color) -> void:
    if battle_tex == null:
        draw_rect(Rect2(pos, sz), color, true)
        return
    draw_texture_rect_region(battle_tex, Rect2(pos, sz), _battle_region("solid"), color)


func _khiyar_cmd_template(cid) -> String:
    if cid == null:
        return ""
    var tmpl := str(commander_templates.get(int(cid), ""))
    if tmpl == "":
        tmpl = ["ardeshir", "shapur", "farrokh", "kianoush", "mahin", "arash", "daryush", "kaveh"][abs(int(cid)) % 8]
    return tmpl


func _khiyar_troop_rows(troops: Dictionary) -> Array:
    # Army-type row order for march + battle: cavalry, archers, infantry, siege.
    var rows: Array = []
    var cav := int(troops.get("cavalry", 0))
    var arc := int(troops.get("archer", 0))
    var inf := int(troops.get("infantry", 0))
    var sge := int(troops.get("siege", 0))
    if cav > 0:
        rows.append(["cavalry", 1 + int(cav >= 60)])
    if arc > 0:
        rows.append(["archer", 1 + int(arc >= 60)])
    if inf > 0:
        rows.append(["infantry", 1 + int(inf >= 60)])
    elif rows.is_empty() and sge == 0:
        rows.append(["infantry", 1])
    if sge > 0:
        rows.append(["catapult", 1])
        if sge >= 30:
            rows.append(["siege_tower", 1])
    return rows


func _khiyar_battle_unit(kind: String, second: bool = false) -> String:
    # Pass 07 pack (AGENT-SIGNAL v5): eight readable battle units — cavalry,
    # archers, infantry (+ spearmen second squad), catapult, ram, commander,
    # barbarian chief. Returns "" when the pack is not built (old-frame fallback).
    var spr := "unit_infantry"
    match kind:
        "cavalry":
            spr = "unit_cavalry"
        "archer":
            spr = "unit_archers"
        "infantry":
            spr = "unit_spearmen" if second else "unit_infantry"
        "spearmen":
            spr = "unit_spearmen"
        "catapult":
            spr = "unit_catapult"
        "siege_tower":
            spr = "unit_ram"
    if KhiyarAssets.has_atlas_sprite(spr, _khiyar_weak):
        return spr
    return ""


func _khiyar_unit_frame(kind: String, mode: String, phase: float, second: bool = false) -> String:
    # Khiyar delivers discrete frames per arm (idle / march|charge|shoot / attack|defend).
    # Pass 07 v5: the readable unit_* set carries both march and battle rows.
    var unit := _khiyar_battle_unit(kind, second)
    if unit != "":
        return unit
    if kind == "catapult":
        return "catapult"
    if kind == "siege_tower":
        return "siege_tower"
    if kind == "spearmen":
        if mode == "battle":
            return "spearmen_defend"
        return "spearmen_defend" if int((elapsed + phase * 0.23) / 0.30) % 2 == 0 else "spearmen_idle"
    if mode == "battle":
        var strike := fposmod(elapsed + phase * 0.17, 0.5) < 0.22
        match kind:
            "cavalry":
                return "cavalry_attack" if strike else "cavalry_charge"
            "archer":
                if strike and KhiyarAssets.has_atlas_sprite("archers_release", _khiyar_weak):
                    return "archers_release"
                return "archers_shoot" if strike else "archers_idle"
            _:
                return "infantry_attack" if strike else "infantry_idle"
    var beat := int((elapsed + phase * 0.19) / 0.30) % 2 == 0
    match kind:
        "cavalry":
            return "cavalry_charge" if beat else "cavalry_idle"
        "archer":
            return "archers_idle"
        _:
            return "infantry_march" if beat else "infantry_idle"


func _khiyar_unit_width(kind: String) -> float:
    match kind:
        "cavalry":
            return 96.0
        "archer":
            return 88.0
        "spearmen":
            return 84.0
        "catapult":
            return 104.0
        "siege_tower":
            return 112.0
        _:
            return 90.0


func _khiyar_march_blocks(troops: Dictionary) -> Array:
    # Pass 13: Khiyar's ordered march column pieces. `commander_front_column`
    # leads (commander in front, guards behind), `march_column_ordered` forms
    # the dense ordered column body and one ordered block per arm trails it so
    # the types read clearly behind the commander.
    var out: Array = []
    if not KhiyarAssets.has_atlas_sprite("commander_front_column", _khiyar_weak):
        return out
    var total := 0
    for a in ["cavalry", "archer", "infantry", "spearmen", "siege"]:
        total += int(troops.get(a, 0))
    out.append(["commander_front_column", 128.0])
    if KhiyarAssets.has_atlas_sprite("march_column_ordered", _khiyar_weak):
        var body := clampi(1 + total / 150, 1, 3)
        for i in body:
            out.append(["march_column_ordered", 108.0])
    var type_map := {"cavalry": "column_cavalry_ordered", "archer": "column_archers_ordered", "infantry": "column_infantry_ordered"}
    for a in ["cavalry", "archer", "infantry"]:
        if int(troops.get(a, 0)) > 0:
            var spr := str(type_map[a])
            if KhiyarAssets.has_atlas_sprite(spr, _khiyar_weak):
                out.append([spr, 82.0])
    return out


func khiyar_march_rear(troops: Dictionary) -> float:
    # Column length in unit space (matches _draw_khiyar_march_ordered layout) so
    # capture framing and cover rects fit the whole ordered column.
    var blocks := _khiyar_march_blocks(troops)
    if blocks.is_empty():
        return 0.0
    var cursor := 0.0
    var prev_w := 0.0
    for i in blocks.size():
        var w := float(blocks[i][1])
        if i == 0:
            cursor = 0.0
        else:
            cursor = cursor + (prev_w + w) * 0.36
        prev_w = w
    return cursor + prev_w * 0.5 + 24.0


func _draw_khiyar_march_ordered(center: Vector2, dir: Vector2, side: Vector2, flip: bool, mu: float, blocks: Array, tag: String) -> void:
    var items: Array = []
    var cursor := 0.0
    var prev_w := 0.0
    for i in blocks.size():
        var spr := str(blocks[i][0])
        var w := float(blocks[i][1]) * mu
        var nat := KhiyarAssets.natural_size(spr, _khiyar_weak)
        var aspect := nat.y / maxf(1.0, nat.x)
        var is_head := i == 0
        if not is_head:
            cursor += (prev_w + w) * 0.36
        prev_w = w
        var base := center - dir * cursor + side * (sin(float(i) * 1.3) * 2.5 * mu)
        var bob := absf(sin(elapsed * 8.0 + float(i) * 0.8)) * (2.4 if is_head else 1.6) * mu
        items.append({"y": base.y, "base": base, "spr": spr, "w": w, "h": w * aspect, "bob": bob, "head": is_head})
    var rear := cursor + prev_w * 0.5
    # tall bright army flag beside the column head (crimson Lions / turquoise Eagles)
    var flag_spr := "army_flag_turquoise" if tag == "Eagles" else "army_flag_crimson"
    if not KhiyarAssets.has_atlas_sprite(flag_spr, _khiyar_weak):
        flag_spr = "army_banner_crimson"
    var head_w := float(blocks[0][1]) * mu
    var flag_base := center - dir * (head_w * 0.22) + side * (-head_w * 0.62) + Vector2(0.0, 2.0 * mu)
    items.append({"y": flag_base.y + 1.0, "base": flag_base, "spr": flag_spr, "w": 50.0 * mu, "h": 100.0 * mu, "bob": 0.0, "head": false})
    # cover rect around the whole column so nearby plates/plates recede
    var reach := (rear + 150.0) * mu
    _cover_rects.append(Rect2(center.x - reach, center.y - reach, reach * 2.0, reach * 2.0))
    # light trampled trail under the column (never a dark blob) + rolling dust behind
    KhiyarAssets.draw_sprite(self, "fx_march_dust_light", center - dir * (rear * 0.42 * mu) + Vector2(0.0, 8.0 * mu), (rear * 1.5 + 130.0) * mu, _khiyar_weak, false, Color(1.0, 0.95, 0.84, 0.22), Vector2(0.5, 0.5))
    for i in 5:
        var ph := fposmod(elapsed * 1.15 + float(i) * 0.21, 1.0)
        var dpos := center - dir * ((rear + 8.0 + ph * 52.0) * mu) + side * sin(float(i) * 2.1 + elapsed * 1.6) * 15.0 * mu
        KhiyarAssets.draw_sprite(self, "fx_march_dust_light", dpos + Vector2(0, 4.0 * mu), (36.0 + ph * 26.0) * mu, _khiyar_weak, false, Color(1.0, 0.96, 0.86, (1.0 - ph) * 0.28), Vector2(0.5, 0.5))
    items.sort_custom(func(a, b2): return float(a["y"]) < float(b2["y"]))
    var cpl := 0.5 + 0.5 * sin(elapsed * 4.0)
    for it in items:
        var base2: Vector2 = it["base"]
        if bool(it["head"]):
            _bsp("glow", base2 + Vector2(0.0, -30.0 * mu), 118.0 * mu, Color(1.0, 0.84, 0.44, 0.15 + cpl * 0.07))
        var flutter := 1.0 + (0.045 * sin(elapsed * 4.2 + base2.x * 0.03) if str(it["spr"]).begins_with("army_flag") else 0.0)
        KhiyarAssets.draw_sprite(self, str(it["spr"]), base2 + Vector2(0.0, 8.0 * mu - float(it["bob"])), float(it["w"]) * flutter, _khiyar_weak, flip, Color(1.04, 1.02, 0.98, 1.0) if not str(it["spr"]).begins_with("army_flag") else Color(1.0, 0.99, 0.95, 0.98), Vector2(0.5, 1.0))


func _draw_khiyar_marches(vp: Vector2) -> void:
    # Pass 09 march column: large solid mounted commander at the head, ordered
    # squad-block ranks of each arm directly behind him (cavalry, archers,
    # infantry, spearmen, siege), army banner + rolling dust + bob.
    for m in live_marches:
        var state := str(m.get("state", "outbound"))
        var from_d: Dictionary = m.get("from", {})
        var to_d: Dictionary = m.get("to", {})
        var from_t := Vector2(float(from_d.get("x", 0)) + 0.5, float(from_d.get("y", 0)) + 0.5)
        var to_t := Vector2(float(to_d.get("x", 0)) + 0.5, float(to_d.get("y", 0)) + 0.5)
        var prog := 0.0
        if state == "at_battle":
            prog = 1.0
        else:
            var recv := float(m.get("recv_at", elapsed))
            # Frozen capture time cannot advance the 0.75s tween: snap to the
            # latest authoritative server progress so the column sits mid-route.
            var f := 1.0 if CaptureFreeze.enabled else clampf((elapsed - recv) / 0.75, 0.0, 1.0)
            var prev_p := float(m.get("prev", 0))
            var targ_p: int = int(m.get("target", 0))
            var cur := lerpf(prev_p, float(targ_p), f)
            m["current"] = cur
            prog = cur / 1000.0
        if state == "at_battle":
            continue
        var p := from_t.lerp(to_t, clampf(prog, 0.0, 1.0))
        var center := _tile_center_screen(p.x, p.y)
        if center.x < -280.0 or center.y < -280.0 or center.x > vp.x + 280.0 or center.y > vp.y + 280.0:
            continue
        var dir_s := _tile_center_screen(to_t.x, to_t.y) - _tile_center_screen(from_t.x, from_t.y)
        if dir_s.length() < 0.01:
            dir_s = Vector2(1, 0)
        var dir := dir_s.normalized()
        var side := Vector2(-dir.y, dir.x)
        var flip := dir.x < 0.0
        var mu := clampf(zoom, 1.0, 1.40)
        var troops: Dictionary = m.get("troops", {})
        var cid = m.get("commander", null)
        # Pass 13: ordered march column (commander_front_column + march_column_ordered
        # + per-arm ordered blocks + army flag + light dust) replaces the crowded
        # pass-12 stack; the old path stays only as the fallback.
        var blocks13 := _khiyar_march_blocks(troops)
        if not blocks13.is_empty():
            _draw_khiyar_march_ordered(center, dir, side, dir.x > 0.0, mu, blocks13, str(player_city_info.get("alliance_tag", "")))
            continue
        # ordered rows by arm (cavalry, archers, infantry, spearmen, siege)
        var rows := _khiyar_troop_rows(troops)
        var order := ["cavalry", "archer", "infantry", "spearmen", "catapult", "siege_tower"]
        var ordered: Array = []
        for o in order:
            for r in rows:
                if str(r[0]) == o:
                    ordered.append(r)
        var n_rows := ordered.size()
        # Pass 10: a packed marching column along the march axis — cavalry at
        # the head, archers next, then infantry, spearmen and siege last — so the
        # ordered rows read at any heading and zoom (no blotchy lateral mass).
        # A two-squad arm staggers slightly sideways so both blocks stay visible,
        # and every arm carries its own tint (cavalry warm, archers cool, siege
        # bronze). The mounted commander rides at the head of the column.
        var col_items: Array = []
        var cursor := 70.0
        var rear := 70.0
        for r_i in n_rows:
            var kind := str(ordered[r_i][0])
            var n := int(ordered[r_i][1])
            var block_spr := _khiyar_squad_sprite(kind, true, false)
            var arm_tint := Color(1.06, 1.02, 0.95, 1.0)
            if kind == "archer":
                arm_tint = Color(1.0, 1.05, 1.02, 1.0)
            elif kind == "catapult" or kind == "siege_tower":
                arm_tint = Color(1.08, 0.98, 0.86, 1.0)
            if block_spr != "":
                var bwu := _khiyar_battle_squad_w(kind, true) * 0.72
                var bw := bwu * mu
                for k in n:
                    var dist := cursor
                    rear = maxf(rear, dist)
                    var lat := (float(k) - float(n - 1) * 0.5) * bwu * 0.34
                    var base := center + dir * (-dist * mu) + side * (lat * mu)
                    var phase := float(r_i) * 0.9 + float(k) * 0.6
                    var bob := absf(sin(elapsed * 8.2 + phase)) * 2.4 * mu * (0.8 + 0.2 * float(k))
                    col_items.append({"y": base.y, "base": base, "spr": block_spr, "w": bw,
                        "tint": arm_tint, "bob": bob, "cmd": false})
                    cursor += bwu * 0.92
                cursor += bwu * 0.38
            else:
                var wu := _khiyar_unit_width(kind) * 0.90
                var w := wu * mu
                for k in n:
                    var dist2 := cursor
                    rear = maxf(rear, dist2)
                    var lat2 := (float(k) - float(n - 1) * 0.5) * wu * 0.42
                    var base2 := center + dir * (-dist2 * mu) + side * (lat2 * mu)
                    var phase2 := float(r_i) * 0.9 + float(k) * 0.6
                    var bob2 := absf(sin(elapsed * 8.2 + phase2)) * 2.4 * mu
                    var spr := _khiyar_unit_frame(kind, "march", float(k) * 1.37 + phase2, k == 1)
                    col_items.append({"y": base2.y, "base": base2, "spr": spr, "w": w,
                        "tint": arm_tint, "bob": bob2, "cmd": false})
                    cursor += wu * 0.74
                cursor += wu * 0.20
        rear += 56.0
        # the column claims its whole screen box so city name plates move aside
        _cover_rects.append(Rect2(center.x - (rear + 96.0) * mu, center.y - (rear + 96.0) * mu, (rear + 96.0) * 2.0 * mu, (rear + 96.0) * 2.0 * mu))
        # soft trampled trail under the whole column (light dust, never a dark blob)
        _bsp("scorch", center - dir * (rear * 0.46 * mu) + Vector2(0, 12.0 * mu), (rear * 1.35 + 140.0) * mu, Color(0.52, 0.46, 0.36, 0.26))
        var front := center + dir * (44.0 * mu)
        var cmd_bob := absf(sin(elapsed * 6.4)) * 2.8 * mu
        # Pass 12: opaque mounted commander from the delivered pack —
        # `commander_solid_crimson` for the Lions and `commander_solid_turquoise`
        # for the Eagles; the older commander_march_* riders stay a fallback.
        var cmd_full := false
        if cid != null:
            var ptag := str(player_city_info.get("alliance_tag", ""))
            var solid_spr := "commander_solid_turquoise" if ptag == "Eagles" else "commander_solid_crimson"
            var cspr := solid_spr if KhiyarAssets.has_atlas_sprite(solid_spr, _khiyar_weak) else KhiyarAssets.commander_march_name(_khiyar_cmd_template(cid))
            cmd_full = cspr == solid_spr
            col_items.append({"y": front.y + 12.0 * mu, "base": front, "spr": cspr,
                "w": (140.0 if cmd_full else 112.0) * mu, "flip": (dir.x > 0.0) if cmd_full else flip,
                "tint": Color(1.06, 1.04, 1.0, 1.0), "bob": cmd_bob, "cmd": true})
        else:
            col_items.append({"y": front.y + 10.0 * mu, "base": front, "spr": _khiyar_unit_frame("infantry", "march", 0.0),
                "w": 88.0 * mu, "flip": flip, "tint": Color(1, 1, 1, 1), "bob": cmd_bob * 0.6, "cmd": false})
        col_items.sort_custom(func(a, b2): return float(a["y"]) < float(b2["y"]))
        # rolling light dust behind the last rank + army banner just ahead of the head
        for i in 5:
            var ph := fposmod(elapsed * 1.15 + float(i) * 0.21, 1.0)
            var dpos := center - dir * ((rear + 10.0 + ph * 56.0) * mu) + side * sin(float(i) * 2.1 + elapsed * 1.6) * 16.0 * mu
            KhiyarAssets.draw_sprite(self, "fx_march_dust_light", dpos + Vector2(0, 4.0 * mu), (38.0 + ph * 28.0) * mu, _khiyar_weak, false, Color(1.0, 0.96, 0.86, (1.0 - ph) * 0.30), Vector2(0.5, 0.5))
        # the full pass-10 commander sprites carry their own banner; for the
        # solid riders keep the separate crimson banner beside the head.
        if not cmd_full:
            var flutter := 1.0 + 0.05 * sin(elapsed * 4.4)
            KhiyarAssets.draw_sprite(self, "army_banner_crimson", front + dir * (12.0 * mu) + side * (-34.0 * mu) + Vector2(0, -38.0 * mu), 62.0 * mu * flutter, _khiyar_weak, flip, Color(1, 1, 1, 1), Vector2(0.5, 1.0))
        var cpl := 0.5 + 0.5 * sin(elapsed * 4.0)
        for it in col_items:
            var base3: Vector2 = it["base"]
            if bool(it["cmd"]):
                _bsp("glow", base3 + Vector2(0, -26.0 * mu), 132.0 * mu, Color(1.0, 0.82, 0.40, 0.16 + cpl * 0.08))
                _bsp("ring_gold", base3 + Vector2(0, 4.0 * mu), 84.0 * mu, Color(1.0, 0.86, 0.54, 0.40 + cpl * 0.16))
            var it_flip: bool = bool(it.get("flip", flip))
            KhiyarAssets.draw_sprite(self, str(it["spr"]), base3 + Vector2(0, (12.0 if bool(it["cmd"]) else 6.0) * mu - float(it["bob"])), float(it["w"]), _khiyar_weak, it_flip, it["tint"], Vector2(0.5, 1.0))


func _khiyar_barb_frame(kind: String, phase: float) -> String:
    # Khiyar warband frames (pass 02 + pass 05 `barbarian_cavalry` / `spearmen_charge`).
    if kind == "catapult" or kind == "siege_tower":
        return "barbarian_ram"
    if kind == "archer":
        return "barbarian_archers"
    if kind == "spearmen":
        return "barbarian_spearmen"
    if kind == "cavalry":
        if KhiyarAssets.has_atlas_sprite("barbarian_cavalry", _khiyar_weak):
            return "barbarian_cavalry"
        return "barbarian_run" if fposmod(elapsed + phase * 0.21, 0.62) < 0.32 else "barbarian_idle"
    var strike := fposmod(elapsed + phase * 0.19, 0.55) < 0.24
    return "barbarian_attack" if strike else "barbarian_idle"


func _khiyar_squad_sprite(kind: String, royal: bool, second: bool) -> String:
    # Pass 12: the delivered ordered columns (`column_*_ordered`) give the
    # dense, facing, type-readable rank blocks (cavalry / archers / infantry).
    # Pass 08 `squad_*` blocks stay as the fallback when the pack is absent.
    var ordered := ""
    match kind:
        "cavalry":
            ordered = "column_cavalry_ordered"
        "archer":
            ordered = "column_archers_ordered"
        "infantry", "spearmen":
            ordered = "column_infantry_ordered"
    if ordered != "" and KhiyarAssets.has_atlas_sprite(ordered, _khiyar_weak):
        return ordered
    # Pass 08 pack (AGENT-SIGNAL v7): dense multi-soldier squad blocks. Every
    # rank is one solid block of soldiers (no scattered singles). Falls back to
    # "" when the pack is not built so the caller keeps the unit_* path.
    var spr := ""
    if royal:
        match kind:
            "cavalry":
                spr = "squad_cavalry"
            "archer":
                spr = "squad_archers"
            "infantry":
                spr = "squad_royal_guard" if second else "squad_infantry"
            "spearmen":
                spr = "squad_spearmen"
            _:
                spr = "squad_siege"
    else:
        match kind:
            "cavalry":
                spr = "squad_barbarian_cavalry"
            "archer":
                spr = "squad_barbarian_archers"
            "spearmen":
                spr = "squad_barbarian_spearmen"
            "catapult", "siege_tower":
                spr = "barbarian_ram"
            _:
                spr = "squad_barbarians"
    if spr != "" and KhiyarAssets.has_atlas_sprite(spr, _khiyar_weak):
        return spr
    return ""


func _khiyar_battle_squad_w(kind: String, royal: bool) -> float:
    # Pass 09: one distinct squad block per arm; sized so every rank reads at a
    # glance and rows keep real vertical spacing (no overlapping masses).
    match kind:
        "cavalry":
            return 142.0 if royal else 138.0
        "catapult", "siege_tower":
            return 150.0 if royal else 144.0
        "archer":
            return 140.0
        "spearmen":
            return 134.0 if royal else 132.0
        "infantry":
            return 146.0
        _:
            return 144.0


const BTL_ROW_STEP := 90.0
const BTL_GAP := 118.0
const BTL_SIDE_SHIFT := 10.0
const BTL_LAT_STEP := 0.86


func _khiyar_battle_ranks(troops: Dictionary) -> Array:
    # Pass 10: two dense facing armies. Every arm is a depth row of two (or
    # three) squad blocks standing abreast, so the army reads as a solid block
    # of interlocking squads instead of loose separate columns: front melee
    # line (shield infantry + spear wall side by side), then cavalry, archers
    # and the siege engines.
    var inf := int(troops.get("infantry", 0))
    var arc := int(troops.get("archer", 0))
    var cav := int(troops.get("cavalry", 0))
    var sge := int(troops.get("siege", 0))
    var out: Array = []
    var melee: Array = []
    if inf > 0:
        melee.append(["infantry", 2 + int(inf >= 100)])
    if inf >= 20:
        melee.append(["spearmen", 2])
    if not melee.is_empty():
        out.append(melee)
    if cav > 0:
        out.append([["cavalry", 2]])
    if arc > 0:
        out.append([["archer", 2]])
    if sge > 0:
        out.append([["catapult", 1 + int(sge >= 30)]])
    if out.is_empty():
        out.append([["infantry", 2]])
    return out


func _khiyar_battle_rank_width(rank: Array, royal: bool) -> float:
    # total unit width of one rank (blocks stand side by side with BTL_LAT_STEP
    # in `_khiyar_battle_items`; must match the real layout so extents never clip)
    var w := 0.0
    for ent in rank:
        var wu := _khiyar_battle_squad_w(str(ent[0]), royal)
        w += wu * (1.0 + BTL_LAT_STEP * float(int(ent[1]) - 1))
    return w


func _khiyar_battle_extent(troops: Dictionary, royal: bool) -> Array:
    # Unit-space extents of one army block (half width, above base, below base)
    # so `_draw_khiyar_battles` can scale the clash as large as the HUD allows.
    var ranks := _khiyar_battle_ranks(troops)
    var n := ranks.size()
    var gap_half := BTL_GAP * 0.5
    var max_half := gap_half + 96.0
    var tallest := 150.0
    for r_i in n:
        var rw := _khiyar_battle_rank_width(ranks[r_i], royal)
        for ent in ranks[r_i]:
            var wu := _khiyar_battle_squad_w(str(ent[0]), royal)
            tallest = maxf(tallest, wu * 1.10)
        max_half = maxf(max_half, gap_half + rw + float(r_i) * BTL_SIDE_SHIFT)
    var half_span := float(maxi(0, n - 1)) * BTL_ROW_STEP * 0.5
    # bottom extent includes the mounted commander / chief standing ahead of
    # the front line (front_y + 46) so his feet never sink under the HUD bar.
    return [max_half, half_span + tallest + 20.0, half_span + 58.0]


func _khiyar_battle_items(items: Array, center: Vector2, bu: float, royal: bool, troops: Dictionary, cid, tag: String) -> void:
    # Pass 09: four clearly separated ranks. Each rank lays its arm squads side
    # by side along the line (infantry + spearmen share the front melee rank);
    # ranks step up 112 units with a small outward offset so every band reads
    # apart. The mounted commander / barbarian chief stands proud in front of
    # his own line, low and close to the gap.
    var tint := Color(1.10, 1.06, 1.00, 1.0) if royal else Color(1.16, 1.08, 0.98, 1.0)
    var side := -1.0 if royal else 1.0
    var ranks := _khiyar_battle_ranks(troops)
    var n_ranks := ranks.size()
    var gap_half := BTL_GAP * 0.5
    var max_rw := 0.0
    for rk in ranks:
        max_rw = maxf(max_rw, _khiyar_battle_rank_width(rk, royal))
    for r_i in n_ranks:
        var rank: Array = ranks[r_i]
        var row_y := (float(n_ranks - 1) * 0.5 - float(r_i)) * BTL_ROW_STEP
        # every rank is centred on the same army axis, so the formation reads
        # as a symmetric block (wide melee line in front, narrower rear ranks)
        var sx := gap_half + max_rw * 0.5 + float(r_i) * BTL_SIDE_SHIFT - _khiyar_battle_rank_width(rank, royal) * 0.5
        for ent in rank:
            var kind := str(ent[0])
            var n := int(ent[1])
            var wu := _khiyar_battle_squad_w(kind, royal)
            var w := wu * bu
            for k in n:
                var second := k == 1
                var phase := float(r_i) * 0.7 + float(k) * 1.31 + (0.0 if royal else 1.7)
                var spr := _khiyar_squad_sprite(kind, royal, second)
                if spr == "":
                    var unit := _khiyar_battle_unit(kind, second)
                    if unit != "":
                        spr = unit
                    elif royal:
                        spr = _khiyar_unit_frame(kind, "battle", phase)
                    else:
                        spr = _khiyar_barb_frame(kind, phase)
                var base := center + Vector2(side * (sx + wu * 0.5) * bu, row_y * bu)
                items.append({
                    "y": base.y, "base": base, "spr": spr,
                    "w": w, "flip": false, "tint": tint, "bob": phase, "cmd": false, "row": r_i, "side": tag,
                })
                sx += wu * BTL_LAT_STEP
    var front_y := (float(n_ranks - 1) * 0.5) * BTL_ROW_STEP
    var cmd_x := gap_half * 0.86
    if royal:
        var cmd_base := center + Vector2(side * cmd_x * bu, (front_y + 46.0) * bu)
        var tmpl := _khiyar_cmd_template(cid) if cid != null else "ardeshir"
        # Pass 13: Khiyar's bright mounted commander marker (golden crown marker
        # above his head) leads the royal line, large and unmistakable; the
        # pass-10/12 riders stay the fallback. Mirrored so he faces the enemy.
        if KhiyarAssets.has_atlas_sprite("commander_marker_bright", _khiyar_weak):
            items.append({
                "y": cmd_base.y + 3.0, "base": cmd_base, "spr": "commander_marker_bright",
                "w": 156.0 * bu, "flip": true, "tint": Color(1.06, 1.03, 0.98, 1.0), "bob": 0.0, "cmd": true, "royal": true, "cid": cid, "row": -1, "side": tag,
            })
        else:
            var mname := KhiyarAssets.commander_march_name(tmpl)
            var is_full := mname.begins_with("commander_march_full_")
            var cmd_spr := mname if KhiyarAssets.has_atlas_sprite(mname, _khiyar_weak) else ("unit_commander" if KhiyarAssets.has_atlas_sprite("unit_commander", _khiyar_weak) else mname)
            items.append({
                "y": cmd_base.y + 3.0, "base": cmd_base, "spr": cmd_spr,
                "w": (168.0 if is_full else 136.0) * bu, "flip": is_full, "tint": Color(1.08, 1.04, 1.0, 1.0), "bob": 0.0, "cmd": true, "royal": true, "cid": cid, "row": -1, "side": tag,
            })
        # Pass 13: the delivered selection ring marks the royal vanguard unit
        # standing at the front of the melee line.
        if KhiyarAssets.has_atlas_sprite("selection_ring_small", _khiyar_weak):
            var van_base := center + Vector2(side * (gap_half * 0.55) * bu, (front_y + 24.0) * bu)
            items.append({
                "y": van_base.y, "base": van_base, "spr": "selection_ring_small",
                "w": 96.0 * bu, "flip": false, "tint": Color(1.04, 1.02, 0.98, 1.0), "bob": 2.2, "cmd": false, "row": -1, "side": tag,
            })
    else:
        var chief_base := center + Vector2(side * cmd_x * bu, (front_y + 40.0) * bu)
        var chief_spr := "unit_barbarian_chief" if KhiyarAssets.has_atlas_sprite("unit_barbarian_chief", _khiyar_weak) else ("barbarian_chief" if KhiyarAssets.has_atlas_sprite("barbarian_chief", _khiyar_weak) else "commander_march_3")
        items.append({
            "y": chief_base.y, "base": chief_base,
            "spr": chief_spr,
            "w": 124.0 * bu, "flip": false, "tint": Color(1.18, 1.10, 1.0, 1.0), "bob": 0.5, "cmd": true, "royal": false, "cid": null, "row": -1, "side": tag,
        })


func _battle_hp_bar(pos: Vector2, w: float, h: float, frac: float, fill: Color, royal: bool = true) -> void:
    # Pass 13: the giant pass-10 bars are retired. Khiyar's `hp_bar_small_green`
    # / `hp_bar_small_red` carry the small stone-framed bar at the top of their
    # unit sheet; the bar region is cropped from the atlas sprite and the
    # authoritative fraction is drawn by masking the missing part with a dark
    # seat — small, attached right over the army.
    var spr := "hp_bar_small_green" if royal else "hp_bar_small_red"
    if KhiyarAssets.has_atlas_sprite(spr, _khiyar_weak):
        var tex := KhiyarAssets.atlas_tex(_khiyar_weak)
        var reg := KhiyarAssets.region_exact(spr, _khiyar_weak)
        var bx0 := 0.605 if royal else 0.4504
        var bx1 := 0.800 if royal else 0.6176
        var by0 := 0.1519 if royal else 0.1486
        var by1 := 0.1754 if royal else 0.1721
        var src := Rect2(reg.position.x + reg.size.x * bx0, reg.position.y + reg.size.y * by0,
            reg.size.x * (bx1 - bx0), reg.size.y * (by1 - by0))
        draw_texture_rect_region(tex, Rect2(pos, Vector2(w, h)), src, Color(1.0, 1.0, 1.0, 0.98))
        var cf := clampf(frac, 0.0, 1.0)
        var inner_x0 := pos.x + w * 0.085
        var inner_x1 := pos.x + w * 0.915
        var inner_y0 := pos.y + h * 0.24
        var inner_y1 := pos.y + h * 0.80
        if cf < 0.995:
            var cut := inner_x0 + (inner_x1 - inner_x0) * cf
            draw_rect(Rect2(cut, inner_y0, inner_x1 - cut, inner_y1 - inner_y0), Color(0.035, 0.035, 0.045, 0.78), true)
        if cf > 0.005:
            draw_rect(Rect2(inner_x0, inner_y0, maxf(1.0, (inner_x1 - inner_x0) * cf), (inner_y1 - inner_y0) * 0.34), Color(1, 1, 1, 0.14), true)
        return
    draw_rect(Rect2(pos.x - 2.0, pos.y - 2.0, w + 4.0, h + 4.0), Color(0.05, 0.04, 0.03, 0.78), true)
    draw_rect(Rect2(pos.x, pos.y, w, h), Color(0.13, 0.10, 0.08, 0.94), true)
    var fw := maxf(0.0, (w - 2.0) * clampf(frac, 0.0, 1.0))
    if fw > 0.5:
        draw_rect(Rect2(pos.x + 1.0, pos.y + 1.0, fw, h - 2.0), fill, true)
        draw_rect(Rect2(pos.x + 1.0, pos.y + 1.0, fw, maxf(1.5, (h - 2.0) * 0.42)), Color(1, 1, 1, 0.16), true)
    draw_rect(Rect2(pos.x - 2.0, pos.y - 2.0, w + 4.0, h + 4.0), Color(0.88, 0.72, 0.36, 0.9), false, 1.4)


func _khiyar_battle_frame(b: Dictionary, vp: Vector2) -> Dictionary:
    # Shared framing math: scale the whole clash as large as the HUD margins
    # allow and keep it inside the play area (used before features are drawn so
    # nearby scenery can recede, and by the battle renderer itself).
    var cx := float(b.get("x", 0)) + 0.5
    var cy := float(b.get("y", 0)) + 0.5
    # The clash sits just in front of the tile feature and half a tile to the
    # right so both armies stand on open ground (battle camera framing).
    var center := _tile_center_screen(cx, cy) + Vector2(84.0, 54.0) * zoom
    var atk_troops: Dictionary = b.get("attacker", {})
    var def_troops: Dictionary = b.get("defender", {})
    var atk_ext := _khiyar_battle_extent(atk_troops, true)
    var def_ext := _khiyar_battle_extent(def_troops, false)
    # Pass 09 v4: each side sized to its own real rank width (w_l / w_r) so the
    # battlefield plate hugs both armies instead of leaving an empty slab beside
    # the narrower warband; both clamps and the scale fit the true sum.
    var left_unit := float(atk_ext[0])
    var right_unit := float(def_ext[0])
    var top_unit := maxf(float(atk_ext[1]), float(def_ext[1]))
    var bot_unit := maxf(float(atk_ext[2]), float(def_ext[2]))
    # Pass 10: keep the clash clear of the top HUD (96 px), the bottom HUD
    # (126 px) and the minimap column on the right (216 px), and reserve the
    # headroom for the delivered hp bar frames + large skill pips.
    var av_w := maxf(120.0, vp.x - 230.0)
    var av_h := maxf(120.0, vp.y - 126.0 - 96.0)
    var bu := clampf(zoom, 1.05, 2.2)
    bu = minf(bu, av_h / maxf(1.0, top_unit + bot_unit))
    bu = minf(bu, av_w / maxf(1.0, left_unit + right_unit))
    # Pass 13: small attached HP bars (hp_bar_small_green/red are ~6:1) and
    # compact skill pips instead of the giant detached pass-10 bars.
    var bar_w := clampf(minf(left_unit, right_unit) * bu * 0.34, 88.0, 116.0)
    var bar_h := bar_w * 0.165
    var pip_sz := clampf(bar_h * 1.15, 14.0, 22.0)
    var head_h := bar_h + pip_sz + 14.0
    bu = minf(bu, maxf(0.30, (av_h - head_h) / maxf(1.0, top_unit + bot_unit)))
    var w_l := left_unit * bu
    var w_r := right_unit * bu
    var half_w := maxf(w_l, w_r)
    var top_ext := top_unit * bu
    var bot_ext := bot_unit * bu
    var g_half := BTL_GAP * 0.5 * bu
    bar_w = clampf(minf(w_l, w_r) * 0.34, 88.0, 116.0)
    bar_h = bar_w * 0.165
    pip_sz = clampf(bar_h * 1.15, 14.0, 22.0)
    head_h = bar_h + pip_sz + 14.0
    center.x = clampf(center.x, 14.0 + w_l, maxf(14.0 + w_l, vp.x - 216.0 - w_r))
    center.y = clampf(center.y, 96.0 + head_h + top_ext, maxf(96.0 + head_h + top_ext, vp.y - 126.0 - bot_ext))
    return {
        "center": center, "bu": bu, "half_w": half_w, "w_l": w_l, "w_r": w_r,
        "top_ext": top_ext, "bot_ext": bot_ext, "body_h": (top_unit + bot_unit) * bu,
        "bar_w": bar_w, "bar_h": bar_h, "pip_sz": pip_sz, "g_half": g_half,
    }


func _khiyar_battle_cover(b: Dictionary, vp: Vector2) -> Rect2:
    var fr := _khiyar_battle_frame(b, vp)
    var center: Vector2 = fr["center"]
    var w_l: float = fr["w_l"]
    var w_r: float = fr["w_r"]
    var top_ext: float = fr["top_ext"]
    var body_h: float = fr["body_h"]
    var bar_h: float = fr["bar_h"]
    var pip_sz: float = fr["pip_sz"]
    # Covers the ranks, the commanders and the health bars / skill state above.
    var head := bar_h + pip_sz + 44.0
    return Rect2(center.x - w_l - 26.0, center.y - top_ext - head, w_l + w_r + 52.0, body_h + head + 64.0)


func _under_cover(pos: Vector2) -> bool:
    for cr in _cover_rects:
        if cr is Rect2 and cr.has_point(pos):
            return true
    return false


func _under_cover_near(pos: Vector2, margin: float) -> bool:
    for cr in _cover_rects:
        if cr is Rect2 and cr.grow(margin).has_point(pos):
            return true
    return false


func _round_rect_poly(r: Rect2, rad: float, col: Color, seg: int = 4) -> void:
    # Filled rounded rectangle (organic battlefield field / soft panels).
    if r.size.x <= 0.0 or r.size.y <= 0.0:
        return
    var rr := minf(rad, minf(r.size.x, r.size.y) * 0.5)
    var pts := PackedVector2Array()
    var corners := [
        [Vector2(r.end.x - rr, r.position.y + rr), -PI * 0.5],
        [Vector2(r.end.x - rr, r.end.y - rr), 0.0],
        [Vector2(r.position.x + rr, r.end.y - rr), PI * 0.5],
        [Vector2(r.position.x + rr, r.position.y + rr), PI],
    ]
    for c in corners:
        var cpos: Vector2 = c[0]
        var a0: float = c[1]
        for i in seg + 1:
            var a := a0 + (PI * 0.5) * float(i) / float(seg)
            pts.append(cpos + Vector2(cos(a), sin(a)) * rr)
    draw_colored_polygon(pts, col)


func _draw_khiyar_battles(vp: Vector2) -> void:
    for b in live_battles:
        if not b is Dictionary:
            continue
        var fr := _khiyar_battle_frame(b, vp)
        var center: Vector2 = fr["center"]
        if center.x < -420.0 or center.y < -420.0 or center.x > vp.x + 420.0 or center.y > vp.y + 420.0:
            continue
        var bu: float = fr["bu"]
        var w_l: float = fr["w_l"]
        var w_r: float = fr["w_r"]
        var top_ext: float = fr["top_ext"]
        var bot_ext: float = fr["bot_ext"]
        var body_h: float = fr["body_h"]
        var round_n := int(b.get("round", 0))
        var skill_on := bool(b.get("skill_round", false)) or (round_n > 0 and round_n % 3 == 0)
        var atk_troops: Dictionary = b.get("attacker", {})
        var def_troops: Dictionary = b.get("defender", {})
        var cid = b.get("commander", null)
        var pulse := 0.5 + 0.5 * sin(elapsed * 6.5)
        # --- Pass 12: light transparent smoke / dust ONLY. The pass-10 dark
        # burnt-earth slab, soot mottling and ember flecks are gone: soft
        # `fx_smoke_light` veils and a ring of `fx_march_dust_light` puffs carry
        # the clash at low alpha so the living map ground shows through (no
        # dark tangled mass, no pale empty plane).
        var span := w_l + w_r
        var mid_x := center.x + (w_r - w_l) * 0.5
        for si in 3:
            var sph := fposmod(elapsed * 0.23 + float(si) * 0.31, 1.0)
            var sx0 := center.x + span * (-0.24 + 0.24 * float(si)) + sin(elapsed * 0.7 + float(si) * 1.7) * 16.0 * bu
            var sy0 := center.y - (top_ext - bot_ext) * 0.10 + cos(float(si) * 2.3 + elapsed * 0.5) * 18.0 * bu - sph * 12.0 * bu
            KhiyarAssets.draw_sprite(self, "fx_smoke_light", Vector2(sx0, sy0), maxf(w_l, w_r) * (1.55 + 0.14 * sph) * bu, _khiyar_weak, si == 1, Color(1.0, 0.98, 0.92, 0.20 + 0.08 * (1.0 - sph)), Vector2(0.5, 0.5))
        # soft warm light pooling on the field centre (radial glows, no hard edges)
        for gi in 3:
            var gx := center.x + span * (-0.24 + 0.24 * float(gi))
            _bsp("glow", Vector2(gx, center.y - (top_ext - bot_ext) * 0.12), maxf(w_l, w_r) * 1.25, Color(0.46, 0.36, 0.22, 0.14))
        # light dust patches along the field rim (atlas-batched with the banners
        # and armies) — never a dark mass, never a pale page.
        for pi in 9:
            var pph := fposmod(elapsed * 0.18 + float(pi) * 0.137, 1.0)
            var ppx := center.x - w_l + span * (0.5 + 0.40 * sin(float(pi) * 2.37 + float(pi) * 1.13))
            var ppy := center.y + (cos(float(pi) * 1.71 + float(pi) * 0.61) * 0.36 - 0.04) * (top_ext + bot_ext)
            var pcol := Color(1.0, 0.96, 0.88, 0.15) if pi % 2 == 0 else Color(1.0, 0.95, 0.84, 0.11)
            KhiyarAssets.draw_sprite(self, "fx_march_dust_light", Vector2(ppx, ppy), (120.0 + 36.0 * sin(float(pi) + pph * 0.4)) * bu, _khiyar_weak, false, pcol, Vector2(0.5, 0.5))
        # --- back FX (behind the ranks, never covering soldiers) --------------
        # Pass 13: tall bright army flags (army_flag_crimson / _turquoise) flank
        # the clash; the older banners stay the fallback.
        var flag_l := "army_flag_crimson" if KhiyarAssets.has_atlas_sprite("army_flag_crimson", _khiyar_weak) else "army_banner_crimson"
        var flag_r := "army_flag_turquoise" if KhiyarAssets.has_atlas_sprite("army_flag_turquoise", _khiyar_weak) else "army_banner_turquoise"
        var flag_lw := 72.0 * bu if flag_l.begins_with("army_flag") else 92.0 * bu
        var flag_rw := 72.0 * bu if flag_r.begins_with("army_flag") else 88.0 * bu
        var fl_l := 1.0 + 0.035 * sin(elapsed * 3.4)
        KhiyarAssets.draw_sprite(self, flag_l, center + Vector2(-w_l * 0.99, 6.0 * bu), flag_lw * fl_l, _khiyar_weak, false, Color(1.0, 0.99, 0.95, 0.98), Vector2(0.5, 1.0))
        KhiyarAssets.draw_sprite(self, flag_r, center + Vector2(w_r * 0.99, 6.0 * bu), flag_rw * fl_l, _khiyar_weak, true, Color(1.0, 0.99, 0.95, 0.98), Vector2(0.5, 1.0))
        # pass 11 liveliness: the war drum and command trumpet flank the clash.
        if KhiyarAssets.has_atlas_sprite("war_drum", _khiyar_weak):
            var dbeat := 0.5 + 0.5 * sin(elapsed * 6.5)
            KhiyarAssets.draw_sprite(self, "war_drum", center + Vector2(-w_l * 0.98, -body_h * 0.14), 50.0 * bu * (1.0 + 0.05 * dbeat), _khiyar_weak, false, Color(1.0, 0.95, 0.88, 0.94), Vector2(0.5, 1.0))
            KhiyarAssets.draw_sprite(self, "command_trumpet", center + Vector2(w_r * 0.98, -body_h * 0.16 + sin(elapsed * 2.3) * 2.0 * bu), 48.0 * bu, _khiyar_weak, false, Color(1.0, 0.97, 0.90, 0.94), Vector2(0.5, 1.0))
        if KhiyarAssets.has_atlas_sprite("fx_smoke_fire", _khiyar_weak):
            var sf_flick := 0.78 + 0.22 * sin(elapsed * 4.6 + 1.1)
            KhiyarAssets.draw_sprite(self, "fx_smoke_fire", center + Vector2(w_r * 0.62, -top_ext * 0.82), 74.0 * bu, _khiyar_weak, true, Color(1.0, 0.94, 0.84, 0.20 * sf_flick), Vector2(0.5, 1.0))
        if round_n % 2 == 1 and KhiyarAssets.has_atlas_sprite("fx_banner_break", _khiyar_weak):
            var bb := 0.55 + 0.45 * sin(elapsed * 3.4 + 0.6)
            KhiyarAssets.draw_sprite(self, "fx_banner_break", center + Vector2(-w_l * 0.62, -top_ext * 0.66), 66.0 * bu, _khiyar_weak, false, Color(1.0, 0.92, 0.82, 0.24 + 0.14 * bb), Vector2(0.5, 1.0))
        # drifting light dust only along the outer rim — never over the ranks
        for i in 6:
            var ph := fposmod(elapsed * 0.5 + float(i) * 0.16, 1.0)
            var ang := float(i) * 1.05 + 0.4
            var dp := Vector2(mid_x + cos(ang) * (span * 0.49 + 26.0 * bu), center.y + sin(ang) * (body_h * 0.42 + 18.0 * bu) - ph * 10.0 * bu)
            KhiyarAssets.draw_sprite(self, "fx_march_dust_light", dp, (44.0 + ph * 28.0) * bu, _khiyar_weak, false, Color(1.0, 0.96, 0.86, (1.0 - ph) * 0.24), Vector2(0.5, 0.5))
        # --- the two armies (sorted back to front) ----------------------------
        var g_half: float = fr["g_half"]
        var arm_drop := 18.0 * bu
        KhiyarAssets.draw_sprite(self, "fx_march_dust_light", Vector2(center.x - (w_l + g_half) * 0.5, center.y + arm_drop), maxf(64.0, (w_l - g_half) * 1.20), _khiyar_weak, false, Color(1.0, 0.92, 0.80, 0.14), Vector2(0.5, 0.5))
        KhiyarAssets.draw_sprite(self, "fx_march_dust_light", Vector2(center.x + (w_r + g_half) * 0.5, center.y + arm_drop), maxf(64.0, (w_r - g_half) * 1.20), _khiyar_weak, false, Color(1.0, 0.92, 0.80, 0.14), Vector2(0.5, 0.5))
        var items: Array = []
        _khiyar_battle_items(items, center, bu, true, atk_troops, cid, "atk")
        _khiyar_battle_items(items, center, bu, false, def_troops, null, "def")
        items.sort_custom(func(a, b2): return float(a["y"]) < float(b2["y"]))
        # Pass 13: track the true top of each army's drawn ranks so its small HP
        # bar sits right above its own soldiers (attached), never floating at
        # the frame top.
        var atk_top_y := center.y
        var def_top_y := center.y
        for it in items:
            var base: Vector2 = it["base"]
            var is_cmd: bool = bool(it["cmd"])
            var bob := absf(sin(elapsed * 8.6 + float(it["bob"]))) * (2.8 if is_cmd else 2.0) * bu
            if is_cmd:
                var g_alpha := 0.20 if bool(it.get("royal", false)) else 0.16
                _bsp("glow", base + Vector2(0, -30.0 * bu), 124.0 * bu, Color(0.98, 0.72, 0.30, g_alpha + pulse * 0.05))
                # Royal selection ring only: the barbarian chief gets no ring.
                if bool(it.get("royal", false)):
                    _bsp("ring_gold", base + Vector2(0, 4.0 * bu), 84.0 * bu, Color(1.0, 0.86, 0.54, 0.42 + pulse * 0.16))
            else:
                var fph := fposmod(elapsed * 1.1 + float(it["bob"]) * 0.37, 1.0)
                _bsp("dust", base + Vector2(-14.0 * bu, 4.0 * bu), (44.0 + fph * 26.0) * bu, Color(0.78, 0.68, 0.52, (1.0 - fph) * 0.12))
            var ispr := str(it["spr"])
            var isw: float = float(it["w"])
            KhiyarAssets.draw_sprite(self, ispr, base + Vector2(0, 4.0 * bu - bob), isw, _khiyar_weak, bool(it["flip"]), it["tint"], Vector2(0.5, 1.0))
            var nsz := KhiyarAssets.natural_size(ispr, _khiyar_weak)
            var ish := isw * (nsz.y / maxf(1.0, nsz.x)) if nsz.x > 0.0 else isw
            var it_top := base.y + 4.0 * bu - bob - ish
            if str(it.get("side", "atk")) == "def":
                def_top_y = minf(def_top_y, it_top)
            else:
                atk_top_y = minf(atk_top_y, it_top)
        # --- front FX: pass-12 delivered fx_sword_clash burst in the empty gap
        # between the lines (reads as a real sword strike, never a dark blob).
        for c in 2:
            var fl := 0.5 + 0.5 * sin(elapsed * 13.0 + float(c) * 1.7)
            var meet := center + Vector2((float(c) - 0.5) * 14.0, 10.0 + (float(c) - 0.5) * 28.0) * bu
            _bsp("slash", meet, (20.0 + fl * 9.0) * bu, Color(1.0, 0.94, 0.72, 0.28 + 0.16 * fl))
            _bsp("spark", meet + Vector2((float(c) - 0.5) * 10.0, -6.0) * bu, (11.0 + fl * 5.0) * bu, Color(1.0, 0.88, 0.50, 0.58 + 0.28 * fl))
            KhiyarAssets.draw_sprite(self, "fx_sword_clash", meet + Vector2(0.0, -6.0) * bu, (66.0 + fl * 30.0) * bu, _khiyar_weak, false, Color(1.0, 0.97, 0.88, 0.86 + 0.12 * fl), Vector2(0.5, 0.5))
        # volley + skill burst above the ranks (never covering soldiers)
        if int(atk_troops.get("archer", 0)) > 0:
            var vol := fposmod(elapsed * 0.5, 1.0)
            if vol < 0.82:
                var va := sin(vol / 0.82 * PI)
                var vol_spr := "fx_arrow_volley" if KhiyarAssets.has_atlas_sprite("fx_arrow_volley", _khiyar_weak) else "fx_arrow_rain"
                KhiyarAssets.draw_sprite(self, vol_spr, center + Vector2(0.0, -top_ext - (12.0 + vol * 14.0) * bu), 100.0 * bu, _khiyar_weak, false, Color(1, 1, 1, va * 0.52), Vector2(0.5, 0.5))
        if skill_on:
            var burst := 0.55 + 0.45 * sin(elapsed * 5.2)
            var fx_c := center + Vector2(0, -top_ext - 2.0 * bu - burst * 8.0 * bu)
            _bsp("glow", fx_c, (112.0 + burst * 20.0) * bu, Color(1.0, 0.78, 0.30, 0.16 + burst * 0.10))
            KhiyarAssets.draw_sprite(self, "fx_golden_lightning", fx_c, (118.0 + burst * 20.0) * bu, _khiyar_weak, false, Color(1, 1, 1, 0.44 + burst * 0.26), Vector2(0.5, 0.5))
        # --- Pass 10: HP bars (hp_bar_green / hp_bar_red) attached to each army,
        # large skill pips (skill_pip_large) and the round caption above them ----
        var bar_w: float = fr["bar_w"]
        var bar_h: float = fr["bar_h"]
        var pip_sz: float = fr["pip_sz"]
        var atk_max := maxf(1.0, float(b.get("attacker_max", 0)))
        var def_max := maxf(1.0, float(b.get("defender_max", 0)))
        var atk_cur := int(b.get("attacker_total", 0))
        var def_cur := int(b.get("defender_total", 0))
        var atk_frac := clampf(float(atk_cur) / atk_max, 0.0, 1.0)
        var def_frac := clampf(float(def_cur) / def_max, 0.0, 1.0)
        # bars sit directly over their own army (royal over the left army left,
        # warband over the right army) and stay inside the frame.
        var cov_x0 := center.x - w_l - 4.0
        var cov_x1 := center.x + w_r + 4.0
        var lcx := clampf(center.x - (w_l + g_half) * 0.5, cov_x0 + bar_w * 0.5, cov_x1 - bar_w * 0.5)
        var rcx := clampf(center.x + (w_r + g_half) * 0.5, cov_x0 + bar_w * 0.5, cov_x1 - bar_w * 0.5)
        var atk_bar_y := maxf(atk_top_y - bar_h - 16.0, 112.0 + bar_h)
        var def_bar_y := maxf(def_top_y - bar_h - 16.0, 112.0 + bar_h)
        var bar_y := minf(atk_bar_y, def_bar_y)
        var left_x := lcx - bar_w * 0.5
        var right_x := rcx - bar_w * 0.5
        _battle_hp_bar(Vector2(left_x, atk_bar_y), bar_w, bar_h, atk_frac, Color(0.86, 0.70, 0.32, 0.97), true)
        _battle_hp_bar(Vector2(right_x, def_bar_y), bar_w, bar_h, def_frac, Color(0.82, 0.28, 0.22, 0.97), false)
        var num_font := bold_font if bold_font != null else ui_font
        var num_fs := clampi(int(bar_h * 0.95), 10, 13)
        var atk_txt := "%d / %d" % [atk_cur, int(atk_max)]
        var def_txt := "%d / %d" % [def_cur, int(def_max)]
        var atk_txt_y := atk_bar_y - 3.0
        var def_txt_y := def_bar_y - 3.0
        draw_string_outline(num_font, Vector2(left_x, atk_txt_y), atk_txt, HORIZONTAL_ALIGNMENT_CENTER, bar_w, num_fs, 3, Color(0.05, 0.04, 0.03, 0.92))
        draw_string(num_font, Vector2(left_x, atk_txt_y), atk_txt, HORIZONTAL_ALIGNMENT_CENTER, bar_w, num_fs, Color(1.0, 0.98, 0.88, 1.0))
        draw_string_outline(num_font, Vector2(right_x, def_txt_y), def_txt, HORIZONTAL_ALIGNMENT_CENTER, bar_w, num_fs, 3, Color(0.05, 0.04, 0.03, 0.92))
        draw_string(num_font, Vector2(right_x, def_txt_y), def_txt, HORIZONTAL_ALIGNMENT_CENTER, bar_w, num_fs, Color(1.0, 0.96, 0.90, 1.0))
        # skill state / round pips row just above the bars; the round caption (or
        # the skill-ready pill) sits in the open gap BETWEEN the two bars so it is
        # always clear of the top HUD.
        var row_cx := 0.5 * (lcx + rcx)
        var pips_y := bar_y - 8.0 - pip_sz * 0.5
        var gap_x0 := left_x + bar_w
        var gap_x1 := right_x
        var gap_w := gap_x1 - gap_x0
        var gap_cx := 0.5 * (gap_x0 + gap_x1)
        var mid_y := bar_y + bar_h * 0.68
        if skill_on:
            var sp := 0.6 + 0.4 * sin(elapsed * 7.0)
            var stxt := _s("map.battle_skill", "Skill ready")
            var sw2 := clampf(gap_w - 28.0, 96.0, 168.0)
            var sy := bar_y + (bar_h - 32.0) * 0.5
            var spx := gap_cx - sw2 * 0.5
            draw_rect(Rect2(spx - 6.0, sy, sw2 + 12.0, 32.0), Color(0.08, 0.055, 0.025, 0.94), true)
            draw_rect(Rect2(spx - 6.0, sy, sw2 + 12.0, 32.0), Color(1.0, 0.80 + sp * 0.16, 0.36, 0.95), false, 2.2)
            draw_string(num_font, Vector2(spx, sy + 23.0), stxt, HORIZONTAL_ALIGNMENT_CENTER, sw2, 16, Color(1.0, 0.92, 0.62, 1.0))
            if gap_w >= 190.0:
                KhiyarAssets.draw_sprite(self, "skill_pip_large", Vector2(gap_x0 + 18.0, bar_y + bar_h * 0.5), pip_sz, _khiyar_weak, false, Color(1.25, 1.15, 0.78, 1.0), Vector2(0.5, 0.5))
                KhiyarAssets.draw_sprite(self, "skill_pip_large", Vector2(gap_x1 - 18.0, bar_y + bar_h * 0.5), pip_sz, _khiyar_weak, true, Color(1.25, 1.15, 0.78, 1.0), Vector2(0.5, 0.5))
        else:
            var rtxt := _s("map.battle_round", "Battle • Round %s") % _fmt_num(round_n + 1)
            var rw := clampf(gap_w - 12.0, 90.0, 260.0)
            var rfs := clampi(int(bar_h * 0.42), 13, 18)
            draw_string(num_font, Vector2(gap_cx - rw * 0.5, mid_y), rtxt, HORIZONTAL_ALIGNMENT_CENTER, rw, rfs, Color(1.0, 0.93, 0.72, 1.0))
            var pips := 3
            var cur_pip := round_n % 3
            var gap_p := pip_sz * 0.22
            var total_w := float(pips) * pip_sz + float(pips - 1) * gap_p
            var px0 := row_cx - total_w * 0.5
            for pi in pips:
                var on := pi <= cur_pip
                var pcol := Color(1.28, 1.16, 0.76, 1.0) if on else Color(0.30, 0.27, 0.22, 0.80)
                var pcx := px0 + float(pi) * (pip_sz + gap_p) + pip_sz * 0.5
                var pbob := sin(elapsed * 5.0 + float(pi) * 0.9) * 1.2 if on else 0.0
                KhiyarAssets.draw_sprite(self, "skill_pip_large", Vector2(pcx, pips_y + pbob), pip_sz, _khiyar_weak, false, pcol, Vector2(0.5, 0.5))


func _draw_camp_status(vp: Vector2, lod: int) -> void:
    for c in server_camps:
        if not c is Dictionary:
            continue
        var cx := float(c.get("x", 0)) + 0.5
        var cy := float(c.get("y", 0)) + 0.5
        var center := _tile_center_screen(cx, cy)
        if center.x < -40.0 or center.y < -40.0 or center.x > vp.x + 40.0 or center.y > vp.y + 40.0:
            continue
        var defeated := bool(c.get("defeated", false))
        var total := int(c.get("total_troops", 0))
        var max_t := maxi(1, int(c.get("max_troops", 1)))
        if defeated:
            if lod == 0:
                for i in 2:
                    var ph := fposmod(elapsed * 0.25 + float(i) * 0.5, 1.0)
                    var dcol := Color(0.55, 0.56, 0.62, (1.0 - ph) * 0.6)
                    if _khiyar_mode:
                        # thin smoke rising from the razed camp ruins
                        dcol = Color(0.30, 0.28, 0.26, (1.0 - ph) * 0.42)
                    _bsp("dust", center + Vector2(4.0, -24.0 - ph * 28.0) * zoom, (18.0 + ph * 14.0) * zoom, dcol)
        elif total < max_t:
            var bw := 46.0 * zoom
            var bp := center + Vector2(-bw * 0.5, 12.0 * zoom)
            _bsolid(bp, Vector2(bw, 5.0 * zoom), Color(0.04, 0.05, 0.07, 0.85))
            _bsolid(bp + Vector2(1, 1) * zoom, Vector2((bw - 2.0 * zoom) * float(total) / float(max_t), 3.0 * zoom), Color(0.66, 0.16, 0.15, 0.95))
        var in_battle := false
        for b in live_battles:
            if b is Dictionary and int(b.get("x", 0)) == int(cx - 0.5) and int(b.get("y", 0)) == int(cy - 0.5):
                in_battle = true
                break
        if _khiyar_mode and lod == 0 and not defeated and not in_battle and KhiyarAssets.has_atlas_sprite("barbarian_idle", _khiyar_weak):
            # The camp sprite already carries its own fire; keep a single readable
            # three-raider sentry squad beside the palisade with a slow idle bob.
            var guard_bob := sin(elapsed * 2.2 + cx * 1.3) * 1.5
            KhiyarAssets.draw_sprite(self, "barbarian_idle", center + Vector2(66.0, 34.0 + guard_bob) * zoom, 96.0 * zoom, _khiyar_weak, true, Color(1, 1, 1, 1), Vector2(0.5, 1.0))


func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
    var pts := PackedVector2Array()
    for i in 12:
        var a := float(i) / 12.0 * TAU
        pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
    draw_colored_polygon(pts, color)


func _commander_portrait(cid) -> Texture2D:
    if cid != null:
        var tmpl0 := str(commander_templates.get(int(cid), ""))
        if tmpl0 == "":
            tmpl0 = ["ardeshir", "shapur", "farrokh", "kianoush", "mahin", "arash", "daryush", "kaveh"][abs(int(cid)) % 8]
        if commander_3d_portraits.has(tmpl0):
            return commander_3d_portraits[tmpl0]
        if _khiyar_mode:
            return KhiyarAssets.texture(KhiyarAssets.commander_portrait_name(tmpl0), _khiyar_weak)
    if cid == null:
        return null
    var key := int(cid)
    var tmpl := str(commander_templates.get(key, "ardeshir"))
    var path := "res://assets/commanders/%s.png" % tmpl
    if ResourceLoader.exists(path):
        return load(path)
    return null


func _draw_portrait_badge(mp: Vector2, r: float, cid, pulse: float) -> void:
    _bsp("glow", mp, r * 5.2, Color(1.0, 0.78, 0.32, 0.10 + 0.06 * pulse))
    _bsp("medallion_frame", mp, r * 3.28)
    var tex := _commander_portrait(cid)
    if tex != null:
        if _khiyar_mode:
            var tw := float(tex.get_width())
            var th := float(tex.get_height())
            var side := tw * 0.86
            draw_texture_rect_region(tex, Rect2(mp - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), Rect2(tw * 0.12, th * 0.047, side, side))
        else:
            draw_texture_rect_region(tex, Rect2(mp - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), Rect2(34, 20, 444, 444))


func _draw_figure(pos: Vector2, sc: float, face: float, kind: String, phase: float, attack: float) -> void:
    """Painted battle sprite with bobbing march/lunge cycle (batched atlas quad)."""
    if _3d_ready:
        return
    var s := sc
    var lunge := attack * 7.0 * s * face
    var bob := absf(sin(elapsed * 8.5 + phase)) * 2.4 * s
    var base := pos + Vector2(lunge, -bob)
    var suffix := "_r" if face >= 0.0 else "_l"
    var spr := "royal_infantry" + suffix
    if kind == "barbarian":
        spr = "barbarian" + suffix
    elif kind == "archer":
        spr = "royal_archer" + suffix
    elif kind == "cavalry":
        spr = "royal_cavalry" + suffix
    _bsp(spr, base + Vector2(0, 2.0 * s), (80.0 if kind == "cavalry" else 70.0) * s)


func _draw_war_banner(top: Vector2, s: float, wave: float, color: Color) -> void:
    if _3d_ready:
        return
    var royal := color.r > 0.42
    var spr := "banner_royal_r" if royal else "banner_barbarian_r"
    var sz := 55.0 * s
    var flutter := 1.0 + 0.06 * wave
    if battle_tex != null:
        draw_texture_rect_region(battle_tex, Rect2(top - Vector2(0.29 * sz, 0.07 * sz), Vector2(sz * flutter, sz)), _battle_region(spr), Color(1.0, 1.0, 1.0, color.a))


func _fmt_num(v: int) -> String:
    var raw := str(v)
    if not rtl:
        return raw
    return raw.replace("0", "۰").replace("1", "۱").replace("2", "۲").replace("3", "۳").replace("4", "۴").replace("5", "۵").replace("6", "۶").replace("7", "۷").replace("8", "۸").replace("9", "۹")


func _s(key: String, fallback: String = "") -> String:
    return str(strings.get(key, fallback if fallback != "" else key))


func _draw_marches(vp: Vector2) -> void:
    if _khiyar_mode:
        _draw_khiyar_marches(vp)
        return
    for m in live_marches:
        var state := str(m.get("state", "outbound"))
        var from_d: Dictionary = m.get("from", {})
        var to_d: Dictionary = m.get("to", {})
        var from_t := Vector2(float(from_d.get("x", 0)) + 0.5, float(from_d.get("y", 0)) + 0.5)
        var to_t := Vector2(float(to_d.get("x", 0)) + 0.5, float(to_d.get("y", 0)) + 0.5)
        var prog := 0.0
        if state == "at_battle":
            prog = 1.0
        else:
            var recv := float(m.get("recv_at", elapsed))
            # Frozen capture time cannot advance the 0.75s tween: snap to the
            # latest authoritative server progress so the column sits mid-route.
            var f := 1.0 if CaptureFreeze.enabled else clampf((elapsed - recv) / 0.75, 0.0, 1.0)
            var prev_p := float(m.get("prev", 0))
            var targ_p: int = int(m.get("target", 0))
            var cur := lerpf(prev_p, float(targ_p), f)
            m["current"] = cur
            prog = cur / 1000.0
        if state == "at_battle":
            continue
        var p := from_t.lerp(to_t, clampf(prog, 0.0, 1.0))
        var center := _tile_center_screen(p.x, p.y)
        if center.x < -110.0 or center.y < -110.0 or center.x > vp.x + 110.0 or center.y > vp.y + 110.0:
            continue
        var dir_s := _tile_center_screen(to_t.x, to_t.y) - _tile_center_screen(from_t.x, from_t.y)
        if dir_s.length() < 0.01:
            dir_s = Vector2(1, 0)
        var dir := dir_s.normalized()
        var side := Vector2(-dir.y, dir.x)
        var s := zoom * 1.5
        var face := 1.0 if dir.x >= 0.0 else -1.0
        # wide ground shadow + marching dust (batched sprites)
        _bsp("scorch", center + Vector2(0, 10.0 * s), 86.0 * s, Color(0.70, 0.72, 0.74, 0.42))
        for i in 4:
            var ph := fposmod(elapsed * 1.15 + float(i) * 0.25, 1.0)
            var dpos := center - dir * ((30.0 + ph * 38.0) * s) + side * sin(float(i) * 2.1) * 10.0 * s
            _bsp("dust", dpos + Vector2(0, 7.0 * s), (22.0 + ph * 28.0) * s, Color(0.86, 0.76, 0.56, (1.0 - ph) * 0.45))
        # commander aura
        var has_cmd: bool = m.get("commander", null) != null
        if has_cmd:
            var cpl := 0.5 + 0.5 * sin(elapsed * 4.0)
            _bsp("ring_gold", center + Vector2(0, 8.0 * s), 74.0 * s, Color(1.0, 0.88, 0.58, 0.42 + cpl * 0.26))
            _bsp("glow", center + Vector2(0, 8.0 * s), 82.0 * s, Color(1.0, 0.78, 0.32, 0.12 + cpl * 0.07))
        # 6-soldier column: mounted leader at the head, two pairs and a rear guard
        var troops: Dictionary = m.get("troops", {})
        var has_cav := int(troops.get("cavalry", 0)) > 0
        var kinds := ["cavalry" if has_cav else "infantry", "infantry", "infantry", "archer", "infantry", "infantry"]
        var fwd_off: Array[float] = [12.0, -8.0, -8.0, -28.0, -28.0, -48.0]
        var lat_off: Array[float] = [0.0, -14.0, 14.0, -16.0, 16.0, 0.0]
        for i in 6:
            var sp := center + side * (lat_off[i] * s) + dir * (fwd_off[i] * s)
            _draw_figure(sp, s * (1.04 if i == 0 else 0.94), face, kinds[i], float(i) * 1.3, 0.16 * sin(elapsed * 6.0 + float(i)))
        # big royal banner at the head of the column
        var front := center + dir * (24.0 * s) + Vector2(0, -6.0 * s)
        _draw_war_banner(front + Vector2(0, -54.0 * s), s * 1.12, sin(elapsed * 3.6) * 0.32, Color(0.60, 0.10, 0.15, 0.97))
        # commander portrait medallion floating above
        if has_cmd:
            var mp := front + Vector2(0, -112.0 * s)
            _draw_portrait_badge(mp, 20.0 * s, m.get("commander", null), 0.5 + 0.5 * sin(elapsed * 5.0))


func _draw_battles(vp: Vector2) -> void:
    if _khiyar_mode:
        _draw_khiyar_battles(vp)
        return
    for b in live_battles:
        if not b is Dictionary:
            continue
        var cx := float(b.get("x", 0)) + 0.5
        var cy := float(b.get("y", 0)) + 0.5
        var center := _tile_center_screen(cx, cy)
        if center.x < -240.0 or center.y < -240.0 or center.x > vp.x + 240.0 or center.y > vp.y + 240.0:
            continue
        var round_n := int(b.get("round", 0))
        var skill_on := bool(b.get("skill_round", false)) or (round_n > 0 and round_n % 3 == 0)
        var s := zoom * 1.55
        var pulse := 0.5 + 0.5 * sin(elapsed * 6.5)
        # scorched battlefield ground + dust haze (no giant debug ring)
        _bsp("scorch", center + Vector2(0, 12.0 * s), 286.0 * s, Color(0.78, 0.62, 0.48, 0.74))
        _bsp("glow", center + Vector2(0, 6.0 * s), 190.0 * s, Color(0.62, 0.36, 0.18, 0.14))
        for i in 6:
            var ph := fposmod(elapsed * 0.55 + float(i) * 0.17, 1.0)
            var ang := float(i) * 1.05
            var dp := center + Vector2(cos(ang) * (58.0 + ph * 30.0) * s, sin(ang) * 17.0 * s + 8.0 * s - ph * 12.0 * s)
            _bsp("dust", dp, (26.0 + ph * 28.0) * s, Color(0.86, 0.74, 0.56, (1.0 - ph) * 0.32))
        # commander skill: golden burst over the clash line + expanding rune ring + sparks
        if skill_on:
            var burst := 0.55 + 0.45 * sin(elapsed * 5.2)
            var fx_c := center + Vector2(0, -34.0 * s)
            _bsp("glow", fx_c, (150.0 + burst * 34.0) * s, Color(1.0, 0.74, 0.26, 0.20 + burst * 0.14))
            _bsp("skill_burst", fx_c, (156.0 + burst * 30.0) * s, Color(1.0, 0.94, 0.72, 0.50 + burst * 0.32))
            _bsp("ring_gold", center + Vector2(0, 8.0 * s), (150.0 + burst * 26.0) * s, Color(1.0, 0.92, 0.66, 0.42 + burst * 0.22))
            for k in 8:
                var a3 := -elapsed * 1.8 + float(k) * TAU / 8.0
                var sp := fx_c + Vector2(cos(a3) * 44.0, sin(a3) * 16.0) * s
                _bsp("spark", sp, (13.0 + 5.0 * burst) * s, Color(1.0, 0.88, 0.46, 0.85))
        # faint command ground ring under the whole engagement
        _bsp("ring_gold", center + Vector2(0, 10.0 * s), (170.0 + pulse * 6.0) * s, Color(1.0, 0.86, 0.52, 0.16 + pulse * 0.08))
        # ---- two clear 4x2 formations facing each other ----
        var atk_front := ["infantry", "cavalry", "infantry", "archer"]
        var atk_back := ["infantry", "archer", "infantry", "infantry"]
        var def_front := ["barbarian", "barbarian", "barbarian", "barbarian"]
        var def_back := ["barbarian", "barbarian", "barbarian", "barbarian"]
        # back ranks first (depth order)
        for side_i in 2:
            var is_royal := side_i == 0
            var face := 1.0 if is_royal else -1.0
            var kinds_rank: Array = atk_back if is_royal else def_back
            var base_x := (-82.0 if is_royal else 82.0)
            for col in 4:
                var py := (float(col) - 1.5) * 23.0 * s - 4.0 * s + 8.0 * s
                var px := (base_x + (float(col) - 1.5) * 7.0) * s
                var phase := elapsed * 4.2 + float(col) * 1.05 + (0.0 if is_royal else 1.7) + (2.0 if side_i == 0 else 0.0)
                var lunge := maxf(0.0, sin(phase))
                _draw_figure(center + Vector2(px, py), 0.90 * s, face, str(kinds_rank[col]), float(col) * 0.9 + float(side_i) * 2.0, 0.72 * lunge)
        # front ranks
        for side_i in 2:
            var is_royal := side_i == 0
            var face := 1.0 if is_royal else -1.0
            var kinds_rank2: Array = atk_front if is_royal else def_front
            var base_x2 := (-44.0 if is_royal else 44.0)
            for col2 in 4:
                var py2 := (float(col2) - 1.5) * 23.0 * s + 8.0 * s
                var px2 := (base_x2 + (float(col2) - 1.5) * 5.0) * s
                var phase2 := elapsed * 4.6 + float(col2) * 0.85 + (0.0 if is_royal else 1.7)
                var lunge2 := maxf(0.0, sin(phase2))
                _draw_figure(center + Vector2(px2, py2), 1.02 * s, face, str(kinds_rank2[col2]), float(col2) * 0.8 + float(side_i) * 1.5, 0.88 * lunge2)
                # clash flash between paired front soldiers
                var meet := center + Vector2((float(col2) - 1.5) * 14.0 * s, py2 - 34.0 * s)
                if int(elapsed * 6.0 + col2 + side_i) % 3 == 0:
                    var fl := 0.5 + 0.5 * sin(elapsed * 14.0 + float(col2))
                    _bsp("spark", meet, (21.0 + fl * 12.0) * s, Color(1.0, 0.90, 0.58, 0.70 + 0.30 * fl))
                    _bsp("slash", meet, (26.0 + fl * 10.0) * s, Color(1.0, 0.94, 0.72, 0.50 + 0.35 * fl))
        # mounted commanders flanking the lines with warm presence glow
        var cmd_pos := center + Vector2(-146.0 * s, -4.0 * s)
        var cmd_bob := absf(sin(elapsed * 5.5)) * 2.0 * s
        _bsp("glow", cmd_pos + Vector2(-4.0 * s, -34.0 * s), 150.0 * s, Color(0.96, 0.68, 0.28, 0.12 + pulse * 0.06))
        _draw_figure(cmd_pos, 1.24 * s, 1.0, "cavalry", 0.35, 0.35 * maxf(0.0, sin(elapsed * 3.8)))
        var chief_pos := center + Vector2(146.0 * s, -4.0 * s)
        _bsp("glow", chief_pos + Vector2(4.0 * s, -34.0 * s), 140.0 * s, Color(0.72, 0.22, 0.18, 0.10 + pulse * 0.05))
        _draw_figure(chief_pos, 1.12 * s, -1.0, "barbarian", 1.1, 0.35 * maxf(0.0, sin(elapsed * 3.4 + 1.2)))
        # banners behind each line
        _draw_war_banner(center + Vector2(-106.0 * s, -58.0 * s), s * 1.22, sin(elapsed * 3.4) * 0.34, Color(0.60, 0.10, 0.15, 0.97))
        _draw_war_banner(center + Vector2(104.0 * s, -58.0 * s), s * 1.22, sin(elapsed * 3.0 + 1.2) * 0.30, Color(0.30, 0.20, 0.12, 0.97))
        # arrow volleys with arcs + trails (attacker archers -> defender line)
        for i in 6:
            var phv := fposmod(elapsed * 0.85 + float(i) * 0.17, 1.0)
            var start := center + Vector2(-92.0, -60.0 - float(i) * 4.0) * s
            var end := center + Vector2(40.0 + float(i) * 4.0, -14.0 + float(i % 3) * 7.0) * s
            var vis := sin(phv * PI)
            if vis > 0.04:
                for k in 2:
                    var tp := clampf(phv - float(k) * 0.045, 0.0, 1.0)
                    var tpos := start.lerp(end, tp) + Vector2(0, -42.0 * sin(tp * PI) * s)
                    _bsp("arrow", tpos, 32.0 * s, Color(1.0, 0.96, 0.84, vis * (1.0 - float(k) * 0.45)))
        # rotating clash sparks around the front line
        for i in 10:
            var a := elapsed * 2.2 + float(i) * 0.63
            var rr := (17.0 + 18.0 * (0.5 + 0.5 * sin(elapsed * 4.6 + float(i)))) * s
            var sp2 := center + Vector2(cos(a) * rr * 1.45, sin(a) * rr * 0.42 - 20.0 * s)
            var sc := 0.5 + 0.5 * sin(elapsed * 7.0 + float(i))
            _bsp("spark", sp2, (12.0 + 8.0 * sc) * s, Color(1.0, 0.84, 0.40, 0.55 + 0.35 * sin(a * 2.0)))
        # clean game-UI battle plate: round header + dual health bars with counts
        var at := int(b.get("attacker_total", 0))
        var am := maxi(1, int(b.get("attacker_max", 1)))
        var dt := int(b.get("defender_total", 0))
        var dm := maxi(1, int(b.get("defender_max", 1)))
        var pw := 212.0 * s
        var ph := 54.0 * s
        var plate := center + Vector2(-pw * 0.5, -120.0 * s)
        # Keep the battle plate docked inside the playable map window (never behind the HUD).
        plate.x = clampf(plate.x, 34.0, maxf(34.0, vp.x - pw - 34.0))
        plate.y = clampf(plate.y, 112.0, maxf(112.0, vp.y - 128.0 - ph))
        _bsolid(plate - Vector2(2.0, 2.0) * s, Vector2(pw + 4.0 * s, ph + 4.0 * s), Color(0.92, 0.74, 0.32, 0.96))
        _bsolid(plate, Vector2(pw, ph), Color(0.035, 0.050, 0.072, 0.93))
        # commander presence: portrait medallion docked at the left of the plate (never clipped)
        var mp := Vector2(maxf(26.0 * s, plate.x - 20.0 * s), clampf(plate.y + ph * 0.5, 40.0, vp.y - 130.0))
        _bsp("glow", mp, 40.0 * s, Color(1.0, 0.80, 0.36, 0.18 + pulse * 0.12))
        _draw_portrait_badge(mp, 20.0 * s, b.get("commander", null), pulse)
        var bar_w := 192.0 * s
        var bar_h := 11.0 * s
        var bp := plate + Vector2(10.0 * s, 20.0 * s)
        _bsolid(bp, Vector2(bar_w, bar_h), Color(0.10, 0.08, 0.06, 0.95))
        _bsolid(bp + Vector2(1, 1) * s, Vector2(maxf(0.0, (bar_w - 2.0 * s) * float(at) / float(am)), bar_h - 2.0 * s), Color(0.92, 0.72, 0.26))
        var bp2 := bp + Vector2(0, bar_h + 5.0 * s)
        _bsolid(bp2, Vector2(bar_w, bar_h), Color(0.10, 0.08, 0.06, 0.95))
        _bsolid(bp2 + Vector2(1, 1) * s, Vector2(maxf(0.0, (bar_w - 2.0 * s) * float(dt) / float(dm)), bar_h - 2.0 * s), Color(0.74, 0.16, 0.16))
        if bold_font != null:
            var fs := clampi(int(round(11.0 * zoom)), 10, 16)
            var round_txt := _s("map.battle_round", "Round %s") % _fmt_num(round_n)
            draw_string(bold_font, Vector2(plate.x, plate.y + 15.0 * s), round_txt, HORIZONTAL_ALIGNMENT_CENTER, pw, fs, Color(1.0, 0.88, 0.54))
            draw_string(bold_font, Vector2(bp.x, bp.y + bar_h - 2.0 * s), _fmt_num(at), HORIZONTAL_ALIGNMENT_CENTER, bar_w, fs - 1, Color(1.0, 0.96, 0.82))
            draw_string(bold_font, Vector2(bp2.x, bp2.y + bar_h - 2.0 * s), _fmt_num(dt), HORIZONTAL_ALIGNMENT_CENTER, bar_w, fs - 1, Color(1.0, 0.90, 0.86))


func med_r_offset(mp: Vector2, r: float, s: float) -> float:
    return r + 9.0 * s


func _draw_report_flashes(vp: Vector2) -> void:
    for rid in _report_flash.keys():
        var rf: Dictionary = _report_flash[rid]
        var age := elapsed - float(rf.get("at", elapsed))
        if age < 0.0 or age > 1.6:
            continue
        var p: Vector2 = rf["pos"]
        var center := _tile_center_screen(p.x, p.y)
        if center.x < -60.0 or center.x > vp.x + 60.0 or center.y < -60.0 or center.y > vp.y + 60.0:
            continue
        var t := age / 1.6
        var col := Color(1.0, 1.0, 1.0, (1.0 - t) * 0.9) if bool(rf.get("victory", true)) else Color(1.0, 0.45, 0.42, (1.0 - t) * 0.9)
        if _khiyar_mode and bool(rf.get("victory", true)):
            KhiyarAssets.draw_sprite(self, "fx_victory", center + Vector2(0, -20.0 - t * 34.0) * zoom, (120.0 + t * 90.0) * zoom, _khiyar_weak, false, Color(1, 1, 1, (1.0 - t) * 0.95), Vector2(0.5, 0.5))
            # pass 11 celebration: light ring + fireworks + coin rain on victory
            KhiyarAssets.draw_sprite(self, "victory_light_ring", center + Vector2(0, -4.0) * zoom, (96.0 + t * 70.0) * zoom, _khiyar_weak, false, Color(1, 1, 1, (1.0 - t) * 0.85), Vector2(0.5, 0.5))
            KhiyarAssets.draw_sprite(self, "fireworks_gold", center + Vector2(-16.0 + t * 10.0, -42.0 - t * 26.0) * zoom, (130.0 + t * 70.0) * zoom, _khiyar_weak, false, Color(1, 1, 1, (1.0 - t) * 0.9), Vector2(0.5, 0.5))
            KhiyarAssets.draw_sprite(self, "coin_rain", center + Vector2(18.0, -10.0 + t * 16.0) * zoom, (84.0 + t * 34.0) * zoom, _khiyar_weak, false, Color(1, 1, 1, (1.0 - t) * 0.75), Vector2(0.5, 0.5))
        _bsp("ring_gold", center + Vector2(0, 2.0) * zoom, (64.0 + t * 108.0) * zoom, col)
        _bsp("glow", center + Vector2(0, 2.0) * zoom, (60.0 + t * 80.0) * zoom, Color(1.0, 0.82, 0.36, (1.0 - t) * 0.25))


func _draw_khiyar_territory_ground_borders(vp: Vector2) -> void:
    # Pass 10: ground-level realm seals — the delivered dotted-gold loop lying
    # flat around each alliance capital, drawn right on the ground before any
    # city or prop so it reads as a royal ring on the terrain.
    if not _khiyar_mode or territory_borders.is_empty():
        return
    var pulse := 0.5 + 0.5 * sin(elapsed * 1.5)
    for b in territory_borders:
        if not b is Dictionary:
            continue
        var spr_g := str(b.get("sprite", ""))
        if spr_g != "border_dotted_gold_loop" and spr_g != "alliance_border_red" and spr_g != "alliance_border_blue":
            continue
        var pos := _tile_center_screen(float(b.get("x", 0.0)), float(b.get("y", 0.0)))
        if pos.x < -90.0 or pos.y < -90.0 or pos.x > vp.x + 90.0 or pos.y > vp.y + 90.0:
            continue
        if spr_g == "border_dotted_gold_loop":
            KhiyarAssets.draw_sprite(self, "border_dotted_gold_loop", pos + Vector2(0.0, 3.0 * zoom), 96.0 * zoom, _khiyar_weak, false, Color(1.0, 0.98, 0.92, 0.66 + 0.20 * pulse), Vector2(0.5, 0.5))
        else:
            # pass 11: Khiyar's delivered alliance_border_red / _blue territory
            # seal marks the Lions / Eagles capitals (subtle boundary glow).
            KhiyarAssets.draw_sprite(self, spr_g, pos + Vector2(0.0, 4.0 * zoom), 124.0 * zoom, _khiyar_weak, false, Color(1.0, 1.0, 1.0, 0.62 + 0.22 * pulse), Vector2(0.5, 0.5))


func _draw_khiyar_territory_borders(vp: Vector2) -> void:
    # Natural royal alliance border from Khiyar's delivered ribbon/border sprites
    # (border_post / border_corner / ribbon_* on the frontier, border_emblem crest
    # by each alliance capital). Anchors come from territory_overlay.json so the
    # border needs no per-frame geometry; the whole overlay stays batched.
    if not _khiyar_mode or territory_borders.is_empty():
        return
    var pulse := 0.5 + 0.5 * sin(elapsed * 1.9)
    for b in territory_borders:
        if not b is Dictionary:
            continue
        var spr := str(b.get("sprite", ""))
        if spr == "" or spr == "border_dotted_gold_loop" or spr == "alliance_border_red" or spr == "alliance_border_blue":
            continue
        var pos := _tile_center_screen(float(b.get("x", 0.0)), float(b.get("y", 0.0)))
        if pos.x < -90.0 or pos.y < -90.0 or pos.x > vp.x + 90.0 or pos.y > vp.y + 90.0:
            continue
        var is_emblem := bool(b.get("emblem", false))
        # Pass 08: never mirror border props — every royal frontier piece stays
        # unflipped so all atlas sprites batch into one draw (no per-sprite
        # draw_set_transform) and the border costs almost nothing on weak phones.
        var flip_b := false
        if spr == "border_red_thin_corner" or spr == "border_blue_thin_corner":
            # Pass 13: delivered thin ground-level corner capping the frontier
            # where the realm edge bends.
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 6.0 * zoom), 96.0 * zoom, _khiyar_weak, bool(b.get("flip", false)), Color(1.0, 0.99, 0.95, 0.97), Vector2(0.51, 0.90))
        elif spr == "alliance_plaque_small":
            # Pass 13: small heraldic plaque at the realm capital (never covers
            # the city — the old giant plaque is retired).
            var bob_pq := sin(elapsed * 1.3 + pos.x * 0.01) * 1.2 * zoom
            KhiyarAssets.draw_sprite(self, "fx_march_dust", pos + Vector2(0.0, -12.0 * zoom), 34.0 * zoom, _khiyar_weak, false, Color(1.0, 0.82, 0.44, 0.14 + 0.06 * pulse), Vector2(0.5, 0.5))
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 4.0 * zoom + bob_pq), 56.0 * zoom, _khiyar_weak, false, Color(1.03, 1.0, 0.95, 0.98), Vector2(0.5, 0.68))
        elif spr == "border_stone_tiny":
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 4.0 * zoom), 26.0 * zoom, _khiyar_weak, false, Color(1.0, 0.98, 0.93, 0.95), Vector2(0.5, 1.0))
        elif spr == "border_torch_tiny":
            var fl_t := 0.70 + 0.30 * sin(elapsed * 6.8 + pos.x * 0.05)
            KhiyarAssets.draw_sprite(self, "fx_march_dust", pos + Vector2(0.0, -5.0 * zoom), 22.0 * zoom, _khiyar_weak, false, Color(1.0, 0.72, 0.36, 0.18 + 0.12 * fl_t), Vector2(0.5, 0.5))
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 4.0 * zoom), 24.0 * zoom, _khiyar_weak, false, Color(1.0, 0.96 + 0.04 * fl_t, 0.86, 0.96), Vector2(0.5, 1.0))
        elif spr == "border_red_continuous" or spr == "border_blue_continuous":
            # Pass 12: Khiyar's delivered continuous alliance wall pieces sit on
            # each frontier run; gentle sway keeps the border alive (no dots).
            # The two great realms wear the red/blue walls at full strength; the
            # smaller realms' sparse picket is toned down so the royal red/blue
            # frontier stays the map's read.
            var wall_a := str(b.get("alliance", ""))
            var wall_tint := Color(1.0, 0.98, 0.94, 0.98)
            if wall_a != "Lions" and wall_a != "Eagles":
                wall_tint = Color(1.0, 0.98, 0.94, 0.72)
            var sw_c := sin(elapsed * 2.0 + pos.x * 0.017 + pos.y * 0.011) * 1.2
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(sw_c, 8.0 * zoom), 84.0 * zoom, _khiyar_weak, bool(b.get("flip", false)), wall_tint, Vector2(0.5, 1.0))
        elif spr == "border_flags_row":
            # Pass 07 v5 curved natural border: a row of realm flags along the
            # frontier, swaying in the wind (flip mirrors the iso-y direction).
            # Everything stays in the Khiyar atlas (no _bsp switch, no transform
            # reset) so the whole border batches into a couple of draw calls.
            var sw := sin(elapsed * 2.1 + pos.x * 0.017 + pos.y * 0.011) * 1.6
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(sw, 5.0 * zoom), 34.0 * zoom, _khiyar_weak, flip_b, Color(1.0, 0.98, 0.94, 0.94), Vector2(0.5, 1.0))
        elif spr == "border_red_corner" or spr == "border_blue_corner":
            # Pass 12: frontier turn caps — the delivered corner pieces cap the
            # continuous wall where the realm edge bends.
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 7.0 * zoom), 62.0 * zoom, _khiyar_weak, bool(b.get("flip", false)), Color(1.0, 0.98, 0.94, 0.97), Vector2(0.5, 1.0))
        elif spr == "border_gate_flag":
            # Pass 12: delivered gate with the alliance flag raised on the wall.
            var bob_g := sin(elapsed * 1.6 + pos.x * 0.02) * 2.0 * zoom
            KhiyarAssets.draw_sprite(self, "fx_march_dust", pos + Vector2(0.0, -16.0 * zoom), 40.0 * zoom, _khiyar_weak, false, Color(1.0, 0.86, 0.50, 0.22 + 0.10 * pulse), Vector2(0.5, 0.5))
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 6.0 * zoom + bob_g), 48.0 * zoom, _khiyar_weak, bool(b.get("flip", false)), Color(1.04, 1.01, 0.96, 1.0), Vector2(0.5, 1.0))
        elif spr == "border_watchtower":
            var bob_w := sin(elapsed * 1.4 + pos.x * 0.015) * 1.6 * zoom
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 8.0 * zoom + bob_w), 46.0 * zoom, _khiyar_weak, bool(b.get("flip", false)), Color(1.0, 0.98, 0.92, 0.98), Vector2(0.5, 1.0))
        elif spr == "border_stone_emblem":
            # Pass 12: carved stone rune emblem on the frontier.
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 4.0 * zoom), 38.0 * zoom, _khiyar_weak, bool(b.get("flip", false)), Color(1.0, 0.96, 0.88, 0.96), Vector2(0.5, 1.0))
        elif spr == "border_torches":
            var fl2 := 0.70 + 0.30 * sin(elapsed * 7.0 + pos.x * 0.05)
            KhiyarAssets.draw_sprite(self, "fx_march_dust", pos + Vector2(0.0, -6.0 * zoom), 30.0 * zoom, _khiyar_weak, false, Color(1.0, 0.72, 0.36, 0.20 + 0.12 * fl2), Vector2(0.5, 0.5))
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 5.0 * zoom), 38.0 * zoom, _khiyar_weak, bool(b.get("flip", false)), Color(1.0, 0.96 + 0.04 * fl2, 0.86, 0.96), Vector2(0.5, 1.0))
        elif spr == "border_torches_row":
            # a row of burning braziers: warm flicker dust halo + flame bob.
            var fl := 0.72 + 0.28 * sin(elapsed * 6.4 + pos.x * 0.05)
            KhiyarAssets.draw_sprite(self, "fx_march_dust", pos + Vector2(0.0, -6.0 * zoom), 34.0 * zoom, _khiyar_weak, false, Color(1.0, 0.70, 0.34, 0.20 + 0.10 * fl), Vector2(0.5, 0.5))
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 5.0 * zoom), 40.0 * zoom, _khiyar_weak, flip_b, Color(1.0, 0.96 + 0.04 * fl, 0.86, 0.96), Vector2(0.5, 1.0))
        elif spr == "border_curve_crimson" or spr == "border_curve_gold":
            # curved royal carpet arc hugging the frontier path; gentle sway.
            var sw2 := sin(elapsed * 1.7 + pos.x * 0.013) * 1.2
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(sw2, 6.0 * zoom), 46.0 * zoom, _khiyar_weak, flip_b, Color(1.02, 1.0, 0.96, 0.98), Vector2(0.5, 1.0))
        elif spr == "border_fence_curve":
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 5.0 * zoom), 38.0 * zoom, _khiyar_weak, flip_b, Color(1.0, 0.99, 0.95, 0.94), Vector2(0.5, 1.0))
        elif spr == "border_stone_marker":
            # carved realm stone at frontier corners: emblem gleam + slow bob.
            var bob_s := sin(elapsed * 1.2 + pos.x * 0.02) * 0.8 * zoom
            KhiyarAssets.draw_sprite(self, "fx_march_dust", pos + Vector2(0.0, -8.0 * zoom), 26.0 * zoom, _khiyar_weak, false, Color(1.0, 0.82, 0.46, 0.16 + 0.06 * pulse), Vector2(0.5, 0.5))
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 6.0 * zoom + bob_s), 28.0 * zoom, _khiyar_weak, flip_b, Color(1.02, 1.0, 0.94, 1.0), Vector2(0.5, 1.0))
        elif spr == "border_alliance_plaque":
            # heraldic alliance banner plaque at the realm's capital.
            var bob_p := sin(elapsed * 1.3 + pos.x * 0.01) * 1.4 * zoom
            KhiyarAssets.draw_sprite(self, "fx_march_dust", pos + Vector2(0.0, -18.0 * zoom), 44.0 * zoom, _khiyar_weak, false, Color(1.0, 0.80, 0.42, 0.18 + 0.08 * pulse), Vector2(0.5, 0.5))
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 6.0 * zoom + bob_p), 42.0 * zoom, _khiyar_weak, flip_b, Color(1.04, 1.01, 0.96, 1.0), Vector2(0.5, 1.0))
        elif is_emblem:
            # heraldic crest beside the capital: gentle honour glow + slow float
            _bsp("glow", pos + Vector2(26.0, -44.0) * zoom, 54.0 * zoom, Color(1.0, 0.84, 0.44, 0.12 + pulse * 0.06))
            var em_pos := pos + Vector2(26.0, -22.0 * zoom + sin(elapsed * 1.3) * 2.0 * zoom)
            KhiyarAssets.draw_sprite(self, "border_emblem", em_pos, 44.0 * zoom, _khiyar_weak, false, Color(1, 1, 1, 0.94), Vector2(0.5, 0.5))
        elif spr.begins_with("ribbon"):
            # waving ribbon strung between border posts
            var sway := sin(elapsed * 1.8 + pos.x * 0.01) * 0.035
            draw_set_transform(pos + Vector2(0.0, 6.0 * zoom), sway, Vector2.ONE)
            KhiyarAssets.draw_sprite(self, spr, Vector2.ZERO, 28.0 * zoom, _khiyar_weak, false, Color(1, 1, 1, 0.96), Vector2(0.5, 1.0))
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        elif spr == "border_emblem":
            KhiyarAssets.draw_sprite(self, spr, pos + Vector2(0.0, 7.0 * zoom), 42.0 * zoom, _khiyar_weak, false, Color(1, 1, 1, 1), Vector2(0.5, 1.0))
        else:
            # pass 05: wall corner / watch post / realm gate standing on the
            # frontier, with gentle flag sway so the border feels alive.
            var w_prop := 44.0
            if spr == "border_gate":
                w_prop = 56.0
            elif spr == "border_post":
                w_prop = 42.0
            var sway2 := sin(elapsed * 1.6 + pos.x * 0.012 + pos.y * 0.007) * 0.028
            var bob2 := sin(elapsed * 1.3 + pos.x * 0.02) * 0.9 * zoom
            draw_set_transform(pos + Vector2(0.0, 7.0 * zoom + bob2), sway2, Vector2.ONE)
            KhiyarAssets.draw_sprite(self, spr, Vector2.ZERO, w_prop * zoom, _khiyar_weak, false, Color(1.02, 1.0, 0.94, 1), Vector2(0.5, 1.0))
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_tile_outline(tile: Vector2i, color: Color, width: float) -> void:
    var top := tile_to_screen_center(tile.x, tile.y) + Vector2(0, -TILE_H * 0.5 * zoom)
    var right := top + Vector2(TILE_W * 0.5 * zoom, TILE_H * 0.5 * zoom)
    var bottom := top + Vector2(0, TILE_H * zoom)
    var left := top + Vector2(-TILE_W * 0.5 * zoom, TILE_H * 0.5 * zoom)
    draw_polyline(PackedVector2Array([top, right, bottom, left, top]), color, width)


func _draw_water_life(vp: Vector2, lod: int) -> int:
    var drawn := 0
    var limit := 6 if lod == 0 else 3
    for g in _glints:
        if drawn >= limit:
            break
        var p: Vector2 = g["tile"]
        var iso := Vector2((p.x - p.y) * TILE_W * 0.5, (p.x + p.y) * TILE_H * 0.5)
        var s := iso_to_screen(iso)
        if s.x < -20.0 or s.y < -20.0 or s.x > vp.x + 20.0 or s.y > vp.y + 20.0:
            continue
        if _under_cover(s):
            continue
        var tw := 0.5 + 0.5 * sin(elapsed * 2.6 + float(g["phase"]))
        if tw < 0.62:
            continue
        var a := (tw - 0.62) / 0.38
        var r := float(g["size"]) * 26.0 * zoom
        draw_line(s - Vector2(r, 0), s + Vector2(r, 0), Color(0.88, 0.96, 0.98, 0.55 * a), 1.5)
        draw_circle(s, maxf(1.0, r * 0.28), Color(1.0, 0.94, 0.72, 0.55 * a))
        drawn += 1
    return drawn


func _draw_river_boat(lod: int) -> void:
    if river_path.size() < 3:
        return
    var t := fposmod(elapsed * 0.035, 1.0)
    var fi := t * float(river_path.size() - 1)
    var i0 := int(floor(fi))
    var i1 := mini(i0 + 1, river_path.size() - 1)
    var p: Vector2 = river_path[i0].lerp(river_path[i1], fi - float(i0))
    var iso := Vector2((p.x - p.y) * TILE_W * 0.5, (p.x + p.y) * TILE_H * 0.5)
    var s := iso_to_screen(iso)
    if s.x < -30.0 or s.y < -30.0 or s.x > size.x + 30.0 or s.y > size.y + 30.0:
        return
    if _under_cover(s):
        return
    if _khiyar_mode and KhiyarAssets.has_atlas_sprite("river_boat_waves", _khiyar_weak):
        KhiyarAssets.draw_sprite(self, "river_boat_waves", s + Vector2(0.0, 6.0 * zoom), 86.0 * zoom, _khiyar_weak, false, Color(1, 1, 1, 0.96), Vector2(0.5, 0.5))
        return
    var sz := 7.0 * zoom
    # Hull, sail, and drifting wake
    draw_colored_polygon(PackedVector2Array([s + Vector2(-sz * 1.6, 0), s + Vector2(sz * 1.5, 0), s + Vector2(sz * 1.0, sz * 0.55), s + Vector2(-sz * 1.1, sz * 0.55)]), Color(0.30, 0.20, 0.12, 0.95))
    draw_colored_polygon(PackedVector2Array([s + Vector2(0, -sz * 0.12), s + Vector2(0, -sz * 1.8), s + Vector2(sz * 1.15, -sz * 0.35)]), Color(0.80, 0.16, 0.18, 0.92))
    draw_line(s + Vector2(-sz * 0.1, -sz * 1.8), s + Vector2(-sz * 0.1, 0), Color(0.85, 0.66, 0.24, 0.9), maxf(1.0, 1.2 * zoom))
    var wake := 0.5 + 0.5 * sin(elapsed * 4.0)
    draw_line(s + Vector2(sz * 1.2, sz * 0.5), s + Vector2((sz * 1.2 + 8.0) * zoom, sz * 0.8), Color(0.85, 0.95, 0.95, 0.35 + wake * 0.2), 1.2)


func _draw_caravans(lod: int) -> void:
    if _khiyar_mode:
        return
    var max_c := 2 if lod == 0 else 1
    for i in mini(max_c, _caravans.size()):
        var c: Dictionary = _caravans[i]
        var route: Array = c["route"]
        var t := fposmod(elapsed * float(c["speed"]) + float(c["offset"]), 1.0)
        var a: Vector2 = route[0]
        var b: Vector2 = route[1]
        var seg_t := fposmod(t * 2.0, 1.0)
        var forward := t < 0.5
        var p: Vector2 = a.lerp(b, seg_t) if forward else b.lerp(a, seg_t)
        var iso := Vector2((p.x - p.y) * TILE_W * 0.5, (p.x + p.y) * TILE_H * 0.5)
        var s := iso_to_screen(iso)
        if s.x < -30.0 or s.y < -30.0 or s.x > size.x + 30.0 or s.y > size.y + 30.0:
            continue
        var sz := 5.5 * zoom
        var bob := sin(elapsed * 9.0 + float(i)) * 0.6 * zoom
        # camel + rider silhouette and dust puffs
        draw_rect(Rect2(s + Vector2(-sz * 1.4, -sz * 1.1 + bob), Vector2(sz * 2.8, sz * 0.9)), Color(0.16, 0.13, 0.10, 0.92))
        draw_rect(Rect2(s + Vector2(sz * 0.9, -sz * 1.9 + bob), Vector2(sz * 0.7, sz * 0.9)), Color(0.16, 0.13, 0.10, 0.92))
        draw_rect(Rect2(s + Vector2(-sz * 0.4, -sz * 1.9 + bob), Vector2(sz * 0.8, sz * 0.9)), Color(0.55, 0.10, 0.13, 0.9))
        for lx in [-1.1, -0.3, 0.5, 1.1]:
            draw_line(s + Vector2(lx * sz, -sz * 0.2), s + Vector2((lx + 0.2) * sz, sz * 0.7), Color(0.16, 0.13, 0.10, 0.9), maxf(1.0, 1.3 * zoom))
        var dust := 0.5 + 0.5 * sin(elapsed * 3.0 + float(i) * 1.9)
        draw_circle(s + Vector2(-sz * 2.2, sz * 0.4 + dust * 2.0), 2.4 * zoom, Color(0.78, 0.68, 0.50, 0.22 + dust * 0.12))


func _draw_patrols(vp: Vector2) -> void:
    if _khiyar_mode:
        _draw_khiyar_patrols(vp)
        return
    for i in _patrols.size():
        var pt: Dictionary = _patrols[i]
        var route: Array = pt["route"]
        var t := fposmod(elapsed * float(pt["speed"]) + float(pt["offset"]), 1.0)
        var a: Vector2 = route[0]
        var b: Vector2 = route[1]
        var forward := t < 0.5
        var seg_t := fposmod(t * 2.0, 1.0)
        var p: Vector2 = a.lerp(b, seg_t) if forward else b.lerp(a, seg_t)
        var p_prev: Vector2 = a.lerp(b, maxf(0.0, seg_t - 0.03)) if forward else b.lerp(a, maxf(0.0, seg_t - 0.03))
        var iso := Vector2((p.x - p.y) * TILE_W * 0.5, (p.x + p.y) * TILE_H * 0.5)
        var s := iso_to_screen(iso)
        if s.x < -70.0 or s.y < -70.0 or s.x > vp.x + 70.0 or s.y > vp.y + 70.0:
            continue
        var dir_iso := Vector2((p.x - p_prev.x) - (p.y - p_prev.y), ((p.x - p_prev.x) + (p.y - p_prev.y)) * 0.5)
        var face_right := dir_iso.x >= 0.0
        var face := 1.0 if face_right else -1.0
        var suf := "_r" if face_right else "_l"
        var kind_names := ["royal_cavalry", "royal_infantry", "royal_infantry", "royal_archer"]
        var spacing := Vector2(10.0, 4.5) * zoom * face
        for k in kind_names.size():
            var bob := sin(elapsed * 7.0 + float(k) * 1.3 + float(i)) * 1.2 * zoom
            var fp := s + spacing * float(k) + Vector2(0, -14.0 * zoom + bob)
            _bsp(str(kind_names[k]) + suf, fp, (31.0 - float(k) * 2.0) * zoom, Color(1.0, 1.0, 1.0, 0.98))
        var bpos := s + Vector2(-13.0 * zoom * face, -32.0 * zoom)
        _bsp("banner_royal" + suf, bpos, 40.0 * zoom, Color(1.0, 1.0, 1.0, 0.96))
        for d in 3:
            var ph := fposmod(elapsed * 0.6 + float(d) * 0.27 + float(i) * 0.4, 1.0)
            var dp := s - spacing * 1.6 + Vector2(-float(d) * 14.0 * zoom * face, 2.0 * zoom - ph * 9.0 * zoom)
            _bsp("dust", dp, (16.0 + ph * 14.0) * zoom, Color(0.86, 0.78, 0.62, (1.0 - ph) * 0.34))


func _draw_khiyar_patrols(vp: Vector2) -> void:
    # Royal mounted patrols on the roads (Khiyar pack: mounted leader + column, banner, dust).
    for i in _patrols.size():
        var pt: Dictionary = _patrols[i]
        var route: Array = pt["route"]
        var t := fposmod(elapsed * float(pt["speed"]) + float(pt["offset"]), 1.0)
        var a: Vector2 = route[0]
        var b: Vector2 = route[1]
        var forward := t < 0.5
        var seg_t := fposmod(t * 2.0, 1.0)
        var p: Vector2 = a.lerp(b, seg_t) if forward else b.lerp(a, seg_t)
        var iso := Vector2((p.x - p.y) * TILE_W * 0.5, (p.x + p.y) * TILE_H * 0.5)
        var s := iso_to_screen(iso)
        if s.x < -90.0 or s.y < -90.0 or s.x > vp.x + 90.0 or s.y > vp.y + 90.0:
            continue
        var face_right := ((b.x - a.x) >= 0.0) if forward else ((a.x - b.x) >= 0.0)
        var flipped := not face_right
        var dir_x := 1.0 if face_right else -1.0
        var sc := 0.80 * zoom
        if _under_cover_near(s, 86.0) or _under_cover_near(s + Vector2(-40.0 * dir_x, -40.0) * sc, 30.0):
            continue
        for d in 3:
            var ph := fposmod(elapsed * 0.7 + float(d) * 0.3 + float(i) * 0.4, 1.0)
            var dp := s + Vector2(-dir_x * (22.0 + ph * 28.0), 3.0 - ph * 7.0) * sc
            KhiyarAssets.draw_sprite(self, "fx_march_dust", dp, (30.0 + ph * 24.0) * sc, _khiyar_weak, false, Color(1, 1, 1, (1.0 - ph) * 0.50), Vector2(0.5, 0.5))
        var bob := absf(sin(elapsed * 7.4 + float(i))) * 2.2 * sc
        var sprites := ["cavalry_idle", "infantry_march", "infantry_march", "archers_idle"]
        var offs := [Vector2(18, 0), Vector2(-8, 3), Vector2(-24, 5), Vector2(-40, 8)]
        var widths := [72.0, 44.0, 44.0, 46.0]
        for k in sprites.size():
            var pp := s + Vector2(offs[k].x * dir_x * sc, offs[k].y * sc)
            KhiyarAssets.draw_sprite(self, str(sprites[k]), pp + Vector2(0, 6.0 * sc - bob * (0.7 if k == 0 else 0.3)), widths[k] * sc, _khiyar_weak, flipped, Color(1, 1, 1, 1), Vector2(0.5, 1.0))
        KhiyarAssets.draw_sprite(self, "banner", s + Vector2(-12.0 * dir_x * sc, -40.0 * sc), 34.0 * sc, _khiyar_weak, flipped, Color(1, 1, 1, 1), Vector2(0.5, 1.0))


func _draw_smoke(lod: int) -> void:
    for sm in _smoke:
        var p: Vector2 = sm["pos"]
        var iso := Vector2((p.x - p.y) * TILE_W * 0.5, (p.x + p.y) * TILE_H * 0.5)
        var s := iso_to_screen(iso)
        if s.x < -40.0 or s.y < -40.0 or s.x > size.x + 40.0 or s.y > size.y + 40.0:
            continue
        if _under_cover(s):
            continue
        var height := float(sm["height"])
        var puffs := 3 if lod == 0 else 2
        for i in puffs:
            var ph := fposmod(elapsed * 0.22 + float(sm["phase"]) + float(i) / float(puffs), 1.0)
            var y := -ph * 52.0 * zoom * height - 38.0 * zoom
            var x := sin(ph * 5.0 + float(sm["phase"])) * 7.0 * zoom
            var a := (1.0 - ph) * 0.28
            var r := (3.0 + ph * 7.0) * zoom
            draw_circle(s + Vector2(x + 16.0 * zoom, y), r, Color(0.70, 0.72, 0.74, a))


func _draw_city_banner() -> void:
    var city_center := tile_to_screen_center(city_x, city_y)
    if _under_cover(city_center):
        return
    if _khiyar_mode:
        var wave_k := 1.0 + 0.04 * sin(elapsed * 3.4)
        var bw := 68.0 * zoom * wave_k
        KhiyarAssets.draw_sprite(self, "banner", city_center + Vector2(0.0, -104.0 * zoom), bw, _khiyar_weak, false, Color(1, 1, 1, 1), Vector2(0.5, 1.0))
        return
    var flag_base := city_center + Vector2(28.0, -122.0) * zoom
    var wave := sin(elapsed * 3.4) * 0.35
    var pole_h := 38.0 * zoom
    draw_line(flag_base, flag_base + Vector2(0, -pole_h), Color(0.72, 0.55, 0.20, 0.95), maxf(1.2, 1.8 * zoom))
    draw_circle(flag_base + Vector2(0, -pole_h - 2.0 * zoom), 2.2 * zoom, Color(0.95, 0.80, 0.36, 0.95))
    var w := 24.0 * zoom
    var h := 15.0 * zoom
    var top := flag_base + Vector2(0, -pole_h)
    draw_colored_polygon(PackedVector2Array([
        top,
        top + Vector2(w, h * 0.25 + wave * h),
        top + Vector2(w * 0.86, h * 0.55 + wave * h * 0.6),
        top + Vector2(w, h * 0.95 + wave * h * 0.4),
        top + Vector2(0, h),
    ]), Color(0.56, 0.10, 0.15, 0.95))
    draw_line(top + Vector2(w * 0.2, h * 0.15), top + Vector2(w * 0.2, h * 0.88), Color(0.86, 0.68, 0.26, 0.8), maxf(1.0, 1.2 * zoom))


func _draw_resource_sparkles() -> void:
    for f in features:
        var kind := str(f.get("kind", ""))
        if kind != "gold_vein" and kind != "oasis" and kind != "stone_outcrop":
            continue
        var center := tile_to_screen_center(int(f["x"]), int(f["y"]))
        if _under_cover(center):
            continue
        var tw := 0.5 + 0.5 * sin(elapsed * 3.0 + float(int(f["id"])) * 1.3)
        if tw < 0.55:
            continue
        var a := (tw - 0.55) / 0.45
        var p := center + Vector2(-10.0, -42.0) * zoom
        var r := (4.0 + a * 3.0) * zoom
        draw_line(p - Vector2(r, 0), p + Vector2(r, 0), Color(1.0, 0.88, 0.48, 0.8 * a), maxf(1.0, 1.4 * zoom))
        draw_line(p - Vector2(0, r * 1.3), p + Vector2(0, r * 1.3), Color(1.0, 0.88, 0.48, 0.8 * a), maxf(1.0, 1.4 * zoom))


func _draw_khiyar_map_alive(vp: Vector2, lod: int) -> void:
    # Pass 11 liveliness pack (atlas-batched, no transforms): drifting clouds,
    # dense forest groves, mountain mist, the distant volcano and its smoke.
    if not _khiyar_mode:
        return
    for ci in 2:
        var span := vp.x + 560.0
        var cx := fposmod(elapsed * (8.0 + float(ci) * 3.2) + float(ci) * span * 0.47, span) - 280.0
        var cy := vp.y * (0.13 + 0.30 * float(ci)) + sin(elapsed * 0.21 + float(ci) * 1.3) * 18.0
        KhiyarAssets.draw_sprite(self, "cloud_moving", Vector2(cx, cy), (430.0 + 130.0 * float(ci)) * (0.7 + 0.3 * zoom), _khiyar_weak, false, Color(1.0, 0.97, 0.92, 0.32), Vector2(0.5, 0.5))
    for f in _alive_forests:
        var tp: Vector2 = f["tile"]
        var s := _tile_center_screen(tp.x, tp.y)
        if s.x < -140.0 or s.x > vp.x + 140.0 or s.y < -140.0 or s.y > vp.y + 140.0:
            continue
        if _under_cover(s):
            continue
        var sway := sin(elapsed * 0.9 + float(f["phase"])) * 2.0 * zoom
        KhiyarAssets.draw_sprite(self, "forest_dense", s + Vector2(sway, 14.0 * zoom), 118.0 * zoom * float(f["size"]), _khiyar_weak, false, Color(0.96, 1.0, 0.94, 0.92), Vector2(0.5, 1.0))
    if lod <= 1:
        for m in _alive_mists:
            var tp2: Vector2 = m["tile"]
            var s2 := _tile_center_screen(tp2.x, tp2.y)
            if s2.x < -130.0 or s2.x > vp.x + 130.0 or s2.y < -130.0 or s2.y > vp.y + 130.0:
                continue
            var drift := sin(elapsed * 0.27 + float(m["phase"])) * 10.0 * zoom
            var ma := 0.20 + 0.10 * sin(elapsed * 0.52 + float(m["phase"]))
            KhiyarAssets.draw_sprite(self, "mountain_mist", s2 + Vector2(drift, -14.0 * zoom), 150.0 * zoom, _khiyar_weak, false, Color(1, 1, 1, ma), Vector2(0.5, 0.5))
    if _alive_volcano_tile != Vector2.ZERO:
        var vs := _tile_center_screen(_alive_volcano_tile.x, _alive_volcano_tile.y)
        if vs.x > -160.0 and vs.x < vp.x + 160.0 and vs.y > -160.0 and vs.y < vp.y + 160.0 and not _under_cover(vs):
            var vpulse := 0.5 + 0.5 * sin(elapsed * 1.35)
            KhiyarAssets.draw_sprite(self, "volcano_distant", vs + Vector2(0.0, 8.0 * zoom), 132.0 * zoom, _khiyar_weak, false, Color(1.0, 0.95, 0.90, 0.95), Vector2(0.5, 1.0))
            KhiyarAssets.draw_sprite(self, "fx_smoke", vs + Vector2((4.0 + vpulse * 8.0) * zoom, -104.0 * zoom - vpulse * 12.0 * zoom), 42.0 * zoom, _khiyar_weak, false, Color(0.42, 0.36, 0.34, 0.34), Vector2(0.5, 0.5))


func _draw_birds(vp: Vector2) -> void:
    if _khiyar_mode and KhiyarAssets.has_atlas_sprite("birds_flying", _khiyar_weak):
        for i in 2:
            var span := vp.x + 420.0
            var t := fposmod(elapsed * (0.021 + 0.008 * float(i)) + float(i) * 0.43, 1.0)
            var x := lerpf(-160.0, span - 160.0, t)
            var y := vp.y * (0.17 + 0.22 * float(i)) + sin(elapsed * 0.6 + float(i)) * 22.0
            var flap := sin(elapsed * 2.1 + float(i)) * 4.0
            KhiyarAssets.draw_sprite(self, "birds_flying", Vector2(x, y + flap), 118.0 * (0.7 + 0.3 * zoom), _khiyar_weak, false, Color(1, 1, 1, 0.9), Vector2(0.5, 0.5))
        return
    for b in _birds:
        var t := fposmod(elapsed * float(b["speed"]) + float(b["phase"]), 1.0)
        var x := lerpf(-60.0, vp.x + 60.0, t)
        var y := vp.y * (float(b["yoff"]) + sin(elapsed * 0.8 + float(b["phase"])) * float(b["amp"]))
        var flap := sin(elapsed * 6.5 + float(b["phase"])) * 4.5
        var col := Color(0.06, 0.08, 0.11, 0.72)
        var w := 7.0
        draw_polyline(PackedVector2Array([Vector2(x - w, y + flap * 0.3), Vector2(x, y), Vector2(x + w, y + flap * 0.3)]), col, 1.5)
