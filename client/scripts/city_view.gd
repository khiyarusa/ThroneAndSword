extends Control

const CaptureFreeze = preload("res://scripts/capture_freeze.gd")
## Stage 04 living royal city scene. Renders the authoritative Rust city
## snapshot (six buildings, levels, upgrade timers, production) on procedural
## original royal art with continuous animation. One canvas item, batched
## atlas draws, pooled motion, weak-phone friendly.

signal building_selected(kind: String)
signal place_requested(tile: Vector2i)

const GROUND_ATLAS := "res://assets/city/city_ground_atlas.png"
const Royal3DStage = preload("res://scripts/royal3d_stage.gd")
const Royal3DScenes = preload("res://scripts/royal3d_scenes.gd")
const KhiyarAssets = preload("res://scripts/khiyar_assets.gd")

var stage3d = null
var place_mode_kind: String = ""
var _pos_signature: String = ""
var use_3d: bool = true
var _3d_ready: bool = false
var _khiyar_mode: bool = false
var _khiyar_weak: bool = true
var khiyar_ground_tex: Texture2D = null
var khiyar_ground_iso_min: Vector2 = Vector2(-1536.0, -288.0)
var khiyar_ground_iso_size: Vector2 = Vector2(3072.0, 1536.0)
var quality_tier: String = "weak"
const GROUND_META := "res://assets/city/city_ground_atlas.json"
const CITY_ATLAS := "res://assets/city/city_sprites_atlas.png"
const CITY_META := "res://assets/city/city_sprites_atlas.json"
const SCENE_ATLAS := "res://assets/city/scene_atlas.png"
const SCENE_META := "res://assets/city/scene_atlas.json"
const GROUND_WORLD_IMAGE := "res://assets/city/city_ground_world.png"
const GROUND_WORLD_META := "res://assets/city/city_ground_world.json"
const PROPS_ATLAS := "res://assets/city/city_props_atlas.png"
const PROPS_META := "res://assets/city/city_props_atlas.json"

const TILE_W := 128.0
const TILE_H := 64.0
const GRID := 12
const GROUND_WATER := 0
const GROUND_PATH := 1
const GROUND_PLAZA := 2
const GROUND_GARDEN := 3
const GROUND_GRASS := 4
const GROUND_SAND := 5

var ground_kind: PackedInt32Array = PackedInt32Array()
var ground_variant: PackedInt32Array = PackedInt32Array()
var draw_order: PackedInt32Array = PackedInt32Array()
var objects: Array = []
var building_objects: Dictionary = {}
var _label_layout: Dictionary = {}
var building_states: Dictionary = {}
var sim_data: Dictionary = {}

var ground_tex: Texture2D
var city_tex: Texture2D
var ground_rects: Dictionary = {}
var city_rects: Dictionary = {}
var sprite_anchor: Vector2 = Vector2(160, 238)
var ground_world_tex: Texture2D = null
var ground_iso_min: Vector2 = Vector2(-768, 0)
var ground_iso_size: Vector2 = Vector2(1536, 768)
var props_tex: Texture2D = null
var props_rects: Dictionary = {}
var props_anchor: Vector2 = Vector2(64, 108)
var last_prop_draws: int = 0

var strings: Dictionary = {}
var rtl: bool = true
var ui_font: Font
var semi_font: Font
var zoom: float = 0.92
var cam_iso: Vector2 = Vector2(0, 368)

var elapsed: float = 0.0
var hover_kind: String = ""
var selected_kind: String = "keep"
var mouse_pos: Vector2 = Vector2.ZERO
var reduced_motion: bool = false
var last_sprite_draws: int = 0
var last_ground_draws: int = 0

var _walkers: Array = []
var _smokes: Array = []
var _torches: Array = []
var _banners: Array = []
var _birds: Array = []
var _sparkles: Array = []
var _lanterns: Array = []
var _motes: Array = []


func setup(data: Dictionary, all_strings: Dictionary, font_ui: Font, font_semi: Font, is_rtl: bool) -> void:
    sim_data = data
    strings = all_strings
    ui_font = font_ui
    semi_font = font_semi
    rtl = is_rtl
    mouse_filter = Control.MOUSE_FILTER_STOP
    clip_contents = true
    _khiyar_mode = KhiyarAssets.available()
    _khiyar_weak = KhiyarAssets.weak_for_tier(quality_tier)
    if _khiyar_mode:
        use_3d = false
        zoom = 0.68
        cam_iso = Vector2(0.0, 440.0)
    if _khiyar_mode:
        var kg_tex := KhiyarAssets.city_ground_texture()
        if kg_tex != null:
            khiyar_ground_tex = kg_tex
            var kgm := KhiyarAssets.city_ground_meta()
            if not kgm.is_empty():
                var kmin: Array = kgm.get("iso_min", [-1536.0, -288.0])
                var ksize: Array = kgm.get("iso_size", [3072.0, 1536.0])
                khiyar_ground_iso_min = Vector2(float(kmin[0]), float(kmin[1]))
                khiyar_ground_iso_size = Vector2(float(ksize[0]), float(ksize[1]))
    ground_tex = load(GROUND_ATLAS)
    city_tex = load(CITY_ATLAS)
    var gm = JSON.parse_string(FileAccess.get_file_as_string(GROUND_META))
    ground_rects = gm.get("tiles", gm) if gm is Dictionary else {}
    if ResourceLoader.exists(SCENE_ATLAS) and FileAccess.file_exists(SCENE_META):
        # Combined scene atlas: buildings + painted props share one texture (batched).
        city_tex = load(SCENE_ATLAS)
        var cm2 = JSON.parse_string(FileAccess.get_file_as_string(SCENE_META))
        city_rects = cm2.get("sprites", {}) if cm2 is Dictionary else {}
        props_rects = cm2.get("props", {}) if cm2 is Dictionary else {}
        if cm2 is Dictionary:
            var a2 = cm2.get("anchor", [160, 238])
            sprite_anchor = Vector2(float(a2[0]), float(a2[1]))
            var pa2: Array = cm2.get("props_anchor", [64, 108])
            props_anchor = Vector2(float(pa2[0]), float(pa2[1]))
        props_tex = city_tex
    else:
        var cm = JSON.parse_string(FileAccess.get_file_as_string(CITY_META))
        city_rects = cm.get("sprites", {}) if cm is Dictionary else {}
        if cm is Dictionary:
            var a = cm.get("anchor", [160, 238])
            sprite_anchor = Vector2(float(a[0]), float(a[1]))
        if ResourceLoader.exists(PROPS_ATLAS) and FileAccess.file_exists(PROPS_META):
            props_tex = load(PROPS_ATLAS)
            var pm = JSON.parse_string(FileAccess.get_file_as_string(PROPS_META))
            if pm is Dictionary:
                props_rects = pm.get("sprites", {})
                var pa: Array = pm.get("anchor", [64, 108])
                props_anchor = Vector2(float(pa[0]), float(pa[1]))
    if ResourceLoader.exists(GROUND_WORLD_IMAGE) and FileAccess.file_exists(GROUND_WORLD_META):
        ground_world_tex = load(GROUND_WORLD_IMAGE)
        var gmeta = JSON.parse_string(FileAccess.get_file_as_string(GROUND_WORLD_META))
        if gmeta is Dictionary:
            var gmin: Array = gmeta.get("iso_min", [-768, 0])
            var gsize: Array = gmeta.get("iso_size", [1536, 768])
            ground_iso_min = Vector2(float(gmin[0]), float(gmin[1]))
            ground_iso_size = Vector2(float(gsize[0]), float(gsize[1]))
    _parse_buildings()
    _build_ground()
    _build_city_layout()
    _build_motion_pools()


func ensure_3d() -> void:
    # Lazy 3D build: keep 3D scene/viewport off the shell cold-start path and
    # out of hidden-overlay draw/memory budgets until the city is opened.
    if _3d_ready or not use_3d:
        return
    _setup_3d()


func _setup_3d() -> void:
    stage3d = Royal3DStage.new()
    stage3d.name = "RoyalCity3D"
    add_child(stage3d)
    stage3d.setup(Vector2i(1280, 720), "weak")
    Royal3DScenes.build_city(stage3d, sim_data)
    _3d_ready = true
    _sync_3d_camera()
    _update_3d_life(0.0)


func _sync_3d_camera() -> void:
    if not _3d_ready or stage3d == null:
        return
    # City 2D view had a -8px vertical offset; shift the 3D ortho target to match.
    var cam := cam_iso + Vector2(0.0, 8.0 / maxf(zoom, 0.05))
    stage3d.set_iso_camera(cam, zoom, 0.0)


func _update_3d_life(_delta: float) -> void:
    if not _3d_ready or stage3d == null or stage3d.units == null:
        return
    # 3D living routes: outside gate caravans/guards, plaza fountain ring,
    # farm/gold workers and gate roads (clear of 3D building footprints).
    var ring: Array = []
    for i in 6:
        var a := TAU * float(i) / 6.0
        ring.append(Vector2(7.15 + cos(a) * 0.62, 6.20 + sin(a) * 0.50))
    var routes: Array = [
        ["camel", [Vector2(4.2, 12.6), Vector2(4.2, 11.1), Vector2(5.9, 11.1), Vector2(5.9, 12.6)], 0.050, 0.0, 0.46],
        ["camel", [Vector2(10.9, 4.2), Vector2(12.5, 4.2), Vector2(12.5, 5.9), Vector2(10.9, 5.9)], 0.045, 0.5, 0.46],
        ["camel", [Vector2(3.4, 12.9), Vector2(8.0, 12.9), Vector2(8.0, 11.4), Vector2(3.4, 11.4)], 0.042, 0.25, 0.44],
        ["soldier", [Vector2(4.6, 11.35), Vector2(6.4, 11.35), Vector2(6.4, 10.55), Vector2(4.6, 10.55)], 0.060, 0.1, 0.42],
        ["soldier", [Vector2(10.55, 4.6), Vector2(10.55, 6.4), Vector2(11.35, 6.4), Vector2(11.35, 4.6)], 0.058, 0.4, 0.42],
        ["soldier", ring, 0.085, 0.0, 0.42],
        ["soldier", ring, 0.085, 0.5, 0.42],
        ["citizen", ring, 0.072, 0.2, 0.42],
        ["citizen", ring, 0.076, 0.65, 0.42],
        ["citizen", ring, 0.080, 0.85, 0.42],
        ["citizen", [Vector2(2.0, 4.5), Vector2(4.2, 4.5), Vector2(4.2, 5.6), Vector2(2.0, 5.6)], 0.052, 0.15, 0.42],
        ["citizen", [Vector2(2.0, 4.5), Vector2(4.2, 4.5), Vector2(4.2, 5.6), Vector2(2.0, 5.6)], 0.052, 0.65, 0.42],
        ["citizen", [Vector2(1.8, 1.9), Vector2(8.6, 1.9), Vector2(8.6, 2.6), Vector2(1.8, 2.6)], 0.050, 0.3, 0.42],
        ["citizen", [Vector2(1.8, 1.9), Vector2(8.6, 1.9), Vector2(8.6, 2.6), Vector2(1.8, 2.6)], 0.050, 0.75, 0.42],
        ["citizen", [Vector2(9.55, 1.8), Vector2(9.55, 8.2), Vector2(9.25, 8.2), Vector2(9.25, 1.8)], 0.048, 0.1, 0.42],
        ["citizen", [Vector2(1.45, 2.6), Vector2(1.45, 8.4), Vector2(1.75, 8.4), Vector2(1.75, 2.6)], 0.046, 0.55, 0.42],
        ["citizen", [Vector2(6.9, 6.9), Vector2(8.6, 8.6), Vector2(7.0, 9.0), Vector2(6.6, 7.4)], 0.050, 0.35, 0.42],
    ]
    var lists := {"soldier": [], "citizen": [], "camel": []}
    for wi in routes.size():
        var r: Array = routes[wi]
        var route: Array = r[1]
        var t := elapsed * float(r[2]) + float(r[3])
        var p := _route_pos(route, t)
        var p2 := _route_pos(route, t + 0.012)
        var dir := p2 - p
        if dir.length_squared() < 0.000001:
            dir = Vector2(1, 0)
        var heading := atan2(dir.y, dir.x)
        lists[str(r[0])].append({"pos": Vector3(p.x, 0.0, p.y), "heading": heading, "phase": float(wi) * 0.9, "scale": float(r[4]), "moving": 1.0})
    for k in lists.keys():
        stage3d.units.set_instances(k, lists[k])


func update_snapshot(data: Dictionary) -> void:
    sim_data = data
    _parse_buildings()
    var sig := ""
    for kind in ["keep", "farm", "lumber_mill", "quarry", "gold_mine", "barracks"]:
        if building_states.has(kind):
            sig += "%s:%s,%s;" % [kind, str(building_states[kind].get("pos_x", 0)), str(building_states[kind].get("pos_y", 0))]
    if sig != _pos_signature:
        _pos_signature = sig
        _apply_building_positions()
        if _3d_ready:
            rebuild_3d()
    queue_redraw()


func rebuild_3d() -> void:
    if stage3d != null:
        stage3d.queue_free()
        stage3d = null
    _3d_ready = false
    ensure_3d()
    queue_redraw()


func set_locale_data(all_strings: Dictionary, font_ui: Font, font_semi: Font, is_rtl: bool) -> void:
    strings = all_strings
    ui_font = font_ui
    semi_font = font_semi
    rtl = is_rtl
    queue_redraw()


func _s(key: String, fallback: String = "") -> String:
    return str(strings.get(key, fallback if fallback != "" else key))


