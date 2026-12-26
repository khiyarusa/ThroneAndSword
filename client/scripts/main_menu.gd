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

var chronicle_button: Button
var sim_overlay: Control
var sim_panel: PanelContainer
var sim_title: Label
var sim_subtitle: Label
var sim_tick_label: Label
var sim_resources_title: Label
var sim_buildings_title: Label
var sim_marches_title: Label
var sim_garrison_title: Label
var sim_hash_label: Label
var sim_footer: Label
var sim_close_button: Button
var sim_data: Dictionary = {}
var sim_resource_name: Dictionary = {}
var sim_resource_amount: Dictionary = {}
var sim_resource_cap: Dictionary = {}
var sim_building_name: Dictionary = {}
var sim_building_level: Dictionary = {}
var sim_building_status: Dictionary = {}
var sim_building_bar: Dictionary = {}
var sim_building_remaining: Dictionary = {}
var sim_marches_box: VBoxContainer
var sim_garrison_label: Label

var _palette: Dictionary = {}
var living_layer: ColorRect
var living_shader: ShaderMaterial
var banner_left: TextureRect
var banner_right: TextureRect
var torch_left: TextureRect
var torch_right: TextureRect
var emblem_glow: TextureRect
var caravan_a: TextureRect
var caravan_b: TextureRect
var _motion_time: float = 0.0

# Stage 02: authoritative server gate (real TCP JSON-lines client)
var gate_overlay: Control
var gate_panel: PanelContainer
var gate_title: Label
var gate_subtitle: Label
var gate_server_label: Label
var gate_username_edit: LineEdit
var gate_password_edit: LineEdit
var gate_register_button: Button
var gate_login_button: Button
var gate_close_button: Button
var gate_status_label: Label
var gate_session_panel: PanelContainer
var gate_player_label: Label
var gate_token_label: Label
var gate_tick_label: Label
var gate_hash_label: Label
var gate_order_button: Button
var gate_replay_button: Button
var gate_log_label: Label
var gate_button_row: HBoxContainer
var gate_cred_row: HBoxContainer
var gate_session_title: Label
var gate_session_hint: Label
var gate_intent_kind: String = "upgrade"
var server_addr: String = "127.0.0.1:7777"
var _tcp: StreamPeerTCP = null
var _tcp_buffer: String = ""
var _tcp_replies: Array = []
var _gate_token: String = ""
var _gate_player_id: int = 0
var _last_request_id: String = ""
var _last_snapshot: Dictionary = {}
var _last_replayed: bool = false
var _replay_hash_stable: bool = false
var _counter_target: Dictionary = {}
var _counter_shown: Dictionary = {}
var _counter_tweens: Dictionary = {}
var _overlay_tweens: Dictionary = {}
var map_button: Button
var map_data: Dictionary = {}
var map_overlay: Control
var map_view: Control
var map_clouds: ColorRect
var map_clouds_shader: ShaderMaterial
var map_title: Label
var map_subtitle: Label
var map_info_label: Label
var map_metrics_label: Label
var map_selected_label: Label
var map_legend_label: Label
var map_zoom_in_button: Button
var map_zoom_out_button: Button
var map_center_button: Button
var map_close_button: Button
var map_hud_accum: float = 0.0
var map_opened: bool = false
var city_button: Button
var city_overlay: Control
var city_view: Control
var city_clouds: ColorRect
var city_clouds_shader: ShaderMaterial
var city_title: Label
var city_subtitle: Label
var city_close_button: Button
var city_resources_title: Label
var city_res_name: Dictionary = {}
var city_res_amount: Dictionary = {}
var city_sel_name: Label
var city_sel_detail: Label
var city_sel_prod: Label
var city_sel_bar: ProgressBar
var city_hint: Label
var city_counter_tweens: Dictionary = {}
var city_selected_kind: String = "keep"
var city_upgrade_button: Button
var city_cost_label: Label
var city_status_label: Label
var city_counter_shown: Dictionary = {}
var city_sync_accum: float = 0.0
var city_sync_busy: bool = false
var city_upgrade_busy: bool = false
var city_live_connected: bool = false
var city_status_is_error: bool = false
var city_pending_upgrade: String = ""
var _tcp_lock: bool = false
var stage_label: String = "stage-02"


func _ready() -> void:
    _load_theme_data()
    _parse_cli()
    _build_ui()
    set_locale(locale_code, 0.0)
    await _handle_cli()


func _process(delta: float) -> void:
    _motion_time += delta
    if living_shader != null:
        # Shader uses TIME; quality uniform drives octave count for weak phones.
        living_shader.set_shader_parameter("quality", {"weak": 0, "balanced": 1, "ultra": 2}.get(quality_tier, 0))
    _animate_motion(delta)
    if map_overlay != null and map_overlay.visible:
        map_clouds_shader.set_shader_parameter("quality", {"weak": 0, "balanced": 1, "ultra": 2}.get(quality_tier, 0))
        map_hud_accum += delta
        if map_hud_accum >= 0.2:
            map_hud_accum = 0.0
            _update_map_hud()
    if city_overlay != null and city_overlay.visible:
        city_clouds_shader.set_shader_parameter("quality", {"weak": 0, "balanced": 1, "ultra": 2}.get(quality_tier, 0))
        if _gate_token != "" and not city_sync_busy:
            city_sync_accum += delta
            if city_sync_accum >= 1.5:
                city_sync_accum = 0.0
                _city_sync_async()
    if _tcp != null:
        _tcp.poll()


func _load_theme_data() -> void:
    var raw := FileAccess.get_file_as_string(TOKENS_PATH)
    tokens = JSON.parse_string(raw) if raw != "" else {}
    _palette = tokens.get("palette", {})
    var sim_raw := FileAccess.get_file_as_string("res://data/sim_demo.json")
    var parsed = JSON.parse_string(sim_raw) if sim_raw != "" else null
    sim_data = parsed if parsed is Dictionary else {}
    var map_raw := FileAccess.get_file_as_string("res://data/map_demo.json")
    var parsed_map = JSON.parse_string(map_raw) if map_raw != "" else null
    map_data = parsed_map if parsed_map is Dictionary else {}


func _parse_cli() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--lang="):
            locale_code = arg.trim_prefix("--lang=").to_lower()
        elif arg.begins_with("--quality="):
            quality_tier = arg.trim_prefix("--quality=").to_lower()
        elif arg.begins_with("--stage-label="):
            stage_label = arg.trim_prefix("--stage-label=")
        elif arg.begins_with("--server="):
            server_addr = arg.trim_prefix("--server=")
        elif arg.begins_with("--gate-intent="):
            gate_intent_kind = arg.trim_prefix("--gate-intent=")


func _handle_cli() -> void:
    var shot_path := ""
    var perf_path := ""
    var open_settings_flag := false
    var open_sim_flag := false
    var open_gate_flag := false
    var gate_user := ""
    var gate_pass := ""
    var gate_action := "register"
    var gate_order := false
    var playtest := false
    var open_map_flag := false
    var open_city_flag := false
    var city_live_upgrade := ""
    var city_wait := 0.0
    var playtest_city := false
    var map_zoom := 1.0
    var motion_dir := ""
    var motion_frames := 14
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--shot="):
            shot_path = arg.trim_prefix("--shot=")
        elif arg.begins_with("--perf="):
            perf_path = arg.trim_prefix("--perf=")
        elif arg == "--settings":
            open_settings_flag = true
        elif arg == "--screen=sim":
            open_sim_flag = true
        elif arg == "--screen=gate":
            open_gate_flag = true
        elif arg == "--screen=map":
            open_map_flag = true
        elif arg == "--screen=city":
            open_city_flag = true
        elif arg.begins_with("--city-upgrade="):
            city_live_upgrade = arg.trim_prefix("--city-upgrade=")
        elif arg.begins_with("--city-wait="):
            city_wait = float(arg.trim_prefix("--city-wait="))
        elif arg == "--playtest-city":
            playtest_city = true
        elif arg.begins_with("--map-zoom="):
            map_zoom = float(arg.trim_prefix("--map-zoom="))
        elif arg.begins_with("--gate-user="):
            gate_user = arg.trim_prefix("--gate-user=")
        elif arg.begins_with("--gate-pass="):
            gate_pass = arg.trim_prefix("--gate-pass=")
        elif arg.begins_with("--gate-action="):
            gate_action = arg.trim_prefix("--gate-action=")
        elif arg == "--gate-order":
            gate_order = true
        elif arg == "--playtest":
            playtest = true
        elif arg.begins_with("--motion-dir="):
            motion_dir = arg.trim_prefix("--motion-dir=")
        elif arg.begins_with("--motion-frames="):
            motion_frames = int(arg.trim_prefix("--motion-frames="))
    if open_settings_flag:
        open_settings(0.0)
    if open_sim_flag:
        open_chronicle(0.0)
    if open_gate_flag:
        open_gate(0.0)
    if open_map_flag:
        open_map(0.0)
        if map_view != null and map_zoom != 1.0:
            map_view.zoom = clampf(map_zoom, 0.55, 1.85)
            map_view.queue_redraw()
    if open_city_flag:
        open_city(0.0)
    if gate_user != "":
        if not open_gate_flag and not open_city_flag and not open_map_flag:
            open_gate(0.0)
        gate_username_edit.text = gate_user
        gate_password_edit.text = gate_pass
        if gate_action == "login":
            await gate_login(gate_user, gate_pass)
        else:
            await gate_register(gate_user, gate_pass)
        if gate_order:
            await gate_send_order(false)
            await gate_send_order(true)
        if open_city_flag and _gate_token != "":
            open_city(0.0)
            await _city_sync_async()
            if city_live_upgrade != "":
                city_selected_kind = city_live_upgrade
                city_view.selected_kind = city_live_upgrade
                _update_city_selected()
                var up_ok: bool = await _send_city_upgrade(city_live_upgrade, false)
                if up_ok:
                    city_pending_upgrade = city_live_upgrade
                    _set_city_status(t("city.upgrade_sent"), false)
                await _city_sync_async()
            if city_wait > 0.0:
                await get_tree().create_timer(city_wait).timeout
                await _city_sync_async()
                await get_tree().create_timer(0.32).timeout
            if playtest_city:
                var pt_ok: bool = await _run_city_live_playtest()
                print("CITY_LIVE_PLAYTEST_%s" % ("PASS" if pt_ok else "FAIL"))
                get_tree().quit(0 if pt_ok else 1)
                return
    if playtest:
        var ok := _gate_token != "" and not _last_snapshot.is_empty() and _last_replayed and _replay_hash_stable
        print("GATE_PLAYTEST_%s tick=%d replayed=%s hash_stable=%s" % [
            "PASS" if ok else "FAIL", int(_last_snapshot.get("tick", -1)), str(_last_replayed), str(_replay_hash_stable)
        ])
        get_tree().quit(0 if ok else 1)
        return
    if motion_dir != "":
        await _run_motion_capture(motion_dir, motion_frames)
        return
    if shot_path != "":
        await _capture_screenshot(shot_path)
    elif perf_path != "":
        await _run_perf_report(perf_path)
    elif open_gate_flag and gate_user != "":
        get_tree().quit(0)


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
        "stage": stage_label,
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


