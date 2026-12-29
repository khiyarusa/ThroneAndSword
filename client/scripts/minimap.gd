extends Control
## Royal painted minimap (pass 08): Khiyar's minimap_painted chart inside the
## minimap_frame ornate gold diamond, with minimap_city_marker medallions on the
## realm's cities, minimap_army_marker on marching columns, fx_march_dust halo
## on the home capital and the compass_royal rose tucked bottom-left. Every
## marker is an atlas sprite drawn without flips so the whole chart batches into
## a handful of draw calls on the weak tier.

const KhiyarAssets = preload("res://scripts/khiyar_assets.gd")

var map_width: int = 40
var map_height: int = 40
var city_x: int = 20
var city_y: int = 20
var map_view: Control = null
var elapsed: float = 0.0
var _weak: bool = true
var _cities: Array = []
var _camps: Array = []
var _alliance_colors: Array = [
    Color(0.80, 0.24, 0.20),  # Lions
    Color(0.26, 0.52, 0.86),  # Eagles
    Color(0.90, 0.72, 0.32),  # Sun Shield
    Color(0.62, 0.38, 0.80),  # Crown
    Color(0.26, 0.72, 0.64),  # Star
]
const ALLIANCE_BY_CITY := {
    1: 0, 2: 1, 3: 4, 4: 2, 5: 3, 6: 0, 7: 1, 8: 4, 9: 2, 10: 3,
    11: 0, 12: 0, 13: 2, 14: 4, 15: 3, 16: 1, 17: 0, 18: 4, 19: 2,
}
# diamond chart geometry (fractions of the control size, matches Khiyar's
# minimap_painted 231x256 painted plate and minimap_frame 229x256 ring)
const PLATE_ASPECT := 231.0 / 256.0
const FRAME_ASPECT := 229.0 / 256.0
const FRAME_PAD := 7.0


func _city_color(f: Dictionary) -> Color:
    var key := str(f.get("name_key", ""))
    var idx := 1
    if key.begins_with("map.city."):
        idx = int(key.trim_prefix("map.city."))
    var pidx: int = int(ALLIANCE_BY_CITY.get(idx, (idx - 1) % _alliance_colors.size()))
    return _alliance_colors[pidx]


func setup(data: Dictionary, view: Control) -> void:
    map_view = view
    map_width = int(data.get("width", 40))
    map_height = int(data.get("height", 40))
    city_x = int(data.get("city_x", map_width / 2))
    city_y = int(data.get("city_y", map_height / 2))
    _cities.clear()
    _camps.clear()
    for f in data.get("features", []):
        if not f is Dictionary:
            continue
        var kind := str(f.get("kind", ""))
        if kind == "player_city":
            _cities.append(f)
        elif kind == "barbarian_camp":
            _camps.append(f)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    clip_contents = true


func _process(delta: float) -> void:
    if not visible:
        return
    elapsed += delta
    queue_redraw()


## Tile -> painted chart coordinates (Khiyar's minimap_painted is one diamond
## spanning its image: (0,0) = top vertex, (W,0) = right, (0,H) = left, (W,H) =
## bottom). Returns normalized (u, v) in [0,1]^2.
func _mini_uv(x: float, y: float) -> Vector2:
    var u := (x - y) / float(map_width + map_height) + 0.5
    var v := (x + y) / float(map_width + map_height)
    return Vector2(clampf(u, 0.03, 0.97), clampf(v, 0.03, 0.97))


func _draw_art(name: String, rect: Rect2, tint: Color = Color(1, 1, 1, 1)) -> bool:
    if KhiyarAssets.has_atlas_sprite(name, _weak):
        var at := KhiyarAssets.atlas_tex(_weak)
        var reg := KhiyarAssets.region_exact(name, _weak)
        if at != null and reg.size.x > 0.0:
            draw_texture_rect_region(at, rect, reg, tint)
            return true
    var tx := KhiyarAssets.texture(name, _weak)
    if tx != null:
        draw_texture_rect(tx, rect, false, tint)
        return true
    return false