func _parse_buildings() -> void:
    building_states.clear()
    var buildings: Array = sim_data.get("buildings", [])
    for b in buildings:
        var kind := str(b.get("kind", ""))
        if kind == "":
            continue
        building_states[kind] = {
            "pos_x": float(b.get("pos_x", 0)),
            "pos_y": float(b.get("pos_y", 0)),
            "level": int(b.get("level", 1)),
            "upgrading": bool(b.get("upgrading", false)),
            "remaining_ms": int(b.get("upgrade_remaining_ticks", 0)) * 250,
            "total_ms": maxi(1, int(b.get("upgrade_total_ticks", 1)) * 250),
            "production_per_sec": int(b.get("production_per_tick", 0)) * 4,
            "upgrade_cost": b.get("upgrade_cost", []),
        }


func _apply_building_positions() -> void:
    for kind in building_objects.keys():
        if building_states.has(kind):
            var st: Dictionary = building_states[kind]
            var px := float(st.get("pos_x", 0.0))
            var py := float(st.get("pos_y", 0.0))
            if px > 0.0 and py > 0.0:
                var obj: Dictionary = building_objects[kind]
                obj["x"] = px
                obj["y"] = py
                obj["depth"] = px + py


func _ground_kind_at(x: int, y: int) -> int:
    if x == 0 or y == 0:
        return GROUND_WATER
    if x == 11 or y == 11:
        return GROUND_GRASS if (x + y) % 2 == 0 else GROUND_GARDEN
    if x == 1 or y == 1 or x == 10 or y == 10:
        return GROUND_PATH
    if (x == 2 and y == 2) or (x == 2 and y == 9) or (x == 9 and y == 2) or (x == 9 and y == 9):
        return GROUND_GARDEN
    if (x == 5 and y == 2) or (x == 2 and y == 5) or (x == 5 and y == 9) or (x == 9 and y == 5):
        return GROUND_GARDEN
    if (x + y) % 7 == 0:
        return GROUND_PATH
    return GROUND_PLAZA


func _build_ground() -> void:
    var total := GRID * GRID
    ground_kind = PackedInt32Array()
    ground_kind.resize(total)
    ground_variant = PackedInt32Array()
    ground_variant.resize(total)
    for y in GRID:
        for x in GRID:
            var idx := y * GRID + x
            ground_kind[idx] = _ground_kind_at(x, y)
            ground_variant[idx] = (x * 7 + y * 13 + x * y) % 4
    draw_order = PackedInt32Array()
    draw_order.resize(total)
    var pos := 0
    for s in range(GRID * 2 - 1):
        var x0: int = maxi(0, s - (GRID - 1))
        var x1: int = mini(GRID - 1, s)
        for x in range(x0, x1 + 1):
            draw_order[pos] = (s - x) * GRID + x
            pos += 1


func _add_obj(kind: String, sprite: String, source: String, x: float, y: float, scale_f: float, interactive: bool = false, is_building: bool = false) -> Dictionary:
    var obj := {
        "kind": kind,
        "sprite": sprite,
        "source": source,
        "x": x,
        "y": y,
        "scale": scale_f,
        "interactive": interactive,
        "building": is_building,
        "depth": x + y,
    }
    objects.append(obj)
    if is_building:
        building_objects[kind] = obj
    return obj


func _build_city_layout() -> void:
    objects.clear()
    building_objects.clear()
    if _khiyar_mode:
        _build_khiyar_layout()
        return
    # Main buildings from the authoritative snapshot; layout is fixed visually.
    _add_obj("keep", "keep", "city", 5.55, 4.65, 1.22, true, true)
    _add_obj("farm", "farm_estate", "city", 2.65, 3.05, 0.88, true, true)
    _add_obj("lumber_mill", "lumber_camp", "city", 8.30, 2.95, 0.88, true, true)
    _add_obj("quarry", "stone_outcrop", "city", 8.15, 7.65, 0.84, true, true)
    _add_obj("gold_mine", "gold_vein", "city", 2.85, 7.35, 0.88, true, true)
    _add_obj("barracks", "barracks", "city", 5.45, 8.15, 0.95, true, true)
    # Decorative city structures
    _add_obj("fountain", "fountain", "city", 6.95, 5.85, 0.64, false, false)
    _add_obj("market", "market", "city", 4.10, 6.55, 0.74, false, false)
    _add_obj("house_a", "house_a", "city", 7.35, 4.30, 0.74, false, false)
    _add_obj("house_b", "house_b", "city", 3.85, 2.70, 0.72, false, false)
    _add_obj("palm_grove", "palm_grove", "city", 10.65, 7.20, 0.68, false, false)
    _add_obj("palm_grove", "palm_grove", "city", 0.85, 3.20, 0.62, false, false)
    # Art Pass 2: fuller city quarters - more houses, villas, gardens and towers
    # filling the corners inside the walls so no quarter looks empty.
    _add_obj("house_c", "house_b", "city", 6.75, 2.35, 0.60, false, false)
    _add_obj("house_d", "house_a", "city", 9.00, 5.10, 0.56, false, false)
    _add_obj("house_e", "house_b", "city", 2.15, 5.15, 0.56, false, false)
    _add_obj("house_f", "house_a", "city", 7.45, 7.25, 0.55, false, false)
    _add_obj("house_g", "house_b", "city", 2.30, 8.55, 0.54, false, false)
    _add_obj("house_h", "house_a", "city", 9.35, 8.65, 0.54, false, false)
    _add_obj("market_b", "market", "city", 2.35, 2.20, 0.56, false, false)
    _add_obj("palm_grove", "palm_grove", "city", 9.65, 2.15, 0.54, false, false)
    _add_obj("palm_grove", "palm_grove", "city", 1.65, 8.35, 0.52, false, false)
    _add_obj("tower_b", "tower", "city", 4.25, 10.0, 0.72, false, false)
    _add_obj("tower_c", "tower", "city", 6.75, 10.0, 0.72, false, false)
    # City walls on the perimeter x/y = 1..10
    for x in range(2, 10):
        if x == 5:
            _add_obj("gate", "gate", "city", float(x), 10.0, 0.96, false, false)
        else:
            _add_obj("wall", "wall_x", "city", float(x), 10.0, 0.84, false, false)
        _add_obj("wall", "wall_x", "city", float(x), 1.0, 0.84, false, false)
    for y in range(2, 10):
        if y == 5:
            _add_obj("gate", "gate", "city", 10.0, float(y), 0.90, false, false)
        else:
            _add_obj("wall", "wall_y", "city", 10.0, float(y), 0.84, false, false)
        _add_obj("wall", "wall_y", "city", 1.0, float(y), 0.84, false, false)
    for corner in [[1.0, 1.0], [10.0, 1.0], [1.0, 10.0], [10.0, 10.0]]:
        _add_obj("tower", "tower", "city", corner[0], corner[1], 0.82, false, false)
    # Art pass 1: dense painted micro-detail and life inside the walls.
    var props := [
        ["cypress_big", 2.35, 2.05, 0.62], ["cypress_big", 8.85, 2.10, 0.58], ["cypress_big", 2.20, 8.75, 0.60],
        ["cypress_big", 9.05, 8.85, 0.62], ["cypress_big", 3.55, 7.55, 0.55], ["cypress_big", 7.65, 8.80, 0.58],
        ["cypress_big", 6.35, 1.85, 0.56], ["cypress_big", 9.20, 4.90, 0.54],
        ["tree_round", 3.25, 2.05, 0.64], ["tree_round", 7.95, 3.45, 0.60], ["tree_round", 6.45, 6.15, 0.62],
        ["tree_round", 2.55, 5.15, 0.58], ["tree_round", 8.55, 5.75, 0.58], ["tree_round", 4.55, 8.85, 0.58],
        ["palm_small", 9.15, 3.25, 0.60], ["palm_small", 2.15, 4.10, 0.58],
        ["flowerbed", 2.95, 4.45, 0.58], ["flowerbed", 6.85, 2.45, 0.58], ["flowerbed", 4.30, 5.85, 0.56],
        ["flowerbed", 8.35, 6.15, 0.58], ["flowerbed", 3.05, 8.05, 0.56], ["flowerbed", 7.25, 7.35, 0.56],
        ["flowerbed", 6.05, 3.20, 0.54], ["flowerbed", 4.75, 4.25, 0.52],
        ["bush_big", 3.55, 2.65, 0.52], ["bush_big", 7.20, 2.75, 0.50], ["bush_big", 2.75, 6.75, 0.52],
        ["bush_big", 8.65, 3.90, 0.50], ["bush_big", 5.05, 9.10, 0.50], ["bush_big", 6.75, 8.55, 0.52],
        ["pot_plant", 4.85, 5.35, 0.48], ["pot_plant", 6.35, 5.35, 0.48], ["pot_plant", 5.15, 6.35, 0.46],
        ["pot_plant", 6.15, 6.25, 0.46], ["pot_plant", 4.35, 7.20, 0.44], ["pot_plant", 8.05, 4.95, 0.44],
        ["lantern_post", 4.65, 6.65, 0.52], ["lantern_post", 6.45, 6.90, 0.52], ["lantern_post", 4.20, 9.45, 0.52],
        ["lantern_post", 6.10, 9.45, 0.52], ["lantern_post", 9.45, 4.20, 0.52], ["lantern_post", 9.45, 6.00, 0.52],
        ["market_stall", 3.35, 5.80, 0.56], ["market_stall", 4.75, 7.05, 0.54],
        ["rug", 3.90, 6.35, 0.50], ["rug", 5.35, 7.25, 0.48],
        ["barrels", 3.55, 6.35, 0.46], ["barrels", 8.75, 6.55, 0.44], ["crates", 4.45, 6.95, 0.44],
        ["crates", 2.95, 3.60, 0.42], ["sacks", 4.55, 7.45, 0.44], ["sacks", 7.75, 4.55, 0.42],
        ["cart", 5.10, 9.35, 0.50], ["haystack", 7.40, 8.25, 0.46], ["statue", 5.35, 6.45, 0.52],
        ["banner_pole", 2.75, 9.35, 0.54], ["banner_pole", 7.75, 9.35, 0.54], ["banner_pole", 2.55, 3.25, 0.52],
        ["banner_pole", 9.15, 7.55, 0.52], ["banner_pole", 8.55, 1.45, 0.50], ["banner_pole", 3.45, 1.45, 0.50],
        ["banner_pole", 1.45, 6.55, 0.48], ["banner_pole", 9.55, 9.55, 0.48],
        ["horse", 6.25, 7.85, 0.46], ["camel", 4.55, 9.75, 0.46],
        ["citizen_a", 8.95, 4.55, 0.42], ["citizen_b", 3.35, 4.55, 0.42], ["citizen_c", 6.55, 8.65, 0.42],
        ["soldier", 4.95, 8.65, 0.44], ["soldier", 6.15, 8.65, 0.44],
        ["market_stall", 2.15, 6.95, 0.50], ["market_stall", 8.55, 5.85, 0.48],
        ["rug", 2.85, 7.45, 0.44], ["rug", 8.15, 6.35, 0.42],
        ["barrels", 6.95, 2.95, 0.42], ["barrels", 2.45, 4.65, 0.42], ["crates", 8.65, 7.85, 0.42],
        ["sacks", 5.55, 6.95, 0.42], ["sacks", 3.35, 8.15, 0.40], ["cart", 8.55, 9.25, 0.46],
        ["well", 6.05, 2.55, 0.42], ["lantern_post", 8.35, 8.75, 0.48], ["lantern_post", 3.35, 5.95, 0.48],
    ]
    for pr in props:
        _add_obj("prop_" + str(pr[0]), str(pr[0]), "props", float(pr[1]), float(pr[2]), float(pr[3]), false, false)
    _apply_building_positions()
    objects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        if absf(float(a["depth"]) - float(b["depth"])) < 0.001:
            return false
        return float(a["depth"]) < float(b["depth"])
    )


