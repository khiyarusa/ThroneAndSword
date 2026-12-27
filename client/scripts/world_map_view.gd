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

const TILE_W := 128.0
const TILE_H := 64.0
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
}
const FEATURE_SCALES := {
    "royal_city": 0.88,
    "oasis": 0.70,
    "farm_estate": 0.68,
    "lumber_camp": 0.68,
    "stone_outcrop": 0.66,
    "gold_vein": 0.68,
    "barbarian_camp": 0.72,
    "pass_watchtower": 0.74,
    "merchant_village": 0.66,
    "scout_camp": 0.64,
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

var city_x: int = 0
var city_y: int = 0
var cam_iso: Vector2 = Vector2.ZERO
var zoom: float = 1.0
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
var live_reports: Array = []
var _march_interp: Dictionary = {}
var _report_seen: Dictionary = {}
var _report_flash: Dictionary = {}

var _glints: Array = []
var _birds: Array = []
var _smoke: Array = []
var _caravans: Array = []


func setup(map_data: Dictionary, all_strings: Dictionary, is_rtl: bool) -> void:
    strings = all_strings
    rtl = is_rtl
    mouse_filter = Control.MOUSE_FILTER_STOP
    clip_contents = true
    terrain_tex = load(TERRAIN_ATLAS)
    sprites_tex = load(SPRITES_ATLAS)
    var tmeta = JSON.parse_string(FileAccess.get_file_as_string(TERRAIN_META))
    if tmeta is Dictionary:
        terrain_rects = tmeta.get("tiles", tmeta)
    else:
        terrain_rects = {}
    var smeta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SPRITES_META))
    sprite_rects = smeta.get("sprites", {})
    var anchor_arr = smeta.get("anchor", [160, 238])
    sprite_anchor = Vector2(float(anchor_arr[0]), float(anchor_arr[1]))
    _load_map(map_data)
    _build_motion_pools()
    focus_on_city()


func update_world_state(snap: Dictionary) -> void:
    if snap.is_empty():
        return
    server_camps = snap.get("camps", [])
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
    for i in 3:
        _birds.append({"phase": float(i) * 2.3, "speed": 0.055 + float(i) * 0.015, "yoff": 0.18 + float(i) * 0.07, "amp": 0.06})
    _smoke.clear()
    for f in features:
        var kind := str(f.get("kind", ""))
        if kind == "royal_city" or kind == "barbarian_camp" or kind == "pass_watchtower" or kind == "merchant_village":
            _smoke.append({"pos": Vector2(float(f["x"]) + 0.5, float(f["y"]) + 0.5), "phase": float(int(f["id"])) * 1.7, "height": 1.1 if kind == "royal_city" else 0.6})
    _caravans.clear()
    for i in caravan_routes.size():
        _caravans.append({"route": caravan_routes[i], "speed": 0.055 + float(i) * 0.012, "offset": float(i) * 0.23})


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
    if not visible:
        return
    elapsed += delta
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


