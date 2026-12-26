extends Control
## Stage 00 royal shell: fa RTL / en UI, theme tokens, settings/about overlay
## with the discreet creator corner, and a deterministic screenshot harness.

const LOCALE_DIR := "res://data/locales/"
const TOKENS_PATH := "res://assets/theme/tokens.json"

var locale_code: String = "fa"
var tokens: Dictionary = {}
var strings: Dictionary = {}
var theme_tokens: Theme = null

var backdrop: ColorRect
var top_bar: HBoxContainer
var emblem: TextureRect
var title_label: Label
var subtitle_label: Label
var tagline_label: Label
var enter_button: Button
var enter_note: Label
var stage_badge: Label
var footer_note: Label
var version_label: Label
var settings_button: Button
var language_button_top: Button
var settings_overlay: Control
var settings_panel: PanelContainer
var settings_title: Label
var language_title: Label
var language_hint: Label
var fa_button: Button
var en_button: Button
var quality_title: Label
var quality_buttons: Dictionary = {}
var quality_hint: Label
var about_title: Label
var about_body: Label
var creator_label: Label
var creator_text: Label
var close_button: Button
var quality_tier: String = "weak"
var _emblem_tween: Tween

var _palette: Dictionary = {}


func _ready() -> void:
    _load_theme_data()
    _parse_cli()
    _build_ui()
    set_locale(locale_code, 0.0)
    _handle_cli()


func _load_theme_data() -> void:
    var raw := FileAccess.get_file_as_string(TOKENS_PATH)
    tokens = JSON.parse_string(raw) if raw != "" else {}
    _palette = tokens.get("palette", {})


func _parse_cli() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--lang="):
            locale_code = arg.trim_prefix("--lang=").to_lower()
        elif arg.begins_with("--quality="):
            quality_tier = arg.trim_prefix("--quality=").to_lower()


func _handle_cli() -> void:
    var shot_path := ""
    var perf_path := ""
    var open_settings_flag := false
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--shot="):
            shot_path = arg.trim_prefix("--shot=")
        elif arg.begins_with("--perf="):
            perf_path = arg.trim_prefix("--perf=")
        elif arg == "--settings":
            open_settings_flag = true
    if open_settings_flag:
        open_settings(0.0)
    if shot_path != "":
        _capture_screenshot(shot_path)
    elif perf_path != "":
        _run_perf_report(perf_path)


func _percentile(sorted_values: Array, pct: float) -> float:
    if sorted_values.is_empty():
        return 0.0
    var idx := int(clampf(pct, 0.0, 1.0) * float(sorted_values.size() - 1))
    return float(sorted_values[idx])


func _run_perf_report(path: String) -> void:
    var samples: Array = []
    for i in 12:
        await get_tree().process_frame
    var started := Time.get_ticks_usec()
    for i in 120:
        await get_tree().process_frame
        samples.append(get_process_delta_time() * 1000.0)
    var elapsed_ms := float(Time.get_ticks_usec() - started) / 1000.0
    samples.sort()
    var sum := 0.0
    for s in samples:
        sum += float(s)
    var avg := sum / maxf(1.0, float(samples.size()))
    var report := {
        "stage": "stage-00",
        "profile": "weak",
        "renderer": ProjectSettings.get_setting("rendering/renderer/rendering_method"),
        "resolution": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y],
        "locale": locale_code,
        "samples": samples.size(),
        "elapsed_ms": elapsed_ms,
        "frame_time_ms_avg": avg,
        "frame_time_ms_p50": _percentile(samples, 0.50),
        "frame_time_ms_p95": _percentile(samples, 0.95),
        "fps_avg": 1000.0 / maxf(avg, 0.001),
        "static_memory_mb": float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0,
        "static_memory_max_mb": float(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)) / 1048576.0,
        "texture_memory_mb": float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0,
        "video_memory_mb": float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0,
        "draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
        "object_count": Performance.get_monitor(Performance.OBJECT_COUNT),
        "node_count": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
    }
    var file := FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        push_error("perf report write failed: " + path)
        get_tree().quit(1)
        return
    file.store_string(JSON.stringify(report, "  "))
    file.close()
    print("PERF_REPORT %s fps=%.1f p95=%.2fms mem=%.1fMB draw_calls=%d" % [
        path, report["fps_avg"], report["frame_time_ms_p95"], report["static_memory_mb"], int(report["draw_calls"])
    ])
    get_tree().quit(0)


