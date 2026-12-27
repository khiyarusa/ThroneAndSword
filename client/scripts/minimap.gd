extends Control
## Compact royal minimap (display-only): one painted minimap texture + vector overlays
## (camera viewport rectangle, pulsing city marker). Cheap and batched.

var map_width: int = 40
var map_height: int = 40
var city_x: int = 20
var city_y: int = 20
var map_view: Control = null
var elapsed: float = 0.0
var _minimap_tex: Texture2D = null


func setup(data: Dictionary, view: Control) -> void:
    map_view = view
    map_width = int(data.get("width", 40))
    map_height = int(data.get("height", 40))
    city_x = int(data.get("city_x", map_width / 2))
    city_y = int(data.get("city_y", map_height / 2))
    if ResourceLoader.exists("res://assets/map/minimap.png"):
        _minimap_tex = load("res://assets/map/minimap.png")
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    clip_contents = true


func _process(delta: float) -> void:
    if not visible:
        return
    elapsed += delta
    queue_redraw()


func _mini_pos(x: float, y: float) -> Vector2:
    var w := size.x
    var h := size.y
    var u := (x - y) / (float(map_width) + float(map_height)) + 0.5
    var v := (x + y) / (float(map_width) + float(map_height))
    return Vector2(6.0 + u * (w - 12.0), 10.0 + v * (h - 24.0))


func _draw() -> void:
    if _minimap_tex != null:
        draw_texture_rect(_minimap_tex, Rect2(Vector2.ZERO, size), false)
    else:
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.07, 0.86), true)
    var cp := _mini_pos(float(city_x) + 0.5, float(city_y) + 0.5)
    var pulse := 0.5 + 0.5 * sin(elapsed * 3.0)
    draw_circle(cp, 6.0 + pulse * 3.0, Color(1.0, 0.80, 0.34, 0.18 + pulse * 0.18))
    draw_arc(cp, 5.0 + pulse * 2.5, 0.0, TAU, 16, Color(1.0, 0.88, 0.52, 0.55 + pulse * 0.3), 1.4)
    if map_view != null:
        var cam: Vector2 = map_view.cam_iso
        var z: float = maxf(0.2, map_view.zoom)
        var half_w2 := 640.0 / z / 64.0 * 0.5
        var c2 := Vector2(cam.x / 64.0, cam.y / 32.0 - 1.0)
        var tx := (c2.x + c2.y) * 0.5
        var ty := (c2.y - c2.x) * 0.5
        var p0 := _mini_pos(tx - half_w2, ty - half_w2)
        var p1 := _mini_pos(tx + half_w2, ty - half_w2)
        var p2 := _mini_pos(tx + half_w2, ty + half_w2)
        var p3 := _mini_pos(tx - half_w2, ty + half_w2)
        draw_polyline(PackedVector2Array([p0, p1, p2, p3, p0]), Color(1.0, 0.92, 0.68, 0.82), 1.3)