func _draw() -> void:
    if terrain_tex == null or sprites_tex == null or map_width == 0:
        return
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
    var seen_chunks: Dictionary = {}
    var fog_rect := _pick_tile_rect("fog_0")
    var road_rect := _pick_tile_rect("road_0")
    var draw_motion := not reduced_motion
    var draw_full_detail := lod == 0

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
        # Terrain tile (atlas-batched). Far LOD skips detail sprites/roads/motion.
        draw_texture_rect_region(terrain_tex, dest, _terrain_rect_for(t, v), Color(0.92, 0.92, 0.92, 1.0) if lod < 2 else Color(0.88, 0.88, 0.88, 1.0))
        var is_explored := explored[idx] != 0
        if not is_explored:
            draw_texture_rect_region(terrain_tex, dest, fog_rect)
        elif road_mask[idx] != 0 and lod <= 1:
            draw_texture_rect_region(terrain_tex, dest, road_rect, Color(0.92, 0.88, 0.78, 0.72))

        # Feature sprite at this tile (depth-correct because tiles are ordered).
        if feature_at[idx] >= 0 and explored[idx] != 0:
            var feat: Dictionary = features[feature_at[idx]]
            var kind := str(feat.get("kind", ""))
            if draw_full_detail or kind == "royal_city":
                _draw_feature(center, kind, feat, draw_full_detail)
                sprite_draws += 1

    # Mountain crags on explored mountain tiles (LOD 0/1 only).
    if lod <= 1:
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
    if lod == 0:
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

    # Stage 07: marching columns, real-time battles and camp status overlays.
    if draw_full_detail or lod == 1:
        _draw_camp_status(vp_size, lod)
        if draw_full_detail:
            _draw_battles(vp_size)
            _draw_marches(vp_size)
            _draw_report_flashes(vp_size)

    # Living map motion: water glints, boats, caravans, smoke, banners, birds.
    if draw_motion and lod <= 1:
        last_water_glints = _draw_water_life(vp_size, lod)
        _draw_river_boat(lod)
        _draw_caravans(lod)
        _draw_smoke(lod)
        if lod == 0:
            _draw_city_banner()
            _draw_resource_sparkles()
            _draw_birds(vp_size)
    else:
        last_water_glints = 0

    # Hover / selected tile highlight (gold diamond outline).
    if hover_tile.x >= 0 and hover_tile.x < map_width and hover_tile.y >= 0 and hover_tile.y < map_height:
        _draw_tile_outline(hover_tile, Color(1.0, 0.85, 0.45, 0.55), 1.5)
    if selected_tile.x >= 0 and selected_tile.x < map_width and selected_tile.y >= 0 and selected_tile.y < map_height:
        _draw_tile_outline(selected_tile, Color(1.0, 0.78, 0.30, 0.95), 2.5)

    last_visible_tiles = visible_tiles
    last_chunks_visible = seen_chunks.size()
    last_sprite_draws = sprite_draws


func _sprite_rect(name: String) -> Rect2:
    var r = sprite_rects.get(name, null)
    if r == null:
        return Rect2(0, 0, 320, 320)
    return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


func _feature_dest(center: Vector2, sprite_name: String, extra_scale: float) -> Rect2:
    var scale_f := extra_scale * zoom
    var src := _sprite_rect(sprite_name)
    var size_px := Vector2(src.size.x, src.size.y) * scale_f
    var anchor := sprite_anchor * scale_f
    return Rect2(center - anchor, size_px)


func _draw_feature(center: Vector2, kind: String, feat: Dictionary, full_detail: bool) -> void:
    var sprite_name := str(FEATURE_SPRITES.get(kind, "merchant_village"))
    var base_scale: float = float(FEATURE_SCALES.get(kind, 0.68))
    var rect := _feature_dest(center, sprite_name, base_scale)
    draw_texture_rect_region(sprites_tex, rect, _sprite_rect(sprite_name))
    if not full_detail:
        return
    # Faction ring and resource-node pulsing aura.
    var faction := int(feat.get("faction", 1))
    if kind == "royal_city":
        var pulse := 0.5 + 0.5 * sin(elapsed * 1.8)
        draw_circle(center + Vector2(0, -18.0 * zoom), (34.0 + pulse * 5.0) * zoom, Color(1.0, 0.75, 0.28, 0.045 + pulse * 0.035))
        draw_arc(center + Vector2(0, -8.0 * zoom), 42.0 * zoom, 0.0, TAU, 28, Color(1.0, 0.78, 0.32, 0.30 + pulse * 0.12), 1.4 * zoom)
    elif kind == "barbarian_camp":
        draw_arc(center, 30.0 * zoom, 0.0, TAU, 20, Color(0.72, 0.14, 0.16, 0.45), 1.2 * zoom)
    elif kind == "pass_watchtower":
        draw_arc(center, 26.0 * zoom, 0.0, TAU, 18, Color(0.90, 0.74, 0.34, 0.42), 1.0 * zoom)
    elif faction == 1 and base_scale > 0.0:
        var pulse2 := 0.5 + 0.5 * sin(elapsed * 2.4 + float(int(feat.get("id", 1))))
        if pulse2 > 0.78:
            draw_circle(center + Vector2(12.0, -18.0) * zoom, 2.2 * zoom, Color(1.0, 0.88, 0.48, 0.85))