func _capture_screenshot(path: String) -> void:
    await get_tree().process_frame
    await get_tree().process_frame
    await RenderingServer.frame_post_draw
    var image := get_viewport().get_texture().get_image()
    var err := image.save_png(path)
    if err != OK:
        push_error("screenshot save failed: %s (%d)" % [path, err])
        get_tree().quit(1)
    else:
        print("SCREENSHOT_SAVED %s %dx%d" % [path, image.get_width(), image.get_height()])
        get_tree().quit(0)


func _color(name: String, fallback: Color = Color.WHITE) -> Color:
    var key := name.trim_prefix("#")
    if _palette.has(key):
        return Color.html(_palette[key])
    if _palette.has(name):
        return Color.html(_palette[name])
    return fallback


func _font(path_key: String) -> Font:
    var typo: Dictionary = tokens.get("typography", {})
    var path: String = typo.get(path_key, "res://assets/fonts/Vazirmatn-Regular.ttf")
    if ResourceLoader.exists(path):
        return load(path)
    return ThemeDB.fallback_font


func _is_rtl() -> bool:
    return locale_code == "fa"


func _direction() -> int:
    return Control.TEXT_DIRECTION_RTL if _is_rtl() else Control.TEXT_DIRECTION_LTR


func _layout_dir() -> int:
    return Control.LAYOUT_DIRECTION_RTL if _is_rtl() else Control.LAYOUT_DIRECTION_LTR


func t(key: String) -> String:
    return str(strings.get(key, key))


func _load_strings(code: String) -> void:
    var text := FileAccess.get_file_as_string(LOCALE_DIR + code + ".json")
    var parsed = JSON.parse_string(text) if text != "" else null
    strings = parsed if parsed is Dictionary else {}