func _run_motion_capture(dir: String, frame_count: int) -> void:
    DirAccess.make_dir_recursive_absolute(dir)
    for i in 12:
        await get_tree().process_frame
    for i in frame_count:
        await RenderingServer.frame_post_draw
        var image := get_viewport().get_texture().get_image()
        var target := dir.path_join("frame_%02d.png" % i)
        var err := image.save_png(target)
        if err != OK:
            push_error("motion frame save failed: %s (%d)" % [target, err])
            get_tree().quit(1)
            return
        await get_tree().create_timer(0.09).timeout
    print("MOTION_FRAMES_SAVED %s count=%d" % [dir, frame_count])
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
    var edit_normal := _style_box(Color(0.03, 0.06, 0.10, 0.96), _color("gold_700"), 1, 6)
    var edit_focus := _style_box(Color(0.05, 0.09, 0.15, 0.98), _color("gold_400"), 2, 6)
    th.set_stylebox("normal", "LineEdit", edit_normal)
    th.set_stylebox("focus", "LineEdit", edit_focus)
    th.set_color("font_color", "LineEdit", _color("parchment_200"))
    th.set_color("font_placeholder_color", "LineEdit", _color("stone_500"))
    th.set_color("caret_color", "LineEdit", _color("gold_400"))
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

    # Living backdrop shader: drifting clouds, flowing river, pulsing torches (1 draw call)
    living_layer = ColorRect.new()
    living_layer.name = "LivingBackdrop"
    living_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    living_layer.color = Color.WHITE
    living_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    living_shader = ShaderMaterial.new()
    living_shader.shader = load("res://assets/theme/royal_living.gdshader")
    living_shader.set_shader_parameter("quality", {"weak": 0, "balanced": 1, "ultra": 2}.get(quality_tier, 0))
    living_shader.set_shader_parameter("intensity", 1.0)
    living_layer.material = living_shader
    add_child(living_layer)

    # Golden aura behind the crest (gentle pulse)
    emblem_glow = TextureRect.new()
    emblem_glow.name = "EmblemGlow"
    emblem_glow.texture = load("res://assets/theme/ember.svg")
    emblem_glow.position = Vector2(400, 86)
    emblem_glow.size = Vector2(480, 420)
    emblem_glow.pivot_offset = Vector2(240, 210)
    emblem_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    emblem_glow.stretch_mode = TextureRect.STRETCH_SCALE
    emblem_glow.modulate = Color(1.0, 0.82, 0.42, 0.34)
    emblem_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var glow_mat := CanvasItemMaterial.new()
    glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    emblem_glow.material = glow_mat
    add_child(emblem_glow)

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

    # Royal banners in the wind (sway + cloth flutter tween)
    banner_left = TextureRect.new()
    banner_left.name = "BannerLeft"
    banner_left.texture = load("res://assets/theme/banner.svg")
    banner_left.position = Vector2(26, 92)
    banner_left.size = Vector2(112, 192)
    banner_left.pivot_offset = Vector2(56, 8)
    banner_left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    banner_left.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    banner_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(banner_left)

    banner_right = TextureRect.new()
    banner_right.name = "BannerRight"
    banner_right.texture = load("res://assets/theme/banner.svg")
    banner_right.position = Vector2(1142, 92)
    banner_right.size = Vector2(112, 192)
    banner_right.pivot_offset = Vector2(56, 8)
    banner_right.flip_h = true
    banner_right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    banner_right.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    banner_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(banner_right)

    # Wall torches flanking the composition (flicker + glow)
    torch_left = TextureRect.new()
    torch_left.name = "TorchLeft"
    torch_left.texture = load("res://assets/theme/torch.svg")
    torch_left.position = Vector2(22, 384)
    torch_left.size = Vector2(84, 148)
    torch_left.pivot_offset = Vector2(42, 118)
    torch_left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    torch_left.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    torch_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(torch_left)

    torch_right = TextureRect.new()
    torch_right.name = "TorchRight"
    torch_right.texture = load("res://assets/theme/torch.svg")
    torch_right.position = Vector2(1174, 384)
    torch_right.size = Vector2(84, 148)
    torch_right.pivot_offset = Vector2(42, 118)
    torch_right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    torch_right.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    torch_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(torch_right)

    # Marching royal column along the river road (loop, background layer)
    caravan_a = TextureRect.new()
    caravan_a.name = "CaravanA"
    caravan_a.texture = load("res://assets/theme/caravan.svg")
    caravan_a.position = Vector2(180, 574)
    caravan_a.size = Vector2(260, 78)
    caravan_a.modulate = Color(1, 1, 1, 0.82)
    caravan_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    caravan_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    caravan_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(caravan_a)

    caravan_b = TextureRect.new()
    caravan_b.name = "CaravanB"
    caravan_b.texture = load("res://assets/theme/caravan.svg")
    caravan_b.position = Vector2(920, 600)
    caravan_b.size = Vector2(180, 54)
    caravan_b.modulate = Color(0.85, 0.9, 1.0, 0.55)
    caravan_b.flip_h = true
    caravan_b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    caravan_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    caravan_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(caravan_b)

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

    city_button = Button.new()
    city_button.name = "CityButton"
    city_button.focus_mode = Control.FOCUS_NONE
    city_button.pressed.connect(open_city)
    top_bar.add_child(city_button)

    map_button = Button.new()
    map_button.name = "MapButton"
    map_button.focus_mode = Control.FOCUS_NONE
    map_button.pressed.connect(open_map)
    top_bar.add_child(map_button)

    chronicle_button = Button.new()
    chronicle_button.name = "ChronicleButton"
    chronicle_button.focus_mode = Control.FOCUS_NONE
    chronicle_button.pressed.connect(open_chronicle)
    top_bar.add_child(chronicle_button)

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
    bottom_margin.offset_top = -62
    bottom_margin.add_theme_constant_override("margin_left", 36)
    bottom_margin.add_theme_constant_override("margin_right", 36)
    bottom_margin.add_theme_constant_override("margin_bottom", 16)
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
    _build_sim_overlay()
    _build_gate_overlay()
    _build_map_overlay()
    _build_city_overlay()
    _wire_button_motion(self)

    # Gentle emblem life (bob + glow pulse), weak-phone friendly tween
    _emblem_tween = create_tween().set_loops()
    _emblem_tween.tween_property(emblem, "position:y", -5.0, 1.9).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    _emblem_tween.tween_property(emblem, "position:y", 5.0, 1.9).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _animate_motion(_delta: float) -> void:
    var t := _motion_time
    if banner_left != null:
        banner_left.rotation = sin(t * 1.35) * 0.055 + sin(t * 2.9) * 0.018
        banner_left.scale = Vector2(1.0 + sin(t * 2.2) * 0.02, 1.0 - absf(sin(t * 2.2)) * 0.012)
    if banner_right != null:
        banner_right.rotation = -sin(t * 1.25 + 0.8) * 0.055 - sin(t * 3.0) * 0.018
        banner_right.scale = Vector2(1.0 + sin(t * 2.0 + 1.0) * 0.02, 1.0 - absf(sin(t * 2.0 + 1.0)) * 0.012)
    if torch_left != null:
        var fl := 1.0 + sin(t * 9.1) * 0.05 + sin(t * 15.7) * 0.025
        torch_left.scale = Vector2(fl, 1.0 + sin(t * 11.3) * 0.04)
        torch_left.modulate = Color(1.0, 0.94 + 0.06 * sin(t * 12.0), 0.86 + 0.08 * sin(t * 8.0), 1.0)
    if torch_right != null:
        var fr := 1.0 + sin(t * 8.3 + 1.4) * 0.05 + sin(t * 14.9 + 0.6) * 0.025
        torch_right.scale = Vector2(fr, 1.0 + sin(t * 10.7 + 1.1) * 0.04)
        torch_right.modulate = Color(1.0, 0.94 + 0.06 * sin(t * 11.0 + 1.0), 0.86 + 0.08 * sin(t * 7.0 + 2.0), 1.0)
    if emblem_glow != null:
        var gs := 1.0 + sin(t * 1.9) * 0.035
        emblem_glow.scale = Vector2(gs, gs)
        emblem_glow.modulate.a = 0.30 + 0.08 * sin(t * 1.9)
    if caravan_a != null:
        var span := 1700.0
        caravan_a.position.x = -360.0 + fposmod(t * 46.0 + 540.0, span)
        caravan_a.position.y = 574.0 + sin(t * 5.0) * 2.5
    if caravan_b != null:
        var span2 := 1580.0
        caravan_b.position.x = 1280.0 - fposmod(t * 28.0 + 360.0, span2)
        caravan_b.position.y = 600.0 + sin(t * 4.2 + 1.0) * 2.0
    if gate_overlay != null and gate_overlay.visible and gate_session_panel != null:
        # Gentle pulse on an open live session panel.
        gate_session_panel.modulate = Color(1, 1, 1, 0.94 + 0.06 * sin(t * 2.4))


func _wire_button_motion(node: Node) -> void:
    if node is Button:
        var btn := node as Button
        if not btn.has_meta("motion_wired"):
            btn.set_meta("motion_wired", true)
            btn.mouse_entered.connect(_on_button_hover.bind(btn, true))
            btn.mouse_exited.connect(_on_button_hover.bind(btn, false))
            btn.button_down.connect(_on_button_down.bind(btn))
            btn.button_up.connect(_on_button_up.bind(btn))
    for child in node.get_children():
        _wire_button_motion(child)


func _on_button_hover(btn: Button, entered: bool) -> void:
    if not is_inside_tree() or btn.disabled:
        return
    btn.pivot_offset = btn.size * 0.5
    var tw: Tween = btn.get_meta("hover_tween") if btn.has_meta("hover_tween") else null
    if tw != null and tw.is_valid():
        tw.kill()
    tw = create_tween()
    tw.set_parallel(true)
    tw.tween_property(btn, "scale", Vector2.ONE * (1.04 if entered else 1.0), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tw.tween_property(btn, "modulate", Color(1.12, 1.1, 1.04, 1.0) if entered else Color.WHITE, 0.12)
    btn.set_meta("hover_tween", tw)


func _on_button_down(btn: Button) -> void:
    if not is_inside_tree():
        return
    btn.pivot_offset = btn.size * 0.5
    btn.scale = Vector2.ONE * 0.97


func _on_button_up(btn: Button) -> void:
    if not is_inside_tree():
        return
    var tw := create_tween()
    tw.tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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


func _make_progress_bar(fill: Color) -> ProgressBar:
    var bar := ProgressBar.new()
    bar.min_value = 0.0
    bar.max_value = 1.0
    bar.value = 0.0
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 8)
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color(0.03, 0.06, 0.10, 0.95)
    bg.set_corner_radius_all(4)
    var fg := StyleBoxFlat.new()
    fg.bg_color = fill
    fg.set_corner_radius_all(4)
    bar.add_theme_stylebox_override("background", bg)
    bar.add_theme_stylebox_override("fill", fg)
    return bar


func _small_panel_style(border: Color) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.07, 0.13, 0.20, 0.72)
    box.border_color = border
    box.set_border_width_all(1)
    box.set_corner_radius_all(5)
    box.content_margin_left = 12
    box.content_margin_right = 12
    box.content_margin_top = 8
    box.content_margin_bottom = 8
    return box