func _build_motion_pools() -> void:
    _walkers.clear()
    if _khiyar_mode:
        _khiyar_motion_pools()
        return
    var guard_route := [Vector2(4.2, 3.9), Vector2(7.1, 3.9), Vector2(7.1, 6.3), Vector2(4.2, 6.3)]
    _walkers.append({"sprite": "guard", "route": guard_route, "speed": 0.045, "phase": 0.0, "reverse": false})
    _walkers.append({"sprite": "guard", "route": guard_route, "speed": 0.045, "phase": 0.0, "reverse": true})
    _walkers.append({"sprite": "guard", "route": [Vector2(4.2, 9.5), Vector2(5.9, 9.5), Vector2(5.9, 8.7), Vector2(4.2, 8.7)], "speed": 0.06, "phase": 0.3, "reverse": false})
    _walkers.append({"sprite": "worker", "route": [Vector2(2.9, 3.6), Vector2(4.9, 4.6), Vector2(4.9, 5.5), Vector2(2.9, 4.2)], "speed": 0.055, "phase": 0.1, "reverse": false})
    _walkers.append({"sprite": "worker", "route": [Vector2(8.0, 7.2), Vector2(6.3, 6.2), Vector2(6.3, 5.2), Vector2(8.0, 6.2)], "speed": 0.05, "phase": 0.45, "reverse": true})
    _walkers.append({"sprite": "worker", "route": [Vector2(3.1, 6.9), Vector2(4.9, 6.4), Vector2(4.9, 7.0), Vector2(3.1, 7.5)], "speed": 0.052, "phase": 0.7, "reverse": false})
    _walkers.append({"sprite": "camel", "route": [Vector2(4.4, 11.3), Vector2(4.4, 10.0), Vector2(5.6, 10.0), Vector2(5.6, 11.3)], "speed": 0.05, "phase": 0.2, "reverse": false})
    _walkers.append({"sprite": "camel", "route": [Vector2(10.0, 4.4), Vector2(9.3, 4.4), Vector2(9.3, 5.6), Vector2(10.0, 5.6)], "speed": 0.04, "phase": 0.6, "reverse": true})
    _walkers.append({"sprite": "citizen_a", "route": [Vector2(4.0, 4.9), Vector2(6.6, 4.9), Vector2(6.6, 6.0), Vector2(4.0, 6.0)], "speed": 0.038, "phase": 0.15, "reverse": false})
    _walkers.append({"sprite": "citizen_b", "route": [Vector2(4.0, 4.9), Vector2(6.6, 4.9), Vector2(6.6, 6.0), Vector2(4.0, 6.0)], "speed": 0.036, "phase": 0.62, "reverse": true})
    _walkers.append({"sprite": "citizen_c", "route": [Vector2(3.6, 6.9), Vector2(5.2, 6.2), Vector2(6.8, 6.9), Vector2(5.2, 7.6)], "speed": 0.045, "phase": 0.4, "reverse": false})
    _walkers.append({"sprite": "citizen_a", "route": [Vector2(8.4, 4.4), Vector2(9.0, 5.2), Vector2(8.4, 6.2), Vector2(7.6, 5.2)], "speed": 0.042, "phase": 0.8, "reverse": false})
    _walkers.append({"sprite": "citizen_b", "route": [Vector2(2.6, 4.6), Vector2(3.6, 3.8), Vector2(4.8, 4.4), Vector2(3.8, 5.2)], "speed": 0.05, "phase": 0.5, "reverse": false})
    _walkers.append({"sprite": "soldier", "route": [Vector2(5.0, 9.55), Vector2(6.0, 9.55), Vector2(6.0, 8.9), Vector2(5.0, 8.9)], "speed": 0.055, "phase": 0.25, "reverse": true})
    _walkers.append({"sprite": "soldier", "route": [Vector2(4.0, 9.0), Vector2(7.2, 9.0), Vector2(7.2, 8.4), Vector2(4.0, 8.4)], "speed": 0.048, "phase": 0.05, "reverse": false})
    _lanterns.clear()
    for lp in [Vector2(4.65, 6.65), Vector2(6.45, 6.90), Vector2(4.20, 9.45), Vector2(6.10, 9.45), Vector2(9.45, 4.20), Vector2(9.45, 6.00)]:
        _lanterns.append({"pos": lp, "phase": float(_lanterns.size()) * 1.3})
    _motes.clear()
    for i in 18:
        _motes.append({"phase": float(i) * 0.37, "x": 0.08 + float((i * 37) % 84) / 100.0, "y": 0.22 + float((i * 53) % 55) / 100.0, "speed": 0.018 + float(i % 5) * 0.004, "size": 1.6 + float(i % 3) * 0.6})
    _smokes.clear()
    _smokes.append({"pos": Vector2(7.35, 4.30), "h": 0.82, "phase": 0.2, "size": 1.0})
    _smokes.append({"pos": Vector2(3.85, 2.70), "h": 0.62, "phase": 1.4, "size": 0.8})
    _smokes.append({"pos": Vector2(5.55, 4.65), "h": 1.55, "phase": 0.7, "size": 0.8})
    _smokes.append({"pos": Vector2(5.45, 8.15), "h": 0.86, "phase": 2.1, "size": 0.85})
    _torches.clear()
    _torches.append({"pos": Vector2(4.78, 10.20), "scale": 1.0, "phase": 0.0})
    _torches.append({"pos": Vector2(5.22, 10.20), "scale": 1.0, "phase": 1.3})
    _torches.append({"pos": Vector2(5.55, 5.42), "scale": 0.9, "phase": 1.7})
    _banners.clear()
    _banners.append({"pos": Vector2(5.55, 4.65), "h": 1.78, "size": 1.15, "phase": 0.0})
    _banners.append({"pos": Vector2(1.0, 10.0), "h": 1.02, "size": 0.72, "phase": 1.8})
    _banners.append({"pos": Vector2(10.0, 10.0), "h": 1.02, "size": 0.72, "phase": 2.2})
    _banners.append({"pos": Vector2(5.0, 10.0), "h": 1.05, "size": 0.85, "phase": 0.4})
    _birds.clear()
    for i in 3:
        _birds.append({"phase": float(i) * 2.2, "speed": 0.05 + float(i) * 0.013, "yoff": 0.16 + float(i) * 0.08, "amp": 0.05})
    _sparkles.clear()
    _sparkles.append({"pos": Vector2(6.95, 5.85), "kind": "fountain", "phase": 0.3})
    _sparkles.append({"pos": Vector2(2.85, 7.35), "kind": "gold", "phase": 1.1})
    _sparkles.append({"pos": Vector2(2.65, 3.05), "kind": "farm", "phase": 2.0})
    _sparkles.append({"pos": Vector2(8.15, 7.65), "kind": "stone", "phase": 0.8})


func tile_to_screen(tile: Vector2) -> Vector2:
    var iso := Vector2((tile.x - tile.y) * TILE_W * 0.5, (tile.x + tile.y + 1.0) * TILE_H * 0.5)
    return size * 0.5 + Vector2(0.0, -8.0) + (iso - cam_iso) * zoom


func _sprite_rect(source: String, name: String) -> Rect2:
    if source == "props":
        var pr = props_rects.get(name, null)
        if pr == null:
            return Rect2(0, 0, 128, 128)
        return Rect2(float(pr[0]), float(pr[1]), float(pr[2]), float(pr[3]))
    var r = city_rects.get(name, null)
    if r == null:
        return Rect2(0, 0, 320, 320)
    return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


func _sprite_dest(center: Vector2, sprite_name: String, scale_f: float) -> Rect2:
    var eff := scale_f * zoom
    var is_prop := props_rects.has(sprite_name)
    var src := _sprite_rect("props" if is_prop else "city", sprite_name)
    var anchor := (props_anchor if is_prop else sprite_anchor) * eff
    var sz := Vector2(src.size.x, src.size.y) * eff if not is_prop else Vector2(128.0, 128.0) * eff
    return Rect2(center - anchor, sz)


func _prop_dest(center: Vector2, scale_f: float) -> Rect2:
    var eff := scale_f * zoom
    return Rect2(center - props_anchor * eff, Vector2(128.0, 128.0) * eff)


func iso_to_screen_city(iso: Vector2) -> Vector2:
    return size * 0.5 + Vector2(0.0, -8.0) + (iso - cam_iso) * zoom


func _draw_object_dest(obj: Dictionary) -> Rect2:
    var center := tile_to_screen(Vector2(float(obj["x"]), float(obj["y"])))
    var eff: float = float(obj["scale"]) * zoom * (1.035 if str(obj["kind"]) == hover_kind else 1.0)
    if str(obj.get("source", "city")) == "khiyar":
        var ns := KhiyarAssets.natural_size(str(obj["sprite"]), false)
        if ns.x <= 0.0:
            ns = Vector2(400, 440)
        var sz := ns * eff
        return Rect2(center + Vector2(0.0, 10.0 * zoom) - Vector2(sz.x * 0.5, sz.y), sz)
    var src := _sprite_rect(str(obj["source"]), str(obj["sprite"]))
    var is_prop := str(obj["source"]) == "props"
    var sz := Vector2(src.size.x, src.size.y) * eff
    var anchor := (props_anchor if is_prop else sprite_anchor) * eff
    return Rect2(center - anchor, sz)


func _khiyar_motion_pools() -> void:
    # City life anchored to the compact walled city (pass 08): braziers (fx_fire),
    # banners, chimney smoke, sparkles, birds and dust motes; outer-ring hearths
    # sit on the countryside belt.
    _walkers.clear()
    # pass 08: real walkers on the ring street and bazaar (delivered life sprites)
    # — citizens groups, patrolling infantry/spearmen and a mounted guard.
    var ring_route: Array = [Vector2(5.60, 2.75), Vector2(8.45, 5.60), Vector2(5.60, 8.45), Vector2(2.75, 5.60)]
    _walkers.append({"sprite": "citizens", "route": [Vector2(5.00, 6.30), Vector2(6.50, 6.30), Vector2(6.90, 7.30), Vector2(5.30, 7.30)], "speed": 0.036, "phase": 0.0, "reverse": false, "scale": 0.30})
    _walkers.append({"sprite": "citizens", "route": [Vector2(3.00, 7.80), Vector2(4.40, 8.00), Vector2(5.00, 7.00), Vector2(3.40, 6.90)], "speed": 0.030, "phase": 0.45, "reverse": true, "scale": 0.28})
    _walkers.append({"sprite": "infantry_idle", "route": ring_route, "speed": 0.045, "phase": 0.15, "reverse": false, "scale": 0.25})
    _walkers.append({"sprite": "spearmen_idle", "route": ring_route, "speed": 0.040, "phase": 0.62, "reverse": true, "scale": 0.25})
    _walkers.append({"sprite": "cavalry_idle", "route": [Vector2(5.60, 2.55), Vector2(8.65, 5.60), Vector2(5.60, 8.65), Vector2(2.55, 5.60)], "speed": 0.050, "phase": 0.30, "reverse": false, "scale": 0.27})
    # Pass 10: outside-wall life (delivered pass-10 walkers) along both gate
    # roads, the farm belt and the canal — citizens, guards, carts, a camel
    # caravan, a water carrier, a child with a dog and a fishing boat.
    var main_road: Array = [Vector2(5.60, 9.95), Vector2(5.60, 13.70)]
    var side_road: Array = [Vector2(9.95, 5.60), Vector2(13.70, 5.60)]
    var field_w: Array = [Vector2(2.90, 10.60), Vector2(4.10, 11.70), Vector2(3.30, 12.75), Vector2(1.35, 11.45)]
    var field_e: Array = [Vector2(11.25, 8.15), Vector2(12.85, 8.70), Vector2(12.45, 9.65), Vector2(10.95, 9.30)]
    var canal_route: Array = [Vector2(2.55, 12.85), Vector2(1.65, 11.90), Vector2(0.55, 10.65)]
    _walkers.append({"sprite": "citizen_walk", "route": main_road, "speed": 0.040, "phase": 0.05, "reverse": false, "scale": 0.28})
    _walkers.append({"sprite": "citizen_walk", "route": main_road, "speed": 0.034, "phase": 0.55, "reverse": true, "scale": 0.26})
    _walkers.append({"sprite": "guard_patrol", "route": main_road, "speed": 0.030, "phase": 0.28, "reverse": true, "scale": 0.30})
    _walkers.append({"sprite": "guard_patrol", "route": side_road, "speed": 0.030, "phase": 0.12, "reverse": false, "scale": 0.30})
    _walkers.append({"sprite": "horse_cart", "route": main_road, "speed": 0.026, "phase": 0.74, "reverse": true, "scale": 0.30})
    _walkers.append({"sprite": "camel_caravan", "route": side_road, "speed": 0.024, "phase": 0.36, "reverse": false, "scale": 0.34})
    _walkers.append({"sprite": "citizen_walk", "route": side_road, "speed": 0.038, "phase": 0.82, "reverse": true, "scale": 0.26})
    _walkers.append({"sprite": "worker_cart", "route": field_w, "speed": 0.050, "phase": 0.20, "reverse": false, "scale": 0.28})
    _walkers.append({"sprite": "worker_cart", "route": field_e, "speed": 0.046, "phase": 0.66, "reverse": true, "scale": 0.28})
    _walkers.append({"sprite": "woman_water_jar", "route": canal_route, "speed": 0.055, "phase": 0.42, "reverse": false, "scale": 0.26})
    _walkers.append({"sprite": "woman_water_jar", "route": field_e, "speed": 0.052, "phase": 0.14, "reverse": false, "scale": 0.25})
    _walkers.append({"sprite": "child_dog", "route": field_w, "speed": 0.075, "phase": 0.86, "reverse": true, "scale": 0.22})
    _walkers.append({"sprite": "child_dog", "route": main_road, "speed": 0.070, "phase": 0.40, "reverse": false, "scale": 0.22})
    _walkers.append({"sprite": "fishing_boat", "route": canal_route, "speed": 0.014, "phase": 0.30, "reverse": false, "scale": 0.30})
    _lanterns.clear()
    _motes.clear()
    for i in 18:
        _motes.append({"phase": float(i) * 0.37, "x": 0.08 + float((i * 37) % 84) / 100.0, "y": 0.22 + float((i * 53) % 55) / 100.0, "speed": 0.018 + float(i % 5) * 0.004, "size": 1.6 + float(i % 3) * 0.6})
    _smokes.clear()
    _smokes.append({"pos": Vector2(5.60, 4.55), "h": 1.35, "phase": 0.2, "size": 1.0})
    _smokes.append({"pos": Vector2(7.55, 4.95), "h": 0.78, "phase": 1.4, "size": 0.8})
    _smokes.append({"pos": Vector2(7.50, 2.85), "h": 0.85, "phase": 2.1, "size": 0.85})
    # (pass 10: outer-ring islet smoke removed — the farm belt is open fields)
    _torches.clear()
    # torches flanking the royal main gate, side gate, keep, forge and market
    _torches.append({"pos": Vector2(5.22, 9.62), "scale": 0.95, "phase": 0.0})
    _torches.append({"pos": Vector2(5.98, 9.62), "scale": 0.95, "phase": 1.3})
    _torches.append({"pos": Vector2(5.35, 4.45), "scale": 0.85, "phase": 1.7})
    _torches.append({"pos": Vector2(9.62, 5.15), "scale": 0.80, "phase": 2.2})
    _torches.append({"pos": Vector2(9.62, 6.05), "scale": 0.80, "phase": 0.6})
    _torches.append({"pos": Vector2(2.85, 8.35), "scale": 0.70, "phase": 1.1})
    _torches.append({"pos": Vector2(8.40, 3.95), "scale": 0.70, "phase": 2.6})
    _banners.clear()
    _banners.append({"pos": Vector2(5.60, 4.70), "h": 1.90, "size": 1.15, "phase": 0.0})
    _banners.append({"pos": Vector2(7.50, 2.85), "h": 1.10, "size": 0.72, "phase": 1.8})
    _banners.append({"pos": Vector2(5.60, 9.85), "h": 1.15, "size": 0.85, "phase": 0.4})
    _banners.append({"pos": Vector2(9.85, 5.60), "h": 1.05, "size": 0.72, "phase": 2.2})
    _birds.clear()
    for i in 3:
        _birds.append({"phase": float(i) * 2.2, "speed": 0.05 + float(i) * 0.013, "yoff": 0.16 + float(i) * 0.08, "amp": 0.05})
    _sparkles.clear()
    _sparkles.append({"pos": Vector2(3.60, 7.70), "kind": "gold", "phase": 1.1})
    _sparkles.append({"pos": Vector2(2.60, 5.40), "kind": "farm", "phase": 2.0})
    _sparkles.append({"pos": Vector2(8.30, 7.30), "kind": "stone", "phase": 0.8})
    # pass 10: farm-belt sparkles on the plowed fields (the islet anchors moved)
    _sparkles.append({"pos": Vector2(2.15, 10.95), "kind": "farm", "phase": 0.3})
    _sparkles.append({"pos": Vector2(12.60, 8.95), "kind": "farm", "phase": 1.5})
    _sparkles.append({"pos": Vector2(1.65, 11.90), "kind": "gold", "phase": 2.6})