func _style_box(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = bg
    box.border_color = border
    box.set_border_width_all(width)
    box.set_corner_radius_all(radius)
    box.content_margin_left = 18
    box.content_margin_right = 18
    box.content_margin_top = 10
    box.content_margin_bottom = 10
    box.shadow_color = Color(0, 0, 0, 0.45)
    box.shadow_size = 6
    return box


func _build_theme(rtl: bool) -> Theme:
    var th := Theme.new()
    var ui_font := _font("fa_ui" if rtl else "en_ui")
    th.default_font = ui_font
    th.default_font_size = 18
    th.set_stylebox("normal", "Button", _style_box(Color(0.08, 0.13, 0.20, 0.92), _color("gold_700"), 1, 6))
    th.set_stylebox("hover", "Button", _style_box(Color(0.12, 0.19, 0.28, 0.98), _color("gold_400"), 2, 6))
    th.set_stylebox("pressed", "Button", _style_box(Color(0.06, 0.10, 0.16, 1.0), _color("gold_500"), 2, 6))
    th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
    th.set_color("font_color", "Button", _color("text_primary"))
    th.set_color("font_hover_color", "Button", _color("gold_400"))
    return th


func _build_ui() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    # Pre-rasterised royal backdrop (single quad, weak-phone friendly)
    var backdrop := TextureRect.new()
    backdrop.name = "Backdrop"
    backdrop.texture = load("res://assets/theme/backdrop.svg")
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    backdrop.stretch_mode = TextureRect.STRETCH_SCALE
    backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(backdrop)

    var pattern := TextureRect.new()
    pattern.name = "Pattern"
    pattern.texture = load("res://assets/theme/pattern.svg")
    pattern.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    pattern.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    pattern.stretch_mode = TextureRect.STRETCH_TILE
    pattern.modulate = Color(1, 1, 1, 0.16)
    pattern.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(pattern)

    # Drifting gold dust motes (engine particles, 28 max on weak tier)
    var dust := CPUParticles2D.new()
    dust.name = "GoldDust"
    dust.texture = load("res://assets/theme/ember.svg")
    dust.amount = 28
    dust.lifetime = 16.0
    dust.preprocess = 12.0
    dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
    dust.emission_rect_extents = Vector2(680, 390)
    dust.position = Vector2(640, 360)
    dust.direction = Vector2(0.3, -1.0)
    dust.spread = 70.0
    dust.gravity = Vector2(0, -3.0)
    dust.initial_velocity_min = 4.0
    dust.initial_velocity_max = 14.0
    dust.scale_amount_min = 0.07
    dust.scale_amount_max = 0.28
    dust.color = Color(1.0, 0.88, 0.55, 0.55)
    var dust_mat := CanvasItemMaterial.new()
    dust_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    dust.material = dust_mat
    add_child(dust)

    # Top bar
    var top_margin := MarginContainer.new()
    top_margin.name = "TopMargin"
    top_margin.anchor_left = 0.0
    top_margin.anchor_right = 1.0
    top_margin.anchor_top = 0.0
    top_margin.anchor_bottom = 0.0
    top_margin.offset_bottom = 84
    top_margin.add_theme_constant_override("margin_left", 36)
    top_margin.add_theme_constant_override("margin_right", 36)
    top_margin.add_theme_constant_override("margin_top", 24)
    add_child(top_margin)

    top_bar = HBoxContainer.new()
    top_bar.name = "TopBar"
    top_bar.add_theme_constant_override("separation", 14)
    top_margin.add_child(top_bar)

    stage_badge = Label.new()
    stage_badge.name = "StageBadge"
    stage_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    top_bar.add_child(stage_badge)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_bar.add_child(spacer)

    language_button_top = Button.new()
    language_button_top.name = "LanguageButtonTop"
    language_button_top.focus_mode = Control.FOCUS_NONE
    language_button_top.pressed.connect(_toggle_language)
    top_bar.add_child(language_button_top)

    settings_button = Button.new()
    settings_button.name = "SettingsButton"
    settings_button.focus_mode = Control.FOCUS_NONE
    settings_button.pressed.connect(open_settings)
    top_bar.add_child(settings_button)

    # Center composition
    var center := CenterContainer.new()
    center.name = "Center"
    center.anchor_left = 0.0
    center.anchor_right = 1.0
    center.anchor_top = 0.0
    center.anchor_bottom = 1.0
    center.offset_top = 36
    center.offset_bottom = -44
    add_child(center)

    var column := VBoxContainer.new()
    column.name = "CenterColumn"
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 8)
    center.add_child(column)

    emblem = TextureRect.new()
    emblem.name = "Emblem"
    emblem.texture = load("res://assets/theme/emblem.svg")
    emblem.custom_minimum_size = Vector2(190, 190)
    emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(emblem)

    title_label = Label.new()
    title_label.name = "Title"
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.add_theme_color_override("font_color", _color("gold_400"))
    title_label.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.07, 0.9))
    title_label.add_theme_constant_override("outline_size", 6)
    title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
    title_label.add_theme_constant_override("shadow_offset_y", 4)
    column.add_child(title_label)

    subtitle_label = Label.new()
    subtitle_label.name = "Subtitle"
    subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle_label.add_theme_color_override("font_color", _color("sandstone_400"))
    column.add_child(subtitle_label)

    var divider := TextureRect.new()
    divider.name = "Divider"
    divider.texture = load("res://assets/theme/divider.svg")
    divider.custom_minimum_size = Vector2(560, 38)
    divider.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    divider.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(divider)

    tagline_label = Label.new()
    tagline_label.name = "Tagline"
    tagline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    tagline_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tagline_label.custom_minimum_size = Vector2(720, 0)
    tagline_label.add_theme_color_override("font_color", _color("parchment_200"))
    column.add_child(tagline_label)

    var gap := Control.new()
    gap.custom_minimum_size = Vector2(0, 14)
    column.add_child(gap)

    enter_button = Button.new()
    enter_button.name = "EnterButton"
    enter_button.custom_minimum_size = Vector2(340, 58)
    enter_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    enter_button.focus_mode = Control.FOCUS_NONE
    enter_button.pressed.connect(_on_enter_pressed)
    column.add_child(enter_button)

    enter_note = Label.new()
    enter_note.name = "EnterNote"
    enter_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    enter_note.add_theme_color_override("font_color", _color("text_muted"))
    enter_note.modulate.a = 0.0
    column.add_child(enter_note)

    # Bottom line
    var bottom_margin := MarginContainer.new()
    bottom_margin.name = "BottomMargin"
    bottom_margin.anchor_left = 0.0
    bottom_margin.anchor_right = 1.0
    bottom_margin.anchor_top = 1.0
    bottom_margin.anchor_bottom = 1.0
    bottom_margin.offset_top = -52
    bottom_margin.add_theme_constant_override("margin_left", 36)
    bottom_margin.add_theme_constant_override("margin_right", 36)
    bottom_margin.add_theme_constant_override("margin_bottom", 14)
    add_child(bottom_margin)

    var bottom_bar := HBoxContainer.new()
    bottom_bar.name = "BottomBar"
    bottom_margin.add_child(bottom_bar)

    footer_note = Label.new()
    footer_note.name = "FooterNote"
    footer_note.add_theme_color_override("font_color", _color("stone_500"))
    bottom_bar.add_child(footer_note)

    var bottom_spacer := Control.new()
    bottom_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bottom_bar.add_child(bottom_spacer)

    version_label = Label.new()
    version_label.name = "VersionLabel"
    version_label.add_theme_color_override("font_color", _color("stone_500"))
    bottom_bar.add_child(version_label)

    _build_settings_overlay()

    # Gentle emblem life (bob + glow pulse), weak-phone friendly tween
    _emblem_tween = create_tween().set_loops()
    _emblem_tween.tween_property(emblem, "position:y", -5.0, 1.9).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    _emblem_tween.tween_property(emblem, "position:y", 5.0, 1.9).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _build_settings_overlay() -> void:
    settings_overlay = Control.new()
    settings_overlay.name = "SettingsOverlay"
    settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    settings_overlay.visible = false
    add_child(settings_overlay)

    var dim := ColorRect.new()
    dim.name = "Dim"
    dim.color = Color(0.01, 0.02, 0.04, 0.72)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    settings_overlay.add_child(dim)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    settings_overlay.add_child(center)

    settings_panel = PanelContainer.new()
    settings_panel.name = "SettingsPanel"
    settings_panel.custom_minimum_size = Vector2(820, 0)
    var panel_box := StyleBoxFlat.new()
    panel_box.bg_color = Color(0.043, 0.086, 0.133, 0.98)
    panel_box.border_color = _color("gold_500")
    panel_box.set_border_width_all(2)
    panel_box.set_corner_radius_all(10)
    panel_box.shadow_color = Color(0, 0, 0, 0.6)
    panel_box.shadow_size = 18
    panel_box.content_margin_left = 34
    panel_box.content_margin_right = 34
    panel_box.content_margin_top = 26
    panel_box.content_margin_bottom = 26
    settings_panel.add_theme_stylebox_override("panel", panel_box)
    center.add_child(settings_panel)

    var box := VBoxContainer.new()
    box.name = "SettingsBox"
    box.add_theme_constant_override("separation", 12)
    settings_panel.add_child(box)

    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 12)
    box.add_child(header)

    settings_title = Label.new()
    settings_title.name = "SettingsTitle"
    settings_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    settings_title.add_theme_color_override("font_color", _color("gold_400"))
    header.add_child(settings_title)

    close_button = Button.new()
    close_button.name = "CloseIconButton"
    close_button.focus_mode = Control.FOCUS_NONE
    close_button.pressed.connect(close_settings)
    header.add_child(close_button)

    var sep1 := HSeparator.new()
    box.add_child(sep1)

    language_title = Label.new()
    language_title.name = "LanguageTitle"
    language_title.add_theme_color_override("font_color", _color("parchment_200"))
    box.add_child(language_title)

    language_hint = Label.new()
    language_hint.name = "LanguageHint"
    language_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    language_hint.add_theme_color_override("font_color", _color("text_muted"))
    box.add_child(language_hint)

    var lang_row := HBoxContainer.new()
    lang_row.name = "LanguageRow"
    lang_row.add_theme_constant_override("separation", 10)
    box.add_child(lang_row)

    fa_button = Button.new()
    fa_button.name = "LangFaButton"
    fa_button.custom_minimum_size = Vector2(150, 44)
    fa_button.focus_mode = Control.FOCUS_NONE
    fa_button.pressed.connect(func() -> void: set_locale("fa"))
    lang_row.add_child(fa_button)

    en_button = Button.new()
    en_button.name = "LangEnButton"
    en_button.custom_minimum_size = Vector2(150, 44)
    en_button.focus_mode = Control.FOCUS_NONE
    en_button.pressed.connect(func() -> void: set_locale("en"))
    lang_row.add_child(en_button)

    var sep2 := HSeparator.new()
    box.add_child(sep2)

    quality_title = Label.new()
    quality_title.name = "QualityTitle"
    quality_title.add_theme_color_override("font_color", _color("parchment_200"))
    box.add_child(quality_title)

    var quality_row := HBoxContainer.new()
    quality_row.name = "QualityRow"
    quality_row.add_theme_constant_override("separation", 10)
    box.add_child(quality_row)

    for tier in ["weak", "balanced", "ultra"]:
        var chip := Button.new()
        chip.name = "Quality_" + tier
        chip.custom_minimum_size = Vector2(130, 42)
        chip.focus_mode = Control.FOCUS_NONE
        var tier_copy: String = str(tier)
        chip.pressed.connect(func() -> void: set_quality(tier_copy))
        quality_buttons[tier] = chip
        quality_row.add_child(chip)

    quality_hint = Label.new()
    quality_hint.name = "QualityHint"
    quality_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    quality_hint.add_theme_color_override("font_color", _color("text_muted"))
    box.add_child(quality_hint)

    var sep3 := HSeparator.new()
    box.add_child(sep3)

    about_title = Label.new()
    about_title.name = "AboutTitle"
    about_title.add_theme_color_override("font_color", _color("gold_400"))
    box.add_child(about_title)

    about_body = Label.new()
    about_body.name = "AboutBody"
    about_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    about_body.add_theme_color_override("font_color", _color("parchment_200"))
    box.add_child(about_body)

    # Discreet creator corner panel
    var creator_panel := PanelContainer.new()
    creator_panel.name = "CreatorCorner"
    var creator_box := StyleBoxFlat.new()
    creator_box.bg_color = Color(0.13, 0.065, 0.075, 0.85)
    creator_box.border_color = _color("crimson_600")
    creator_box.border_width_left = 4
    creator_box.border_width_top = 0
    creator_box.border_width_right = 0
    creator_box.border_width_bottom = 0
    creator_box.set_corner_radius_all(4)
    creator_box.content_margin_left = 16
    creator_box.content_margin_right = 16
    creator_box.content_margin_top = 10
    creator_box.content_margin_bottom = 10
    creator_panel.add_theme_stylebox_override("panel", creator_box)
    box.add_child(creator_panel)

    var creator_col := VBoxContainer.new()
    creator_col.add_theme_constant_override("separation", 2)
    creator_panel.add_child(creator_col)

    creator_label = Label.new()
    creator_label.name = "CreatorLabel"
    creator_label.add_theme_color_override("font_color", _color("gold_500"))
    creator_col.add_child(creator_label)

    creator_text = Label.new()
    creator_text.name = "CreatorText"
    creator_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    creator_text.add_theme_color_override("font_color", _color("sandstone_400"))
    creator_col.add_child(creator_text)