func _build_sim_overlay() -> void:
    sim_overlay = Control.new()
    sim_overlay.name = "SimOverlay"
    sim_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    sim_overlay.visible = false
    add_child(sim_overlay)

    var dim := ColorRect.new()
    dim.name = "SimDim"
    dim.color = Color(0.01, 0.02, 0.04, 0.76)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    sim_overlay.add_child(dim)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    sim_overlay.add_child(center)

    sim_panel = PanelContainer.new()
    sim_panel.name = "SimPanel"
    sim_panel.custom_minimum_size = Vector2(1200, 0)
    var panel_box := StyleBoxFlat.new()
    panel_box.bg_color = Color(0.043, 0.086, 0.133, 0.98)
    panel_box.border_color = _color("gold_500")
    panel_box.set_border_width_all(2)
    panel_box.set_corner_radius_all(10)
    panel_box.shadow_color = Color(0, 0, 0, 0.6)
    panel_box.shadow_size = 18
    panel_box.content_margin_left = 26
    panel_box.content_margin_right = 26
    panel_box.content_margin_top = 20
    panel_box.content_margin_bottom = 18
    sim_panel.add_theme_stylebox_override("panel", panel_box)
    center.add_child(sim_panel)

    var root_box := VBoxContainer.new()
    root_box.name = "SimRoot"
    root_box.add_theme_constant_override("separation", 8)
    sim_panel.add_child(root_box)

    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 14)
    root_box.add_child(header)

    var title_col := VBoxContainer.new()
    title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title_col.add_theme_constant_override("separation", 0)
    header.add_child(title_col)

    sim_title = Label.new()
    sim_title.name = "SimTitle"
    sim_title.add_theme_color_override("font_color", _color("gold_400"))
    sim_title.add_theme_font_size_override("font_size", 29)
    title_col.add_child(sim_title)

    sim_subtitle = Label.new()
    sim_subtitle.name = "SimSubtitle"
    sim_subtitle.add_theme_color_override("font_color", _color("text_muted"))
    sim_subtitle.add_theme_font_size_override("font_size", 15)
    title_col.add_child(sim_subtitle)

    sim_tick_label = Label.new()
    sim_tick_label.name = "SimTickLabel"
    sim_tick_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    sim_tick_label.add_theme_color_override("font_color", _color("gold_400"))
    sim_tick_label.add_theme_font_size_override("font_size", 17)
    header.add_child(sim_tick_label)

    sim_close_button = Button.new()
    sim_close_button.name = "SimCloseButton"
    sim_close_button.focus_mode = Control.FOCUS_NONE
    sim_close_button.pressed.connect(close_chronicle)
    header.add_child(sim_close_button)

    root_box.add_child(HSeparator.new())

    sim_resources_title = Label.new()
    sim_resources_title.name = "SimResourcesTitle"
    sim_resources_title.add_theme_color_override("font_color", _color("gold_500"))
    sim_resources_title.add_theme_font_size_override("font_size", 16)
    root_box.add_child(sim_resources_title)

    var resources_row := HBoxContainer.new()
    resources_row.name = "SimResourcesRow"
    resources_row.add_theme_constant_override("separation", 10)
    root_box.add_child(resources_row)
    for kind in ["food", "wood", "stone", "gold"]:
        var card := PanelContainer.new()
        card.name = "Resource_" + kind
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.add_theme_stylebox_override("panel", _small_panel_style(_color("gold_700")))
        resources_row.add_child(card)
        var col := VBoxContainer.new()
        col.add_theme_constant_override("separation", 0)
        card.add_child(col)
        var name_lbl := Label.new()
        name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        name_lbl.set_meta("align_center", true)
        name_lbl.add_theme_color_override("font_color", _color("text_muted"))
        name_lbl.add_theme_font_size_override("font_size", 14)
        col.add_child(name_lbl)
        var amount_lbl := Label.new()
        amount_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        amount_lbl.set_meta("align_center", true)
        amount_lbl.add_theme_color_override("font_color", _color("gold_400"))
        amount_lbl.add_theme_font_size_override("font_size", 24)
        col.add_child(amount_lbl)
        var cap_lbl := Label.new()
        cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        cap_lbl.set_meta("align_center", true)
        cap_lbl.add_theme_color_override("font_color", _color("text_muted"))
        cap_lbl.add_theme_font_size_override("font_size", 12)
        col.add_child(cap_lbl)
        sim_resource_name[kind] = name_lbl
        sim_resource_amount[kind] = amount_lbl
        sim_resource_cap[kind] = cap_lbl

    root_box.add_child(HSeparator.new())

    var middle := HBoxContainer.new()
    middle.name = "SimMiddle"
    middle.add_theme_constant_override("separation", 16)
    middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
    root_box.add_child(middle)

    var buildings_col := VBoxContainer.new()
    buildings_col.name = "SimBuildingsCol"
    buildings_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    buildings_col.size_flags_stretch_ratio = 1.15
    buildings_col.add_theme_constant_override("separation", 5)
    middle.add_child(buildings_col)

    sim_buildings_title = Label.new()
    sim_buildings_title.name = "SimBuildingsTitle"
    sim_buildings_title.add_theme_color_override("font_color", _color("gold_500"))
    sim_buildings_title.add_theme_font_size_override("font_size", 16)
    buildings_col.add_child(sim_buildings_title)

    for kind in ["keep", "farm", "lumber_mill", "quarry", "gold_mine", "barracks"]:
        var row_panel := PanelContainer.new()
        row_panel.name = "Building_" + kind
        row_panel.add_theme_stylebox_override("panel", _small_panel_style(_color("gold_700")))
        buildings_col.add_child(row_panel)
        var row_box := VBoxContainer.new()
        row_box.add_theme_constant_override("separation", 3)
        row_panel.add_child(row_box)
        var top := HBoxContainer.new()
        top.add_theme_constant_override("separation", 10)
        row_box.add_child(top)
        var bname := Label.new()
        bname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        bname.add_theme_color_override("font_color", _color("parchment_200"))
        bname.add_theme_font_size_override("font_size", 15)
        top.add_child(bname)
        var blevel := Label.new()
        blevel.add_theme_color_override("font_color", _color("gold_400"))
        blevel.add_theme_font_size_override("font_size", 14)
        top.add_child(blevel)
        var bstatus := Label.new()
        bstatus.add_theme_color_override("font_color", _color("text_muted"))
        bstatus.add_theme_font_size_override("font_size", 12)
        top.add_child(bstatus)
        var bremaining := Label.new()
        bremaining.add_theme_color_override("font_color", _color("sandstone_400"))
        bremaining.add_theme_font_size_override("font_size", 12)
        top.add_child(bremaining)
        var bar := _make_progress_bar(_color("gold_500"))
        bar.visible = false
        row_box.add_child(bar)
        sim_building_name[kind] = bname
        sim_building_level[kind] = blevel
        sim_building_status[kind] = bstatus
        sim_building_remaining[kind] = bremaining
        sim_building_bar[kind] = bar

    var marches_col := VBoxContainer.new()
    marches_col.name = "SimMarchesCol"
    marches_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    marches_col.add_theme_constant_override("separation", 6)
    middle.add_child(marches_col)

    sim_marches_title = Label.new()
    sim_marches_title.name = "SimMarchesTitle"
    sim_marches_title.add_theme_color_override("font_color", _color("gold_500"))
    sim_marches_title.add_theme_font_size_override("font_size", 16)
    marches_col.add_child(sim_marches_title)

    sim_marches_box = VBoxContainer.new()
    sim_marches_box.name = "SimMarchesBox"
    sim_marches_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
    sim_marches_box.add_theme_constant_override("separation", 8)
    marches_col.add_child(sim_marches_box)

    sim_garrison_title = Label.new()
    sim_garrison_title.name = "SimGarrisonTitle"
    sim_garrison_title.add_theme_color_override("font_color", _color("gold_500"))
    sim_garrison_title.add_theme_font_size_override("font_size", 14)
    marches_col.add_child(sim_garrison_title)

    sim_garrison_label = Label.new()
    sim_garrison_label.name = "SimGarrisonLabel"
    sim_garrison_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    sim_garrison_label.add_theme_color_override("font_color", _color("text_muted"))
    sim_garrison_label.add_theme_font_size_override("font_size", 13)
    marches_col.add_child(sim_garrison_label)

    root_box.add_child(HSeparator.new())

    var footer := HBoxContainer.new()
    footer.name = "SimFooterRow"
    root_box.add_child(footer)
    sim_footer = Label.new()
    sim_footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sim_footer.add_theme_color_override("font_color", _color("stone_500"))
    sim_footer.add_theme_font_size_override("font_size", 12)
    footer.add_child(sim_footer)
    sim_hash_label = Label.new()
    sim_hash_label.add_theme_color_override("font_color", _color("stone_500"))
    sim_hash_label.add_theme_font_size_override("font_size", 12)
    sim_hash_label.set_meta("ltr_always", true)
    footer.add_child(sim_hash_label)