func _draw() -> void:
    var w := size.x
    var h := size.y
    # dark royal backing
    draw_rect(Rect2(0, 0, w, h), Color(0.028, 0.043, 0.066, 0.94), true)
    # painted kingdom plate + ornate diamond frame
    var fw := minf(w - FRAME_PAD * 2.0 - 2.0, (h - FRAME_PAD * 2.0 - 2.0) * PLATE_ASPECT)
    if fw < 40.0:
        fw = 40.0
    var fh := fw / PLATE_ASPECT
    var fx := (w - fw) * 0.5
    var fy := (h - fh) * 0.5
    # Pass 10: bright detailed chart — the delivered minimap_painted is zoomed
    # 15% past the frame edge (cropped behind the ornate ring), backed by a warm
    # glow and drawn brighter so the painted kingdom pops inside the frame.
    var zoom_p := 1.15
    var pw := fw * zoom_p
    var ph := fh * zoom_p
    var px := fx - (pw - fw) * 0.5
    var py := fy - (ph - fh) * 0.5
    KhiyarAssets.draw_sprite(self, "fx_march_dust", Vector2(fx + fw * 0.5, fy + fh * 0.5), fw * 1.5, _weak, false, Color(1.0, 0.84, 0.50, 0.34), Vector2(0.5, 0.5))
    _draw_art("minimap_painted", Rect2(px, py, pw, ph), Color(1.22, 1.17, 1.06, 1.0))
    _draw_art("minimap_frame", Rect2(fx - FRAME_PAD, fy - FRAME_PAD, fw + FRAME_PAD * 2.0, (fw + FRAME_PAD * 2.0) / FRAME_ASPECT))

    # Every marker is a Khiyar atlas sprite drawn consecutively (same texture,
    # no flip transform) so the chart stays well inside the weak draw budget.
    var glow := 0.5 + 0.5 * sin(elapsed * 2.6)
    var cuv := _mini_uv(float(city_x) + 0.5, float(city_y) + 0.5)
    var cp := Vector2(px + cuv.x * pw, py + cuv.y * ph)
    KhiyarAssets.draw_sprite(self, "fx_march_dust", cp, 46.0 + glow * 10.0, _weak, false, Color(1.0, 0.78, 0.36, 0.24 + glow * 0.14), Vector2(0.5, 0.5))
    # home capital: delivered minimap_city_marker medallion (largest)
    KhiyarAssets.draw_sprite(self, "minimap_city_marker", cp, 31.0, _weak, false, Color(1, 1, 1, 1), Vector2(0.5, 0.5))
    # pass 09: painted realm washes — a soft alliance-tinted glow under every
    # governor city so the chart reads as one living painted kingdom (batched
    # from the same atlas texture as the markers, no extra draw call).
    for f in _cities:
        var uv_w := _mini_uv(float(f.get("x", 0)) + 0.5, float(f.get("y", 0)) + 0.5)
        var pw_w := Vector2(px + uv_w.x * pw, py + uv_w.y * ph)
        var wcol := _city_color(f)
        var wg := 0.5 + 0.5 * sin(elapsed * 1.7 + float(int(f.get("id", 1))) * 0.9)
        KhiyarAssets.draw_sprite(self, "fx_march_dust", pw_w, 30.0 + wg * 6.0, _weak, false, Color(wcol.r, wcol.g, wcol.b, 0.30 + wg * 0.14), Vector2(0.5, 0.5))
    # governor cities: delivered medallions tinted by their alliance
    for f in _cities:
        var uv := _mini_uv(float(f.get("x", 0)) + 0.5, float(f.get("y", 0)) + 0.5)
        var p := Vector2(px + uv.x * pw, py + uv.y * ph)
        var tint := _city_color(f).lerp(Color(1, 0.97, 0.9), 0.35)
        KhiyarAssets.draw_sprite(self, "minimap_city_marker", p, 14.0, _weak, false, tint, Vector2(0.5, 0.5))
    # barbarian camps: small crimson warning sparks
    for c in _camps:
        var uv2 := _mini_uv(float(c.get("x", 0)) + 0.5, float(c.get("y", 0)) + 0.5)
        var p2 := Vector2(px + uv2.x * pw, py + uv2.y * ph)
        KhiyarAssets.draw_sprite(self, "spark", p2, 8.0, _weak, false, Color(1.0, 0.30, 0.24, 0.95), Vector2(0.5, 0.5))
    # marching columns: delivered minimap_army_marker medallions
    if map_view != null and "live_marches" in map_view:
        for m in map_view.live_marches:
            if not m is Dictionary:
                continue
            var st := str(m.get("state", "outbound"))
            if st != "outbound":
                continue
            var fd: Dictionary = m.get("from", {})
            var td: Dictionary = m.get("to", {})
            var recv := float(m.get("recv_at", map_view.elapsed))
            var fprog := clampf((map_view.elapsed - recv) / 0.75, 0.0, 1.0)
            var prog := lerpf(float(m.get("prev", 0)), float(m.get("target", 0)), fprog) / 1000.0
            var pf := Vector2(float(fd.get("x", 0)) + 0.5, float(fd.get("y", 0)) + 0.5).lerp(
                Vector2(float(td.get("x", 0)) + 0.5, float(td.get("y", 0)) + 0.5), clampf(prog, 0.0, 1.0))
            var muv := _mini_uv(pf.x, pf.y)
            var mp := Vector2(px + muv.x * pw, py + muv.y * ph)
            var mw := 20.0 + 1.5 * sin(elapsed * 4.0)
            KhiyarAssets.draw_sprite(self, "minimap_army_marker", mp, mw, _weak, false, Color(1, 1, 1, 1), Vector2(0.5, 0.5))
    # camera view box (single vector outline, clamped inside the painted chart)
    if map_view != null:
        var cam: Vector2 = map_view.cam_iso
        var z: float = maxf(0.2, map_view.zoom)
        var half_w2 := 640.0 / z / 64.0 * 0.5
        var c2 := Vector2(cam.x / 64.0, cam.y / 32.0 - 1.0)
        var tx := (c2.x + c2.y) * 0.5
        var ty := (c2.y - c2.x) * 0.5
        var corners := [
            _mini_uv(tx - half_w2, ty - half_w2), _mini_uv(tx + half_w2, ty - half_w2),
            _mini_uv(tx + half_w2, ty + half_w2), _mini_uv(tx - half_w2, ty + half_w2),
        ]
        var pts := PackedVector2Array()
        for c3 in corners:
            pts.append(Vector2(px + c3.x * pw, py + c3.y * ph))
        pts.append(pts[0])
        draw_polyline(pts, Color(1.0, 0.94, 0.72, 0.82), 1.5)
    # royal compass rose tucked into the bottom-left corner (cropped to the
    # compass circle, dropping the sprite's stray bar/wing fragments)
    _draw_compass_cropped(4.0, h - 36.0, 24.0)


func _draw_compass_cropped(x: float, y: float, cw: float) -> void:
    # compass_royal weak 222x256: circle component x[0,140] y[39,242]
    var src := Rect2(0.0, 36.0, 144.0, 210.0)
    var ch := cw * src.size.y / src.size.x
    if KhiyarAssets.has_atlas_sprite("compass_royal", _weak):
        var at := KhiyarAssets.atlas_tex(_weak)
        var reg := KhiyarAssets.region_exact("compass_royal", _weak)
        if at != null and reg.size.x > 0.0:
            var sx := reg.size.x / 222.0
            var sy := reg.size.y / 256.0
            var sub := Rect2(reg.position.x + src.position.x * sx, reg.position.y + src.position.y * sy, src.size.x * sx, src.size.y * sy)
            draw_texture_rect_region(at, Rect2(x, y, cw, ch), sub)
            return
    var tx := KhiyarAssets.texture("compass_royal", _weak)
    if tx != null:
        draw_texture_rect_region(tx, Rect2(x, y, cw, ch), src)