func _apply_direction(node: Node) -> void:
    if node is Control:
        var ctrl := node as Control
        ctrl.layout_direction = _layout_dir()
        if ctrl is Label:
            (ctrl as Label).text_direction = _direction()
            (ctrl as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if ctrl in [title_label, subtitle_label, tagline_label, enter_note] else (HORIZONTAL_ALIGNMENT_RIGHT if _is_rtl() else HORIZONTAL_ALIGNMENT_LEFT)
        elif ctrl is Button:
            (ctrl as Button).text_direction = _direction()
    for child in node.get_children():
        _apply_direction(child)


func _apply_fonts() -> void:
    var display_font := _font("fa_display" if _is_rtl() else "en_display")
    var ui_font := _font("fa_ui" if _is_rtl() else "en_ui")
    var semi_font := _font("fa_ui_semibold" if _is_rtl() else "en_ui")

    theme_tokens = _build_theme(_is_rtl())
    theme = theme_tokens

    title_label.add_theme_font_override("font", display_font)
    title_label.add_theme_font_size_override("font_size", 64 if _is_rtl() else 52)
    subtitle_label.add_theme_font_override("font", semi_font)
    subtitle_label.add_theme_font_size_override("font_size", 23 if _is_rtl() else 21)
    tagline_label.add_theme_font_override("font", ui_font)
    tagline_label.add_theme_font_size_override("font_size", 19)
    enter_button.add_theme_font_override("font", semi_font)
    enter_button.add_theme_font_size_override("font_size", 22)
    stage_badge.add_theme_font_override("font", semi_font)
    stage_badge.add_theme_font_size_override("font_size", 15)
    settings_title.add_theme_font_override("font", display_font if _is_rtl() else semi_font)
    settings_title.add_theme_font_size_override("font_size", 28)
    about_title.add_theme_font_override("font", semi_font)
    about_title.add_theme_font_size_override("font_size", 20)
    creator_label.add_theme_font_override("font", semi_font)
    creator_label.add_theme_font_size_override("font_size", 15)
    creator_text.add_theme_font_override("font", ui_font)
    creator_text.add_theme_font_size_override("font_size", 17)
    for lbl in [language_title, quality_title]:
        lbl.add_theme_font_override("font", semi_font)
        lbl.add_theme_font_size_override("font_size", 19)
    for lbl in [about_body, language_hint, quality_hint]:
        lbl.add_theme_font_override("font", ui_font)
        lbl.add_theme_font_size_override("font_size", 17)


func _paint_buttons() -> void:
    # Primary button: crimson fill with antique gold border
    var primary_normal := _style_box(_color("crimson_600"), _color("gold_500"), 2, 6)
    primary_normal.content_margin_top = 12
    primary_normal.content_margin_bottom = 12
    var primary_hover := _style_box(_color("crimson_500"), _color("gold_400"), 2, 6)
    primary_hover.content_margin_top = 12
    primary_hover.content_margin_bottom = 12
    enter_button.add_theme_stylebox_override("normal", primary_normal)
    enter_button.add_theme_stylebox_override("hover", primary_hover)
    enter_button.add_theme_stylebox_override("pressed", primary_hover)
    enter_button.add_theme_color_override("font_color", _color("parchment_200"))
    enter_button.add_theme_color_override("font_hover_color", Color.WHITE)

    # Active/inactive language and quality chips
    _paint_chip(fa_button, locale_code == "fa")
    _paint_chip(en_button, locale_code == "en")
    for tier in quality_buttons.keys():
        _paint_chip(quality_buttons[tier], tier == quality_tier)


func _paint_chip(btn: Button, active: bool) -> void:
    var bg := Color(0.16, 0.13, 0.07, 0.95) if active else Color(0.07, 0.12, 0.19, 0.9)
    var border := _color("gold_400") if active else _color("gold_700")
    btn.add_theme_stylebox_override("normal", _style_box(bg, border, 2 if active else 1, 4))
    btn.add_theme_stylebox_override("hover", _style_box(bg.lightened(0.08), _color("gold_400"), 2, 4))
    btn.add_theme_stylebox_override("pressed", _style_box(bg, _color("gold_400"), 2, 4))
    btn.add_theme_color_override("font_color", _color("gold_400") if active else _color("text_primary"))


func set_locale(code: String, duration: float = 0.18) -> void:
    locale_code = "fa" if code == "fa" else "en"
    _load_strings(locale_code)
    _apply_fonts()
    _apply_copy()
    _apply_direction(self)
    _paint_buttons()

    if duration > 0.0 and is_inside_tree():
        var target_alpha := 0.0
        modulate.a = 0.0
        var tw := create_tween()
        tw.tween_property(self, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    else:
        modulate.a = 1.0


func _apply_copy() -> void:
    title_label.text = t("game.title")
    subtitle_label.text = t("game.subtitle")
    tagline_label.text = t("game.tagline")
    enter_button.text = t("shell.enter")
    enter_note.text = t("shell.enter_note")
    stage_badge.text = t("shell.stage_badge")
    footer_note.text = t("shell.footer_note")
    version_label.text = t("shell.version_line")
    language_button_top.text = t("shell.language") + ": " + t("shell.lang_fa" if _is_rtl() else "shell.lang_en")
    settings_button.text = t("shell.settings")
    settings_title.text = t("shell.settings_title")
    language_title.text = t("shell.language_title")
    language_hint.text = t("shell.language_hint")
    fa_button.text = t("shell.lang_fa")
    en_button.text = t("shell.lang_en")
    quality_title.text = t("shell.quality_title")
    quality_buttons["weak"].text = t("shell.quality_weak")
    quality_buttons["balanced"].text = t("shell.quality_balanced")
    quality_buttons["ultra"].text = t("shell.quality_ultra")
    quality_hint.text = t("shell.quality_hint")
    about_title.text = t("shell.about_title")
    about_body.text = t("shell.about_body")
    creator_label.text = t("shell.creator_label")
    creator_text.text = t("shell.creator_text")
    close_button.text = t("shell.close")


func _toggle_language() -> void:
    set_locale("en" if locale_code == "fa" else "fa")


func set_quality(tier: String) -> void:
    if tier in ["weak", "balanced", "ultra"]:
        quality_tier = tier
        _paint_buttons()


func _on_enter_pressed() -> void:
    enter_note.modulate.a = 1.0
    var tw := create_tween()
    tw.tween_interval(2.4)
    tw.tween_property(enter_note, "modulate:a", 0.0, 0.6)


func open_settings(duration: float = 0.2) -> void:
    settings_overlay.visible = true
    settings_overlay.modulate.a = 0.0
    settings_panel.position.y += 12.0
    if duration <= 0.0 or not is_inside_tree():
        settings_overlay.modulate.a = 1.0
    else:
        var tw := create_tween().set_parallel(true)
        tw.tween_property(settings_overlay, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    _paint_buttons()


func close_settings() -> void:
    settings_overlay.visible = false