func _build_map_overlay() -> void:
    map_overlay = Control.new()
    map_overlay.name = "MapOverlay"
    map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_overlay.visible = false
    add_child(map_overlay)

    map_view = Control.new()
    map_view.name = "WorldMapView"
    map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_view.set_script(load("res://scripts/world_map_view.gd"))
    map_overlay.add_child(map_view)
    map_view.setup(map_data, strings, _is_rtl())
    map_view.tile_selected.connect(_on_map_tile_selected)

    map_clouds = ColorRect.new()
    map_clouds.name = "MapClouds"
    map_clouds.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_clouds.color = Color.WHITE
    map_clouds.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_clouds_shader = ShaderMaterial.new()
    map_clouds_shader.shader = load("res://assets/map/map_clouds.gdshader")
    map_clouds_shader.set_shader_parameter("quality", 0)
    map_clouds_shader.set_shader_parameter("intensity", 1.0)
    map_clouds.material = map_clouds_shader
    map_overlay.add_child(map_clouds)

    # Top HUD bar
    var top_margin := MarginContainer.new()
    top_margin.name = "MapTopMargin"
    top_margin.anchor_left = 0.0
    top_margin.anchor_right = 1.0
    top_margin.anchor_top = 0.0
    top_margin.anchor_bottom = 0.0
    top_margin.offset_bottom = 92
    top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top_margin.add_theme_constant_override("margin_left", 24)
    top_margin.add_theme_constant_override("margin_right", 24)
    top_margin.add_theme_constant_override("margin_top", 16)
    map_overlay.add_child(top_margin)

    var top_row := HBoxContainer.new()
    top_row.name = "MapTopRow"
    top_row.add_theme_constant_override("separation", 12)
    top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top_margin.add_child(top_row)

    var title_panel := PanelContainer.new()
    title_panel.name = "MapTitlePanel"
    title_panel.add_theme_stylebox_override("panel", _map_hud_style())
    top_row.add_child(title_panel)
    var title_col := VBoxContainer.new()
    title_col.add_theme_constant_override("separation", 0)
    title_panel.add_child(title_col)
    map_title = Label.new()
    map_title.name = "MapTitle"
    map_title.add_theme_color_override("font_color", _color("gold_400"))
    map_title.add_theme_font_size_override("font_size", 23)
    title_col.add_child(map_title)
    map_subtitle = Label.new()
    map_subtitle.name = "MapSubtitle"
    map_subtitle.add_theme_color_override("font_color", _color("text_muted"))
    map_subtitle.add_theme_font_size_override("font_size", 12)
    title_col.add_child(map_subtitle)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top_row.add_child(spacer)

    var metrics_panel := PanelContainer.new()
    metrics_panel.name = "MapMetricsPanel"
    metrics_panel.add_theme_stylebox_override("panel", _map_hud_style())
    top_row.add_child(metrics_panel)
    var metrics_col := VBoxContainer.new()
    metrics_col.add_theme_constant_override("separation", 0)
    metrics_panel.add_child(metrics_col)
    map_info_label = Label.new()
    map_info_label.name = "MapInfoLabel"
    map_info_label.add_theme_color_override("font_color", _color("parchment_200"))
    map_info_label.add_theme_font_size_override("font_size", 14)
    metrics_col.add_child(map_info_label)
    map_metrics_label = Label.new()
    map_metrics_label.name = "MapMetricsLabel"
    map_metrics_label.add_theme_color_override("font_color", _color("text_muted"))
    map_metrics_label.add_theme_font_size_override("font_size", 11)
    metrics_col.add_child(map_metrics_label)

    var controls_panel := PanelContainer.new()
    controls_panel.name = "MapControlsPanel"
    controls_panel.add_theme_stylebox_override("panel", _map_hud_style())
    top_row.add_child(controls_panel)
    var controls_row := HBoxContainer.new()
    controls_row.name = "MapControlsRow"
    controls_row.add_theme_constant_override("separation", 6)
    controls_panel.add_child(controls_row)
    map_zoom_in_button = Button.new()
    map_zoom_in_button.name = "MapZoomIn"
    map_zoom_in_button.custom_minimum_size = Vector2(42, 42)
    map_zoom_in_button.focus_mode = Control.FOCUS_NONE
    map_zoom_in_button.pressed.connect(func() -> void: map_view.zoom_by(1.15))
    controls_row.add_child(map_zoom_in_button)
    map_zoom_out_button = Button.new()
    map_zoom_out_button.name = "MapZoomOut"
    map_zoom_out_button.custom_minimum_size = Vector2(42, 42)
    map_zoom_out_button.focus_mode = Control.FOCUS_NONE
    map_zoom_out_button.pressed.connect(func() -> void: map_view.zoom_by(1.0 / 1.15))
    controls_row.add_child(map_zoom_out_button)
    map_center_button = Button.new()
    map_center_button.name = "MapCenterButton"
    map_center_button.custom_minimum_size = Vector2(86, 42)
    map_center_button.focus_mode = Control.FOCUS_NONE
    map_center_button.pressed.connect(func() -> void: map_view.focus_on_city())
    controls_row.add_child(map_center_button)
    map_close_button = Button.new()
    map_close_button.name = "MapCloseButton"
    map_close_button.custom_minimum_size = Vector2(72, 42)
    map_close_button.focus_mode = Control.FOCUS_NONE
    map_close_button.pressed.connect(close_map)
    controls_row.add_child(map_close_button)

    # Bottom legend/inspection bar
    var bottom_margin := MarginContainer.new()
    bottom_margin.name = "MapBottomMargin"
    bottom_margin.anchor_left = 0.0
    bottom_margin.anchor_right = 1.0
    bottom_margin.anchor_top = 1.0
    bottom_margin.anchor_bottom = 1.0
    bottom_margin.offset_top = -72
    bottom_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bottom_margin.add_theme_constant_override("margin_left", 24)
    bottom_margin.add_theme_constant_override("margin_right", 24)
    bottom_margin.add_theme_constant_override("margin_bottom", 14)
    map_overlay.add_child(bottom_margin)

    var bottom_panel := PanelContainer.new()
    bottom_panel.name = "MapBottomPanel"
    bottom_panel.add_theme_stylebox_override("panel", _map_hud_style())
    bottom_margin.add_child(bottom_panel)
    var bottom_row := HBoxContainer.new()
    bottom_row.add_theme_constant_override("separation", 18)
    bottom_panel.add_child(bottom_row)
    map_selected_label = Label.new()
    map_selected_label.name = "MapSelectedLabel"
    map_selected_label.add_theme_color_override("font_color", _color("gold_400"))
    map_selected_label.add_theme_font_size_override("font_size", 14)
    bottom_row.add_child(map_selected_label)
    map_legend_label = Label.new()
    map_legend_label.name = "MapLegendLabel"
    map_legend_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    map_legend_label.add_theme_color_override("font_color", _color("text_muted"))
    map_legend_label.add_theme_font_size_override("font_size", 13)
    bottom_row.add_child(map_legend_label)
    _wire_button_motion(map_overlay)


func _map_hud_style() -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.035, 0.072, 0.112, 0.90)
    box.border_color = _color("gold_700")
    box.set_border_width_all(1)
    box.set_corner_radius_all(6)
    box.shadow_color = Color(0, 0, 0, 0.45)
    box.shadow_size = 8
    box.content_margin_left = 14
    box.content_margin_right = 14
    box.content_margin_top = 8
    box.content_margin_bottom = 8
    return box


func _on_map_tile_selected(tile: Vector2i) -> void:
    _update_map_selection(tile)


func _update_map_selection(tile: Vector2i) -> void:
    if map_view == null:
        return
    if tile.x < 0:
        map_selected_label.text = t("map.no_selection")
        return
    var info: Dictionary = map_view.get_tile_info(tile)
    if info.is_empty():
        map_selected_label.text = t("map.no_selection")
        return
    var terrain_key := str(info.get("terrain_key", "grass"))
    var parts: Array[String] = [
        "%s %s, %s %s" % [t("map.coords"), _fmt_int(tile.x), t("map.col"), _fmt_int(tile.y)],
        t("map.terrain." + terrain_key),
    ]
    if info.has("feature"):
        var feat: Dictionary = info["feature"]
        var fkind := str(feat.get("kind", ""))
        var faction := int(feat.get("faction", 1))
        var faction_key := "neutral"
        if faction == 0:
            faction_key = "kingdom"
        elif faction == 2:
            faction_key = "barbarian"
        parts.append("%s (Lv %s • %s)" % [
            t("map.feature." + fkind), _fmt_int(int(feat.get("level", 1))), t("map.faction." + faction_key)
        ])
    map_selected_label.text = " • ".join(parts)


func _update_map_hud() -> void:
    if map_view == null:
        return
    var tile: Vector2i = map_view.hover_tile
    if tile.x < 0 or tile.y < 0 or tile.x >= map_view.map_width or tile.y >= map_view.map_height:
        tile = Vector2i(map_view.city_x, map_view.city_y)
    map_info_label.text = "%s %s • %s %s • %s%%" % [
        t("map.col"), _fmt_int(tile.x), t("map.row"), _fmt_int(tile.y),
        _fmt_int(int(round(map_view.zoom * 100.0)))
    ]
    var lod_key := "map.lod_full" if map_view.last_lod == 0 else ("map.lod_mid" if map_view.last_lod == 1 else "map.lod_far")
    map_metrics_label.text = "%s • %s: %s • %s: %s" % [
        t(lod_key),
        t("map.tiles"), _fmt_int(map_view.last_visible_tiles),
        t("map.chunks"), _fmt_int(map_view.last_chunks_visible)
    ]