func set_quality_tier(tier: String) -> void:
    quality_tier = tier
    _khiyar_weak = KhiyarAssets.weak_for_tier(tier)
    queue_redraw()


func _city_pt(px: float, py: float, k: float) -> Vector2:
    # Pass 08: compact walled city — interior life/anchors are pulled toward the
    # walled core (centre 5.6,5.6) while the countryside belt stays outside.
    return Vector2(5.6 + (px - 5.5) * k, 5.6 + (py - 5.5) * k)


func _build_khiyar_layout() -> void:
    # Khiyar royal city set (delivered pack, as-is) on the isometric diamond grid.
    # Pass 08: ONE dense walled city — every building sits inside a continuous
    # wall ring built from the delivered wall_* pieces (corners, segments, main
    # and side gates, moat wall, platform, tall tower); the city centre is at
    # tile (5.6, 5.6) with the wall line at 1.6..9.6 on both tile axes.
    # Interactive authoritative buildings first (compact anchors inside walls).
    # Pass 09: larger buildings spread across the whole walled interior so the
    # city reads as ONE dense royal city (no tiny blocks on empty dirt).
    _add_obj("keep", "keep", "khiyar", 5.60, 4.55, 0.86, true, true)
    _add_obj("farm", "farm", "khiyar", 2.35, 4.85, 0.68, true, true)
    _add_obj("lumber_mill", "lumber", "khiyar", 4.15, 2.40, 0.66, true, true)
    _add_obj("quarry", "quarry", "khiyar", 8.55, 7.55, 0.66, true, true)
    _add_obj("gold_mine", "gold_mine", "khiyar", 2.95, 7.55, 0.66, true, true)
    _add_obj("barracks", "barracks", "khiyar", 7.95, 4.65, 0.66, true, true)
    # Royal quarter: temple, warehouse, market, hospital inside the walls.
    _add_obj("market", "market", "khiyar", 2.55, 8.35, 0.56, false, false)
    _add_obj("hospital", "hospital", "khiyar", 6.30, 7.75, 0.54, false, false)
    _add_obj("temple", "temple", "khiyar", 7.70, 2.55, 0.58, false, false)
    _add_obj("warehouse", "warehouse", "khiyar", 2.55, 3.05, 0.54, false, false)
    # --- continuous wall ring (pass 08 pack): the delivered wall_* pieces are
    # assembled on a 1-tile pitch so neighbouring pieces overlap into one
    # unbroken royal curtain wall around the diamond x/y = 1.6..9.6.
    # Depth = x + y sorts far walls behind the inner buildings and near walls in
    # front of them, so the ring always frames the city.
    var wx0 := 1.60
    var wx1 := 9.60
    var wy0 := 1.60
    var wy1 := 9.60
    var ws := 0.44
    var wka := _add_obj("wall_k_a", "wall_corner_tower", "khiyar", wx0, wy0, ws + 0.04, false, false)
    wka["flip"] = true
    _add_obj("wall_k_b", "wall_corner_tower", "khiyar", wx1, wy0, ws + 0.04, false, false)
    var wkd := _add_obj("wall_k_d", "wall_corner_tower", "khiyar", wx0, wy1, ws + 0.04, false, false)
    wkd["flip"] = true
    _add_obj("wall_k_c", "wall_tower_tall", "khiyar", wx1, wy1, ws + 0.08, false, false)
    # far edge, top-right (y = wy0, +x): unflipped wall segments
    for i in 8:
        var tx := wx0 + 0.5 + float(i)
        _add_obj("wall_t_%d" % i, "wall_segment", "khiyar", tx, wy0, ws, false, false)
    # far edge, top-left (x = wx0, +y): mirrored wall segments
    for i in 8:
        var ty := wy0 + 0.5 + float(i)
        var wl := _add_obj("wall_l_%d" % i, "wall_segment", "khiyar", wx0, ty, ws, false, false)
        wl["flip"] = true
    # near edge, front-left (y = wy1, +x): curve, segments, moat wall, royal main gate
    var edge_pieces: Array = [[2.1, "wall_curve", ws], [3.2, "wall_segment", ws], [4.3, "wall_moat_segment", ws], [6.9, "wall_moat_segment", ws], [8.0, "wall_segment", ws], [9.1, "wall_segment", ws]]
    for entry in edge_pieces:
        _add_obj("wall_f_%s" % str(entry[0]), str(entry[1]), "khiyar", float(entry[0]), wy1, float(entry[2]), false, false)
    _add_obj("gate", "city_gate_open", "khiyar", 5.60, wy1, ws + 0.08, false, false)
    # near edge, front-right (x = wx1, +y): mirrored curve, segments, moat + side gate
    for entry in edge_pieces:
        var wr := _add_obj("wall_r_%s" % str(entry[0]), str(entry[1]), "khiyar", wx1, float(entry[0]), float(entry[2]), false, false)
        wr["flip"] = true
    var wsg := _add_obj("side_gate", "wall_side_gate", "khiyar", wx1, 5.60, ws + 0.08, false, false)
    wsg["flip"] = true
    # inner military platform beside the barracks
    _add_obj("wall_platform_k", "wall_platform", "khiyar", 7.10, 5.90, 0.34, false, false)
    # Pass 08: the 12 delivered district buildings packed inside the walls on
    # the paved ring around the royal core (same anchors as prepare_khiyar
    # CITY_DISTRICTS so streets/plaza pads sit under every district).
    var districts: Array = [
        ["district_academy", "academy", 4.30, 3.75, 0.52],
        ["district_library", "library", 6.20, 3.20, 0.52],
        ["district_forge", "forge", 8.65, 3.75, 0.52],
        ["district_archery", "archer_tower", 8.75, 5.55, 0.50],
        ["district_alliance", "alliance_hall", 7.45, 8.05, 0.54],
        ["district_horses", "horse_farm", 4.95, 8.65, 0.54],
        ["district_moat", "moat_wall", 8.35, 8.85, 0.52],
        ["district_stable", "stable", 2.30, 6.55, 0.52],
        ["district_treasury", "treasury", 4.15, 6.15, 0.50],
        ["district_bath", "bathhouse", 3.55, 9.15, 0.50],
        ["district_harbor", "harbor", 2.05, 9.05, 0.50],
        ["district_mint", "mint", 5.15, 6.75, 0.50],
    ]
    for di in districts:
        var dobj := _add_obj(str(di[0]), str(di[1]), "khiyar", float(di[2]), float(di[3]), float(di[4]), false, false)
        dobj["district"] = true
    # Pass 09 pack: delivered dense city fill pieces (housing rows, busy market,
    # crowded central square) so every gap inside the walls reads as living city.
    _add_obj("fill_houses_a", "dense_houses_row", "khiyar", 3.05, 2.05, 0.47, false, false)
    _add_obj("fill_houses_b", "dense_houses_row", "khiyar", 6.95, 2.10, 0.47, false, false)
    _add_obj("fill_houses_c", "dense_houses_row", "khiyar", 4.45, 9.20, 0.45, false, false)
    _add_obj("fill_market", "busy_market", "khiyar", 4.85, 7.55, 0.52, false, false)
    _add_obj("fill_square", "city_square_crowd", "khiyar", 5.60, 6.75, 0.58, false, false)
    # City life (delivered pass-02 sprites): fountain, statues, lamps, palms,
    # cypresses, bazaar stalls, well, crates, carts, bunting, braziers, citizens.
    # Anchors below are the pass-07 spread, pulled into the walled city (k=0.68).
    var life_list: Array = [
        # pass 12: delivered living street crowd + garden trees inside the walls,
        # plus the countryside farm and road caravan outside the wall.
        ["life_crowd_a", "city_street_crowd", 2.60, 7.45, 0.42],
        ["life_crowd_b", "city_street_crowd", 7.95, 6.35, 0.42],
        ["life_crowd_c", "city_street_crowd", 6.45, 9.35, 0.40],
        ["life_garden_a", "city_garden_trees", 4.35, 3.10, 0.34],
        ["life_garden_b", "city_garden_trees", 7.65, 2.75, 0.34],
        ["life_farm_a", "farm_outside_wall", 1.70, 10.90, 0.44],
        ["life_farm_b", "farm_outside_wall", 8.35, 11.25, 0.42],
        ["life_caravan_a", "road_caravan_outside", 3.35, 12.25, 0.42],
        ["life_caravan_b", "road_caravan_outside", 6.05, 12.55, 0.40],
        # pass 09: central plaza crowd sprite carries the fountain + citizens
        ["life_statue_a", "lion_statue", 4.35, 6.35, 0.26],
        ["life_statue_b", "lion_statue", 7.35, 4.75, 0.24],
        ["life_lamp_a", "street_lamp", 4.55, 4.75, 0.24],
        ["life_lamp_b", "street_lamp", 6.55, 7.35, 0.24],
        ["life_lamp_c", "street_lamp", 3.55, 8.95, 0.22],
        ["life_lamp_d", "street_lamp", 8.65, 8.45, 0.22],
        ["life_lamp_e", "street_lamp", 7.15, 4.35, 0.22],
        ["life_palm_a", "palm", 2.15, 3.95, 0.32],
        ["life_palm_b", "palm", 8.75, 4.05, 0.30],
        ["life_palm_c", "palm", 5.05, 9.45, 0.30],
        ["life_palm_d", "palm", 1.55, 6.75, 0.28],
        ["life_palm_e", "palm", 9.05, 6.45, 0.26],
        ["life_cypress_a", "cypress", 1.65, 4.30, 0.30],
        ["life_cypress_b", "cypress", 8.95, 2.15, 0.28],
        ["life_cypress_c", "cypress", 6.85, 1.45, 0.26],
        ["life_cypress_d", "cypress", 1.45, 8.85, 0.24],
        ["life_stall_a", "market_stall", 4.05, 9.25, 0.28],
        ["life_stall_b", "market_stall", 7.25, 8.75, 0.26],
        ["life_well", "well", 3.35, 6.75, 0.24],
        ["life_crates_a", "crates", 4.65, 3.35, 0.22],
        ["life_crates_b", "crates", 8.55, 8.75, 0.22],
        ["life_cart_a", "cart", 6.15, 8.95, 0.26],
        ["life_cart_b", "cart", 3.25, 4.05, 0.24],
        ["life_bunting_a", "bunting", 8.35, 8.65, 0.36],
        ["life_bunting_b", "bunting", 5.45, 7.45, 0.32],
        ["life_brazier_a", "brazier", 4.25, 6.95, 0.20],
        ["life_brazier_b", "brazier", 6.85, 6.05, 0.20],
        ["life_citizens_a", "citizens", 5.65, 5.95, 0.24],
        ["life_citizens_b", "citizens", 6.75, 8.15, 0.22],
        ["life_citizens_c", "citizens", 3.65, 7.55, 0.22],
        ["life_citizens_d", "citizens", 4.95, 8.85, 0.22],
        # pass 07: district-belt life so the ring street between the 12 districts
        # is alive (lamps, stalls, carts, citizens, crates, trees, braziers)
        ["life_lamp_f", "street_lamp", 5.50, 0.90, 0.24],
        ["life_lamp_g", "street_lamp", 2.60, 4.30, 0.24],
        ["life_lamp_h", "street_lamp", 8.60, 4.50, 0.24],
        ["life_lamp_i", "street_lamp", 10.30, 6.30, 0.24],
        ["life_stall_c", "market_stall", 4.30, 9.10, 0.28],
        ["life_stall_d", "market_stall", 7.60, 8.70, 0.26],
        ["life_stall_e", "market_stall", 1.30, 7.60, 0.26],
        ["life_cart_c", "cart", 9.40, 0.60, 0.26],
        ["life_cart_d", "cart", 3.60, 9.45, 0.24],
        ["life_citizens_e", "citizens", 6.15, 1.15, 0.24],
        ["life_citizens_f", "citizens", 8.05, 4.95, 0.22],
        ["life_citizens_g", "citizens", 1.65, 8.20, 0.22],
        ["life_crates_c", "crates", 10.10, 6.80, 0.22],
        ["life_crates_d", "crates", 2.20, 4.70, 0.22],
        ["life_palm_i", "palm", 3.20, 1.30, 0.28],
        ["life_palm_j", "palm", 9.80, 5.10, 0.26],
        ["life_cypress_i", "cypress", 4.60, 9.60, 0.24],
        ["life_cypress_j", "cypress", 0.90, 8.30, 0.24],
        ["life_bunting_c", "bunting", 5.30, 1.40, 0.34],
        ["life_brazier_c", "brazier", 10.60, 3.80, 0.20],
        ["life_brazier_d", "brazier", 3.00, 8.60, 0.20],
        # pass 09: extra dense-city street life filling every district gap
        ["life_stall_f", "market_stall", 2.10, 8.30, 0.26],
        ["life_stall_g", "market_stall", 6.90, 8.70, 0.26],
        ["life_stall_h", "market_stall", 3.70, 3.30, 0.24],
        ["life_cart_e", "cart", 7.20, 7.60, 0.26],
        ["life_cart_f", "cart", 1.60, 5.30, 0.24],
        ["life_citizens_h", "citizens", 6.60, 6.10, 0.24],
        ["life_citizens_i", "citizens", 4.20, 5.30, 0.22],
        ["life_citizens_j", "citizens", 8.10, 4.00, 0.22],
        ["life_citizens_k", "citizens", 2.80, 7.10, 0.22],
        ["life_lamp_j", "street_lamp", 6.10, 5.60, 0.24],
        ["life_lamp_k", "street_lamp", 3.90, 7.40, 0.24],
        ["life_lamp_l", "street_lamp", 7.60, 3.60, 0.24],
        ["life_lamp_m", "street_lamp", 4.90, 4.80, 0.22],
        ["life_palm_k", "palm", 8.80, 6.90, 0.28],
        ["life_palm_l", "palm", 1.90, 6.00, 0.26],
        ["life_crates_e", "crates", 5.20, 2.90, 0.22],
        ["life_crates_f", "crates", 8.20, 8.20, 0.22],
        ["life_bunting_d", "bunting", 6.60, 4.40, 0.32],
        ["life_bunting_e", "bunting", 3.10, 6.90, 0.32],
        ["life_brazier_e", "brazier", 6.80, 8.60, 0.20],
        ["life_cypress_k", "cypress", 7.30, 5.10, 0.24],
        ["life_tree_k", "trees", 2.70, 2.60, 0.24],
        ["life_tree_l", "trees", 8.50, 6.30, 0.24],
        ["life_statue_c", "lion_statue", 5.00, 8.20, 0.24],
        ["life_statue_d", "lion_statue", 6.20, 5.00, 0.24],
    ]
    # Pass 10: the separated outer scenery islets are gone. The countryside is
    # ONE continuous farm belt built from the ground (canal, both gate roads,
    # tilled soil aprons), the delivered plowed fields + stone roads drawn in
    # _draw_khiyar_countryside_ground and the countryside walkers in
    # _khiyar_motion_pools. Only the green belt of delivered trees stays here.
    var outer_scenery: Array = []
    # outer green belt (trees/palms/cypress) on the country band outside the walls
    var outer_green: Array = [
        ["life_tree_a", "trees", 0.02, 5.80, 0.26],
        ["life_tree_b", "trees", 5.20, 0.45, 0.24],
        ["life_tree_c", "trees", 7.41, -0.91, 0.26],
        ["life_tree_d", "trees", 9.83, 0.07, 0.24],
        ["life_tree_e", "trees", 13.61, 3.76, 0.26],
        ["life_tree_f", "trees", 12.39, 8.31, 0.26],
        ["life_tree_g", "trees", 8.57, 12.13, 0.24],
        ["life_tree_h", "trees", 4.10, 12.93, 0.24],
        ["life_tree_i", "trees", 1.68, 11.61, 0.24],
        ["life_tree_j", "trees", 0.53, 9.02, 0.22],
        ["life_palm_f", "palm", 11.95, 1.68, 0.26],
        ["life_palm_g", "palm", 14.03, 6.39, 0.26],
        ["life_palm_h", "palm", 6.73, 13.36, 0.22],
        ["life_cypress_e", "cypress", 3.84, 2.32, 0.24],
        ["life_cypress_f", "cypress", 1.52, 3.56, 0.22],
        ["life_cypress_g", "cypress", -0.01, 6.78, 0.23],
        ["life_cypress_h", "cypress", 12.39, 8.31, 0.22],
        # pass 09: outer belt greenery ringing the countryside
        ["life_tree_k", "trees", 1.20, 1.90, 0.24],
        ["life_tree_l", "trees", 8.60, 0.40, 0.24],
        ["life_tree_m", "trees", 11.90, 5.20, 0.24],
        ["life_tree_n", "trees", 6.20, 12.90, 0.24],
        ["life_tree_o", "trees", 0.10, 8.40, 0.22],
        ["life_palm_i", "palm", 12.80, 9.60, 0.24],
        ["life_palm_j", "palm", 4.20, 0.60, 0.24],
        ["life_cypress_i", "cypress", 10.40, 12.20, 0.22],
        ["life_cypress_j", "cypress", -0.60, 4.20, 0.22],
        ["life_tree_p", "trees", 4.10, -0.60, 0.28],
        ["life_tree_q", "trees", 9.20, -1.80, 0.26],
        ["life_tree_r", "trees", 13.10, 4.90, 0.26],
        ["life_tree_s", "trees", 9.60, 12.80, 0.26],
        ["life_tree_t", "trees", 2.20, 12.40, 0.26],
        ["life_palm_k", "palm", 11.10, 11.40, 0.26],
        ["life_palm_l", "palm", -1.30, 5.40, 0.24],
        ["life_cypress_k", "cypress", 12.80, 1.60, 0.24],
        # pass 10: tree belts framing the farm plots and both gate roads
        ["life_tree_u", "trees", 1.70, 9.90, 0.24],
        ["life_tree_v", "trees", 0.90, 11.60, 0.24],
        ["life_tree_w", "trees", 2.90, 12.90, 0.24],
        ["life_tree_x", "trees", 4.60, 13.40, 0.26],
        ["life_tree_y", "trees", 11.00, 7.40, 0.24],
        ["life_tree_z", "trees", 12.30, 7.60, 0.24],
        ["life_tree_aa", "trees", 13.40, 8.20, 0.24],
        ["life_tree_ab", "trees", 13.00, 9.70, 0.26],
        ["life_tree_ac", "trees", 10.40, 10.20, 0.24],
        ["life_tree_ad", "trees", 6.90, 12.40, 0.24],
        ["life_tree_ae", "trees", 7.90, 11.60, 0.24],
        ["life_cypress_l", "cypress", 3.90, 13.40, 0.22],
        ["life_palm_m", "palm", 12.90, 10.90, 0.24],
        ["life_palm_n", "palm", 1.40, 12.70, 0.22],
    ]
    # Pass 13: Khiyar's delivered living-outside vignettes (wheat farm with
    # farmer, road caravan, village, watermill on the canal, orchard, market
    # outside the gate, stone bridge, watch hill with flag) ring the wall so the
    # countryside outside the city is alive — no empty grass.
    var outside_life: Array = [
        ["life_out_wheat_w", "wheat_farm_farmer", 2.05, 11.25, 0.46],
        ["life_out_wheat_e", "wheat_farm_farmer", 11.35, 8.60, 0.46],
        ["life_out_caravan_s", "dirt_road_caravan", 5.75, 11.95, 0.46],
        ["life_out_caravan_e", "dirt_road_caravan", 10.25, 10.35, 0.42],
        ["life_out_village_ne", "village_outside", 12.10, 3.35, 0.50],
        ["life_out_village_nw", "village_outside", 0.55, 2.70, 0.44],
        ["life_out_watermill", "watermill_river", 0.95, 9.30, 0.48],
        ["life_out_watermill_s", "watermill_river", 2.80, 13.05, 0.42],
        ["life_out_orchard_e", "orchard_trees", 12.85, 6.55, 0.48],
        ["life_out_orchard_n", "orchard_trees", 1.45, 1.55, 0.42],
        ["life_out_market_w", "market_outside_gate", 4.15, 10.55, 0.46],
        ["life_out_market_e", "market_outside_gate", 7.25, 10.20, 0.44],
        ["life_out_bridge", "stone_bridge_river", 0.05, 10.20, 0.42],
        ["life_out_watch_se", "watch_hill_flag", 12.55, 11.20, 0.50],
        ["life_out_watch_n", "watch_hill_flag", 9.95, 1.25, 0.44],
        ["life_out_watch_w", "watch_hill_flag", 0.05, 5.40, 0.44],
    ]
    var life_i := 0
    for li in life_list:
        var lp := _city_pt(float(li[2]), float(li[3]), 0.84)
        var lo := _add_obj(str(li[0]), str(li[1]), "khiyar", lp.x, lp.y, float(li[4]), false, false)
        lo["phase"] = float(life_i) * 0.73
        life_i += 1
    for li in outer_scenery + outer_green + outside_life:
        var op := _city_pt(float(li[2]), float(li[3]), 0.95)
        var oo := _add_obj(str(li[0]), str(li[1]), "khiyar", op.x, op.y, float(li[4]), false, false)
        oo["phase"] = float(life_i) * 0.73
        life_i += 1
    _apply_building_positions()
    objects.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        if absf(float(a["depth"]) - float(b["depth"])) < 0.001:
            return false
        return float(a["depth"]) < float(b["depth"])
    )