func _tile_center_screen(x: float, y: float) -> Vector2:
    var iso := Vector2((x - y) * TILE_W * 0.5, (x + y + 1.0) * TILE_H * 0.5)
    return iso_to_screen(iso)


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
                    draw_circle(center + Vector2(4.0, -24.0 - ph * 28.0) * zoom, (3.0 + ph * 5.0) * zoom, Color(0.35, 0.36, 0.40, (1.0 - ph) * 0.35))
        elif total < max_t:
            var bw := 46.0 * zoom
            var bp := center + Vector2(-bw * 0.5, 12.0 * zoom)
            draw_rect(Rect2(bp, Vector2(bw, 5.0 * zoom)), Color(0.04, 0.05, 0.07, 0.85), true)
            draw_rect(Rect2(bp + Vector2(1, 1) * zoom, Vector2((bw - 2.0 * zoom) * float(total) / float(max_t), 3.0 * zoom)), Color(0.66, 0.16, 0.15, 0.95), true)


func _draw_marches(vp: Vector2) -> void:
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
            var f := clampf((elapsed - recv) / 0.75, 0.0, 1.0)
            var prev_p := float(m.get("prev", 0))
            var targ_p: int = int(m.get("target", 0))
            var cur := lerpf(prev_p, float(int(targ_p)), f)
            m["current"] = cur
            prog = cur / 1000.0
        var p := from_t.lerp(to_t, clampf(prog, 0.0, 1.0))
        var center := _tile_center_screen(p.x, p.y)
        if center.x < -60.0 or center.y < -60.0 or center.x > vp.x + 60.0 or center.y > vp.y + 60.0:
            continue
        var dir_s := _tile_center_screen(to_t.x, to_t.y) - _tile_center_screen(from_t.x, from_t.y)
        if dir_s.length() < 0.01:
            dir_s = Vector2(1, 0)
        var dir := dir_s.normalized()
        var side := Vector2(-dir.y, dir.x)
        # ground shadow
        draw_circle(center + Vector2(0, 8.0 * zoom), 13.0 * zoom, Color(0.02, 0.04, 0.06, 0.28))
        if state == "outbound":
            # dust trail behind the column
            for i in 2:
                var ph := fposmod(elapsed * 1.4 + float(i) * 0.5, 1.0)
                draw_circle(center - dir * ((22.0 + ph * 18.0) * zoom), (2.5 + ph * 4.0) * zoom, Color(0.78, 0.68, 0.50, (1.0 - ph) * 0.30))
        # commander aura
        var has_cmd: bool = m.get("commander", null) != null
        if has_cmd:
            var cpl := 0.5 + 0.5 * sin(elapsed * 4.0)
            draw_arc(center + Vector2(0, 4.0 * zoom), 17.0 * zoom, 0.0, TAU, 16, Color(1.0, 0.78, 0.34, 0.45 + cpl * 0.3), 1.6 * zoom)
        # three-soldier column with spear, shield and belt bobbing
        for i in 3:
            var off := (float(i) - 1.0) * 7.5 * zoom
            var bob := absf(sin(elapsed * 8.5 + float(i) * 1.1)) * 1.8 * zoom
            var sp := center + side * off - dir * (off * 0.6) - Vector2(0, bob)
            draw_rect(Rect2(sp + Vector2(-3.0, -14.0) * zoom, Vector2(6.0, 12.0) * zoom), Color(0.28, 0.31, 0.35, 0.96))
            draw_circle(sp + Vector2(0, -17.0) * zoom, 3.4 * zoom, Color(0.58, 0.42, 0.30, 0.98))
            draw_rect(Rect2(sp + Vector2(-5.0, -13.0) * zoom, Vector2(10.0, 3.0) * zoom), Color(0.50, 0.08, 0.12, 0.95))
            draw_line(sp + Vector2(5.0, -2.0) * zoom, sp + Vector2(8.0, -30.0) * zoom, Color(0.72, 0.55, 0.20, 0.95), maxf(1.0, 1.4 * zoom))
            draw_circle(sp + Vector2(8.0, -31.0) * zoom, 1.7 * zoom, Color(0.90, 0.82, 0.55, 0.95))
        # royal banner at the head of the column
        var front := center + dir * (13.0 * zoom) + Vector2(0, -10.0 * zoom)
        var wave := sin(elapsed * 3.6) * 0.35
        draw_line(front, front + Vector2(0, -26.0 * zoom), Color(0.72, 0.55, 0.20, 0.95), maxf(1.2, 1.6 * zoom))
        var w := 18.0 * zoom
        var h := 11.0 * zoom
        var top := front + Vector2(0, -26.0 * zoom)
        draw_colored_polygon(PackedVector2Array([
            top, top + Vector2(w, h * 0.25 + wave * h),
            top + Vector2(w * 0.88, h * 0.6 + wave * h * 0.6),
            top + Vector2(w, h + wave * h * 0.35), top + Vector2(0, h)
        ]), Color(0.56, 0.10, 0.15, 0.96))
        draw_circle(top + Vector2(0, 1.5 * zoom), 2.2 * zoom, Color(0.92, 0.76, 0.32, 0.95))


