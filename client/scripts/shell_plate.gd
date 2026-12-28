extends Control
## Khiyar royal artwork title plate (main menu backdrop).
## Uses the delivered Khiyar pack as-is: city_large hero city, oasis, mountain,
## trees and watchtower flanking, fx_fire torches flickering, subtle living
## drift. One canvas item, batched atlas draws (weak tier) or originals
## (balanced/ultra). No procedural repainting of Khiyar art.

const KhiyarAssets = preload("res://scripts/khiyar_assets.gd")

var weak: bool = true
var time: float = 0.0
var _enabled: bool = false


func setup(quality_tier: String) -> void:
    weak = KhiyarAssets.weak_for_tier(quality_tier)
    _enabled = KhiyarAssets.available()
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    queue_redraw()


func set_time(t: float) -> void:
    time = t
    if _enabled:
        queue_redraw()


func _draw() -> void:
    if not _enabled:
        return
    var w := size.x
    var h := size.y
    if w <= 1.0 or h <= 1.0:
        return
    var cx := w * 0.5
    # Deep navy night sky grading into warm desert dust at the horizon.
    draw_polygon(
        PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
        PackedColorArray([
            Color(0.030, 0.048, 0.092), Color(0.030, 0.048, 0.092),
            Color(0.105, 0.078, 0.062), Color(0.105, 0.078, 0.062),
        ])
    )
    # Warm sun haze behind the royal city (pulsing gently).
    var haze := 0.55 + 0.10 * sin(time * 0.5)
    for i in 5:
        var f := float(i) / 4.0
        draw_circle(Vector2(cx, h * 0.50), h * (0.58 - f * 0.10), Color(0.62, 0.42, 0.20, 0.035 * haze * (1.0 + f * 0.6)))

    # Far desert rim: mountains, oasis palms, watchtower (alpha-tinted to sit back).
    var far_tint := Color(0.72, 0.74, 0.82, 0.92)
    KhiyarAssets.draw_sprite(self, "mountain", Vector2(w * 0.13, h * 0.80), h * 0.24, weak, false, far_tint)
    KhiyarAssets.draw_sprite(self, "mountain", Vector2(w * 0.88, h * 0.78), h * 0.20, weak, true, far_tint)
    KhiyarAssets.draw_sprite(self, "watchtower", Vector2(w * 0.905, h * 0.90), h * 0.20, weak, false, Color(0.86, 0.86, 0.92, 0.96))
    KhiyarAssets.draw_sprite(self, "oasis", Vector2(w * 0.085, h * 0.97), h * 0.30, weak, false, Color(0.90, 0.90, 0.94, 1.0))
    KhiyarAssets.draw_sprite(self, "trees", Vector2(w * 0.95, h * 0.99), h * 0.28, weak, true, Color(0.90, 0.90, 0.94, 1.0))

    # Hero city: Khiyar city_large, large, bottom-centre, slow living drift.
    var drift_x := sin(time * 0.22) * 10.0
    var drift_y := h + 26.0 + sin(time * 0.55) * 5.0
    var city_w := h * 1.16
    var city_h := city_w * (417.0 / 448.0)
    var top_x := cx - city_w * 0.5 + drift_x
    var top_y := drift_y - city_h
    KhiyarAssets.draw_sprite(self, "city_large", Vector2(cx + drift_x, drift_y), city_w, weak, false, Color(1, 1, 1, 1))

    # Khiyar fx_fire torches at the city gate and a wall brazier, flickering.
    var city_w2 := KhiyarAssets.natural_size("city_large", weak)
    var aspect := 417.0 / 448.0
    if city_w2.x > 0.0:
        aspect = city_w2.y / city_w2.x
    else:
        city_h = city_w * aspect
    var gate := Vector2(top_x + city_w * 0.648, top_y + city_h * 0.855)
    var fl1 := 0.80 + 0.16 * sin(time * 9.3) + 0.06 * sin(time * 17.1)
    KhiyarAssets.draw_sprite(self, "fx_fire", gate, city_w * 0.105 * fl1, weak, false, Color(1.0, 0.94, 0.82, 0.90), Vector2(0.5, 0.86))
    var brazier := Vector2(top_x + city_w * 0.205, top_y + city_h * 0.705)
    var fl2 := 0.78 + 0.18 * sin(time * 8.1 + 1.4) + 0.07 * sin(time * 15.3 + 0.4)
    KhiyarAssets.draw_sprite(self, "fx_fire", brazier, city_w * 0.072 * fl2, weak, false, Color(1.0, 0.94, 0.82, 0.82), Vector2(0.5, 0.86))
    # Warm ember glow kiss on the gate.
    draw_circle(gate + Vector2(0, -city_w * 0.03), city_w * 0.085, Color(1.0, 0.62, 0.26, 0.06 + 0.04 * fl1))