func _draw_khiyar_ground_tiles() -> void:
    # Pass 07 pack (v5): the delivered continuous-city ground pieces (street,
    # avenue, plaza sun, alley, market yard, lawn, dirt yard, mosaic plaza) laid
    # as iso-diamond decals on the continuous ground so every district and the
    # core sit on a real street / plaza / yard, not bare ground. All decals come
    # from the one weak atlas so the whole layer batches into one or two draws.
    var tex := KhiyarAssets.atlas_tex(_khiyar_weak)
    if tex == null:
        return
    var decals: Array = [
        # royal mosaic plaza between keep and fountain
        ["ground_mosaic_plaza", 5.60, 5.70, 320.0],
        # sun plaza inside the main gate + avenue climbing to the keep
        ["ground_plaza_sun", 5.60, 8.40, 210.0],
        ["ground_avenue", 5.60, 7.50, 210.0],
        ["ground_avenue", 5.60, 6.50, 200.0],
        # ring street around the royal core inside the walled city
        ["ground_street", 5.60, 2.55, 210.0],
        ["ground_street", 8.65, 5.60, 210.0],
        ["ground_street", 5.60, 8.65, 210.0],
        ["ground_street", 2.55, 5.60, 210.0],
        # market yard, temple lawn, quarry dirt yard, district alleys
        ["ground_market_yard", 2.85, 8.30, 156.0],
        ["ground_lawn", 7.50, 2.75, 150.0],
        ["ground_dirt_yard", 8.30, 7.30, 150.0],
        ["ground_alley", 4.30, 3.80, 116.0],
        ["ground_alley", 6.20, 3.30, 116.0],
        ["ground_alley", 8.40, 3.90, 116.0],
        ["ground_alley", 2.60, 6.90, 116.0],
        ["ground_alley", 4.20, 6.40, 116.0],
        ["ground_alley", 7.40, 7.90, 116.0],
        # pass 09: additional paved pads under every enlarged building and fill
        ["ground_street", 2.35, 4.85, 156.0],
        ["ground_street", 4.15, 2.40, 146.0],
        ["ground_street", 8.55, 7.55, 146.0],
        ["ground_street", 2.95, 7.55, 146.0],
        ["ground_street", 7.95, 4.65, 156.0],
        ["ground_alley", 3.05, 2.05, 108.0],
        ["ground_alley", 6.95, 2.10, 108.0],
        ["ground_alley", 4.45, 9.20, 108.0],
        ["ground_plaza_sun", 4.85, 7.55, 156.0],
        ["ground_lawn", 7.70, 2.55, 136.0],
        ["ground_market_yard", 2.55, 8.35, 156.0],
        ["ground_plaza_sun", 5.60, 6.75, 190.0],
    ]
    for d in decals:
        var spr := str(d[0])
        var reg := KhiyarAssets.region_exact(spr, _khiyar_weak)
        if reg.size.x <= 0.0:
            continue
        var c := tile_to_screen(Vector2(float(d[1]), float(d[2])))
        var w := float(d[3]) * zoom
        var h := w * 0.5
        if c.x + w * 0.5 < -10.0 or c.x - w * 0.5 > size.x + 10.0 or c.y + h * 0.5 < -10.0 or c.y - h * 0.5 > size.y + 10.0:
            continue
        # warm sandstone grade so the cool paving settles into the desert city
        draw_texture_rect_region(tex, Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h), reg, Color(1.0, 0.95, 0.87, 0.94))


func _draw_khiyar_countryside_ground() -> void:
    # Pass 10: the countryside outside the wall ring — delivered road_segment
    # stone roads running out of the main gate (+y) and the side gate (+x,
    # mirrored road) from the weak atlas (batched with the ground decals). The
    # tilled farm plots themselves are baked into the continuous city ground
    # (prepare_khiyar compose_city_ground, from the delivered plowed_field
    # soil) so the farm belt is part of the living terrain, not cut-out mats.
    var tex := KhiyarAssets.atlas_tex(_khiyar_weak)
    if tex == null:
        return
    var vp := size
    var roads: Array = [
        ["road_segment", 5.60, 10.60, 186.0],
        ["road_segment", 5.60, 12.20, 186.0],
        ["road_segment", 5.60, 13.80, 186.0],
        ["road_segment_flip", 10.60, 5.60, 186.0],
        ["road_segment_flip", 12.20, 5.60, 186.0],
        ["road_segment_flip", 13.80, 5.60, 186.0],
    ]
    for rd in roads:
        var rname := str(rd[0])
        var rreg := KhiyarAssets.region_exact(rname, _khiyar_weak)
        if rreg.size.x <= 0.0:
            continue
        var c2 := tile_to_screen(Vector2(float(rd[1]), float(rd[2])))
        var rw := float(rd[3]) * zoom
        var rh := rw * rreg.size.y / rreg.size.x
        if c2.x + rw * 0.5 < -10.0 or c2.x - rw * 0.5 > vp.x + 10.0 or c2.y + rh * 0.5 < -10.0 or c2.y - rh * 0.5 > vp.y + 10.0:
            continue
        draw_texture_rect_region(tex, Rect2(c2.x - rw * 0.5, c2.y - rh * 0.5, rw, rh), rreg, Color(1.0, 0.94, 0.84, 0.97))