func _draw_battles(vp: Vector2) -> void:
    for b in live_battles:
        if not b is Dictionary:
            continue
        var cx := float(b.get("x", 0)) + 0.5
        var cy := float(b.get("y", 0)) + 0.5
        var center := _tile_center_screen(cx, cy)
        if center.x < -80.0 or center.y < -80.0 or center.x > vp.x + 80.0 or center.y > vp.y + 80.0:
            continue
        var round_n := int(b.get("round", 0))
        var skill_on := bool(b.get("skill_round", false)) or (round_n > 0 and round_n % 3 == 0)
        # commander skill ring and clash glow
        var pulse := 0.5 + 0.5 * sin(elapsed * 6.5)
        var ring_r := (30.0 + pulse * 7.0) * zoom
        draw_arc(center + Vector2(0, 2.0 * zoom), ring_r, 0.0, TAU, 24, Color(1.0, 0.80, 0.34, 0.22 + pulse * 0.20), 1.6 * zoom)
        if skill_on:
            draw_arc(center + Vector2(0, 2.0 * zoom), (42.0 + pulse * 9.0) * zoom, 0.0, TAU, 28, Color(1.0, 0.86, 0.44, 0.72), 2.4 * zoom)
            draw_circle(center + Vector2(0, -8.0 * zoom), 20.0 * zoom, Color(1.0, 0.72, 0.26, 0.12 + pulse * 0.08))
        # attacking guards (left) and barbarian defenders (right)
        for i in 3:
            var bob_a := absf(sin(elapsed * 9.0 + float(i) * 0.9)) * 2.0 * zoom
            var bob_d := absf(sin(elapsed * 7.5 + float(i) * 1.3)) * 2.0 * zoom
            var ap := center + Vector2(-24.0 * zoom, (float(i) - 1.0) * 9.0 * zoom - bob_a)
            var dp := center + Vector2(24.0 * zoom, (float(i) - 1.0) * 9.0 * zoom - bob_d)
            draw_rect(Rect2(ap + Vector2(-3.0, -14.0) * zoom, Vector2(6.0, 12.0) * zoom), Color(0.30, 0.32, 0.36, 0.97))
            draw_circle(ap + Vector2(0, -17.0) * zoom, 3.4 * zoom, Color(0.62, 0.45, 0.32, 0.98))
            draw_rect(Rect2(ap + Vector2(-6.0, -12.0) * zoom, Vector2(5.0, 10.0) * zoom), Color(0.52, 0.08, 0.12, 0.96))
            draw_line(ap + Vector2(3.0, -8.0) * zoom, ap + Vector2(9.0, -17.0) * zoom, Color(0.78, 0.80, 0.84, 0.95), maxf(1.0, 1.4 * zoom))
            draw_rect(Rect2(dp + Vector2(-3.0, -14.0) * zoom, Vector2(7.0, 12.0) * zoom), Color(0.24, 0.18, 0.13, 0.97))
            draw_circle(dp + Vector2(0, -17.0) * zoom, 3.4 * zoom, Color(0.40, 0.29, 0.21, 0.98))
            draw_line(dp + Vector2(-3.0, -12.0) * zoom, dp + Vector2(-11.0, -19.0) * zoom, Color(0.46, 0.46, 0.48, 0.95), maxf(1.2, 1.8 * zoom))
        # wheeling arrows from attacker to defender
        for i in 3:
            var ph := fposmod(elapsed * 1.5 + float(i) * 0.33, 1.0)
            var start := center + Vector2(-36.0, -24.0 - float(i) * 5.0) * zoom
            var end := center + Vector2(24.0, 2.0 + float(i) * 4.0) * zoom
            var mid := start.lerp(end, ph) + Vector2(0, -12.0 * sin(ph * PI) * zoom)
            var dir2 := (end - start).normalized()
            draw_line(mid, mid + dir2 * 6.0 * zoom, Color(0.90, 0.84, 0.68, 0.85 * sin(ph * PI)), maxf(1.0, 1.2 * zoom))
        # clash sparks
        for i in 4:
            var a := elapsed * 2.4 + float(i) * 1.57
            var rr := (6.0 + 5.0 * sin(elapsed * 5.0 + float(i))) * zoom
            var sp := center + Vector2(cos(a) * rr, sin(a) * rr * 0.6 - 8.0 * zoom)
            draw_circle(sp, 2.4 * zoom, Color(1.0, 0.82, 0.38, 0.55 + 0.35 * sin(a * 2.0)))
        # health bars: attacker (gold/crimson) and defender (dark red)
        var at := int(b.get("attacker_total", 0))
        var am := maxi(1, int(b.get("attacker_max", 1)))
        var dt := int(b.get("defender_total", 0))
        var dm := maxi(1, int(b.get("defender_max", 1)))
        var bw := 62.0 * zoom
        var bp := center + Vector2(-bw * 0.5, -48.0 * zoom)
        draw_rect(Rect2(bp, Vector2(bw, 5.0 * zoom)), Color(0.03, 0.04, 0.06, 0.92), true)
        draw_rect(Rect2(bp + Vector2(1, 1) * zoom, Vector2((bw - 2.0 * zoom) * float(at) / float(am), 3.0 * zoom)), Color(0.88, 0.70, 0.28, 0.96), true)
        var bp2 := bp + Vector2(0, 7.0 * zoom)
        draw_rect(Rect2(bp2, Vector2(bw, 5.0 * zoom)), Color(0.03, 0.04, 0.06, 0.92), true)
        draw_rect(Rect2(bp2 + Vector2(1, 1) * zoom, Vector2((bw - 2.0 * zoom) * float(dt) / float(dm), 3.0 * zoom)), Color(0.68, 0.14, 0.14, 0.96), true)
        draw_rect(Rect2(bp, Vector2(bw, 12.0 * zoom)), Color(0.86, 0.68, 0.28, 0.60), false, 1.0 * zoom)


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
        var col := Color(1.0, 0.82, 0.36, (1.0 - t) * 0.85) if bool(rf.get("victory", true)) else Color(0.78, 0.22, 0.22, (1.0 - t) * 0.8)
        draw_arc(center + Vector2(0, 2.0) * zoom, (24.0 + t * 46.0) * zoom, 0.0, TAU, 24, col, (2.4 - t * 1.4) * zoom)