func open_map(duration: float = 0.22) -> void:
    if map_view == null:
        return
    map_overlay.visible = true
    map_view.set_process(true)
    map_view.set_locale_data(strings, _is_rtl())
    _apply_map_copy()
    map_overlay.modulate.a = 0.0
    if duration <= 0.0 or not is_inside_tree():
        map_overlay.modulate.a = 1.0
    else:
        var tw := create_tween()
        tw.tween_property(map_overlay, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    map_opened = true
    _update_map_hud()
    _update_map_selection(map_view.selected_tile)


func close_map() -> void:
    map_overlay.visible = false


func _apply_map_copy() -> void:
    if map_overlay == null:
        return
    map_title.text = t("map.title")
    map_subtitle.text = t("map.subtitle")
    map_zoom_in_button.text = "+"
    map_zoom_out_button.text = "−"
    map_center_button.text = t("map.center")
    map_close_button.text = t("shell.close")
    map_button.text = t("nav.map")
    map_legend_label.text = t("map.legend")
    _apply_direction(map_overlay)
    _update_map_hud()
    _update_map_selection(map_view.selected_tile)


func _build_city_overlay() -> void:
    city_overlay = Control.new()
    city_overlay.name = "CityOverlay"
    city_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    city_overlay.visible = false
    add_child(city_overlay)

    city_view = Control.new()
    city_view.name = "CityView"
    city_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    city_view.set_script(load("res://scripts/city_view.gd"))
    city_overlay.add_child(city_view)
    city_view.setup(sim_data, strings, _font("fa_ui" if _is_rtl() else "en_ui"), _font("fa_ui_semibold" if _is_rtl() else "en_ui"), _is_rtl())
    city_view.building_selected.connect(_on_city_building_selected)

    city_clouds = ColorRect.new()
    city_clouds.name = "CityClouds"
    city_clouds.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    city_clouds.color = Color.WHITE
    city_clouds.mouse_filter = Control.MOUSE_FILTER_IGNORE
    city_clouds_shader = ShaderMaterial.new()
    city_clouds_shader.shader = load("res://assets/map/map_clouds.gdshader")
    city_clouds_shader.set_shader_parameter("quality", 0)
    city_clouds_shader.set_shader_parameter("intensity", 0.72)
    city_clouds.material = city_clouds_shader
    city_overlay.add_child(city_clouds)

    var top_margin := MarginContainer.new()
    top_margin.name = "CityTopMargin"
    top_margin.anchor_left = 0.0
    top_margin.anchor_right = 1.0
    top_margin.anchor_top = 0.0
    top_margin.anchor_bottom = 0.0
    top_margin.offset_bottom = 92
    top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top_margin.add_theme_constant_override("margin_left", 24)
    top_margin.add_theme_constant_override("margin_right", 24)
    top_margin.add_theme_constant_override("margin_top", 16)
    city_overlay.add_child(top_margin)

    var top_row := HBoxContainer.new()
    top_row.name = "CityTopRow"
    top_row.add_theme_constant_override("separation", 12)
    top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top_margin.add_child(top_row)

    var title_panel := PanelContainer.new()
    title_panel.add_theme_stylebox_override("panel", _map_hud_style())
    top_row.add_child(title_panel)
    var title_col := VBoxContainer.new()
    title_col.add_theme_constant_override("separation", 0)
    title_panel.add_child(title_col)
    city_title = Label.new()
    city_title.name = "CityTitle"
    city_title.add_theme_color_override("font_color", _color("gold_400"))
    city_title.add_theme_font_size_override("font_size", 23)
    title_col.add_child(city_title)
    city_subtitle = Label.new()
    city_subtitle.name = "CitySubtitle"
    city_subtitle.add_theme_color_override("font_color", _color("text_muted"))
    city_subtitle.add_theme_font_size_override("font_size", 12)
    title_col.add_child(city_subtitle)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top_row.add_child(spacer)

    var res_panel := PanelContainer.new()
    res_panel.name = "CityResourcesPanel"
    res_panel.add_theme_stylebox_override("panel", _map_hud_style())
    top_row.add_child(res_panel)
    var res_col := VBoxContainer.new()
    res_col.add_theme_constant_override("separation", 2)
    res_panel.add_child(res_col)
    city_resources_title = Label.new()
    city_resources_title.name = "CityResourcesTitle"
    city_resources_title.add_theme_color_override("font_color", _color("gold_500"))
    city_resources_title.add_theme_font_size_override("font_size", 12)
    res_col.add_child(city_resources_title)
    var res_row := HBoxContainer.new()
    res_row.name = "CityResourcesRow"
    res_row.add_theme_constant_override("separation", 12)
    res_col.add_child(res_row)
    for kind in ["food", "wood", "stone", "gold"]:
        var chip := VBoxContainer.new()
        chip.add_theme_constant_override("separation", 0)
        res_row.add_child(chip)
        var rn := Label.new()
        rn.add_theme_color_override("font_color", _color("text_muted"))
        rn.add_theme_font_size_override("font_size", 11)
        chip.add_child(rn)
        var ra := Label.new()
        ra.add_theme_color_override("font_color", _color("gold_400"))
        ra.add_theme_font_size_override("font_size", 18)
        chip.add_child(ra)
        city_res_name[kind] = rn
        city_res_amount[kind] = ra

    var close_panel := PanelContainer.new()
    close_panel.add_theme_stylebox_override("panel", _map_hud_style())
    top_row.add_child(close_panel)
    city_close_button = Button.new()
    city_close_button.name = "CityCloseButton"
    city_close_button.custom_minimum_size = Vector2(72, 42)
    city_close_button.focus_mode = Control.FOCUS_NONE
    city_close_button.pressed.connect(close_city)
    close_panel.add_child(city_close_button)

    var bottom_margin := MarginContainer.new()
    bottom_margin.name = "CityBottomMargin"
    bottom_margin.anchor_left = 0.0
    bottom_margin.anchor_right = 1.0
    bottom_margin.anchor_top = 1.0
    bottom_margin.anchor_bottom = 1.0
    bottom_margin.offset_top = -128
    bottom_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bottom_margin.add_theme_constant_override("margin_left", 24)
    bottom_margin.add_theme_constant_override("margin_right", 24)
    bottom_margin.add_theme_constant_override("margin_bottom", 14)
    city_overlay.add_child(bottom_margin)

    var bottom_panel := PanelContainer.new()
    bottom_panel.name = "CityBottomPanel"
    bottom_panel.add_theme_stylebox_override("panel", _map_hud_style())
    bottom_margin.add_child(bottom_panel)
    var bottom_row := HBoxContainer.new()
    bottom_row.add_theme_constant_override("separation", 18)
    bottom_panel.add_child(bottom_row)
    var sel_col := VBoxContainer.new()
    sel_col.name = "CitySelectedCol"
    sel_col.custom_minimum_size = Vector2(400, 0)
    sel_col.add_theme_constant_override("separation", 2)
    bottom_row.add_child(sel_col)
    city_sel_name = Label.new()
    city_sel_name.name = "CitySelectedName"
    city_sel_name.add_theme_color_override("font_color", _color("gold_400"))
    city_sel_name.add_theme_font_size_override("font_size", 18)
    sel_col.add_child(city_sel_name)
    city_sel_detail = Label.new()
    city_sel_detail.name = "CitySelectedDetail"
    city_sel_detail.add_theme_color_override("font_color", _color("parchment_200"))
    city_sel_detail.add_theme_font_size_override("font_size", 13)
    sel_col.add_child(city_sel_detail)
    city_sel_prod = Label.new()
    city_sel_prod.name = "CitySelectedProd"
    city_sel_prod.add_theme_color_override("font_color", _color("sandstone_400"))
    city_sel_prod.add_theme_font_size_override("font_size", 13)
    sel_col.add_child(city_sel_prod)
    city_cost_label = Label.new()
    city_cost_label.name = "CityCostLabel"
    city_cost_label.add_theme_color_override("font_color", _color("gold_500"))
    city_cost_label.add_theme_font_size_override("font_size", 12)
    city_cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    sel_col.add_child(city_cost_label)
    city_sel_bar = _make_progress_bar(_color("gold_500"))
    city_sel_bar.custom_minimum_size = Vector2(0, 10)
    sel_col.add_child(city_sel_bar)
    var action_col := VBoxContainer.new()
    action_col.name = "CityActionCol"
    action_col.custom_minimum_size = Vector2(190, 0)
    action_col.add_theme_constant_override("separation", 4)
    bottom_row.add_child(action_col)
    city_upgrade_button = Button.new()
    city_upgrade_button.name = "CityUpgradeButton"
    city_upgrade_button.custom_minimum_size = Vector2(180, 40)
    city_upgrade_button.focus_mode = Control.FOCUS_NONE
    city_upgrade_button.pressed.connect(_on_city_upgrade_pressed)
    action_col.add_child(city_upgrade_button)
    city_status_label = Label.new()
    city_status_label.name = "CityStatusLabel"
    city_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    city_status_label.add_theme_color_override("font_color", _color("text_muted"))
    city_status_label.add_theme_font_size_override("font_size", 11)
    action_col.add_child(city_status_label)
    city_hint = Label.new()
    city_hint.name = "CityHint"
    city_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    city_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    city_hint.add_theme_color_override("font_color", _color("text_muted"))
    city_hint.add_theme_font_size_override("font_size", 12)
    bottom_row.add_child(city_hint)
    _wire_button_motion(city_overlay)


func _on_city_building_selected(kind: String) -> void:
    city_selected_kind = kind
    _update_city_selected()


func _update_city_selected() -> void:
    if city_view == null or city_sel_name == null:
        return
    var kind := city_selected_kind
    if not city_view.building_states.has(kind):
        kind = "keep"
        city_selected_kind = "keep"
    var st: Dictionary = city_view.building_states.get(kind, {})
    city_sel_name.text = t("sim.building_" + kind)
    var level := int(st.get("level", 1))
    var upgrading := bool(st.get("upgrading", false))
    var status_txt := t("sim.upgrading") if upgrading else t("sim.idle")
    var detail := "%s %s • %s" % [t("sim.level"), _fmt_int(level), status_txt]
    if upgrading:
        detail += " • %s: %s" % [t("sim.remaining"), _fmt_seconds(int(st.get("remaining_ms", 0)))]
    city_sel_detail.text = detail
    var per_sec := int(st.get("production_per_sec", 0))
    if per_sec > 0:
        city_sel_prod.text = "%s: +%s %s" % [t("city.production"), _fmt_int(per_sec), t("sim.per_sec")]
    else:
        city_sel_prod.text = t("city.no_production")
    var cost_parts: Array[String] = []
    var costs: Array = st.get("upgrade_cost", [])
    for c in costs:
        if c is Dictionary:
            var ck := str(c.get("kind", ""))
            cost_parts.append("%s %s" % [t("sim.resource_" + ck), _fmt_int(int(c.get("amount", 0)))])
    if upgrading:
        city_cost_label.text = t("city.upgrading_hint")
        city_upgrade_button.text = t("city.upgrading_button")
        city_upgrade_button.disabled = true
    elif cost_parts.is_empty():
        city_cost_label.text = t("city.max_level")
        city_upgrade_button.text = t("city.max_level")
        city_upgrade_button.disabled = true
    else:
        city_cost_label.text = "%s: %s" % [t("city.cost"), " • ".join(cost_parts)]
        city_upgrade_button.text = "%s %s" % [t("city.upgrade_button"), _fmt_int(level + 1)]
        city_upgrade_button.disabled = city_upgrade_busy
    if upgrading:
        var total := maxf(1.0, float(st.get("total_ms", 1)))
        var frac := clampf(1.0 - float(st.get("remaining_ms", 0)) / total, 0.0, 1.0)
        city_sel_bar.visible = true
        city_sel_bar.value = frac
    else:
        city_sel_bar.visible = false
    if city_status_label != null and city_status_label.text == "":
        _update_city_connection_label()


func _update_city_connection_label() -> void:
    if city_status_label == null:
        return
    if city_status_is_error:
        return
    if city_live_connected:
        _set_city_status(t("city.live_connected"), false)
    else:
        _set_city_status(t("city.live_offline"), false)


func _set_city_status(text: String, is_error: bool) -> void:
    if city_status_label == null:
        return
    city_status_is_error = is_error
    city_status_label.text = text
    city_status_label.add_theme_color_override("font_color", _color("crimson_500") if is_error else _color("gold_500"))


func _apply_city_snapshot(snapshot: Dictionary) -> void:
    if snapshot.is_empty():
        return
    sim_data = snapshot
    if city_view != null:
        city_view.update_snapshot(snapshot)
    _update_city_counters(false)
    _update_city_selected()
    city_live_connected = true


func _city_sync_async() -> void:
    if city_sync_busy or _gate_token == "" or _tcp == null:
        return
    if _tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
        return
    city_sync_busy = true
    if await _tcp_lock_acquire(3000):
        if _tcp_send({"type": "sync", "token": _gate_token, "protocol_version": 1}):
            var reply: Dictionary = await _await_reply(2500)
            if str(reply.get("type", "")) == "sync_ok" and reply.get("snapshot") is Dictionary:
                _apply_city_snapshot(reply["snapshot"])
                _set_city_status(t("city.live_connected"), false)
            elif str(reply.get("type", "")) == "error":
                var err: Dictionary = reply.get("error", {}) if reply.get("error") is Dictionary else {}
                _set_city_status(str(err.get("fa" if _is_rtl() else "en", t("gate.failed"))), true)
        _tcp_lock_release()
    city_sync_busy = false


func _send_city_upgrade(kind: String, replay_same: bool = false) -> bool:
    if _gate_token == "":
        _set_city_status(t("city.login_required"), true)
        return false
    if not replay_same or _last_request_id == "":
        city_pending_upgrade = kind
        _last_request_id = "city_up_%d_%d" % [int(_gate_player_id), int(Time.get_ticks_usec() % 100000000)]
    var msg := {
        "type": "intent",
        "token": _gate_token,
        "protocol_version": 1,
        "request_id": _last_request_id,
        "intent": {"type": "start_upgrade", "building": kind},
    }
    if not await _tcp_lock_acquire(5000):
        _set_city_status(t("gate.offline"), true)
        return false
    var send_ok := _tcp_send(msg)
    if not send_ok:
        _tcp_lock_release()
        _set_city_status(t("gate.offline"), true)
        return false
    var reply: Dictionary = await _await_reply(5000)
    _tcp_lock_release()
    if not reply.has("response"):
        _set_city_status(t("gate.failed"), true)
        return false
    var resp: Dictionary = reply["response"]
    if bool(resp.get("ok", false)):
        _last_replayed = bool(resp.get("replayed", false))
        if resp.get("snapshot") is Dictionary:
            _apply_city_snapshot(resp["snapshot"])
        _set_city_status(t("city.upgrade_replayed") if _last_replayed else t("city.upgrade_sent"), false)
        return true
    var err: Dictionary = resp.get("error", {}) if resp.get("error") is Dictionary else {}
    _set_city_status(str(err.get("fa" if _is_rtl() else "en", t("gate.failed"))), true)
    return false


func _on_city_upgrade_pressed() -> void:
    if city_upgrade_busy:
        return
    city_upgrade_busy = true
    if city_upgrade_button != null:
        city_upgrade_button.disabled = true
    var ok: bool = await _send_city_upgrade(city_selected_kind, false)
    if not ok and city_status_label != null and not city_status_is_error:
        _set_city_status(t("gate.failed"), true)
    city_upgrade_busy = false
    _update_city_selected()


func _run_city_live_playtest() -> bool:
    if _gate_token == "":
        print("PLAYTEST_NO_TOKEN")
        return false
    await _city_sync_async()
    var start_tick := int(sim_data.get("tick", -1))
    var start_food := int(_find_entry(sim_data.get("resources", []), "kind", "food").get("amount", -1))
    var start_wood := int(_find_entry(sim_data.get("resources", []), "kind", "wood").get("amount", -1))
    await get_tree().create_timer(1.4).timeout
    await _city_sync_async()
    var mid_tick := int(sim_data.get("tick", -1))
    var mid_food := int(_find_entry(sim_data.get("resources", []), "kind", "food").get("amount", -1))
    if mid_tick <= start_tick or mid_food <= start_food:
        print("PLAYTEST_SYNC_FAIL tick %d->%d food %d->%d" % [start_tick, mid_tick, start_food, mid_food])
        return false
    city_selected_kind = "farm"
    city_view.selected_kind = "farm"
    _update_city_selected()
    var ok: bool = await _send_city_upgrade("farm", false)
    if not ok:
        print("PLAYTEST_UPGRADE_FAIL status=%s" % city_status_label.text)
        return false
    var after_upgrade: Dictionary = sim_data
    var hash_after := str(after_upgrade.get("state_hash", ""))
    var wood_after := int(_find_entry(after_upgrade.get("resources", []), "kind", "wood").get("amount", 0))
    var farm_after: Dictionary = _find_entry(after_upgrade.get("buildings", []), "kind", "farm")
    if not bool(farm_after.get("upgrading", false)) or wood_after >= start_wood:
        print("PLAYTEST_STATE_FAIL upgrading=%s wood %d->%d" % [str(farm_after.get("upgrading", false)), start_wood, wood_after])
        return false
    var ok_replay: bool = await _send_city_upgrade("farm", true)
    if not ok_replay or not _last_replayed:
        print("PLAYTEST_REPLAY_FAIL ok=%s replayed=%s" % [str(ok_replay), str(_last_replayed)])
        return false
    var hash_replay := str(sim_data.get("state_hash", ""))
    if hash_replay != hash_after:
        print("PLAYTEST_HASH_FAIL %s != %s" % [hash_replay, hash_after])
        return false
    var busy_ok: bool = await _send_city_upgrade("farm", false)
    if busy_ok or not city_status_is_error:
        print("PLAYTEST_BUSY_ERROR_FAIL ok=%s err=%s status=%s" % [str(busy_ok), str(city_status_is_error), city_status_label.text])
        return false
    await _city_sync_async()
    print("CITY_LIVE_PLAYTEST_DETAIL tick=%d food=%d->%d wood=%d->%d farm_upgrading=true replay=true hash_stable=true" % [
        mid_tick, start_food, mid_food, start_wood, wood_after
    ])
    return true


func _update_city_counters(instant: bool = false) -> void:
    var resources: Array = sim_data.get("resources", [])
    for kind in ["food", "wood", "stone", "gold"]:
        var entry := _find_entry(resources, "kind", kind)
        var target := int(entry.get("amount", 0))
        var lbl: Label = city_res_amount[kind]
        var from := float(city_counter_shown.get(kind, 0))
        if city_counter_tweens.has(kind):
            var old: Tween = city_counter_tweens[kind]
            if old != null and old.is_valid():
                old.kill()
        if instant:
            city_counter_shown[kind] = target
            lbl.text = _fmt_int(target)
        else:
            var tw := create_tween()
            tw.tween_method(func(v: float) -> void:
                city_counter_shown[kind] = int(v)
                lbl.text = _fmt_int(int(v))
            , from, float(target), 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
            city_counter_tweens[kind] = tw


func _apply_city_copy() -> void:
    if city_overlay == null:
        return
    city_title.text = t("city.title")
    city_subtitle.text = t("city.subtitle")
    city_close_button.text = t("shell.close")
    city_resources_title.text = t("city.resources_title")
    city_button.text = t("nav.city")
    city_hint.text = t("city.hint")
    if not city_status_is_error:
        _update_city_connection_label()
    for kind in ["food", "wood", "stone", "gold"]:
        city_res_name[kind].text = t("sim.resource_" + kind)
    if city_view != null:
        city_view.set_locale_data(strings, _font("fa_ui" if _is_rtl() else "en_ui"), _font("fa_ui_semibold" if _is_rtl() else "en_ui"), _is_rtl())
    _apply_direction(city_overlay)
    _update_city_counters(true)
    _update_city_selected()


func open_city(duration: float = 0.22) -> void:
    if city_view == null:
        return
    city_overlay.visible = true
    city_status_is_error = false
    city_status_label.text = ""
    _apply_city_copy()
    _update_city_connection_label()
    _update_city_counters(duration <= 0.0)
    city_overlay.modulate.a = 0.0
    if duration <= 0.0 or not is_inside_tree():
        city_overlay.modulate.a = 1.0
    else:
        var tw := create_tween()
        tw.tween_property(city_overlay, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func close_city() -> void:
    city_overlay.visible = false


func _build_gate_overlay() -> void:
    gate_overlay = Control.new()
    gate_overlay.name = "GateOverlay"
    gate_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    gate_overlay.visible = false
    add_child(gate_overlay)

    var dim := ColorRect.new()
    dim.name = "GateDim"
    dim.color = Color(0.01, 0.02, 0.04, 0.80)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    gate_overlay.add_child(dim)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    gate_overlay.add_child(center)

    gate_panel = PanelContainer.new()
    gate_panel.name = "GatePanel"
    gate_panel.custom_minimum_size = Vector2(860, 0)
    var panel_box := StyleBoxFlat.new()
    panel_box.bg_color = Color(0.043, 0.086, 0.133, 0.98)
    panel_box.border_color = _color("gold_500")
    panel_box.set_border_width_all(2)
    panel_box.set_corner_radius_all(10)
    panel_box.shadow_color = Color(0, 0, 0, 0.6)
    panel_box.shadow_size = 18
    panel_box.content_margin_left = 28
    panel_box.content_margin_right = 28
    panel_box.content_margin_top = 16
    panel_box.content_margin_bottom = 16
    gate_panel.add_theme_stylebox_override("panel", panel_box)
    center.add_child(gate_panel)

    var box := VBoxContainer.new()
    box.name = "GateBox"
    box.add_theme_constant_override("separation", 7)
    gate_panel.add_child(box)

    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 12)
    box.add_child(header)

    var title_col := VBoxContainer.new()
    title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title_col.add_theme_constant_override("separation", 0)
    header.add_child(title_col)

    gate_title = Label.new()
    gate_title.name = "GateTitle"
    gate_title.add_theme_color_override("font_color", _color("gold_400"))
    gate_title.add_theme_font_size_override("font_size", 29)
    title_col.add_child(gate_title)

    gate_subtitle = Label.new()
    gate_subtitle.name = "GateSubtitle"
    gate_subtitle.add_theme_color_override("font_color", _color("text_muted"))
    gate_subtitle.add_theme_font_size_override("font_size", 15)
    title_col.add_child(gate_subtitle)

    gate_close_button = Button.new()
    gate_close_button.name = "GateCloseButton"
    gate_close_button.focus_mode = Control.FOCUS_NONE
    gate_close_button.pressed.connect(close_gate)
    header.add_child(gate_close_button)

    box.add_child(HSeparator.new())

    gate_server_label = Label.new()
    gate_server_label.name = "GateServerLabel"
    gate_server_label.add_theme_color_override("font_color", _color("sandstone_400"))
    gate_server_label.add_theme_font_size_override("font_size", 15)
    gate_server_label.set_meta("ltr_always", true)
    box.add_child(gate_server_label)

    gate_status_label = Label.new()
    gate_status_label.name = "GateStatusLabel"
    gate_status_label.add_theme_color_override("font_color", _color("gold_400"))
    gate_status_label.add_theme_font_size_override("font_size", 16)
    gate_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(gate_status_label)

    gate_cred_row = HBoxContainer.new()
    gate_cred_row.name = "GateCredRow"
    gate_cred_row.add_theme_constant_override("separation", 12)
    box.add_child(gate_cred_row)

    gate_username_edit = LineEdit.new()
    gate_username_edit.name = "GateUsername"
    gate_username_edit.custom_minimum_size = Vector2(320, 44)
    gate_username_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    gate_username_edit.max_length = 24
    gate_cred_row.add_child(gate_username_edit)

    gate_password_edit = LineEdit.new()
    gate_password_edit.name = "GatePassword"
    gate_password_edit.custom_minimum_size = Vector2(320, 44)
    gate_password_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    gate_password_edit.secret = true
    gate_password_edit.max_length = 128
    gate_cred_row.add_child(gate_password_edit)

    gate_button_row = HBoxContainer.new()
    gate_button_row.name = "GateButtonRow"
    gate_button_row.add_theme_constant_override("separation", 12)
    box.add_child(gate_button_row)

    gate_register_button = Button.new()
    gate_register_button.name = "GateRegisterButton"
    gate_register_button.custom_minimum_size = Vector2(190, 46)
    gate_register_button.focus_mode = Control.FOCUS_NONE
    gate_register_button.pressed.connect(func() -> void:
        if gate_username_edit.text != "" and gate_password_edit.text != "":
            gate_register(gate_username_edit.text, gate_password_edit.text)
    )
    gate_button_row.add_child(gate_register_button)

    gate_login_button = Button.new()
    gate_login_button.name = "GateLoginButton"
    gate_login_button.custom_minimum_size = Vector2(190, 46)
    gate_login_button.focus_mode = Control.FOCUS_NONE
    gate_login_button.pressed.connect(func() -> void:
        if gate_username_edit.text != "" and gate_password_edit.text != "":
            gate_login(gate_username_edit.text, gate_password_edit.text)
    )
    gate_button_row.add_child(gate_login_button)

    box.add_child(HSeparator.new())

    gate_session_panel = PanelContainer.new()
    gate_session_panel.name = "GateSessionPanel"
    gate_session_panel.add_theme_stylebox_override("panel", _small_panel_style(_color("gold_700")))
    box.add_child(gate_session_panel)
    var session_col := VBoxContainer.new()
    session_col.add_theme_constant_override("separation", 6)
    gate_session_panel.add_child(session_col)

    gate_session_title = Label.new()
    gate_session_title.name = "GateSessionTitle"
    gate_session_title.add_theme_color_override("font_color", _color("gold_400"))
    gate_session_title.add_theme_font_size_override("font_size", 17)
    session_col.add_child(gate_session_title)

    gate_session_hint = Label.new()
    gate_session_hint.name = "GateSessionHint"
    gate_session_hint.add_theme_color_override("font_color", _color("text_muted"))
    gate_session_hint.add_theme_font_size_override("font_size", 13)
    gate_session_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    session_col.add_child(gate_session_hint)

    var info_row := HBoxContainer.new()
    info_row.add_theme_constant_override("separation", 18)
    session_col.add_child(info_row)

    gate_player_label = Label.new()
    gate_player_label.name = "GatePlayerLabel"
    gate_player_label.add_theme_color_override("font_color", _color("parchment_200"))
    gate_player_label.add_theme_font_size_override("font_size", 14)
    info_row.add_child(gate_player_label)

    gate_token_label = Label.new()
    gate_token_label.name = "GateTokenLabel"
    gate_token_label.add_theme_color_override("font_color", _color("sandstone_400"))
    gate_token_label.add_theme_font_size_override("font_size", 14)
    gate_token_label.set_meta("ltr_always", true)
    info_row.add_child(gate_token_label)

    var snap_row := HBoxContainer.new()
    snap_row.add_theme_constant_override("separation", 18)
    session_col.add_child(snap_row)

    gate_tick_label = Label.new()
    gate_tick_label.name = "GateTickLabel"
    gate_tick_label.add_theme_color_override("font_color", _color("gold_400"))
    gate_tick_label.add_theme_font_size_override("font_size", 14)
    snap_row.add_child(gate_tick_label)

    gate_hash_label = Label.new()
    gate_hash_label.name = "GateHashLabel"
    gate_hash_label.add_theme_color_override("font_color", _color("stone_500"))
    gate_hash_label.add_theme_font_size_override("font_size", 13)
    snap_row.add_child(gate_hash_label)

    var order_row := HBoxContainer.new()
    order_row.add_theme_constant_override("separation", 10)
    session_col.add_child(order_row)

    gate_order_button = Button.new()
    gate_order_button.name = "GateOrderButton"
    gate_order_button.custom_minimum_size = Vector2(230, 38)
    gate_order_button.focus_mode = Control.FOCUS_NONE
    gate_order_button.pressed.connect(func() -> void: gate_send_order(false))
    order_row.add_child(gate_order_button)

    gate_replay_button = Button.new()
    gate_replay_button.name = "GateReplayButton"
    gate_replay_button.custom_minimum_size = Vector2(230, 38)
    gate_replay_button.focus_mode = Control.FOCUS_NONE
    gate_replay_button.pressed.connect(func() -> void: gate_send_order(true))
    order_row.add_child(gate_replay_button)

    gate_log_label = Label.new()
    gate_log_label.name = "GateLogLabel"
    gate_log_label.add_theme_color_override("font_color", _color("text_muted"))
    gate_log_label.add_theme_font_size_override("font_size", 13)
    gate_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    gate_log_label.custom_minimum_size = Vector2(0, 24)
    session_col.add_child(gate_log_label)
    _wire_button_motion(gate_overlay)


func _parse_server_addr() -> Array:
    var parts := server_addr.split(":")
    var host := parts[0] if parts.size() > 0 and parts[0] != "" else "127.0.0.1"
    var port := 7777
    if parts.size() > 1 and parts[1].is_valid_int():
        port = int(parts[1])
    return [host, port]


func _tcp_lock_acquire(timeout_ms: int = 6000) -> bool:
    var started := Time.get_ticks_msec()
    while _tcp_lock and Time.get_ticks_msec() - started < timeout_ms:
        await get_tree().process_frame
    if _tcp_lock:
        return false
    _tcp_lock = true
    return true


func _tcp_lock_release() -> void:
    _tcp_lock = false


func _ensure_tcp() -> bool:
    if _tcp != null and _tcp.get_status() == StreamPeerTCP.STATUS_CONNECTED:
        return true
    var hp := _parse_server_addr()
    _tcp = StreamPeerTCP.new()
    _tcp_buffer = ""
    _tcp_replies.clear()
    var err := _tcp.connect_to_host(str(hp[0]), int(hp[1]))
    return err == OK


func _poll_tcp_read() -> void:
    if _tcp == null:
        return
    _tcp.poll()
    var avail := _tcp.get_available_bytes()
    while avail > 0:
        var chunk = _tcp.get_data(avail)
        if int(chunk[0]) != OK:
            break
        var bytes: PackedByteArray = chunk[1]
        if bytes.size() == 0:
            break
        _tcp_buffer += bytes.get_string_from_utf8()
        avail = _tcp.get_available_bytes()
    while _tcp_buffer.find("\n") >= 0:
        var nl := _tcp_buffer.find("\n")
        var line := _tcp_buffer.substr(0, nl).strip_edges()
        _tcp_buffer = _tcp_buffer.substr(nl + 1)
        if line != "":
            var parsed = JSON.parse_string(line)
            if parsed is Dictionary:
                _tcp_replies.append(parsed)


func _tcp_send(msg: Dictionary) -> bool:
    if not _ensure_tcp():
        return false
    _tcp.poll()
    if _tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
        return false
    var line := JSON.stringify(msg) + "\n"
    return int(_tcp.put_data(line.to_utf8_buffer())) == OK


func gate_connect(timeout_ms: int = 4000) -> bool:
    if _tcp != null and _tcp.get_status() == StreamPeerTCP.STATUS_CONNECTED:
        return true
    if not _ensure_tcp():
        return false
    var started := Time.get_ticks_msec()
    while Time.get_ticks_msec() - started < timeout_ms:
        _tcp.poll()
        var status := _tcp.get_status()
        if status == StreamPeerTCP.STATUS_CONNECTED:
            return true
        if status == StreamPeerTCP.STATUS_ERROR or status == StreamPeerTCP.STATUS_NONE:
            return false
        await get_tree().process_frame
    return false


func _await_reply(timeout_ms: int = 5000) -> Dictionary:
    var started := Time.get_ticks_msec()
    while Time.get_ticks_msec() - started < timeout_ms:
        _poll_tcp_read()
        if not _tcp_replies.is_empty():
            return _tcp_replies.pop_front()
        await get_tree().process_frame
    return {}


func _apply_auth_reply(reply: Dictionary) -> bool:
    if str(reply.get("type", "")) == "auth_ok":
        _gate_token = str(reply.get("token", ""))
        _gate_player_id = int(reply.get("player_id", 0))
        gate_status_label.text = t("gate.auth_ok")
        gate_status_label.add_theme_color_override("font_color", _color("gold_400"))
        gate_player_label.text = "%s: %s" % [t("gate.player_id"), _fmt_int(_gate_player_id)]
        gate_token_label.text = "%s: %s…" % [t("gate.token"), _gate_token.substr(0, 8)]
        gate_log_label.text = t("gate.session_live")
        return true
    var err: Dictionary = reply.get("error", {}) if reply.get("error") is Dictionary else {}
    var code := str(err.get("code", "E_UNKNOWN"))
    var msg := str(err.get("fa" if _is_rtl() else "en", t("gate.failed")))
    gate_status_label.text = "%s (%s)" % [msg, code]
    gate_status_label.add_theme_color_override("font_color", _color("crimson_500"))
    gate_log_label.text = code
    return false


func gate_register(username: String, password: String) -> bool:
    gate_status_label.text = t("gate.connecting")
    gate_status_label.add_theme_color_override("font_color", _color("sandstone_400"))
    if not await gate_connect():
        gate_status_label.text = t("gate.offline")
        gate_status_label.add_theme_color_override("font_color", _color("crimson_500"))
        return false
    if not await _tcp_lock_acquire():
        return false
    if not _tcp_send({"type": "register", "username": username, "password": password}):
        _tcp_lock_release()
        return false
    var reply: Dictionary = await _await_reply()
    _tcp_lock_release()
    return _apply_auth_reply(reply)


func gate_login(username: String, password: String) -> bool:
    gate_status_label.text = t("gate.connecting")
    gate_status_label.add_theme_color_override("font_color", _color("sandstone_400"))
    if not await gate_connect():
        gate_status_label.text = t("gate.offline")
        gate_status_label.add_theme_color_override("font_color", _color("crimson_500"))
        return false
    if not await _tcp_lock_acquire():
        return false
    if not _tcp_send({"type": "login", "username": username, "password": password}):
        _tcp_lock_release()
        return false
    var reply: Dictionary = await _await_reply()
    _tcp_lock_release()
    return _apply_auth_reply(reply)


func gate_send_order(replay_previous: bool = false) -> bool:
    if _gate_token == "":
        gate_status_label.text = t("gate.login_first")
        gate_status_label.add_theme_color_override("font_color", _color("crimson_500"))
        return false
    if not replay_previous or _last_request_id == "":
        var stamp := Time.get_ticks_usec()
        _last_request_id = "cli_order_%d_%d" % [int(_gate_player_id), int(stamp % 100000000)]
    var intent_payload: Dictionary = {"type": "ping"}
    if gate_intent_kind == "upgrade":
        intent_payload = {"type": "start_upgrade", "building": "farm"}
    var msg := {
        "type": "intent",
        "token": _gate_token,
        "protocol_version": 1,
        "request_id": _last_request_id,
        "intent": intent_payload
    }
    if not await _tcp_lock_acquire():
        return false
    if not _tcp_send(msg):
        _tcp_lock_release()
        gate_log_label.text = t("gate.offline")
        return false
    var reply: Dictionary = await _await_reply()
    _tcp_lock_release()
    if not reply.has("response"):
        gate_log_label.text = t("gate.failed")
        return false
    var resp: Dictionary = reply["response"]
    var ok := bool(resp.get("ok", false))
    _last_replayed = bool(resp.get("replayed", false))
    if ok:
        var snap: Dictionary = resp.get("snapshot", {}) if resp.get("snapshot") is Dictionary else {}
        if replay_previous:
            _replay_hash_stable = (not _last_snapshot.is_empty())
            _replay_hash_stable = _replay_hash_stable and str(snap.get("state_hash", "")) == str(_last_snapshot.get("state_hash", ""))
        _last_snapshot = snap
        _update_gate_snapshot()
        gate_status_label.text = t("gate.order_replayed") if _last_replayed else t("gate.order_accepted")
        gate_status_label.add_theme_color_override("font_color", _color("gold_400"))
        gate_log_label.text = "%s — %s" % [t("gate.request_id"), _last_request_id]
        return true
    var err: Dictionary = resp.get("error", {}) if resp.get("error") is Dictionary else {}
    gate_status_label.text = str(err.get("fa" if _is_rtl() else "en", t("gate.failed")))
    gate_status_label.add_theme_color_override("font_color", _color("crimson_500"))
    gate_log_label.text = str(err.get("code", "E_UNKNOWN"))
    return false


func _update_gate_snapshot() -> void:
    if _last_snapshot.is_empty():
        return
    gate_tick_label.text = "%s %s" % [t("gate.tick"), _fmt_int(int(_last_snapshot.get("tick", 0)))]
    gate_hash_label.text = "%s: %s" % [t("gate.hash"), str(_last_snapshot.get("state_hash", ""))]


func _apply_gate_copy() -> void:
    if gate_panel == null:
        return
    gate_title.text = t("gate.title")
    gate_subtitle.text = t("gate.subtitle")
    gate_server_label.text = "%s: %s" % [t("gate.server"), server_addr]
    gate_close_button.text = t("shell.close")
    gate_register_button.text = t("gate.register")
    gate_login_button.text = t("gate.login")
    gate_username_edit.placeholder_text = t("gate.username")
    gate_password_edit.placeholder_text = t("gate.password")
    gate_session_title.text = t("gate.session_title")
    gate_session_hint.text = t("gate.session_hint")
    gate_order_button.text = t("gate.order_upgrade")
    gate_replay_button.text = t("gate.order_replay")
    if _gate_token == "":
        gate_status_label.text = t("gate.status_idle")
        gate_player_label.text = "%s: —" % t("gate.player_id")
        gate_token_label.text = "%s: —" % t("gate.token")
        gate_log_label.text = t("gate.session_empty")
        gate_tick_label.text = "%s —" % t("gate.tick")
        gate_hash_label.text = "%s: —" % t("gate.hash")
    else:
        gate_status_label.text = t("gate.auth_ok")
        gate_player_label.text = "%s: %s" % [t("gate.player_id"), _fmt_int(_gate_player_id)]
        gate_token_label.text = "%s: %s…" % [t("gate.token"), _gate_token.substr(0, 8)]
        gate_log_label.text = t("gate.session_live")
        _update_gate_snapshot()


func open_gate(duration: float = 0.22) -> void:
    gate_overlay.visible = true
    _apply_gate_copy()
    gate_overlay.modulate.a = 0.0
    gate_panel.position.y += 14.0
    if duration <= 0.0 or not is_inside_tree():
        gate_overlay.modulate.a = 1.0
        gate_panel.position.y -= 14.0
    else:
        var start_y := gate_panel.position.y
        var tw := create_tween().set_parallel(true)
        tw.tween_property(gate_overlay, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        tw.tween_property(gate_panel, "position:y", start_y - 14.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close_gate() -> void:
    gate_overlay.visible = false


func _to_fa_digits(text: String) -> String:
    if not _is_rtl():
        return text
    var out := ""
    for i in text.length():
        var code := text.unicode_at(i)
        if code >= 48 and code <= 57:
            out += char(0x06F0 + code - 48)
        elif text[i] == ".":
            out += "٫"
        else:
            out += text[i]
    return out


func _fmt_int(value: int) -> String:
    return _to_fa_digits(str(value))


func _fmt_seconds(ms: int) -> String:
    return _to_fa_digits("%.1f" % (float(ms) / 1000.0)) + " " + t("sim.seconds")


func _find_entry(entries: Array, key: String, value: String) -> Dictionary:
    for item in entries:
        if item is Dictionary and str(item.get(key, "")) == value:
            return item
    return {}


func _apply_sim_copy() -> void:
    if sim_panel == null:
        return
    sim_title.text = t("sim.title")
    sim_subtitle.text = t("sim.subtitle")
    sim_resources_title.text = t("sim.resources_title")
    sim_buildings_title.text = t("sim.buildings_title")
    sim_marches_title.text = t("sim.marches_title")
    sim_garrison_title.text = t("sim.garrison_title")
    sim_footer.text = t("sim.footer")
    sim_close_button.text = t("shell.close")
    chronicle_button.text = t("nav.chronicle")
    if sim_data.is_empty():
        return

    var tick := int(sim_data.get("tick", 0))
    var elapsed := int(sim_data.get("elapsed_ms", 0))
    sim_tick_label.text = "%s %s • %s" % [
        t("sim.tick"), _fmt_int(tick), _fmt_seconds(elapsed)
    ]
    sim_hash_label.text = "%s: %s" % [t("sim.hash"), str(sim_data.get("state_hash", ""))]

    var resources: Array = sim_data.get("resources", [])
    for kind in ["food", "wood", "stone", "gold"]:
        var entry := _find_entry(resources, "kind", kind)
        var target := int(entry.get("amount", 0))
        _counter_target[kind] = target
        _counter_shown[kind] = target
        sim_resource_name[kind].text = t("sim.resource_" + kind)
        sim_resource_amount[kind].text = _fmt_int(target)
        sim_resource_cap[kind].text = "/ %s %s" % [
            _fmt_int(int(entry.get("cap", 0))), t("sim.capacity")
        ]

    var buildings: Array = sim_data.get("buildings", [])
    for kind in ["keep", "farm", "lumber_mill", "quarry", "gold_mine", "barracks"]:
        var entry := _find_entry(buildings, "kind", kind)
        sim_building_name[kind].text = t("sim.building_" + kind)
        sim_building_level[kind].text = "%s %s" % [
            t("sim.level"), _fmt_int(int(entry.get("level", 1)))
        ]
        var upgrading := bool(entry.get("upgrading", false))
        var per_sec := int(entry.get("production_per_tick", 0)) * 4
        var bar: ProgressBar = sim_building_bar[kind]
        if upgrading:
            var remaining := int(entry.get("upgrade_remaining_ticks", 0)) * 250
            var total := maxf(1.0, float(entry.get("upgrade_total_ticks", 1)) * 250.0)
            sim_building_status[kind].text = t("sim.upgrading")
            sim_building_remaining[kind].text = "%s: %s" % [
                t("sim.remaining"), _fmt_seconds(remaining)
            ]
            bar.value = clampf(1.0 - float(remaining) / total, 0.0, 1.0)
            bar.visible = true
        else:
            sim_building_status[kind].text = t("sim.idle")
            sim_building_remaining[kind].text = ""
            bar.visible = false
        if per_sec > 0 and not upgrading:
            sim_building_remaining[kind].text = "+%s %s" % [
                _fmt_int(per_sec), t("sim.per_sec")
            ]

    for child in sim_marches_box.get_children():
        sim_marches_box.remove_child(child)
        child.queue_free()
    var marches: Array = sim_data.get("marches", [])
    if marches.is_empty():
        var empty_lbl := Label.new()
        empty_lbl.text = t("sim.no_marches")
        empty_lbl.add_theme_color_override("font_color", _color("text_muted"))
        sim_marches_box.add_child(empty_lbl)
    else:
        for i in marches.size():
            var march: Dictionary = marches[i]
            var card := PanelContainer.new()
            card.size_flags_vertical = Control.SIZE_EXPAND_FILL
            card.add_theme_stylebox_override("panel", _small_panel_style(_color("gold_700")))
            sim_marches_box.add_child(card)
            var col := VBoxContainer.new()
            col.add_theme_constant_override("separation", 4)
            card.add_child(col)
            var top := HBoxContainer.new()
            col.add_child(top)
            var mname := Label.new()
            mname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            mname.add_theme_color_override("font_color", _color("gold_400"))
            mname.add_theme_font_size_override("font_size", 16)
            mname.text = "%s %s" % [t("sim.march_label"), _fmt_int(i + 1)]
            top.add_child(mname)
            var mstate := Label.new()
            mstate.add_theme_font_size_override("font_size", 14)
            var arrived := str(march.get("state", "outbound")) == "arrived"
            mstate.text = t("sim.march_arrived") if arrived else t("sim.march_outbound")
            mstate.add_theme_color_override(
                "font_color", _color("gold_400") if arrived else _color("sandstone_400")
            )
            top.add_child(mstate)
            var from: Dictionary = march.get("from", {})
            var to: Dictionary = march.get("to", {})
            var route := Label.new()
            route.add_theme_color_override("font_color", _color("text_muted"))
            route.add_theme_font_size_override("font_size", 13)
            if _is_rtl():
                route.text = "%s: %s %s %s %s %s %s %s %s %s %s" % [
                    t("sim.route"),
                    t("sim.from"),
                    t("sim.col"),
                    _fmt_int(int(from.get("x", 0))),
                    t("sim.row"),
                    _fmt_int(int(from.get("y", 0))),
                    t("sim.to"),
                    t("sim.col"),
                    _fmt_int(int(to.get("x", 0))),
                    t("sim.row"),
                    _fmt_int(int(to.get("y", 0)))
                ]
            else:
                route.set_meta("ltr_always", true)
                route.text = "%s: (%s, %s) → (%s, %s)" % [
                    t("sim.route"),
                    _fmt_int(int(from.get("x", 0))),
                    _fmt_int(int(from.get("y", 0))),
                    _fmt_int(int(to.get("x", 0))),
                    _fmt_int(int(to.get("y", 0)))
                ]
            col.add_child(route)
            var progress := int(march.get("progress_milli", 0))
            var bar_row := HBoxContainer.new()
            bar_row.add_theme_constant_override("separation", 8)
            col.add_child(bar_row)
            var bar := _make_progress_bar(_color("crimson_500") if not arrived else _color("gold_500"))
            bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
            bar.value = clampf(float(progress) / 1000.0, 0.0, 1.0)
            bar_row.add_child(bar)
            var pct := Label.new()
            pct.add_theme_color_override("font_color", _color("gold_400"))
            pct.add_theme_font_size_override("font_size", 13)
            pct.text = "%s%%" % _fmt_int(int(round(progress / 10.0)))
            bar_row.add_child(pct)
            var troops: Dictionary = march.get("troops", {})
            var parts: Array[String] = []
            for key in ["infantry", "archer", "cavalry", "siege"]:
                var count := int(troops.get(key, 0))
                if count > 0:
                    parts.append("%s %s" % [_fmt_int(count), t("sim.troop_" + key)])
            var troops_lbl := Label.new()
            troops_lbl.add_theme_color_override("font_color", _color("text_muted"))
            troops_lbl.add_theme_font_size_override("font_size", 13)
            troops_lbl.text = "%s: %s" % [t("sim.troops"), " • ".join(parts)]
            col.add_child(troops_lbl)

    var garrison: Dictionary = sim_data.get("garrison", {})
    var gparts: Array[String] = []
    for key in ["infantry", "archer", "cavalry", "siege"]:
        gparts.append("%s %s" % [_fmt_int(int(garrison.get(key, 0))), t("sim.troop_" + key)])
    sim_garrison_label.text = " • ".join(gparts)


func _play_chronicle_intro() -> void:
    for kind in ["food", "wood", "stone", "gold"]:
        if not _counter_target.has(kind):
            continue
        var target := int(_counter_target[kind])
        var lbl: Label = sim_resource_amount[kind]
        if _counter_tweens.has(kind):
            var old: Tween = _counter_tweens[kind]
            if old != null and old.is_valid():
                old.kill()
        var tw := create_tween()
        tw.tween_method(func(v: float) -> void:
            _counter_shown[kind] = int(v)
            lbl.text = _fmt_int(int(v))
        , 0.0, float(target), 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
        _counter_tweens[kind] = tw
    for kind in sim_building_bar.keys():
        var bar: ProgressBar = sim_building_bar[kind]
        if not bar.visible:
            continue
        var target_v := bar.value
        bar.value = 0.0
        var twb := create_tween()
        twb.tween_property(bar, "value", target_v, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func open_chronicle(duration: float = 0.2) -> void:
    sim_overlay.visible = true
    sim_overlay.modulate.a = 0.0
    sim_panel.position.y += 14.0
    if duration <= 0.0 or not is_inside_tree():
        sim_overlay.modulate.a = 1.0
        sim_panel.position.y -= 14.0
    else:
        var start_y := sim_panel.position.y
        var tw := create_tween().set_parallel(true)
        tw.tween_property(sim_overlay, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        tw.tween_property(sim_panel, "position:y", start_y - 14.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
        _play_chronicle_intro()


func close_chronicle() -> void:
    sim_overlay.visible = false


func _apply_direction(node: Node) -> void:
    if node is Control:
        var ctrl := node as Control
        ctrl.layout_direction = _layout_dir()
        if ctrl is Label:
            var lbl := ctrl as Label
            if lbl.has_meta("ltr_always"):
                lbl.text_direction = Control.TEXT_DIRECTION_LTR
            else:
                lbl.text_direction = _direction()
            if lbl.has_meta("align_center") or lbl in [title_label, subtitle_label, tagline_label, enter_note]:
                lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            elif not lbl.has_meta("ltr_always"):
                lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if _is_rtl() else HORIZONTAL_ALIGNMENT_LEFT
        elif ctrl is Button:
            (ctrl as Button).text_direction = _direction()
        elif ctrl is LineEdit:
            (ctrl as LineEdit).text_direction = Control.TEXT_DIRECTION_LTR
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
    sim_title.add_theme_font_override("font", display_font if _is_rtl() else semi_font)
    sim_title.add_theme_font_size_override("font_size", 29)
    sim_tick_label.add_theme_font_override("font", semi_font)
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
    _apply_sim_copy()
    _apply_gate_copy()
    _apply_map_copy()
    _apply_city_copy()


func _toggle_language() -> void:
    set_locale("en" if locale_code == "fa" else "fa")


func set_quality(tier: String) -> void:
    if tier in ["weak", "balanced", "ultra"]:
        quality_tier = tier
        _paint_buttons()


func _on_enter_pressed() -> void:
    open_gate()
    enter_note.modulate.a = 1.0
    var tw := create_tween()
    tw.tween_interval(2.4)
    tw.tween_property(enter_note, "modulate:a", 0.0, 0.6)


func open_settings(duration: float = 0.2) -> void:
    settings_overlay.visible = true
    _apply_direction(settings_overlay)
    settings_overlay.modulate.a = 0.0
    settings_panel.position.y += 12.0
    if duration <= 0.0 or not is_inside_tree():
        settings_overlay.modulate.a = 1.0
        settings_panel.position.y -= 12.0
    else:
        var start_y := settings_panel.position.y
        var tw := create_tween().set_parallel(true)
        tw.tween_property(settings_overlay, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        tw.tween_property(settings_panel, "position:y", start_y - 12.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    _paint_buttons()


func close_settings() -> void:
    settings_overlay.visible = false