func _draw_khiyar_shadow(base: Vector2, w: float, alpha: float) -> void:
    if w <= 0.0 or alpha <= 0.0:
        return
    var tex := KhiyarAssets.atlas_tex(_khiyar_weak)
    var src := KhiyarAssets.region_exact("fx_smoke", _khiyar_weak)
    if tex == null or src.size.x <= 0.0:
        return
    var h := w * 0.30
    draw_texture_rect_region(tex, Rect2(base.x - w * 0.5, base.y - h * 0.62, w, h), src, Color(0.02, 0.015, 0.01, alpha))


func _draw_khiyar_obj(obj: Dictionary, center: Vector2) -> void:
    var kind := str(obj["kind"])
    var sprite := str(obj["sprite"])
    var eff: float = float(obj["scale"]) * zoom * (1.035 if kind == hover_kind else 1.0)
    var ns := KhiyarAssets.natural_size(sprite, false)
    if ns.x <= 0.0:
        return
    var flip := bool(obj.get("flip", false))
    var is_life := kind.begins_with("life_")
    var is_scene := kind.begins_with("life_scene_")
    var base := center + Vector2(0.0, (6.0 if is_life else 10.0) * zoom)
    var phase := float(obj.get("phase", 0.0))
    if is_scene:
        _draw_khiyar_shadow(base, ns.x * eff * 0.86, 0.30)
        KhiyarAssets.draw_sprite(self, sprite, base, ns.x * eff, _khiyar_weak, flip, Color(1, 1, 1, 1), Vector2(0.5, 1.0))
        return
    if is_life:
        if kind == "life_citizens":
            base += Vector2(cos(elapsed * 0.22 + phase) * 16.0, sin(elapsed * 0.44 + phase) * 5.0) * zoom
        elif kind == "life_cart":
            base += Vector2(sin(elapsed * 0.16 + phase) * 22.0, 0.0) * zoom
        base.y -= absf(sin(elapsed * 1.7 + phase)) * 1.2 * zoom
    var is_wall_piece := kind.begins_with("wall_") or kind == "gate" or kind == "side_gate"
    if is_wall_piece:
        # walls stand on their own stone base — a faint contact shadow only
        _draw_khiyar_shadow(base, ns.x * eff * 0.74, 0.18)
    else:
        _draw_khiyar_shadow(base, ns.x * eff * (0.92 if not is_life else 0.66), 0.42 if not is_life else 0.26)
    if is_life and (kind.begins_with("life_palm") or kind.begins_with("life_cypress") or kind.begins_with("life_bunting") or kind.begins_with("life_tree")):
        var sway := sin(elapsed * 1.25 + phase) * (0.03 if kind.begins_with("life_bunting") else 0.012)
        draw_set_transform(base, sway, Vector2.ONE)
        KhiyarAssets.draw_sprite(self, sprite, Vector2.ZERO, ns.x * eff, _khiyar_weak, false, Color(1, 1, 1, 1), Vector2(0.5, 1.0))
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        return
    if kind.begins_with("life_alive_"):
        # pass 11 city_alive: continuous motion per delivered piece.
        if kind == "life_alive_windmill" or kind == "life_alive_flags":
            # sails / banners turning in the wind (small sway about the base)
            var asway := sin(elapsed * 1.45 + phase) * 0.045
            draw_set_transform(base, asway, Vector2.ONE)
            KhiyarAssets.draw_sprite(self, sprite, Vector2.ZERO, ns.x * eff, _khiyar_weak, false, Color(1, 1, 1, 1), Vector2(0.5, 1.0))
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        elif kind == "life_alive_forge":
            # forge smoke: the chimney shimmer pulses as the fire breathes
            var forge_f := 0.82 + 0.18 * sin(elapsed * 3.1 + phase)
            KhiyarAssets.draw_sprite(self, sprite, base, ns.x * eff, _khiyar_weak, flip, Color(1.04, 0.98, 0.90, forge_f), Vector2(0.5, 1.0))
        elif kind == "life_alive_fountain" or kind == "life_alive_market" or kind == "life_alive_lamps_a" or kind == "life_alive_lamps_b":
            # water spray / lantern light gentle shimmer
            var shimmer := 0.88 + 0.12 * sin(elapsed * 2.6 + phase)
            KhiyarAssets.draw_sprite(self, sprite, base, ns.x * eff, _khiyar_weak, flip, Color(1.0, 1.0, 0.97, shimmer), Vector2(0.5, 1.0))
        else:
            KhiyarAssets.draw_sprite(self, sprite, base, ns.x * eff, _khiyar_weak, flip, Color(1, 1, 1, 1), Vector2(0.5, 1.0))
        return
    KhiyarAssets.draw_sprite(self, sprite, base, ns.x * eff, _khiyar_weak, flip, Color(1, 1, 1, 1), Vector2(0.5, 1.0))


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
        stage3d.set_active(true)
        _sync_3d_camera()
        _update_3d_life(delta)
        if CaptureFreeze.enabled:
            stage3d.freeze_at(CaptureFreeze.fixed_time)
    queue_redraw()


func tile_from_screen(pos: Vector2) -> Vector2i:
    var iso := (pos - (size * 0.5 + Vector2(0.0, -8.0))) / maxf(zoom, 0.05) + cam_iso
    var wx := (iso.x / 64.0 + iso.y / 32.0) * 0.5
    var wy := (iso.y / 32.0 - iso.x / 64.0) * 0.5
    return Vector2i(int(round(wx)), int(round(wy)))


func _gui_input(event: InputEvent) -> void:
    if place_mode_kind != "" and event is InputEventMouseButton:
        var mbp := event as InputEventMouseButton
        if mbp.button_index == MOUSE_BUTTON_LEFT and mbp.pressed:
            emit_signal("place_requested", tile_from_screen(mbp.position))
            accept_event()
            return
    if event is InputEventMouseMotion:
        mouse_pos = (event as InputEventMouseMotion).position
        var hit := _pick_building(mouse_pos)
        if hit != hover_kind:
            hover_kind = hit
            queue_redraw()
    elif event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
            var hit := _pick_building(mb.position)
            if hit != "":
                selected_kind = hit
                emit_signal("building_selected", hit)
                queue_redraw()
            accept_event()


func _pick_building(pos: Vector2) -> String:
    var best := ""
    var best_depth := -1.0
    for kind in building_objects.keys():
        var obj: Dictionary = building_objects[kind]
        var dest := _sprite_dest(tile_to_screen(Vector2(float(obj["x"]), float(obj["y"]))), str(obj["sprite"]), float(obj["scale"]))
        # tighter clickable rect around the visible structure
        var hit_rect := Rect2(dest.position + Vector2(dest.size.x * 0.22, dest.size.y * 0.28), Vector2(dest.size.x * 0.56, dest.size.y * 0.62))
        if hit_rect.has_point(pos) and float(obj["depth"]) > best_depth:
            best = str(kind)
            best_depth = float(obj["depth"])
    return best


func _ground_rect_for(kind: int) -> Rect2:
    match kind:
        GROUND_WATER:
            return _ground_pick("water_0")
        GROUND_PATH:
            return _ground_pick("path_0")
        GROUND_GARDEN:
            return _ground_pick("garden_0")
        GROUND_GRASS:
            return _ground_pick("grass_0")
        GROUND_SAND:
            return _ground_pick("sand_0")
        _:
            return _ground_pick("plaza_0")


func _ground_pick(name: String) -> Rect2:
    var r = ground_rects.get(name, null)
    if r == null:
        return Rect2(0, 0, 256, 128)
    return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


func _draw_3d_frame() -> void:
    # Real 3D rendered city (SubViewport) + 2D royal HUD overlays (bars, plates).
    var vp := size
    draw_texture_rect(stage3d.get_texture(), Rect2(Vector2.ZERO, vp), false)
    _layout_labels()
    for obj in objects:
        var kind := str(obj["kind"])
        if building_states.has(kind):
            _draw_building_state(kind, tile_to_screen(Vector2(float(obj["x"]), float(obj["y"]))))
    if hover_kind != "" and building_objects.has(hover_kind):
        var hobj: Dictionary = building_objects[hover_kind]
        var hc := tile_to_screen(Vector2(float(hobj["x"]), float(hobj["y"])))
        var pulse := 0.5 + 0.5 * sin(elapsed * 4.0)
        draw_arc(hc, 50.0 * zoom, 0.0, TAU, 28, Color(1.0, 0.82, 0.36, 0.45 + pulse * 0.25), 2.2 * zoom)
    for kind2 in building_objects.keys():
        if str(kind2) == selected_kind:
            continue
        var lobj: Dictionary = building_objects[kind2]
        _draw_one_label(str(kind2), tile_to_screen(Vector2(float(lobj["x"]), float(lobj["y"]))), false)
    if building_objects.has(selected_kind):
        var sobj: Dictionary = building_objects[selected_kind]
        _draw_one_label(selected_kind, tile_to_screen(Vector2(float(sobj["x"]), float(sobj["y"]))), true)
    last_ground_draws = 1
    last_sprite_draws = 0
    last_prop_draws = 0


func _draw() -> void:
    if _3d_ready and stage3d != null and stage3d.get_texture() != null:
        _draw_3d_frame()
        return
    if ground_tex == null or (city_tex == null and not _khiyar_mode):
        return
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.07, 0.075), true)
    var vp := size
    var half_tile := Vector2(TILE_W * 0.5, TILE_H * 0.5) * zoom
    var tile_size := Vector2(TILE_W + 2.0, TILE_H + 1.0) * zoom
    var ground_draws := 0
    var base_rect := _ground_rect_for(0)
    if ground_world_tex != null:
        # One painted continuous ground image: blended paving/gardens/canal (no grid).
        var g_tl := iso_to_screen_city(ground_iso_min)
        var g_size := ground_iso_size * zoom
        if _khiyar_mode and khiyar_ground_tex != null:
            # Continuous ground composed from the delivered Khiyar tile2_* diamonds
            # (plaza, paving, roads, packed-earth ring, grass) with soft edge fade.
            var k_tl := iso_to_screen_city(khiyar_ground_iso_min)
            var k_sz := khiyar_ground_iso_size * zoom
            draw_texture_rect(khiyar_ground_tex, Rect2(k_tl, k_sz), false)
            _draw_khiyar_ground_tiles()
            _draw_khiyar_countryside_ground()
            _draw_cloud_shadows(vp)
            draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.03, 0.05, 0.08), true)
        elif _khiyar_mode:
            # Warm dusk palette for the Khiyar royal city: tint the legacy garden ground
            # and lay a soft sand plateau so the old canal motif recedes behind the pack art.
            draw_texture_rect(ground_world_tex, Rect2(g_tl, g_size), false, Color(1.10, 0.82, 0.58, 1.0))
            var p_t := iso_to_screen_city(Vector2(-1.6, -1.6))
            var p_r := iso_to_screen_city(Vector2(12.6, -1.6))
            var p_b := iso_to_screen_city(Vector2(12.6, 12.6))
            var p_l := iso_to_screen_city(Vector2(-1.6, 12.6))
            draw_colored_polygon(PackedVector2Array([p_t, p_r, p_b, p_l]), Color(0.36, 0.27, 0.17, 0.25))
            var q_t := iso_to_screen_city(Vector2(0.2, 0.2))
            var q_r := iso_to_screen_city(Vector2(10.8, 0.2))
            var q_b := iso_to_screen_city(Vector2(10.8, 10.8))
            var q_l := iso_to_screen_city(Vector2(0.2, 10.8))
            draw_colored_polygon(PackedVector2Array([q_t, q_r, q_b, q_l]), Color(0.70, 0.58, 0.42, 0.30))
            draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.03, 0.05, 0.10), true)
        else:
            draw_texture_rect(ground_world_tex, Rect2(g_tl, g_size), false)
            # Soft darkening under the outer wall ring for grounding/shadow depth.
            draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.04, 0.06, 0.05), true)
        ground_draws = GRID * GRID
    else:
        # Fallback tile atlas in back-to-front order.
        for oi in draw_order.size():
            var idx := draw_order[oi]
            var x := idx % GRID
            var y := idx / GRID
            var k := ground_kind[idx]
            var v := ground_variant[idx]
            var center := tile_to_screen(Vector2(float(x), float(y)))
            if center.x < -half_tile.x - 8.0 or center.x > vp.x + half_tile.x + 8.0:
                continue
            if center.y < -half_tile.y - 8.0 or center.y > vp.y + half_tile.y + 8.0:
                continue
            var dest := Rect2(center - half_tile - Vector2(1.0, 0.5) * zoom, tile_size)
            var rect := base_rect
            match k:
                GROUND_WATER:
                    rect = _ground_pick("water_%d" % (v % 2))
                GROUND_PATH:
                    rect = _ground_pick("path_%d" % (v % 2))
                GROUND_GARDEN:
                    rect = _ground_pick("garden_%d" % (v % 2))
                GROUND_GRASS:
                    rect = _ground_pick("grass_%d" % (v % 2))
                GROUND_SAND:
                    rect = _ground_pick("sand_%d" % (v % 2))
                _:
                    rect = _ground_pick("plaza_%d" % (v % 4))
            draw_texture_rect_region(ground_tex, dest, rect)
            if x == 1 or y == 1 or x == 10 or y == 10:
                draw_texture_rect_region(ground_tex, dest, rect, Color(0.72, 0.70, 0.66, 1.0))
            ground_draws += 1

    _layout_labels()
    # Outer-ring scenery vignettes are individual delivered textures (not in the
    # atlas): draw them as one contiguous backdrop run behind the atlas-batched
    # city so each costs a single draw call instead of splitting the atlas batch.
    var scene_draws := 0
    for obj in objects:
        var o_kind := str(obj["kind"])
        if not o_kind.begins_with("life_scene_"):
            continue
        var sc_center := tile_to_screen(Vector2(float(obj["x"]), float(obj["y"])))
        var sc_dest := _draw_object_dest(obj)
        if sc_dest.end.x < -20.0 or sc_dest.position.x > vp.x + 20.0 or sc_dest.end.y < -20.0 or sc_dest.position.y > vp.y + 20.0:
            continue
        var sc_sprite := str(obj["sprite"])
        var sc_ns := KhiyarAssets.natural_size(sc_sprite, false)
        if sc_ns.x <= 0.0:
            continue
        var sc_eff: float = float(obj["scale"]) * zoom
        var sc_flip := bool(obj.get("flip", false))
        if sc_ns.x * sc_eff <= 0.0:
            continue
        # grounded: soft contact shadow under the vignette then the sprite
        _draw_khiyar_shadow(sc_center + Vector2(0.0, 6.0 * zoom), sc_ns.x * sc_eff * 0.90, 0.36)
        KhiyarAssets.draw_sprite(self, sc_sprite, sc_center + Vector2(0.0, 6.0 * zoom), sc_ns.x * sc_eff, _khiyar_weak, sc_flip, Color(1, 1, 1, 1), Vector2(0.5, 1.0))
        scene_draws += 1
    # Buildings and city structures in depth order.
    var sprite_draws := scene_draws
    var prop_draws := 0
    for obj in objects:
        if str(obj["kind"]).begins_with("life_scene_"):
            continue
        var center := tile_to_screen(Vector2(float(obj["x"]), float(obj["y"])))
        var dest := _draw_object_dest(obj)
        if dest.end.x < -20.0 or dest.position.x > vp.x + 20.0 or dest.end.y < -20.0 or dest.position.y > vp.y + 20.0:
            continue
        if str(obj.get("source", "city")) == "khiyar":
            _draw_khiyar_obj(obj, center)
            sprite_draws += 1
        else:
            var is_prop_obj := str(obj.get("source", "city")) == "props"
            var tex: Texture2D = props_tex if is_prop_obj else city_tex
            if tex == null:
                continue
            var src := _sprite_rect("props" if is_prop_obj else "city", str(obj["sprite"]))
            draw_texture_rect_region(tex, dest, src)
            sprite_draws += 1
            if is_prop_obj:
                prop_draws += 1
        var kind := str(obj["kind"])
        if building_states.has(kind):
            _draw_building_state(kind, center)
        if kind == "fountain":
            _draw_fountain_life(center)

    # Animated life layer
    if not reduced_motion:
        _draw_walkers()
        _draw_smoke()
        _draw_torches()
        _draw_banners()
        _draw_sparkles()
        _draw_lanterns()
        _draw_motes(vp)
        _draw_birds(vp)

    # Hover ring + upgrade markers above sprites
    if hover_kind != "" and building_objects.has(hover_kind):
        var obj: Dictionary = building_objects[hover_kind]
        var c := tile_to_screen(Vector2(float(obj["x"]), float(obj["y"])))
        var pulse := 0.5 + 0.5 * sin(elapsed * 4.0)
        draw_arc(c, 46.0 * zoom, 0.0, TAU, 28, Color(1.0, 0.82, 0.36, 0.45 + pulse * 0.25), 2.0 * zoom)

    # Name plates are drawn on top of every sprite/life layer so nothing clips
    # or covers them; selected building plate is drawn last. Pass 07: district
    # plates sit under the 6 core building plates.
    for dobj2 in objects:
        if bool(dobj2.get("district", false)):
            _draw_one_label(str(dobj2["kind"]), tile_to_screen(Vector2(float(dobj2["x"]), float(dobj2["y"]))), false)
    for kind in building_objects.keys():
        if str(kind) == selected_kind:
            continue
        var lobj: Dictionary = building_objects[kind]
        _draw_one_label(str(kind), tile_to_screen(Vector2(float(lobj["x"]), float(lobj["y"]))), false)
    if building_objects.has(selected_kind):
        var sobj: Dictionary = building_objects[selected_kind]
        _draw_one_label(selected_kind, tile_to_screen(Vector2(float(sobj["x"]), float(sobj["y"]))), true)

    last_ground_draws = ground_draws
    last_sprite_draws = sprite_draws + prop_draws
    last_prop_draws = prop_draws