func _draw_tile_outline(tile: Vector2i, color: Color, width: float) -> void:
    var top := tile_to_screen_center(tile.x, tile.y) + Vector2(0, -TILE_H * 0.5 * zoom)
    var right := top + Vector2(TILE_W * 0.5 * zoom, TILE_H * 0.5 * zoom)
    var bottom := top + Vector2(0, TILE_H * zoom)
    var left := top + Vector2(-TILE_W * 0.5 * zoom, TILE_H * 0.5 * zoom)
    draw_polyline(PackedVector2Array([top, right, bottom, left, top]), color, width)


func _draw_water_life(vp: Vector2, lod: int) -> int:
    var drawn := 0
    var limit := 28 if lod == 0 else 14
    for g in _glints:
        if drawn >= limit:
            break
        var p: Vector2 = g["tile"]
        var iso := Vector2((p.x - p.y) * TILE_W * 0.5, (p.x + p.y) * TILE_H * 0.5)
        var s := iso_to_screen(iso)
        if s.x < -20.0 or s.y < -20.0 or s.x > vp.x + 20.0 or s.y > vp.y + 20.0:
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
    var sz := 7.0 * zoom
    # Hull, sail, and drifting wake
    draw_colored_polygon(PackedVector2Array([s + Vector2(-sz * 1.6, 0), s + Vector2(sz * 1.5, 0), s + Vector2(sz * 1.0, sz * 0.55), s + Vector2(-sz * 1.1, sz * 0.55)]), Color(0.30, 0.20, 0.12, 0.95))
    draw_colored_polygon(PackedVector2Array([s + Vector2(0, -sz * 0.12), s + Vector2(0, -sz * 1.8), s + Vector2(sz * 1.15, -sz * 0.35)]), Color(0.80, 0.16, 0.18, 0.92))
    draw_line(s + Vector2(-sz * 0.1, -sz * 1.8), s + Vector2(-sz * 0.1, 0), Color(0.85, 0.66, 0.24, 0.9), maxf(1.0, 1.2 * zoom))
    var wake := 0.5 + 0.5 * sin(elapsed * 4.0)
    draw_line(s + Vector2(sz * 1.2, sz * 0.5), s + Vector2((sz * 1.2 + 8.0) * zoom, sz * 0.8), Color(0.85, 0.95, 0.95, 0.35 + wake * 0.2), 1.2)