func _draw_cloud_shadows(vp: Vector2) -> void:
    # Slow drifting cloud shadows keep the whole kingdom alive without any
    # extra texture: the atlas fx_smoke blob stretched wide reads as a soft cloud.
    var tex := KhiyarAssets.atlas_tex(_khiyar_weak)
    var src := KhiyarAssets.region_exact("fx_smoke", _khiyar_weak)
    if tex == null or src.size.x <= 0.0:
        return
    for i in 3:
        var sp := 0.010 + float(i) * 0.004
        var fx := fposmod(float(i) * 0.37 + 0.12 + elapsed * sp, 1.34) - 0.17
        var fy := 0.22 + float(i) * 0.24 + sin(elapsed * 0.11 + float(i) * 1.7) * 0.03
        var cw := (0.42 + float(i) * 0.08) * vp.x
        var ch := cw * 0.42
        var cpos := Vector2(fx * vp.x - cw * 0.5, fy * vp.y - ch * 0.5)
        draw_texture_rect_region(tex, Rect2(cpos, Vector2(cw, ch)), src, Color(0.04, 0.05, 0.07, 0.085))


func _draw_building_state(kind: String, center: Vector2) -> void:
    var st: Dictionary = building_states.get(kind, {})
    if st.is_empty():
        return
    var upgrading := bool(st.get("upgrading", false))
    if selected_kind == kind:
        var pulse := 0.5 + 0.5 * sin(elapsed * 2.4)
        draw_arc(center, 52.0 * zoom, 0.0, TAU, 32, Color(1.0, 0.80, 0.34, 0.55 + pulse * 0.25), 2.2 * zoom)
        draw_circle(center, 35.0 * zoom, Color(1.0, 0.78, 0.30, 0.06 + pulse * 0.04))
    if not upgrading:
        return
    # Upgrade: pulsing golden shield + wooden scaffolding + rising sparks
    var pulse2 := 0.5 + 0.5 * sin(elapsed * 3.6)
    draw_circle(center + Vector2(0, -26.0 * zoom), (42.0 + pulse2 * 6.0) * zoom, Color(1.0, 0.72, 0.24, 0.07 + pulse2 * 0.05))
    draw_arc(center + Vector2(0, -6.0 * zoom), 48.0 * zoom, 0.0, TAU, 28, Color(1.0, 0.86, 0.42, 0.35 + pulse2 * 0.25), 1.8 * zoom)
    var w := 26.0 * zoom
    var h := 54.0 * zoom
    var wood := Color(0.46, 0.32, 0.16, 0.95)
    draw_line(center + Vector2(-w, 0), center + Vector2(-w, -h), wood, 2.4 * zoom)
    draw_line(center + Vector2(w, 0), center + Vector2(w, -h), wood, 2.4 * zoom)
    draw_line(center + Vector2(-w * 1.2, -h * 0.45), center + Vector2(w * 1.2, -h * 0.55), wood, 2.0 * zoom)
    draw_line(center + Vector2(-w, -h * 0.8), center + Vector2(w, -h * 0.8), wood, 1.8 * zoom)
    for i in 3:
        var ph := fposmod(elapsed * 0.9 + float(i) * 0.33, 1.0)
        var sx := (float(i) - 1.0) * w * 0.55 + sin(elapsed * 5.0 + float(i)) * 3.0
        draw_circle(center + Vector2(sx, -ph * 70.0 * zoom), (2.4 - ph * 1.2) * zoom, Color(1.0, 0.86, 0.42, (1.0 - ph) * 0.85))
    var frac := clampf(1.0 - float(st.get("remaining_ms", 0)) / float(st.get("total_ms", 1)), 0.0, 1.0)
    var bar_w := 76.0 * zoom
    var bar_pos := center + Vector2(-bar_w * 0.5, 18.0 * zoom)
    draw_rect(Rect2(bar_pos, Vector2(bar_w, 7.0 * zoom)), Color(0.03, 0.05, 0.08, 0.92), true)
    draw_rect(Rect2(bar_pos + Vector2(1, 1) * zoom, Vector2((bar_w - 2.0 * zoom) * frac, 5.0 * zoom)), Color(0.88, 0.70, 0.28, 0.95), true)
    draw_rect(Rect2(bar_pos, Vector2(bar_w, 7.0 * zoom)), Color(0.86, 0.68, 0.28, 0.7), false, 1.2 * zoom)


func _label_rect_free(rect: Rect2, placed: Array) -> bool:
    if rect.position.x < 6.0 or rect.end.x > size.x - 6.0 or rect.position.y < 8.0 or rect.end.y > size.y - 118.0:
        return false
    for pr in placed:
        if rect.grow(2.5).intersects(pr):
            return false
    return true


func _label_candidates(c: Vector2, w: float, y0: float) -> Array:
    var out: Array = []
    for dy in [0.0, 14.0, 28.0, 42.0, 56.0]:
        out.append(Vector2(0.0, y0 + dy))
        for nx in [0.52, 0.86, 1.22]:
            out.append(Vector2(w * nx + 8.0 * nx, y0 + dy))
            out.append(Vector2(-(w * nx + 8.0 * nx), y0 + dy))
    return out


func _label_blocks(rect: Rect2, blocks: Array) -> bool:
    for br in blocks:
        if rect.grow(1.0).intersects(br):
            return true
    return false