func _draw_caravans(lod: int) -> void:
    var max_c := 4 if lod == 0 else 2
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


func _draw_smoke(lod: int) -> void:
    for sm in _smoke:
        var p: Vector2 = sm["pos"]
        var iso := Vector2((p.x - p.y) * TILE_W * 0.5, (p.x + p.y) * TILE_H * 0.5)
        var s := iso_to_screen(iso)
        if s.x < -40.0 or s.y < -40.0 or s.x > size.x + 40.0 or s.y > size.y + 40.0:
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
        var tw := 0.5 + 0.5 * sin(elapsed * 3.0 + float(int(f["id"])) * 1.3)
        if tw < 0.55:
            continue
        var a := (tw - 0.55) / 0.45
        var p := center + Vector2(-10.0, -42.0) * zoom
        var r := (4.0 + a * 3.0) * zoom
        draw_line(p - Vector2(r, 0), p + Vector2(r, 0), Color(1.0, 0.88, 0.48, 0.8 * a), maxf(1.0, 1.4 * zoom))
        draw_line(p - Vector2(0, r * 1.3), p + Vector2(0, r * 1.3), Color(1.0, 0.88, 0.48, 0.8 * a), maxf(1.0, 1.4 * zoom))


func _draw_birds(vp: Vector2) -> void:
    for b in _birds:
        var t := fposmod(elapsed * float(b["speed"]) + float(b["phase"]), 1.0)
        var x := lerpf(-60.0, vp.x + 60.0, t)
        var y := vp.y * (float(b["yoff"]) + sin(elapsed * 0.8 + float(b["phase"])) * float(b["amp"]))
        var flap := sin(elapsed * 6.5 + float(b["phase"])) * 4.5
        var col := Color(0.06, 0.08, 0.11, 0.72)
        var w := 7.0
        draw_polyline(PackedVector2Array([Vector2(x - w, y + flap * 0.3), Vector2(x, y), Vector2(x + w, y + flap * 0.3)]), col, 1.5)