func _layout_labels() -> void:
    _label_layout.clear()
    if ui_font == null or building_objects.is_empty():
        return
    # Pass 09: a small NAME-ONLY caption beside/below each building base, with a
    # compact circular level badge. Every caption avoids the other captions AND
    # every building footprint so text never covers a roof or another label.
    var blocks: Array = []
    var mf := semi_font if semi_font != null else ui_font
    for obj in objects:
        if str(obj["kind"]).begins_with("life_"):
            continue
        var d := _draw_object_dest(obj)
        blocks.append(Rect2(d.position.x + d.size.x * 0.16, d.position.y + d.size.y * 0.18, d.size.x * 0.68, d.size.y * 0.58))
    var items: Array = []
    for kind in building_objects.keys():
        var obj: Dictionary = building_objects[kind]
        var base := tile_to_screen(Vector2(float(obj["x"]), float(obj["y"])))
        base += Vector2(0.0, 10.0 * zoom)
        var label := _s("sim.building_" + str(kind))
        var lvl := int(building_states.get(str(kind), {}).get("level", 1))
        var fs := 10
        var tw := mf.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
        items.append({"kind": str(kind), "c": base, "label": label, "w": maxf(34.0, tw + 28.0), "fs": fs, "h": 13.0, "lvl": lvl, "y0": 14.0})
    items.sort_custom(func(a, b):
        if str(a["kind"]) == selected_kind:
            return true
        if str(b["kind"]) == selected_kind:
            return false
        return float(a["c"].y) < float(b["c"].y))
    var placed: Array = []
    for it in items:
        var c: Vector2 = it["c"]
        var w: float = float(it["w"])
        var hh: float = float(it["h"])
        var y0: float = float(it["y0"])
        var chosen := Rect2(c.x - w * 0.5, c.y + y0 - hh, w, hh + 3.0)
        var found := false
        for off in _label_candidates(c, w, y0):
            var rect := Rect2(c.x + off.x - w * 0.5, c.y + off.y - hh, w, hh + 3.0)
            if _label_rect_free(rect, placed) and not _label_blocks(rect, blocks):
                chosen = rect
                found = true
                break
        if not found:
            for off in _label_candidates(c, w, y0):
                var rect2 := Rect2(c.x + off.x - w * 0.5, c.y + off.y - hh, w, hh + 3.0)
                if _label_rect_free(rect2, placed):
                    chosen = rect2
                    break
        placed.append(chosen)
        _label_layout[str(it["kind"])] = {"rect": chosen, "label": it["label"], "fs": int(it["fs"]), "w": w, "badge": true, "lvl": int(it["lvl"])}
    # district labels: name only, smaller, placed clear of buildings and labels
    for obj in objects:
        if not bool(obj.get("district", false)):
            continue
        var dkind := str(obj["kind"])
        var dlabel := _s("sim.building_" + dkind)
        if dlabel == "" or dlabel == ("sim.building_" + dkind):
            continue
        var dbase := tile_to_screen(Vector2(float(obj["x"]), float(obj["y"]))) + Vector2(0.0, 10.0 * zoom)
        var dw := maxf(28.0, mf.get_string_size(dlabel, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 12.0)
        var dchosen := Rect2(dbase.x - dw * 0.5, dbase.y + 12.0 - 11.0, dw, 13.0)
        var dfound := false
        for off in _label_candidates(dbase, dw, 12.0):
            var drect := Rect2(dbase.x + off.x - dw * 0.5, dbase.y + off.y - 11.0, dw, 13.0)
            if _label_rect_free(drect, placed) and not _label_blocks(drect, blocks):
                dchosen = drect
                dfound = true
                break
        if not dfound:
            for off in _label_candidates(dbase, dw, 12.0):
                var drect2 := Rect2(dbase.x + off.x - dw * 0.5, dbase.y + off.y - 11.0, dw, 13.0)
                if _label_rect_free(drect2, placed):
                    dchosen = drect2
                    break
        placed.append(dchosen)
        _label_layout[dkind] = {"rect": dchosen, "label": dlabel, "fs": 9, "w": dw, "badge": false, "lvl": 1}


func _draw_one_label(kind: String, center: Vector2, highlight: bool) -> void:
    if ui_font == null:
        return
    if not _label_layout.has(kind):
        return
    var lay: Dictionary = _label_layout[kind]
    var rect: Rect2 = lay["rect"]
    var text: String = str(lay["label"])
    var fs: int = int(lay["fs"])
    var has_badge := bool(lay.get("badge", false))
    var col := Color(1.0, 0.92, 0.58, 1.0) if highlight else Color(0.99, 0.95, 0.85, 1.0)
    var f2 := semi_font if semi_font != null else ui_font
    # Pass 12: the delivered small name plate (`city_name_plate_tiny`, a cool
    # blue plaque with a gold frame) replaces the plain dark caption backing so
    # the name reads on a real plate; the pass-10 dark strip stays a fallback.
    if _khiyar_mode and KhiyarAssets.has_atlas_sprite("city_plate_tiny2", _khiyar_weak):
        # Pass 13: `city_plate_tiny2` carries the new clean name plaque (left
        # 65% of its sheet, rows 0.309..0.578) — thin gold frame, no overlap.
        var ctx_l := KhiyarAssets.atlas_tex(_khiyar_weak)
        var reg_l := KhiyarAssets.region_exact("city_plate_tiny2", _khiyar_weak)
        if ctx_l != null and reg_l.size.x > 4.0:
            var src_l := Rect2(reg_l.position.x, reg_l.position.y + reg_l.size.y * 0.3086, reg_l.size.x * 0.6518, reg_l.size.y * 0.2692)
            var pw_l := rect.size.x + 24.0
            var ph_l := pw_l * (src_l.size.y / maxf(1.0, src_l.size.x))
            var pr_l := Rect2(rect.position.x + rect.size.x * 0.5 - pw_l * 0.5, rect.position.y + rect.size.y * 0.5 - ph_l * 0.5, pw_l, ph_l)
            draw_texture_rect_region(ctx_l, pr_l, src_l, Color(1.0, 0.99, 0.95, 0.97))
        else:
            draw_rect(Rect2(rect.position.x + 1.0, rect.position.y + 2.0, rect.size.x - (17.0 if has_badge else 0.0), rect.size.y - 1.0), Color(0.03, 0.035, 0.05, 0.62 if highlight else 0.46), true)
    elif _khiyar_mode and KhiyarAssets.has_atlas_sprite("city_name_plate_tiny", _khiyar_weak):
        var pns := KhiyarAssets.natural_size("city_name_plate_tiny", _khiyar_weak)
        var pw := rect.size.x + 14.0
        var psz := pns * (pw / maxf(1.0, pns.x))
        KhiyarAssets.draw_sprite(self, "city_name_plate_tiny", Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.5), pw, _khiyar_weak, false, Color(1.0, 0.98, 0.94, 0.96), Vector2(0.5, 0.5))
    else:
        draw_rect(Rect2(rect.position.x + 1.0, rect.position.y + 2.0, rect.size.x - (17.0 if has_badge else 0.0), rect.size.y - 1.0), Color(0.03, 0.035, 0.05, 0.62 if highlight else 0.46), true)
    draw_string(f2, Vector2(rect.position.x + 3.0, rect.position.y + rect.size.y - 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, col)
    if has_badge:
        # compact circular level badge beside the name
        var bc := Vector2(rect.end.x - 7.5, rect.position.y + rect.size.y * 0.5 + 0.5)
        draw_circle(bc, 6.5, Color(0.96, 0.80, 0.34, 0.98))
        draw_string(f2, Vector2(bc.x - 5.0, bc.y + 3.0), _fmt_small(int(lay.get("lvl", 1))), HORIZONTAL_ALIGNMENT_CENTER, 10.0, 8, Color(0.16, 0.09, 0.04, 1.0))


func _fmt_small(v: int) -> String:
    if rtl:
        return str(v).replace("0", "۰").replace("1", "۱").replace("2", "۲").replace("3", "۳").replace("4", "۴").replace("5", "۵").replace("6", "۶").replace("7", "۷").replace("8", "۸").replace("9", "۹")
    return str(v)


func _route_pos(route: Array, t: float) -> Vector2:
    var n := route.size()
    if n == 0:
        return Vector2.ZERO
    var total_len := 0.0
    for i in n:
        var a: Vector2 = route[i]
        var b: Vector2 = route[(i + 1) % n]
        total_len += a.distance_to(b)
    var d := fposmod(t, 1.0) * total_len
    for i in n:
        var a: Vector2 = route[i]
        var b: Vector2 = route[(i + 1) % n]
        var seg := a.distance_to(b)
        if d <= seg or i == n - 1:
            var f := 0.0 if seg <= 0.0 else d / seg
            return a.lerp(b, clampf(f, 0.0, 1.0))
        d -= seg
    return route[0]


func _draw_walkers() -> void:
    for w in _walkers:
        var route: Array = w["route"]
        var t := elapsed * float(w["speed"]) + float(w["phase"])
        if bool(w["reverse"]):
            t = -t
        var p := _route_pos(route, t)
        var center := tile_to_screen(p)
        var bob := absf(sin(elapsed * 9.0 + float(w["phase"]) * 5.0)) * 1.6 * zoom
        var kw_spr := str(w["sprite"])
        if _khiyar_mode:
            var kw_ns := KhiyarAssets.natural_size(kw_spr, false)
            if kw_ns.x <= 0.0:
                continue
            var kw_sc: float = float(w.get("scale", 0.30)) * zoom
            _draw_khiyar_shadow(center + Vector2(0.0, 5.0 * zoom), kw_ns.x * kw_sc * 0.72, 0.24)
            KhiyarAssets.draw_sprite(self, kw_spr, center + Vector2(0.0, 5.0 * zoom - bob), kw_ns.x * kw_sc, _khiyar_weak, bool(w.get("reverse", false)), Color(1, 1, 1, 1), Vector2(0.5, 1.0))
            continue
        var scale_f := 0.88 * zoom if str(w["sprite"]) != "camel" else 0.82 * zoom
        var dest := _sprite_dest(center - Vector2(0, bob), str(w["sprite"]), scale_f / zoom)
        if dest.end.x < -10.0 or dest.position.x > size.x + 10.0 or dest.end.y < -10.0 or dest.position.y > size.y + 10.0:
            continue
        var sp_name := str(w["sprite"])
        var is_prop_walker := props_rects.has(sp_name)
        var wtex: Texture2D = props_tex if is_prop_walker else city_tex
        if wtex == null:
            continue
        draw_texture_rect_region(wtex, dest, _sprite_rect("props" if is_prop_walker else "city", sp_name))


func _draw_smoke() -> void:
    for sm in _smokes:
        var base := tile_to_screen(sm["pos"])
        var h: float = float(sm["h"])
        var top := base + Vector2(10.0, -h * 92.0) * zoom
        for i in 3:
            var ph := fposmod(elapsed * 0.16 + float(sm["phase"]) + float(i) * 0.33, 1.0)
            var pos := top + Vector2(sin(ph * 4.4 + float(sm["phase"])) * 7.0 * zoom, -ph * 46.0 * zoom)
            var radius := (3.0 + ph * 8.0) * zoom * float(sm["size"])
            draw_circle(pos, radius, Color(0.72, 0.74, 0.78, (1.0 - ph) * 0.24))


func _draw_torches() -> void:
    for tr in _torches:
        var base := tile_to_screen(tr["pos"])
        var phase: float = float(tr["phase"])
        var flick := 0.75 + 0.25 * sin(elapsed * 9.0 + phase) + 0.12 * sin(elapsed * 17.0 + phase * 2.0)
        var sc: float = float(tr["scale"]) * zoom
        var p := base + Vector2(10.0, -38.0) * zoom
        if _khiyar_mode and KhiyarAssets.draw_sprite(self, "fx_fire", p + Vector2(0, 4.0 * zoom), 34.0 * sc * (0.86 + 0.14 * flick), _khiyar_weak, false, Color(1.0, 0.95, 0.86, 0.95), Vector2(0.5, 0.9)):
            continue
        draw_circle(p, 13.0 * sc * (0.9 + 0.15 * flick), Color(1.0, 0.50, 0.15, 0.16 + 0.06 * flick))
        draw_circle(p + Vector2(0, -3.0 * sc * flick), 4.2 * sc, Color(1.0, 0.82, 0.40, 0.95))


func _draw_banners() -> void:
    for bn in _banners:
        var base := tile_to_screen(bn["pos"])
        var h: float = float(bn["h"])
        var sz: float = float(bn["size"])
        var phase: float = float(bn["phase"])
        var pole_base := base + Vector2(34.0, -h * 86.0) * zoom
        var pole_h := 40.0 * sz * zoom
        if _khiyar_mode and KhiyarAssets.draw_sprite(self, "banner", pole_base + Vector2(0, -pole_h - 14.0 * zoom), 46.0 * sz * zoom * (1.0 + 0.03 * sin(elapsed * 3.0 + phase)), _khiyar_weak, false, Color(1, 1, 1, 1), Vector2(0.5, 1.0)):
            continue
        draw_line(pole_base, pole_base + Vector2(0, -pole_h), Color(0.72, 0.55, 0.20, 0.95), maxf(1.2, 1.6 * zoom))
        draw_circle(pole_base + Vector2(0, -pole_h - 2.0 * zoom), 2.0 * sz * zoom, Color(0.95, 0.80, 0.36, 0.95))
        var wave := sin(elapsed * 3.2 + phase) * 0.32
        var w := 26.0 * sz * zoom
        var bh := 15.0 * sz * zoom
        var top := pole_base + Vector2(0, -pole_h)
        draw_colored_polygon(PackedVector2Array([
            top,
            top + Vector2(w, bh * 0.22 + wave * bh),
            top + Vector2(w * 0.86, bh * 0.55 + wave * bh * 0.6),
            top + Vector2(w, bh * 0.95 + wave * bh * 0.4),
            top + Vector2(0, bh),
        ]), Color(0.56, 0.10, 0.15, 0.96))


func _draw_fountain_life(center: Vector2) -> void:
    var base := center + Vector2(0, -36.0) * zoom
    draw_arc(center + Vector2(0, -8.0) * zoom, 30.0 * zoom, 0.0, TAU, 20, Color(0.55, 0.85, 0.88, 0.18 + 0.08 * sin(elapsed * 2.4)), 1.3 * zoom)
    for i in 4:
        var a := float(i) * TAU / 4.0 + elapsed * 0.7
        var ph := fposmod(elapsed * 0.75 + float(i) * 0.17, 1.0)
        var spread := sin(ph * PI) * 22.0 * zoom
        var drop := Vector2(cos(a) * spread, -sin(ph * PI) * 24.0 * zoom + ph * 10.0 * zoom)
        draw_circle(base + Vector2(0, 4.0 * zoom) + drop, (1.8 - ph * 0.7) * zoom, Color(0.78, 0.95, 0.98, (1.0 - ph) * 0.75))
    draw_circle(center + Vector2(0, 2.0) * zoom, (3.0 + 1.0 * sin(elapsed * 3.0)) * zoom, Color(0.88, 0.98, 1.0, 0.55))


func _draw_sparkles() -> void:
    for sp in _sparkles:
        var kind := str(sp["kind"])
        if kind == "fountain":
            continue
        var center := tile_to_screen(sp["pos"])
        var tw := 0.5 + 0.5 * sin(elapsed * 3.0 + float(sp["phase"]))
        if tw < 0.5:
            continue
        var a := (tw - 0.5) / 0.5
        var p := center + Vector2(-26.0, -44.0) * zoom
        var r := (4.0 + a * 3.5) * zoom
        var col := Color(1.0, 0.88, 0.48, 0.85 * a) if kind != "farm" else Color(0.80, 0.95, 0.55, 0.75 * a)
        draw_line(p - Vector2(r, 0), p + Vector2(r, 0), col, maxf(1.0, 1.4 * zoom))
        draw_line(p - Vector2(0, r * 1.3), p + Vector2(0, r * 1.3), col, maxf(1.0, 1.4 * zoom))


func _draw_birds(vp: Vector2) -> void:
    for b in _birds:
        var t := fposmod(elapsed * float(b["speed"]) + float(b["phase"]), 1.0)
        var x := lerpf(-50.0, vp.x + 50.0, t)
        var y := vp.y * (float(b["yoff"]) + sin(elapsed * 0.8 + float(b["phase"])) * float(b["amp"]))
        var flap := sin(elapsed * 6.2 + float(b["phase"])) * 4.0
        var col := Color(0.05, 0.07, 0.10, 0.62)
        var w := 6.5
        draw_polyline(PackedVector2Array([Vector2(x - w, y + flap * 0.3), Vector2(x, y), Vector2(x + w, y + flap * 0.3)]), col, 1.4)


func _draw_lanterns() -> void:
    for ln in _lanterns:
        var base := tile_to_screen(ln["pos"])
        var phase: float = float(ln["phase"])
        var flick := 0.72 + 0.28 * sin(elapsed * 7.5 + phase) + 0.1 * sin(elapsed * 13.0 + phase * 2.0)
        var p := base + Vector2(0, -58.0) * zoom
        draw_circle(p, 24.0 * zoom * (0.85 + 0.15 * flick), Color(1.0, 0.72, 0.30, 0.07 + 0.05 * flick))
        draw_circle(p, 9.0 * zoom, Color(1.0, 0.80, 0.38, 0.34 + 0.18 * flick))
        draw_circle(p, 3.2 * zoom, Color(1.0, 0.94, 0.66, 0.95))


func _draw_motes(vp: Vector2) -> void:
    for m in _motes:
        var t := fposmod(elapsed * float(m["speed"]) + float(m["phase"]), 1.0)
        var x := fposmod(float(m["x"]) + sin(elapsed * 0.35 + float(m["phase"]) * 3.0) * 0.03, 1.0) * vp.x
        var y := fposmod(float(m["y"]) - t * 0.35 + 1.0, 1.0) * vp.y
        var a := sin(t * PI) * 0.55
        var s: float = float(m["size"]) * zoom
        draw_circle(Vector2(x, y), s, Color(1.0, 0.88, 0.58, a * 0.65))
