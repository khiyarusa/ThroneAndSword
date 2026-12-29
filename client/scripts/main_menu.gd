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
var shell_bg: TextureRect
var shell_shade: ColorRect
var shell_stage3d = null
var shell_bg_ready: bool = false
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
var audio_title: Label
var menu_glow_rect: TextureRect
var hud_badge: TextureRect
var shell_event_banner: TextureRect
var shell_event_label: Label
var shell_crown: TextureRect
var shell_note: TextureRect
var shell_quick_buttons: Array = []
var music_button: Button
var sound_button: Button
var audio_state: Label
var about_title: Label
var about_body: Label
var creator_label: Label
var creator_text: Label
var close_button: Button
var quality_tier: String = "weak"
var _emblem_tween: Tween
var _title_lockup_mode := false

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
var main_shell_nodes: Array = []
var _icons_atlas: Texture2D = null
var _icons_meta: Dictionary = {}
var _icon_cache: Dictionary = {}
var hud_bar_panel: PanelContainer
var hud_res_panel: PanelContainer
var hud_quest_panel: PanelContainer
var hud_chat_panel: PanelContainer
var hud_player_name: Label
var hud_power_label: Label
var hud_vip_label: Label
var hud_quest_title: Label
var hud_quest_lines: Array = []
var hud_quest_reward: Label
var hud_chat_title: Label
var hud_chat_online: Label
var hud_chat_preview: Label
var hud_chat_preview2: Label
var hud_avatar_frame: TextureRect
var hud_quest_icon: TextureRect
var hud_chat_icon: TextureRect
var hud_res_amount: Dictionary = {}
var hud_gem_amount: Label
var hud_quest_bar: ProgressBar
var map_minimap: Control
var map_minimap_title: Label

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
var map_law_label: Label
var map_zoom_in_button: Button
var map_zoom_out_button: Button
var map_center_button: Button
var map_close_button: Button
var map_hud_accum: float = 0.0
var map_opened: bool = false
var map_march_label: Label
var map_send_button: Button
var map_status_label: Label
var map_troop_labels: Dictionary = {}
var map_troop_minus: Dictionary = {}
var map_troop_plus: Dictionary = {}
var map_troop_sel: Dictionary = {"infantry": 80, "archer": 50, "cavalry": 25}
var map_camp_id: int = 0
var map_camp_tile: Vector2i = Vector2i(-1, -1)
var map_seen_reports: Dictionary = {}
var map_status_is_error: bool = false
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
# Pass 14 (AGENT-SIGNAL v17): exact RoK-layout HUD nodes.
var hud_anim_art: Array = []
var city_name_hud_label: Label
var city_power_label: Label
var city_vip_label: Label
var city_gem_amount: Label
var city_coords_label: Label
var city_chat_label: Label
var city_map_button: Button
var city_bottom_btn = null
var city_hud_paint = null
var map_hud_paint = null
var city_bottom_panel: PanelContainer = null
var city_panel_user: bool = false
var map_name_hud_label: Label
var map_power_label: Label
var map_vip_label: Label
var map_res_amount: Dictionary = {}
var map_gem_amount: Label
var map_coords_label: Label
var map_chat_label: Label
var map_chat_lines: Array = []
var map_recenter_button: Button
var map_filter_button: Button
var map_city_big_btn = null
var map_bottom_panel: PanelContainer = null
var _tcp_lock: bool = false
var commanders_button: Button
var commanders_overlay: Control
var cmd_bg_shader: ShaderMaterial
var cmd_title: Label
var cmd_subtitle: Label
var cmd_close_button: Button
var cmd_status_label: Label
var cmd_roster_title: Label
var cmd_roster_box: GridContainer
var cmd_roster_buttons: Dictionary = {}
var cmd_portrait: TextureRect
var cmd_portrait_glow: TextureRect
const Royal3DStage = preload("res://scripts/royal3d_stage.gd")
const Royal3DScenes = preload("res://scripts/royal3d_scenes.gd")
const CaptureFreeze = preload("res://scripts/capture_freeze.gd")
const KhiyarAssets = preload("res://scripts/khiyar_assets.gd")
const ShellPlate = preload("res://scripts/shell_plate.gd")
const AudioDirector = preload("res://scripts/audio_director.gd")
var audio_director = null
var _battle_skill_seen: Dictionary = {}
const CMD_TEMPLATES := ["ardeshir", "farrokh", "kianoush", "shapur", "mahin", "arash", "daryush", "kaveh"]
var _khiyar_mode: bool = false
var shell_plate = null
var menu_calm_art = null
var settings_corner_art = null
var settings_bg_shader: ShaderMaterial
var cmd_stage3d = null
var cmd_stage_variant: int = -1
var turntable_active: bool = false
var _roster3d_cache: Dictionary = {}
var _roster3d_ready: bool = false
var _roster3d_busy: bool = false
var cmd_roster_portraits: Dictionary = {}
var cmd_particles: CPUParticles2D
var cmd_name_label: Label
var cmd_title_label: Label
var cmd_meta_label: Label
var cmd_stars_row: HBoxContainer
var cmd_star_row = null
var cmd_xp_bar: ProgressBar
var cmd_xp_label: Label
var cmd_points_label: Label
var cmd_hero_role_label: Label
var cmd_hero_power_label: Label
var cmd_level_value: Label
var cmd_level_cap: Label
var cmd_level_art = null
var cmd_hero_info = null
var cmd_power_value: Label
var cmd_summary_box: HBoxContainer
var cmd_summary_text: Label
var cmd_summary_icons: VBoxContainer
# Pass 07 pack (v5): painted hero-column art (panel_bg_pattern, xp_bar, skill
# card / talent tree / equipment grid tiles, honor medal, rank insignia).
var cmd_hero_art = null
var cmd_xp_spacer: Control
var cmd_xp_art = null
var cmd_art_row: Control
var cmd_stats_title: Label
var cmd_stat_value: Dictionary = {}
var cmd_stat_name_labels: Dictionary = {}
var cmd_stat_shown: Dictionary = {}
var cmd_stat_tweens: Dictionary = {}
var cmd_actions_title: Label
var cmd_active_button: Button
var cmd_train_button: Button
var cmd_train_cost_label: Label
var cmd_star_button: Button
var cmd_star_cost_label: Label
var cmd_skills_title: Label
var cmd_skills_box: GridContainer
var cmd_talents_title: Label
var cmd_talents_grid: GridContainer
var cmd_detail_col: VBoxContainer
var cmd_data: Array = []
var cmd_selected_template: String = "ardeshir"
var cmd_busy: bool = false
var cmd_cycle: bool = false
var cmd_cycle_accum: float = 0.0
var cmd_status_is_error: bool = false
var _portrait_cache: Dictionary = {}
const CMD_ORDER := ["ardeshir", "shapur", "farrokh", "kianoush", "mahin", "arash", "daryush", "kaveh"]
const CMD_STAT_KEYS := ["attack", "defense", "health", "march_speed_bps", "command_capacity"]
var stage_label: String = "stage-02"
var perf_samples: int = 120
var motion_warmup: int = 12
var alliance_button: Button
var alliance_overlay: Control
var ally_bg_shader: ShaderMaterial
var ally_title: Label
var ally_subtitle: Label
var ally_close_button: Button
var ally_crest: Control
var ally_crest_art = null
var ally_hall_art: TextureRect
var ally_chat_art = null
var ally_diplo_title: Label
var ally_diplo_label: Label
var ally_members_scroll: ScrollContainer
var ally_members_stage: Control
var ally_name_label: Label
var ally_tag_label: Label
var ally_leader_label: Label
var ally_meta_label: Label
var ally_members_title: Label
var ally_members_box: VBoxContainer
var ally_create_name: LineEdit
var ally_create_tag: LineEdit
var ally_create_button: Button
var ally_join_button: Button
var ally_leave_button: Button
var ally_create_row: HBoxContainer
var ally_hint: RichTextLabel
var ally_tab_kingdom: Button
var ally_tab_alliance: Button
var ally_scroll: ScrollContainer
var ally_messages_box: VBoxContainer
var ally_input: LineEdit
var ally_send_button: Button
var ally_status_label: Label
var ally_channel: String = "kingdom"
var ally_msg_sig: String = ""
var ally_status_is_error: bool = false
var ally_cycle: bool = false
var ally_cycle_accum: float = 0.0


var court_button: Button
var court_overlay: Control
var court_title: Label
var court_subtitle: Label
var court_close_button: Button
var court_tabs: Dictionary = {}
var court_scroll: ScrollContainer
var court_content: VBoxContainer
var court_status_label: Label
var court_tab: String = "quests"
var court_status_is_error: bool = false
var court_bg_shader: ShaderMaterial
var map_node_id: int = 0
var map_city_id: int = 0
var map_target_kind: String = ""
var city_move_button: Button
var city_move_mode: bool = false
var city_build_queue_label: Label
var city_training_row: HBoxContainer
var city_training_title: Label
var city_train_buttons: Dictionary = {}
var city_training_queue_label: Label
var cmd_equip_title: Label
var cmd_equip_box: HBoxContainer
var cmd_equip_labels: Dictionary = {}
var cmd_equip_buttons: Dictionary = {}
var ally_tech_title: Label
var ally_tech_box: VBoxContainer
var ally_tech_labels: Array = []
var ally_tech_buttons: Array = []
var ally_help_title: Label
var ally_help_box: VBoxContainer
var ally_help_label: Label
var ally_flag_title: Label
var ally_flag_button: Button
var ally_flag_label: Label
var ally_law_label: Label
var ally_treasury_label: Label
var ally_donate_button: Button
var ally_page: String = "members"
var ally_page_title: Label
var ally_tab_buttons: Dictionary = {}
var ally_page_nodes: Dictionary = {}
var ally_preview_a: Label
var ally_preview_b: Label
var ally_stat_members: Label
var ally_stat_power: Label
var ally_stat_flags: Label
var ally_treasury_bar = null
var ally_big_buttons: Array = []

func _ready() -> void:
    _load_theme_data()
    _parse_cli()
    _build_ui()
    audio_director = AudioDirector.new()
    audio_director.name = "AudioDirector"
    add_child(audio_director)
    audio_director.set_scene("menu", true)
    set_locale(locale_code, 0.0)
    await _handle_cli()


func _process(delta: float) -> void:
    if CaptureFreeze.enabled:
        _motion_time = CaptureFreeze.fixed_time
    else:
        _motion_time += delta
    var hud_visible := true
    if gate_overlay != null and gate_overlay.visible:
        hud_visible = false
    if sim_overlay != null and sim_overlay.visible:
        hud_visible = false
    if map_overlay != null and map_overlay.visible:
        hud_visible = false
    if city_overlay != null and city_overlay.visible:
        hud_visible = false
    if commanders_overlay != null and commanders_overlay.visible:
        hud_visible = false
    if alliance_overlay != null and alliance_overlay.visible:
        hud_visible = false
    var opaque_overlay := false
    if map_overlay != null and map_overlay.visible:
        opaque_overlay = true
    if city_overlay != null and city_overlay.visible:
        opaque_overlay = true
    if commanders_overlay != null and commanders_overlay.visible:
        opaque_overlay = true
    if alliance_overlay != null and alliance_overlay.visible:
        opaque_overlay = true
    if sim_overlay != null and sim_overlay.visible:
        opaque_overlay = true
    if court_overlay != null and court_overlay.visible:
        opaque_overlay = true
    for hp in [hud_bar_panel, hud_quest_panel, hud_chat_panel]:
        if hp != null and hp.visible != hud_visible:
            hp.visible = hud_visible
    if CaptureFreeze.enabled:
        for m in [living_shader, map_clouds_shader, city_clouds_shader, cmd_bg_shader, ally_bg_shader, court_bg_shader, settings_bg_shader]:
            if m != null:
                (m as ShaderMaterial).set_shader_parameter("anim_time", CaptureFreeze.fixed_time)
    for sn in main_shell_nodes:
        if sn != null and is_instance_valid(sn):
            var want_vis := not opaque_overlay
            if sn is CPUParticles2D:
                (sn as CPUParticles2D).emitting = want_vis and not CaptureFreeze.enabled
                if CaptureFreeze.enabled:
                    want_vis = false
            if sn.visible != want_vis:
                sn.visible = want_vis
    if shell_stage3d != null:
        shell_stage3d.set_active(not opaque_overlay)
    if not opaque_overlay:
        _update_shell_bg(CaptureFreeze.fixed_time if CaptureFreeze.enabled else _motion_time)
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
    if (city_overlay != null and city_overlay.visible) or (commanders_overlay != null and commanders_overlay.visible) or (map_overlay != null and map_overlay.visible) or (alliance_overlay != null and alliance_overlay.visible):
        if _gate_token != "" and not city_sync_busy:
            var sync_interval := 1.2
            if map_overlay != null and map_overlay.visible:
                sync_interval = 0.55
            elif city_overlay != null and city_overlay.visible:
                sync_interval = 1.5
            elif commanders_overlay != null and commanders_overlay.visible:
                sync_interval = 1.5
            city_sync_accum += delta
            if city_sync_accum >= sync_interval:
                city_sync_accum = 0.0
                _city_sync_async()
    if alliance_overlay != null and alliance_overlay.visible:
        if ally_bg_shader != null:
            ally_bg_shader.set_shader_parameter("quality", {"weak": 0, "balanced": 1, "ultra": 2}.get(quality_tier, 0))
        if ally_cycle:
            ally_cycle_accum += delta
            if ally_cycle_accum >= 0.95:
                ally_cycle_accum = 0.0
                ally_channel = "alliance" if ally_channel == "kingdom" else "kingdom"
                _refresh_alliance_ui(true)
    if commanders_overlay != null and commanders_overlay.visible:
        if cmd_bg_shader != null:
            cmd_bg_shader.set_shader_parameter("quality", {"weak": 0, "balanced": 1, "ultra": 2}.get(quality_tier, 0))
        if cmd_cycle and not cmd_busy:
            cmd_cycle_accum += delta
            if cmd_cycle_accum >= 1.15:
                cmd_cycle_accum = 0.0
                var idx := CMD_ORDER.find(cmd_selected_template)
                var nxt: String = CMD_ORDER[(idx + 1) % CMD_ORDER.size()]
                _select_commander(nxt)
    if audio_director != null:
        var want_track := "menu"
        if map_overlay != null and map_overlay.visible:
            want_track = "battle" if not (sim_data.get("battles", []) as Array).is_empty() else "map"
        elif city_overlay != null and city_overlay.visible:
            want_track = "city"
        audio_director.set_scene(want_track)
        # commander skill peak: a battle entering a skill round plays the horn.
        for bt in sim_data.get("battles", []):
            if bt is Dictionary and bool(bt.get("skill_round", false)):
                var bid := int(bt.get("id", 0)) * 1000 + int(bt.get("round", 0))
                if not _battle_skill_seen.has(bid):
                    _battle_skill_seen[bid] = true
                    audio_director.sfx("skill")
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
    var map_march := ""
    var map_focus := ""
    var map_wait := 0.0
    var map_wait_battle := false
    var playtest_battle := false
    var playtest_slice := false
    var open_city_flag := false
    var open_commanders_flag := false
    var open_alliance_flag := false
    var ally_demo := false
    var ally_playtest := false
    var ally_cycle_flag := false
    var ally_wait := 0.0
    var cmd_commander := ""
    var cmd_action := ""
    var playtest_commanders := false
    var cmd_cycle_flag := false
    var cmd_wait := 0.0
    var city_live_upgrade := ""
    var city_wait := 0.0
    var playtest_city := false
    var map_zoom := 1.0
    var map_siege := 0
    var map_active_commander := ""
    var motion_dir := ""
    var motion_frames := 14
    var turntable_dir := ""
    var turntable_frames := 24
    var playtest_parity := false
    var open_court_flag := false
    var court_tab_arg := "quests"
    var city_select_arg := ""
    var map_node_arg := 0
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--turntable="):
            turntable_dir = arg.trim_prefix("--turntable=")
        elif arg.begins_with("--turntable-frames="):
            turntable_frames = int(arg.trim_prefix("--turntable-frames="))
        if arg == "--playtest-parity":
            playtest_parity = true
        elif arg == "--screen=court":
            open_court_flag = true
        elif arg.begins_with("--court-tab="):
            court_tab_arg = arg.trim_prefix("--court-tab=")
        elif arg.begins_with("--city-select="):
            city_select_arg = arg.trim_prefix("--city-select=")
        elif arg.begins_with("--map-node="):
            map_node_arg = int(arg.trim_prefix("--map-node="))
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
        elif arg.begins_with("--map-march="):
            map_march = arg.trim_prefix("--map-march=")
        elif arg.begins_with("--map-wait="):
            map_wait = float(arg.trim_prefix("--map-wait="))
        elif arg.begins_with("--map-focus="):
            map_focus = arg.trim_prefix("--map-focus=")
        elif arg == "--map-wait-battle":
            map_wait_battle = true
        elif arg == "--playtest-battle":
            playtest_battle = true
        elif arg == "--playtest-slice":
            playtest_slice = true
        elif arg == "--screen=city":
            open_city_flag = true
        elif arg == "--screen=commanders":
            open_commanders_flag = true
        elif arg == "--screen=alliance":
            open_alliance_flag = true
        elif arg == "--ally-demo":
            ally_demo = true
        elif arg == "--playtest-alliance":
            ally_playtest = true
        elif arg == "--ally-cycle":
            ally_cycle_flag = true
        elif arg.begins_with("--ally-wait="):
            ally_wait = float(arg.trim_prefix("--ally-wait="))
        elif arg.begins_with("--cmd-commander="):
            cmd_commander = arg.trim_prefix("--cmd-commander=")
        elif arg.begins_with("--cmd-action="):
            cmd_action = arg.trim_prefix("--cmd-action=")
        elif arg == "--playtest-commanders":
            playtest_commanders = true
        elif arg == "--cmd-cycle":
            cmd_cycle_flag = true
        elif arg.begins_with("--cmd-wait="):
            cmd_wait = float(arg.trim_prefix("--cmd-wait="))
        elif arg.begins_with("--city-upgrade="):
            city_live_upgrade = arg.trim_prefix("--city-upgrade=")
        elif arg.begins_with("--city-wait="):
            city_wait = float(arg.trim_prefix("--city-wait="))
        elif arg == "--playtest-city":
            playtest_city = true
        elif arg.begins_with("--map-zoom="):
            map_zoom = float(arg.trim_prefix("--map-zoom="))
        elif arg.begins_with("--map-siege="):
            map_siege = int(arg.trim_prefix("--map-siege="))
        elif arg.begins_with("--map-active="):
            map_active_commander = arg.trim_prefix("--map-active=")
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
        elif arg.begins_with("--motion-warmup="):
            motion_warmup = maxi(0, int(arg.trim_prefix("--motion-warmup=")))
        elif arg.begins_with("--perf-samples="):
            perf_samples = maxi(4, int(arg.trim_prefix("--perf-samples=")))
    if shot_path != "":
        CaptureFreeze.enabled = true
    if map_siege > 0:
        # Capture aid: the march panel normally offers three arm steppers; for
        # the battle evidence screenshot the city's starter siege engines ride
        # along so the siege rank is visible in the clash.
        map_troop_sel["siege"] = map_siege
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
    if open_commanders_flag:
        cmd_cycle = cmd_cycle_flag
        open_commanders(0.0)
    if open_alliance_flag:
        ally_cycle = ally_cycle_flag
        open_alliance(0.0)
    if open_court_flag:
        if sim_data.is_empty():
            sim_data = _load_sim_data()
        open_court(court_tab_arg, 0.0)
    if gate_user != "":
        if not open_gate_flag and not open_city_flag and not open_map_flag and not open_commanders_flag and not open_alliance_flag:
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
        if _gate_token == "" and (open_city_flag or open_map_flag or open_commanders_flag or open_alliance_flag or open_court_flag or gate_order or playtest or playtest_city or playtest_battle or playtest_slice or playtest_commanders or ally_playtest or playtest_parity):
            printerr("CLI_AUTH_FAILED status=" + gate_status_label.text)
            get_tree().quit(1)
            return
        if open_court_flag and _gate_token != "":
            open_court(court_tab_arg, 0.0)
            await _city_sync_async()
            _refresh_court_ui()
        if open_city_flag and _gate_token != "":
            open_city(0.0)
            await _city_sync_async()
            if city_select_arg != "":
                city_selected_kind = city_select_arg
                if city_view != null:
                    city_view.selected_kind = city_select_arg
                _update_city_selected()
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
        if open_map_flag and _gate_token != "":
            open_map(0.0)
            await _render_roster_3d_wait()
            if map_view != null:
                map_view.commander_3d_portraits = _roster3d_cache
            await _city_sync_async()
            if map_active_commander != "":
                # Capture aid: make the given commander the active one through
                # the authoritative server so the departing column and battle
                # use his mounted sprite.
                var ac: Dictionary = _cmd_by_template(map_active_commander)
                if not ac.is_empty():
                    await _map_send_intent({"type": "set_active_commander", "commander": int(ac.get("id", 0))})
                    await _city_sync_async()
            if map_node_arg > 0:
                var nn := _map_node_by_id(map_node_arg)
                if not nn.is_empty():
                    var ntile := Vector2i(int(nn.get("x", 0)), int(nn.get("y", 0)))
                    map_node_id = map_node_arg
                    map_camp_id = 0
                    map_target_kind = "node"
                    map_camp_tile = ntile
                    if map_view != null:
                        map_view.selected_tile = ntile
                        map_view.cam_iso = Vector2((float(ntile.x) - float(ntile.y)) * 64.0, (float(ntile.x) + float(ntile.y) + 1.0) * 32.0)
                        map_view.cam_iso.y -= 30.0
                        map_view.zoom = 1.45
                        map_view.queue_redraw()
                    _update_map_selection(ntile)
            if map_march != "":
                var target_id := 1
                if map_march.is_valid_int():
                    target_id = int(map_march)
                var camp_ok: bool = _select_map_camp_by_id(target_id)
                var picked_camp := _map_camp_by_id(target_id)
                if not camp_ok or picked_camp.is_empty() or bool(picked_camp.get("defeated", false)):
                    for c in sim_data.get("camps", []):
                        if c is Dictionary and not bool(c.get("defeated", false)):
                            target_id = int(c.get("id", 0))
                            _select_map_camp_by_id(target_id)
                            camp_ok = true
                            break
                if map_view != null and map_camp_tile.x >= 0:
                    map_view.cam_iso = Vector2((float(map_camp_tile.x) - float(map_camp_tile.y)) * 64.0, (float(map_camp_tile.x) + float(map_camp_tile.y) + 1.0) * 32.0)
                    map_view.cam_iso.y -= 30.0
                    map_view.zoom = 1.45
                    map_view.queue_redraw()
                var sent_ok: bool = await _send_map_march_selected()
                if map_view != null and sent_ok and map_focus != "":
                    # Capture aid: frame the departing column (city gate) or mid-route.
                    var city_f := Vector2(float(map_view.city_x) + 0.5, float(map_view.city_y) + 0.5)
                    var camp_f := Vector2(float(map_camp_tile.x) + 0.5, float(map_camp_tile.y) + 0.5)
                    var tgt_f := city_f if map_focus == "city" else city_f.lerp(camp_f, 0.5)
                    map_view.cam_iso = Vector2((tgt_f.x - tgt_f.y) * 64.0, (tgt_f.x + tgt_f.y + 1.0) * 32.0)
                    map_view.cam_iso.y -= 30.0
                    map_view.zoom = 1.45
                    map_view.queue_redraw()
                if (map_wait_battle or playtest_battle) and sent_ok:
                    for _i in 260:
                        await get_tree().create_timer(0.1).timeout
                        await _city_sync_async()
                        if playtest_battle:
                            if not sim_data.get("battle_reports", []).is_empty() or _has_new_battle_report():
                                break
                        else:
                            if not sim_data.get("battles", []).is_empty():
                                break
                    if map_wait > 0.0:
                        await get_tree().create_timer(map_wait).timeout
                        await _city_sync_async()
                    else:
                        await get_tree().create_timer(0.18).timeout
                    if map_view != null and map_focus == "battle":
                        # Capture aid: centre the camera on the live battle at a
                        # readable zoom so both battle lines are visible.
                        var blist: Array = sim_data.get("battles", [])
                        if blist.size() > 0 and blist[0] is Dictionary:
                            var bx := float(blist[0].get("x", 0)) + 0.5
                            var by := float(blist[0].get("y", 0)) + 0.5
                            map_view.cam_iso = Vector2((bx - by) * 64.0, (bx + by + 1.0) * 32.0)
                            map_view.cam_iso.y -= 44.0
                            map_view.zoom = 1.7
                            map_view.queue_redraw()
                elif map_wait > 0.0:
                    if map_view != null and sent_ok and map_focus == "mid":
                        # Capture aid (mid): poll the authoritative march progress
                        # and frame the column on the most open ground between
                        # city and camp (no mountain, trees, feature or name
                        # plate inside the column frame).
                        var best_score := -1
                        var best_m: Dictionary = {}
                        for _i in 80:
                            await get_tree().create_timer(0.08).timeout
                            await _city_sync_async()
                            var pick: Dictionary = {}
                            var pick_score := -1
                            var any_live_m := false
                            for m in map_view.live_marches:
                                if not m is Dictionary or str(m.get("state", "outbound")) != "outbound":
                                    continue
                                any_live_m = true
                                var recv_m := float(m.get("recv_at", map_view.elapsed))
                                var fprog_m := 1.0 if CaptureFreeze.enabled else clampf((map_view.elapsed - recv_m) / 0.75, 0.0, 1.0)
                                var prog_m := lerpf(float(m.get("prev", 0)), float(m.get("target", 0)), fprog_m) / 1000.0
                                if prog_m < 0.22 or prog_m > 0.88:
                                    continue
                                var fdm: Dictionary = m.get("from", {})
                                var tdm: Dictionary = m.get("to", {})
                                var pfm := Vector2(float(fdm.get("x", 0)) + 0.5, float(fdm.get("y", 0)) + 0.5).lerp(
                                    Vector2(float(tdm.get("x", 0)) + 0.5, float(tdm.get("y", 0)) + 0.5), clampf(prog_m, 0.0, 1.0))
                                var sc := _map_march_ground_score(pfm.x, pfm.y)
                                if sc > pick_score:
                                    pick_score = sc
                                    pick = m
                            if not pick.is_empty() and pick_score > best_score:
                                best_score = pick_score
                                # Snapshot: live_marches dictionaries are mutated in place
                                # by every sync, so a stored reference would drift to the
                                # arrival state before the frame is taken.
                                best_m = pick.duplicate(true)
                            if (best_score >= 28 and best_score >= pick_score) or (not any_live_m and not best_m.is_empty()):
                                break
                        if not best_m.is_empty():
                            _map_capture_frame_march(best_m, 1.02)
                            await get_tree().create_timer(0.2).timeout
                    else:
                        await get_tree().create_timer(map_wait).timeout
                        await _city_sync_async()
                        if map_view != null and sent_ok and map_focus == "city":
                            # Capture aid (city): poll the march until the whole
                            # departing column (commander at the head, ordered
                            # ranks behind) stands on open ground clear of the
                            # gate, mountain, trees and any name plate.
                            var cbest_score := -1
                            var cbest_m: Dictionary = {}
                            for _i in 80:
                                await get_tree().create_timer(0.08).timeout
                                await _city_sync_async()
                                var cpick: Dictionary = {}
                                var cpick_score := -1
                                var any_live_c := false
                                for m in map_view.live_marches:
                                    if not m is Dictionary or str(m.get("state", "outbound")) != "outbound":
                                        continue
                                    any_live_c = true
                                    var recv_c := float(m.get("recv_at", map_view.elapsed))
                                    var fprog_c := 1.0 if CaptureFreeze.enabled else clampf((map_view.elapsed - recv_c) / 0.75, 0.0, 1.0)
                                    var prog_c := lerpf(float(m.get("prev", 0)), float(m.get("target", 0)), fprog_c) / 1000.0
                                    if prog_c < 0.24 or prog_c > 0.86:
                                        continue
                                    var cfd: Dictionary = m.get("from", {})
                                    var ctd: Dictionary = m.get("to", {})
                                    var pfc := Vector2(float(cfd.get("x", 0)) + 0.5, float(cfd.get("y", 0)) + 0.5).lerp(
                                        Vector2(float(ctd.get("x", 0)) + 0.5, float(ctd.get("y", 0)) + 0.5), clampf(prog_c, 0.0, 1.0))
                                    var csc := _map_march_ground_score(pfc.x, pfc.y)
                                    if csc > cpick_score:
                                        cpick_score = csc
                                        cpick = m
                                if not cpick.is_empty() and cpick_score > cbest_score:
                                    cbest_score = cpick_score
                                    cbest_m = cpick.duplicate(true)
                                if (cbest_score >= 28 and cbest_score >= cpick_score) or (not any_live_c and not cbest_m.is_empty()):
                                    break
                            if cbest_m.is_empty():
                                for m in map_view.live_marches:
                                    if not m is Dictionary or str(m.get("state", "outbound")) != "outbound":
                                        continue
                                    cbest_m = m.duplicate(true)
                                    break
                            if not cbest_m.is_empty():
                                _map_capture_frame_march(cbest_m, 1.12)
                                await get_tree().create_timer(0.2).timeout
            if playtest_battle:
                var bok: bool = await _run_battle_live_playtest()
                print("BATTLE_LIVE_PLAYTEST_%s" % ("PASS" if bok else "FAIL"))
                get_tree().quit(0 if bok else 1)
                return
        if open_commanders_flag and _gate_token != "":
            open_commanders(0.0)
            await _render_roster_3d_wait()
            await _city_sync_async()
            if cmd_commander != "":
                _select_commander(cmd_commander)
            if cmd_action != "":
                for action in cmd_action.split(","):
                    await _run_cmd_cli_action(action)
            if cmd_wait > 0.0:
                await get_tree().create_timer(cmd_wait).timeout
                await _city_sync_async()
                await get_tree().create_timer(0.25).timeout
            if playtest_commanders:
                var cok: bool = await _run_commander_live_playtest()
                print("COMMANDER_LIVE_PLAYTEST_%s" % ("PASS" if cok else "FAIL"))
                get_tree().quit(0 if cok else 1)
                return
        if open_alliance_flag and _gate_token != "":
            open_alliance(0.0)
            await _city_sync_async()
            if ally_demo:
                await _run_ally_cli_action("kingdom_msg")
                await _run_ally_cli_action("join")
                await _run_ally_cli_action("alliance_msg")
                await _run_ally_cli_action("donate")
                await _run_ally_cli_action("tech")
                await _run_ally_cli_action("help")
                await _run_ally_cli_action("flag")
                ally_channel = "alliance"
                _refresh_alliance_ui(true)
            if ally_wait > 0.0:
                await get_tree().create_timer(ally_wait).timeout
                await _city_sync_async()
            if ally_playtest:
                var aok: bool = await _run_alliance_live_playtest()
                print("ALLIANCE_LIVE_PLAYTEST_%s" % ("PASS" if aok else "FAIL"))
                get_tree().quit(0 if aok else 1)
                return
    if playtest_parity and _gate_token != "":
        var pok: bool = await _run_parity_live_playtest()
        print("PARITY_LIVE_PLAYTEST_%s" % ("PASS" if pok else "FAIL"))
        get_tree().quit(0 if pok else 1)
        return
    if playtest_slice and _gate_token != "":
        open_city(0.0)
        await _city_sync_async()
        var sok: bool = await _run_slice_live_playtest()
        print("SLICE_PLAYTEST_%s" % ("PASS" if sok else "FAIL"))
        get_tree().quit(0 if sok else 1)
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
    if turntable_dir != "":
        await _run_turntable_capture(turntable_dir, turntable_frames)
        return
    if shot_path != "":
        await _capture_screenshot(shot_path)
    elif perf_path != "":
        await _run_perf_report(perf_path)
    elif open_gate_flag and gate_user != "":
        get_tree().quit(0)


func _load_sim_data() -> Dictionary:
    var sim_raw := FileAccess.get_file_as_string("res://data/sim_demo.json")
    var parsed = JSON.parse_string(sim_raw) if sim_raw != "" else null
    return parsed if parsed is Dictionary else {}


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
    for i in perf_samples:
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
    for i in motion_warmup:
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


func _run_turntable_capture(dir: String, frame_count: int) -> void:
    # Real orbit-camera frames around the 3D scene to prove geometry/depth/shadows.
    DirAccess.make_dir_recursive_absolute(dir)
    for i in motion_warmup:
        await get_tree().process_frame
    var stage = null
    var mode := "city"
    if city_overlay != null and city_overlay.visible and city_view != null and city_view.stage3d != null:
        stage = city_view.stage3d
        mode = "city"
    elif commanders_overlay != null and commanders_overlay.visible and cmd_stage3d != null:
        stage = cmd_stage3d
        mode = "commander"
    elif map_view != null and map_view.stage3d != null:
        stage = map_view.stage3d
        mode = "map"
    if stage == null:
        push_error("turntable: no 3D stage active")
        get_tree().quit(1)
        return
    await RenderingServer.frame_post_draw
    var stats: Dictionary = stage.count_stats()
    print("TURNTABLE_STATS mode=%s meshes=%d triangles=%d materials=%d" % [mode, int(stats["meshes"]), int(stats["triangles"]), stage.materials.size()])
    # Pause the per-frame view camera sync so the orbit camera sticks.
    turntable_active = true
    var city_was_processing := city_view != null and city_view.is_processing()
    var map_was_processing := map_view != null and map_view.is_processing()
    if mode == "city" and city_view != null:
        city_view.set_process(false)
    elif mode == "map" and map_view != null:
        map_view.set_process(false)
    for i in frame_count:
        var az := float(i) * 360.0 / float(frame_count)
        if mode == "city":
            stage.orbit_camera(Vector3(5.6, 1.35, 5.6), az + 45.0, 28.0, 48.0, 11.0)
        elif mode == "commander":
            _update_cmd_stage_camera(0.0, true, az)
        else:
            var cx := float(map_view.city_x) + 0.5
            var cy := float(map_view.city_y) + 0.5
            stage.orbit_camera(Vector3(cx, 0.6, cy), az + 45.0, 30.0, 46.0, 9.6)
        for _w in 2:
            await get_tree().process_frame
        await RenderingServer.frame_post_draw
        var image := get_viewport().get_texture().get_image()
        var target := dir.path_join("frame_%02d.png" % i)
        var err := image.save_png(target)
        if err != OK:
            push_error("turntable frame save failed: %s (%d)" % [target, err])
            get_tree().quit(1)
            return
    if mode == "city" and city_view != null and city_was_processing:
        city_view.set_process(true)
    elif mode == "map" and map_view != null and map_was_processing:
        map_view.set_process(true)
    turntable_active = false
    print("TURNTABLE_FRAMES_SAVED %s count=%d mode=%s" % [dir, frame_count, mode])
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


func _texture_style(path: String, margin: int, pad_h: int, pad_v: int) -> StyleBoxTexture:
    var sb := StyleBoxTexture.new()
    if ResourceLoader.exists(path):
        sb.texture = load(path)
    sb.texture_margin_left = margin
    sb.texture_margin_right = margin
    sb.texture_margin_top = margin
    sb.texture_margin_bottom = margin
    sb.content_margin_left = pad_h
    sb.content_margin_right = pad_h
    sb.content_margin_top = pad_v
    sb.content_margin_bottom = pad_v
    return sb


func _tex(path: String) -> Texture2D:
    if ResourceLoader.exists(path):
        return load(path)
    return null


func _khiyar_tex(name: String, fallback_path: String = "") -> Texture2D:
    if _khiyar_mode:
        var kt := KhiyarAssets.texture(name, KhiyarAssets.weak_for_tier(quality_tier))
        if kt != null:
            return kt
    if fallback_path != "" and ResourceLoader.exists(fallback_path):
        return load(fallback_path)
    return null


func _khiyar_icon(name: String, px: float) -> TextureRect:
    # Delivered Khiyar skill/equipment icon as a small texture rect (null when
    # the pack is absent so the text-only fallback still renders).
    if not _khiyar_mode:
        return null
    var tex := KhiyarAssets.icon_texture(name, KhiyarAssets.weak_for_tier(quality_tier))
    if tex == null:
        return null
    var tr := TextureRect.new()
    tr.texture = tex
    tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    tr.custom_minimum_size = Vector2(px, px)
    tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return tr


func _khiyar_region_style(sprite: String, cl: float, cr: float, ct: float, cb: float, ml: int, mr: int, mt: int, mb: int, pad_h: int, pad_v: int) -> StyleBoxTexture:
    # Pass 13: 9-slice StyleBoxTexture built from a cropped region of a Khiyar
    # atlas sprite (used for the delivered menu_button_simple).
    if not _khiyar_mode:
        return null
    var weak := KhiyarAssets.weak_for_tier(quality_tier)
    if not KhiyarAssets.has_atlas_sprite(sprite, weak):
        return null
    var reg := KhiyarAssets.region_exact(sprite, weak)
    if reg.size.x <= 0.0 or reg.size.y <= 0.0:
        return null
    var src := Rect2(reg.position.x + reg.size.x * cl, reg.position.y + reg.size.y * ct,
        reg.size.x * (cr - cl), reg.size.y * (cb - ct))
    var sb := StyleBoxTexture.new()
    sb.texture = KhiyarAssets.atlas_tex(weak)
    sb.region_rect = src
    sb.texture_margin_left = ml
    sb.texture_margin_right = mr
    sb.texture_margin_top = mt
    sb.texture_margin_bottom = mb
    sb.content_margin_left = pad_h
    sb.content_margin_right = pad_h
    sb.content_margin_top = pad_v
    sb.content_margin_bottom = pad_v
    sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
    sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
    return sb


func _make_ally_panel(bright: bool, sprite: String, cl: float, cr: float, alpha: float) -> PanelContainer:
    # Pass 13: alliance panels get Khiyar's bright delivered plate painted
    # behind their content (see BrightPanel._draw).
    if bright:
        var bp := BrightPanel.new()
        bp.sprite = sprite
        bp.weak = KhiyarAssets.weak_for_tier(quality_tier)
        bp.crop_l = cl
        bp.crop_r = cr
        bp.art_tint = Color(1.0, 0.97, 0.90, alpha)
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.09, 0.075, 0.045, 0.70)
        sb.border_color = _color("gold_500")
        sb.set_border_width_all(2)
        sb.set_corner_radius_all(8)
        sb.shadow_color = Color(0, 0, 0, 0.55)
        sb.shadow_size = 12
        sb.content_margin_left = 16
        sb.content_margin_right = 16
        sb.content_margin_top = 18
        sb.content_margin_bottom = 14
        bp.add_theme_stylebox_override("panel", sb)
        return bp
    var p := PanelContainer.new()
    p.add_theme_stylebox_override("panel", _map_hud_style())
    return p



# ---------------------------------------------------------------------------
# Pass 14 (AGENT-SIGNAL v17): Rise-of-Kingdoms-exact HUD widgets shared by the
# city HUD and the world map HUD — circular portrait, equal resource chips
# (icon + value + green plus), round icon buttons with red notification gems,
# framed minimap, chat bar and the big round city/map toggle. Built from
# Khiyar's delivered art only; atlas-packed pieces batch into one GPU draw.
# ---------------------------------------------------------------------------
var _hud_circle_shader: Shader = null

func _hud_circle_shader_get() -> Shader:
    if _hud_circle_shader == null:
        var sh := Shader.new()
        sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec2 d = UV - vec2(0.5);\n\tfloat r = length(d);\n\tvec4 c = texture(TEXTURE, UV);\n\tCOLOR = vec4(c.rgb * COLOR.rgb, c.a * COLOR.a * smoothstep(0.505, 0.47, r));\n}\n"
        _hud_circle_shader = sh
    return _hud_circle_shader


class HudRoundArt extends Control:
    ## Pass 14: drawn round HUD button face — dark disc, gold ring and the
    ## delivered Khiyar icon from the shared atlas (one canvas item, batched).
    var icon_sprite: String = ""
    var weak: bool = true
    var t_ms: float = 0.0
    var dot: bool = false
    var ring_col: Color = Color(0.88, 0.70, 0.36, 0.98)
    var hover_lift: float = 0.0

    func _draw() -> void:
        var w := size.x
        var h := size.y
        if w <= 2.0 or h <= 2.0:
            return
        var c := Vector2(w * 0.5, h * 0.5)
        var rad := minf(w, h) * 0.5
        draw_circle(c, rad, Color(0.065, 0.055, 0.045, 0.92))
        draw_circle(c - Vector2(0.0, rad * 0.08), rad * 0.82, Color(0.16, 0.12, 0.08, 0.72))
        var glow := 0.5 + 0.5 * sin(t_ms * 1.9)
        draw_arc(c, rad - 1.6, 0.0, TAU, 40, Color(ring_col.r, minf(1.0, ring_col.g + glow * 0.08), ring_col.b, 1.0), maxf(2.0, rad * 0.11))
        draw_arc(c, rad - 3.8, 0.0, TAU, 40, Color(0.18, 0.11, 0.04, 0.9), 1.2)
        var tex := KhiyarAssets.atlas_tex(weak)
        if tex != null and icon_sprite != "" and KhiyarAssets.has_atlas_sprite(icon_sprite, weak):
            var reg := KhiyarAssets.region_exact(icon_sprite, weak)
            if reg.size.x > 0.0 and reg.size.y > 0.0:
                var iw := rad * 1.06 * (1.0 + hover_lift * 0.06)
                var ih := iw * (reg.size.y / reg.size.x)
                if ih > rad * 1.10:
                    ih = rad * 1.10
                    iw = ih * (reg.size.x / reg.size.y)
                draw_texture_rect_region(tex, Rect2(c.x - iw * 0.5, c.y - ih * 0.5, iw, ih), reg, Color(1.05, 1.0, 0.94, 1.0))
        elif icon_sprite != "":
            var itx := KhiyarAssets.texture(icon_sprite, weak)
            if itx != null:
                var s2 := rad * 1.0
                var aspect := float(itx.get_width()) / maxf(1.0, float(itx.get_height()))
                var iw2 := s2 * minf(1.0, aspect)
                var ih2 := iw2 / maxf(0.01, aspect)
                draw_texture_rect(itx, Rect2(c.x - iw2 * 0.5, c.y - ih2 * 0.5, iw2, ih2), false, Color(1.05, 1.0, 0.94, 1.0))


class HudBigButton extends Button:
    ## Pass 14: big round city / map toggle (120px at 1080p -> 82px at 720p)
    ## with the delivered icon art and a caption plate under it.
    var icon_sprite: String = ""
    var caption: String = ""
    var weak: bool = true
    var t_ms: float = 0.0
    var dot: bool = false
    var font: Font = null

    func _draw() -> void:
        var w := size.x
        var h := size.y
        if w <= 4.0 or h <= 4.0:
            return
        var c := Vector2(w * 0.5, h * 0.5)
        var rad := minf(w, h) * 0.5
        var glow := 0.5 + 0.5 * sin(t_ms * 1.6)
        draw_circle(c, rad, Color(0.07, 0.06, 0.05, 0.94))
        draw_circle(c, rad * 0.86, Color(0.14, 0.13, 0.16, 0.86))
        draw_arc(c, rad - 2.2, 0.0, TAU, 48, Color(0.96, 0.78 + glow * 0.10, 0.40, 1.0), maxf(2.6, rad * 0.085))
        draw_arc(c, rad - 5.2, 0.0, TAU, 48, Color(0.22, 0.14, 0.05, 0.92), 1.6)
        var tex := KhiyarAssets.atlas_tex(weak)
        if tex != null and icon_sprite != "" and KhiyarAssets.has_atlas_sprite(icon_sprite, weak):
            var reg := KhiyarAssets.region_exact(icon_sprite, weak)
            if reg.size.x > 0.0 and reg.size.y > 0.0:
                var iw := rad * 1.42
                var ih := iw * (reg.size.y / reg.size.x)
                if ih > rad * 1.36:
                    ih = rad * 1.36
                    iw = ih * (reg.size.x / reg.size.y)
                draw_texture_rect_region(tex, Rect2(c.x - iw * 0.5, c.y - ih * 0.5 - rad * 0.10, iw, ih), reg, Color(1.06, 1.0, 0.94, 1.0))
        elif icon_sprite != "":
            var itx := KhiyarAssets.texture(icon_sprite, weak)
            if itx != null:
                var iw2 := rad * 1.15
                var aspect := float(itx.get_width()) / maxf(1.0, float(itx.get_height()))
                var ih2 := iw2 / maxf(0.01, aspect)
                draw_texture_rect(itx, Rect2(c.x - iw2 * 0.5, c.y - ih2 * 0.5 - rad * 0.10, iw2, ih2), false, Color(1.06, 1.0, 0.94, 1.0))
        if caption != "" and font != null:
            var fsz := int(clampf(rad * 0.30, 11.0, 15.0))
            var tw := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz).x
            var ly := c.y + rad * 0.72
            draw_rect(Rect2(c.x - tw * 0.5 - 8.0, ly - fsz - 1.0, tw + 16.0, fsz + 6.0), Color(0.03, 0.025, 0.02, 0.78), true)
            draw_string(font, Vector2(c.x - tw * 0.5, ly), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(1.0, 0.93, 0.72, 1.0))
        if dot:
            var dx := c.x + rad * 0.66
            var dy := c.y - rad * 0.70
            draw_circle(Vector2(dx, dy), rad * 0.16, Color(0.86, 0.16, 0.12, 1.0))
            draw_arc(Vector2(dx, dy), rad * 0.16, 0.0, TAU, 16, Color(1.0, 0.62, 0.48, 0.9), 1.2)


class HudPortraitArt extends Control:
    ## Pass 14: circular governor portrait; the delivered `avatar_frame` ring is
    ## drawn over a shader-cropped face, with the red notification gem.
    var face: TextureRect = null
    var weak: bool = true
    var dot: bool = false
    var t_ms: float = 0.0

    func _draw() -> void:
        var w := size.x
        var h := size.y
        if w <= 2.0 or h <= 2.0:
            return
        var tex := KhiyarAssets.atlas_tex(weak)
        var glow := 0.5 + 0.5 * sin(t_ms * 1.6)
        if tex != null and KhiyarAssets.has_atlas_sprite("avatar_frame", weak):
            var reg := KhiyarAssets.region_exact("avatar_frame", weak)
            if reg.size.x > 0.0 and reg.size.y > 0.0:
                # avatar_frame carries a small badge on the left and the big
                # crown ring on the right 76.6% of its sheet.
                var reg2 := Rect2(reg.position.x + reg.size.x * 0.234, reg.position.y, reg.size.x * 0.766, reg.size.y)
                var rh := w * (reg2.size.y / reg2.size.x)
                draw_texture_rect_region(tex, Rect2(0.0, h * 0.5 - rh * 0.5, w, rh), reg2, Color(1.0 + glow * 0.06, 1.0, 1.0 - glow * 0.04, 1.0))
            return
        draw_arc(Vector2(w * 0.5, h * 0.5), w * 0.48, 0.0, TAU, 40, Color(0.95, 0.78 + glow * 0.10, 0.36, 1.0), maxf(2.6, w * 0.05))


func _hud_dot(sz: float, at: Vector2 = Vector2(-4, -3)) -> TextureRect:
    var d := TextureRect.new()
    d.texture = KhiyarAssets.icon_texture("notification_badge", KhiyarAssets.weak_for_tier(quality_tier)) if _khiyar_mode else _tex("res://assets/theme/ember.svg")
    d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    d.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    d.custom_minimum_size = Vector2(sz, sz)
    d.size = Vector2(sz, sz)
    d.position = at
    d.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return d


func _hud_portrait(px: float, dot: bool = true) -> HudPortraitArt:
    var art := HudPortraitArt.new()
    art.custom_minimum_size = Vector2(px, px)
    art.size = Vector2(px, px)
    art.weak = KhiyarAssets.weak_for_tier(quality_tier)
    art.dot = dot
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var face := TextureRect.new()
    var inset := px * 0.165
    face.position = Vector2(inset, inset)
    face.size = Vector2(px - inset * 2.0, px - inset * 2.0)
    face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    face.texture = _khiyar_tex("commander_1", "res://assets/theme/avatar_frame.png")
    face.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var mat := ShaderMaterial.new()
    mat.shader = _hud_circle_shader_get()
    face.material = mat
    art.add_child(face)
    art.face = face
    if dot:
        art.add_child(_hud_dot(maxf(11.0, px * 0.17), Vector2(px * 0.68, px * 0.62)))
    hud_anim_art.append(art)
    return art


class HudPaint extends Control:
    ## Pass 14 (draw-budget pass): ONE canvas item paints a whole RoK HUD in a
    ## handful of batched draw calls. Disc/ring chrome uses two runtime white
    ## masks (same procedural shapes the pass-14 widgets drew with draw_circle /
    ## draw_arc) so every fill, ring, sprite and text run stays batched:
    ##   rect fills -> disc mask -> ring mask -> faces -> atlas -> overlays -> text
    ## Hidden Labels stay in the tree (tests/locale plumbing read them) and are
    ## read live at draw time, so the refresh code is unchanged.
    static var _disc_tex: Texture2D = null
    static var _ring_tex: Texture2D = null
    var weak: bool = true
    var font: Font = null
    var rtl: bool = false
    var t_ms: float = 0.0
    var fills: Array = []      # ["rect", Rect2, Color] | ["circle", Vector2, float, Color]
    var texs: Array = []       # [Texture2D, Rect2, Color]
    var sprs: Array = []       # [sprite, Rect2, Color, Rect2 crop]  crop.x < 0 => full
    var bars: Array = []       # [Rect2, frac]
    var overs: Array = []      # ["rect", Rect2, Color] | ["border", Rect2, Color, w] | ["circle", Vector2, float, Color] | ["arc", Vector2, float, Color, w]
    var texts: Array = []      # [Label_or_String, Rect2, fsize, Color, align, baseline(bool), force_ltr(bool)]
    var rounds: Array = []     # ["round", Rect2, icon, dot, symbol]
    var bigs: Array = []       # ["big", Rect2, icon, caption_id, dot]
    var minimaps: Array = []   # [Rect2, bool painted]
    var portraits: Array = []  # [Rect2, bool dot, Texture2D face]
    var captions: Dictionary = {}
    var _tsorted: Array = []
    static var _fit_cache: Dictionary = {}
    var _tcount: int = -1

    static func _mask_tex(is_ring: bool) -> Texture2D:
        var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
        for y in 64:
            for x in 64:
                var dx := (float(x) + 0.5) / 32.0 - 1.0
                var dy := (float(y) + 0.5) / 32.0 - 1.0
                var r := sqrt(dx * dx + dy * dy)
                var a := clampf((0.97 - r) / 0.06, 0.0, 1.0) if not is_ring else clampf(minf((0.97 - r) / 0.05, (r - 0.80) / 0.05), 0.0, 1.0)
                img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
        return ImageTexture.create_from_image(img)

    func _disc() -> Texture2D:
        if _disc_tex == null:
            _disc_tex = _mask_tex(false)
        return _disc_tex

    func _ring() -> Texture2D:
        if _ring_tex == null:
            _ring_tex = _mask_tex(true)
        return _ring_tex

    func _mrect(r: Rect2) -> Rect2:
        return Rect2(size.x - r.position.x - r.size.x, r.position.y, r.size.x, r.size.y) if rtl else r

    func _mp(p: Vector2) -> Vector2:
        return Vector2(size.x - p.x, p.y) if rtl else p

    func _disc_at(c: Vector2, r: float, col: Color) -> void:
        draw_texture_rect(_disc(), Rect2(c.x - r, c.y - r, r * 2.0, r * 2.0), false, col)

    func _ring_at(c: Vector2, r: float, col: Color) -> void:
        draw_texture_rect(_ring(), Rect2(c.x - r, c.y - r, r * 2.0, r * 2.0), false, col)

    func _fit_text(s: String, max_w: float, fsz: int) -> String:
        # Pass 15: every string must sit fully inside its plate — clip with an
        # ellipsis instead of hard-cutting glyphs (draw_string width clip).
        if max_w <= 4.0 or font == null:
            return s
        var ck := "%d|%d|%d" % [s.hash(), int(max_w), fsz]
        if _fit_cache.has(ck):
            return str(_fit_cache[ck])
        var out := s
        if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x > max_w:
            var ell := "\u2026"
            var lo := 0
            var hi := s.length()
            while lo < hi:
                var mid := (lo + hi + 1) / 2
                if font.get_string_size(s.substr(0, mid).strip_edges() + ell, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x <= max_w:
                    lo = mid
                else:
                    hi = mid - 1
            out = s.substr(0, lo).strip_edges() + ell
        if _fit_cache.size() > 512:
            _fit_cache.clear()
        _fit_cache[ck] = out
        return out

    func _border(r: Rect2, col: Color, w: float) -> void:
        draw_rect(Rect2(r.position.x, r.position.y, r.size.x, w), col, true)
        draw_rect(Rect2(r.position.x, r.position.y + r.size.y - w, r.size.x, w), col, true)
        draw_rect(Rect2(r.position.x, r.position.y + w, w, r.size.y - w * 2.0), col, true)
        draw_rect(Rect2(r.position.x + r.size.x - w, r.position.y + w, w, r.size.y - w * 2.0), col, true)

    func _draw() -> void:
        var atlas := KhiyarAssets.atlas_tex(weak)
        var pulse := 0.5 + 0.5 * sin(t_ms * 1.8)
        # ---- 1) untextured rect fills (1 batch) ----
        for f in fills:
            if f[0] == "rect":
                draw_rect(_mrect(f[1]), f[2], true)
        for mm in minimaps:
            draw_rect(_mrect(mm[0]), Color(0.05, 0.045, 0.04, 0.92), true)
        # ---- 2) disc mask quads (1 batch) ----
        for f in fills:
            if f[0] == "circle":
                _disc_at(_mp(f[1]), f[2], f[3])
        for rd in rounds:
            var r := _mrect(rd[1])
            var c := r.position + r.size * 0.5
            var rad := minf(r.size.x, r.size.y) * 0.5
            _disc_at(c, rad, Color(0.065, 0.055, 0.045, 0.92))
            _disc_at(c - Vector2(0.0, rad * 0.08), rad * 0.82, Color(0.16, 0.12, 0.08, 0.72))
        for bg in bigs:
            var r2 := _mrect(bg[1])
            var c2 := r2.position + r2.size * 0.5
            var rad2 := minf(r2.size.x, r2.size.y) * 0.5
            _disc_at(c2, rad2, Color(0.07, 0.06, 0.05, 0.94))
            _disc_at(c2, rad2 * 0.86, Color(0.14, 0.13, 0.16, 0.86))
        for pr in portraits:
            var prr := _mrect(pr[0])
            _disc_at(prr.position + prr.size * 0.5, minf(prr.size.x, prr.size.y) * 0.5, Color(0.04, 0.045, 0.06, 1.0))
        for o in overs:
            if o[0] == "circle":
                _disc_at(_mp(o[1]), o[2], o[3])
        # ---- 3) ring mask quads (1 batch) ----
        for rd in rounds:
            var r5 := _mrect(rd[1])
            var c5 := r5.position + r5.size * 0.5
            var rad5 := minf(r5.size.x, r5.size.y) * 0.5
            _ring_at(c5, rad5, Color(0.88, minf(1.0, 0.70 + pulse * 0.08), 0.36, 1.0))
            _ring_at(c5, rad5 * 0.88, Color(0.30, 0.18, 0.06, 0.85))
        for bg in bigs:
            var r6 := _mrect(bg[1])
            var c6 := r6.position + r6.size * 0.5
            var rad6 := minf(r6.size.x, r6.size.y) * 0.5
            _ring_at(c6, rad6, Color(0.96, minf(1.0, 0.78 + pulse * 0.10), 0.40, 1.0))
            _ring_at(c6, rad6 * 0.90, Color(0.34, 0.22, 0.08, 0.90))
        for pr in portraits:
            var prr4 := _mrect(pr[0])
            _ring_at(prr4.position + prr4.size * 0.5, minf(prr4.size.x, prr4.size.y) * 0.5, Color(0.92, minf(1.0, 0.72 + pulse * 0.08), 0.38, 0.95))
        for o in overs:
            if o[0] == "arc":
                _ring_at(_mp(o[1]), o[2], o[3])
        # ---- 4) face textures ----
        for t in texs:
            draw_texture_rect_region(t[0], _mrect(t[1]), Rect2(Vector2.ZERO, t[0].get_size()), t[2])
        for pr in portraits:
            var prr2 := _mrect(pr[0])
            var pc2 := prr2.position + prr2.size * 0.5
            var side := minf(prr2.size.x, prr2.size.y) * 0.66
            if pr[2] != null:
                draw_texture_rect_region(pr[2], Rect2(pc2.x - side * 0.5, pc2.y - side * 0.5, side, side), Rect2(Vector2.ZERO, pr[2].get_size()), Color(1.02, 1.0, 0.98, 1.0))
        # ---- 5) Khiyar atlas sprites (1 batch) ----
        if atlas != null:
            for s in sprs:
                var reg := KhiyarAssets.region_exact(str(s[0]), weak)
                if reg.size.x <= 0.0 or reg.size.y <= 0.0:
                    continue
                var crop: Rect2 = s[3]
                var src := reg
                if crop.size.x > 0.0:
                    src = Rect2(reg.position.x + reg.size.x * crop.position.x, reg.position.y + reg.size.y * crop.position.y, reg.size.x * crop.size.x, reg.size.y * crop.size.y)
                var rr := _mrect(s[1])
                draw_texture_rect_region(atlas, Rect2(rr.position.x, rr.position.y, rr.size.x, rr.size.y), src, s[2])
            for rd in rounds:
                if str(rd[2]) == "":
                    continue
                var reg2 := KhiyarAssets.region_exact(str(rd[2]), weak)
                if reg2.size.x <= 0.0 or reg2.size.y <= 0.0:
                    continue
                var r3 := _mrect(rd[1])
                var rad3 := minf(r3.size.x, r3.size.y) * 0.5
                var iw := rad3 * 1.06
                var ih := iw * (reg2.size.y / reg2.size.x)
                if ih > rad3 * 1.10:
                    ih = rad3 * 1.10
                    iw = ih * (reg2.size.x / reg2.size.y)
                var ic := r3.position + r3.size * 0.5
                draw_texture_rect_region(atlas, Rect2(ic.x - iw * 0.5, ic.y - ih * 0.5, iw, ih), reg2, Color(1.05, 1.0, 0.94, 1.0))
            for bg in bigs:
                var reg3 := KhiyarAssets.region_exact(str(bg[2]), weak)
                if reg3.size.x <= 0.0 or reg3.size.y <= 0.0:
                    continue
                var r4 := _mrect(bg[1])
                var rad4 := minf(r4.size.x, r4.size.y) * 0.5
                var iw2 := rad4 * 1.42
                var ih2 := iw2 * (reg3.size.y / reg3.size.x)
                if ih2 > rad4 * 1.36:
                    ih2 = rad4 * 1.36
                    iw2 = ih2 * (reg3.size.x / reg3.size.y)
                var ic2 := r4.position + r4.size * 0.5
                draw_texture_rect_region(atlas, Rect2(ic2.x - iw2 * 0.5, ic2.y - ih2 * 0.5 - rad4 * 0.10, iw2, ih2), reg3, Color(1.06, 1.0, 0.94, 1.0))
            for mm in minimaps:
                if not bool(mm[1]):
                    continue
                var mreg := KhiyarAssets.region_exact("minimap_painted", weak)
                if mreg.size.x > 0.0 and mreg.size.y > 0.0:
                    var mr := _mrect(mm[0])
                    draw_texture_rect_region(atlas, Rect2(mr.position.x + 4.0, mr.position.y + 4.0, mr.size.x - 8.0, mr.size.y - 8.0), mreg, Color(0.98 + pulse * 0.04, 0.97 + pulse * 0.03, 0.94, 1.0))
            for pr in portraits:
                var areg := KhiyarAssets.region_exact("avatar_frame", weak)
                if areg.size.x > 0.0 and areg.size.y > 0.0:
                    var prr3 := _mrect(pr[0])
                    var reg2b := Rect2(areg.position.x + areg.size.x * 0.234, areg.position.y, areg.size.x * 0.766, areg.size.y)
                    var rh := prr3.size.x * (reg2b.size.y / reg2b.size.x)
                    draw_texture_rect_region(atlas, Rect2(prr3.position.x, prr3.position.y + prr3.size.y * 0.5 - rh * 0.5, prr3.size.x, rh), reg2b, Color(1.0 + pulse * 0.06, 1.0, 1.0 - pulse * 0.04, 1.0))
            for bar in bars:
                var breg := KhiyarAssets.region_exact("progress_bar_thin", weak)
                if breg.size.x > 0.0 and breg.size.y > 0.0:
                    var br: Rect2 = bar[0]
                    var bh := minf(br.size.y, br.size.x * 69.0 / 440.0)
                    var bw := minf(br.size.x, bh * 440.0 / 69.0)
                    var bx := br.position.x + (br.size.x - bw) * 0.5
                    var by := br.position.y + (br.size.y - bh) * 0.5
                    if float(bar[1]) <= 0.004:
                        draw_texture_rect_region(atlas, Rect2(bx, by, bw, bh), breg, Color(0.62, 0.58, 0.52, 1.0))
                    else:
                        draw_texture_rect_region(atlas, Rect2(bx, by, bw, bh), breg, Color(1, 1, 1, 1))
        # ---- 6) untextured rect overlays (1 batch) ----
        for o in overs:
            if o[0] == "rect":
                draw_rect(_mrect(o[1]), o[2], true)
            elif o[0] == "border":
                var ob := _mrect(o[1])
                var ow := float(o[3])
                _border(ob, o[2], ow)
        for bg in bigs:
            var r8 := _mrect(bg[1])
            var c8 := r8.position + r8.size * 0.5
            var rad8 := minf(r8.size.x, r8.size.y) * 0.5
            var cap := str(captions.get(str(bg[3]), ""))
            if cap != "" and font != null:
                var fsz := int(clampf(rad8 * 0.30, 11.0, 15.0))
                var tw := font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
                var ly := c8.y + rad8 * 0.56
                draw_rect(Rect2(c8.x - tw * 0.5 - 7.0, ly - fsz - 1.0, tw + 14.0, fsz + 5.0), Color(0.03, 0.025, 0.02, 0.80), true)
        for mm in minimaps:
            var mr2 := _mrect(mm[0])
            _border(Rect2(mr2.position.x + 1.0, mr2.position.y + 1.0, mr2.size.x - 2.0, mr2.size.y - 2.0), Color(0.92, minf(1.0, 0.74 + pulse * 0.08), 0.38, 1.0), 2.4)
        for bar in bars:
            var xf2 := clampf(float(bar[1]), 0.0, 1.0)
            if xf2 > 0.004 and xf2 < 0.995:
                var br2: Rect2 = bar[0]
                var bh2 := minf(br2.size.y, br2.size.x * 69.0 / 440.0)
                var bw2 := minf(br2.size.x, bh2 * 440.0 / 69.0)
                var bx2 := br2.position.x + (br2.size.x - bw2) * 0.5
                var by2 := br2.position.y + (br2.size.y - bh2) * 0.5
                var ix0 := bx2 + bw2 * 0.012
                var ix1 := bx2 + bw2 * 0.862
                var cut := ix0 + (ix1 - ix0) * xf2
                draw_rect(Rect2(cut, by2 + bh2 * 0.16, ix1 - cut, bh2 * 0.66), Color(0.035, 0.04, 0.05, 0.84), true)
        # ---- 7) dots & minimap ping (disc batch, then ring batch) ----
        for rd in rounds:
            if bool(rd[3]):
                var r9 := _mrect(rd[1])
                var c9 := r9.position + r9.size * 0.5
                var rad9 := minf(r9.size.x, r9.size.y) * 0.5
                _disc_at(Vector2(c9.x + rad9 * 0.68, c9.y - rad9 * 0.68), maxf(3.2, rad9 * 0.26), Color(0.86, 0.16, 0.12, 1.0))
        for bg in bigs:
            if bool(bg[4]):
                var rb := _mrect(bg[1])
                var cb := rb.position + rb.size * 0.5
                var radb := minf(rb.size.x, rb.size.y) * 0.5
                _disc_at(Vector2(cb.x + radb * 0.66, cb.y - radb * 0.70), radb * 0.16, Color(0.86, 0.16, 0.12, 1.0))
        for mm in minimaps:
            var mr3 := _mrect(mm[0])
            var px := mr3.position.x + 14.0 + fposmod(t_ms * 5.0, maxf(1.0, mr3.size.x - 28.0))
            var py := mr3.position.y + mr3.size.y * 0.5 + sin(t_ms * 0.9) * mr3.size.y * 0.18
            _disc_at(Vector2(px, py), 2.4, Color(1.0, 0.36, 0.26, 0.95))
        for pr in portraits:
            if bool(pr[1]):
                var prr5 := _mrect(pr[0])
                var pc5 := prr5.position + prr5.size * 0.5
                var prad5 := minf(prr5.size.x, prr5.size.y) * 0.5
                _disc_at(Vector2(pc5.x + prad5 * 0.66, pc5.y - prad5 * 0.66), maxf(5.0, prad5 * 0.22), Color(0.86, 0.16, 0.12, 1.0))
        # ---- 8) text, grouped by font size (1 batch per size) ----
        if font != null:
            if _tcount != texts.size():
                _tcount = texts.size()
                _tsorted = []
                for i in texts.size():
                    _tsorted.append(i)
                _tsorted.sort_custom(func(a: int, b: int) -> bool: return int(texts[a][2]) < int(texts[b][2]))
            var rdir := TextServer.DIRECTION_RTL if rtl else TextServer.DIRECTION_LTR
            for idx in _tsorted:
                var t: Array = texts[idx]
                var src = t[0]
                var s := ""
                if src is Label:
                    s = (src as Label).text
                elif src is String:
                    s = str(captions.get(str(src), str(src))) if captions.has(str(src)) else str(src)
                else:
                    s = str(src)
                if s == "":
                    continue
                var fsz2 := int(t[2])
                var col: Color = t[3]
                var align := int(t[4])
                var force_ltr := t.size() > 6 and bool(t[6])
                var dir := TextServer.DIRECTION_LTR if force_ltr else rdir
                if rtl and not force_ltr:
                    # Mirrored RTL layout: start-aligned text reads from the
                    # right edge of its (already mirrored) rect.
                    if align == HORIZONTAL_ALIGNMENT_LEFT:
                        align = HORIZONTAL_ALIGNMENT_RIGHT
                    elif align == HORIZONTAL_ALIGNMENT_RIGHT:
                        align = HORIZONTAL_ALIGNMENT_LEFT
                if t.size() > 5 and bool(t[5]):
                    var trb := _mrect(t[1])
                    s = _fit_text(s, trb.size.x, fsz2)
                    draw_string(font, Vector2(trb.position.x, trb.position.y), s, align, trb.size.x, fsz2, col, TextServer.JUSTIFICATION_NONE, dir)
                else:
                    var tr := _mrect(t[1])
                    s = _fit_text(s, tr.size.x, fsz2)
                    var asc := font.get_ascent(fsz2)
                    var desc := font.get_descent(fsz2)
                    var by := tr.position.y + (tr.size.y + asc - desc) * 0.5
                    draw_string(font, Vector2(tr.position.x, by), s, align, tr.size.x, fsz2, col, TextServer.JUSTIFICATION_NONE, dir)
            for rd in rounds:
                var sym := str(rd[4])
                if sym == "":
                    continue
                var r10 := _mrect(rd[1])
                var c10 := r10.position + r10.size * 0.5
                var fsz3 := int(maxf(11.0, r10.size.y * 0.42))
                var asc3 := font.get_ascent(fsz3)
                var desc3 := font.get_descent(fsz3)
                draw_string(font, Vector2(r10.position.x, c10.y + (asc3 - desc3) * 0.5), sym, HORIZONTAL_ALIGNMENT_CENTER, r10.size.x, fsz3, Color(1.0, 0.94, 0.80, 1.0), TextServer.JUSTIFICATION_NONE, rdir)


func _hud_paint_new(overlay: Control, pname: String) -> HudPaint:
    var p := HudPaint.new()
    p.name = pname
    p.weak = KhiyarAssets.weak_for_tier(quality_tier)
    p.font = _font("fa_ui" if _is_rtl() else "en_ui")
    p.rtl = _is_rtl()
    p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.add_child(p)
    hud_anim_art.append(p)
    return p


func _hud_atlas_sprite(paint: HudPaint, sprite: String, rect: Rect2, tint: Color = Color(1, 1, 1, 1), crop: Rect2 = Rect2(-1, 0, 0, 0)) -> void:
    if paint == null:
        return
    if KhiyarAssets.has_atlas_sprite(sprite, paint.weak):
        paint.sprs.append([sprite, rect, tint, crop])
    else:
        var tx := KhiyarAssets.texture(sprite, paint.weak)
        if tx != null:
            paint.texs.append([tx, rect, tint])


func _hud_paint_text(paint: HudPaint, src, rect: Rect2, fsize: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, baseline: bool = false, force_ltr: bool = false) -> void:
    if paint == null:
        return
    paint.texts.append([src, rect, fsize, col, align, baseline, force_ltr])


func _hud_hit_button(parent: Control, at: Vector2, px: float, cb: Callable = Callable(), tooltip: String = "") -> Button:
    # Invisible click target (zero draw calls) for paint-drawn HUD buttons.
    var b := Button.new()
    b.focus_mode = Control.FOCUS_NONE
    b.custom_minimum_size = Vector2(px, px)
    b.size = Vector2(px, px)
    b.position = at
    b.flat = true
    var e := StyleBoxEmpty.new()
    for st in ["normal", "hover", "pressed", "focus", "disabled"]:
        b.add_theme_stylebox_override(st, e)
    b.tooltip_text = tooltip
    if cb.is_valid():
        b.pressed.connect(cb)
    parent.add_child(b)
    _wire_button_motion(b)
    return b


func _hud_round_button(paint: HudPaint, parent: Control, at: Vector2, icon_name: String, px: float, dot: bool = false, symbol: String = "", tooltip: String = "", cb: Callable = Callable()) -> Button:
    # Pass 14 (draw-budget pass): paint-drawn round HUD button + invisible hit target.
    if paint != null:
        paint.rounds.append(["round", Rect2(at.x, at.y, px, px), icon_name, dot, symbol])
    return _hud_hit_button(parent, at, px, cb, tooltip)


func _hud_big_button(paint: HudPaint, parent: Control, at: Vector2, px: float, icon_name: String, caption_id: String, dot: bool, cb: Callable = Callable()) -> Button:
    if paint != null:
        paint.bigs.append(["big", Rect2(at.x, at.y, px, px), icon_name, caption_id, dot])
        var rad := px * 0.5
        var fsz := int(clampf(rad * 0.30, 11.0, 15.0))
        paint.texts.append([caption_id, Rect2(at.x + rad - 90.0, at.y + rad + rad * 0.56, 180.0, float(fsz)), fsz, Color(1.0, 0.93, 0.72, 1.0), HORIZONTAL_ALIGNMENT_CENTER, true, false])
    return _hud_hit_button(parent, at, px, cb)


func _hud_res_chip(paint: HudPaint, at: Vector2, icon_name: String, value_label: Label, plus: bool, chip_w: float) -> void:
    if paint == null:
        return
    var r := Rect2(at.x, at.y, chip_w, 30.0)
    paint.fills.append(["rect", r, Color(0.035, 0.05, 0.075, 0.86)])
    paint.overs.append(["border", r, Color(0.80, 0.64, 0.32, 0.94), 1.0])
    if KhiyarAssets.has_atlas_sprite(icon_name, paint.weak):
        paint.sprs.append([icon_name, Rect2(at.x + 6.0, at.y + 4.5, 21.0, 21.0), Color(1, 1, 1, 1), Rect2(-1, 0, 0, 0)])
    else:
        var txi := _icon_tex(icon_name)
        if txi != null:
            paint.texs.append([txi, Rect2(at.x + 6.0, at.y + 4.5, 21.0, 21.0), Color(1, 1, 1, 1)])
    var val_w := chip_w - (52.0 if plus else 28.0)
    paint.texts.append([value_label, Rect2(at.x + 29.0, at.y + 2.0, val_w, 26.0), 15, Color(1.0, 0.96, 0.84, 1.0), HORIZONTAL_ALIGNMENT_CENTER, false, false])
    if plus:
        var pc := Vector2(at.x + chip_w - 17.0, at.y + 15.0)
        paint.fills.append(["circle", pc, 9.0, Color(0.20, 0.58, 0.22, 0.98)])
        paint.overs.append(["arc", pc, 8.4, Color(0.70, 0.95, 0.55, 0.95), 1.2])
        paint.texts.append(["+", Rect2(pc.x - 9.0, pc.y - 11.0, 18.0, 22.0), 14, Color(0.92, 1.0, 0.88, 1.0), HORIZONTAL_ALIGNMENT_CENTER, false, true])


func _hud_player_block(paint: HudPaint, px: float, power_text: String, name_text: String, vip_text: String, parent: Control, at: Vector2, bind: Dictionary) -> void:
    ## Paint-drawn top-left cluster: circular governor portrait + name / power / VIP.
    var name_l := Label.new()
    name_l.visible = false
    name_l.text = name_text
    parent.add_child(name_l)
    var power_l := Label.new()
    power_l.visible = false
    power_l.text = power_text
    parent.add_child(power_l)
    var vip_l := Label.new()
    vip_l.visible = false
    vip_l.text = vip_text
    parent.add_child(vip_l)
    bind["name"] = name_l
    bind["power"] = power_l
    bind["vip"] = vip_l
    if paint == null:
        return
    paint.fills.append(["rect", Rect2(at.x + px * 0.60, at.y + 2.0, 200.0, px - 4.0), Color(0.02, 0.025, 0.035, 0.46)])
    paint.portraits.append([Rect2(at.x, at.y, px, px), true, KhiyarAssets.texture("commander_1", KhiyarAssets.weak_for_tier(quality_tier))])
    var tx := at.x + px + 6.0
    _hud_paint_text(paint, name_l, Rect2(tx, at.y + 1.0, 190.0, 20.0), 15, Color(1.0, 0.95, 0.82, 1.0))
    _hud_atlas_sprite(paint, "skill_sword", Rect2(tx, at.y + px * 0.34 + 1.0, 17.0, 17.0))
    _hud_paint_text(paint, power_l, Rect2(tx + 21.0, at.y + px * 0.34, 168.0, 20.0), 17, _color("gold_400"))
    _hud_atlas_sprite(paint, "crown_glowing", Rect2(tx, at.y + px * 0.68 + 2.0, 18.0, 18.0))
    _hud_paint_text(paint, vip_l, Rect2(tx + 22.0, at.y + px * 0.68, 168.0, 18.0), 13, _color("turquoise_400"))


func _hud_minimap(paint: HudPaint, parent: Control, w: float, h: float, at: Vector2, coords_text: String, bind: Dictionary, painted: bool = true) -> Label:
    ## Paint-drawn framed minimap plate + coords chip; returns the hidden coords label.
    var coords := Label.new()
    coords.visible = false
    coords.text = coords_text
    parent.add_child(coords)
    bind["coords"] = coords
    if paint != null:
        paint.minimaps.append([Rect2(at.x, at.y, w, h), painted])
        var cr := Rect2(at.x + 6.0, at.y + h + 5.0, 112.0, 20.0)
        paint.fills.append(["rect", cr, Color(0.035, 0.05, 0.075, 0.88)])
        paint.overs.append(["border", cr, Color(0.80, 0.64, 0.32, 0.94), 1.0])
        paint.texts.append([coords, Rect2(cr.position.x, cr.position.y, cr.size.x, 20.0), 12, Color(1.0, 0.95, 0.80, 1.0), HORIZONTAL_ALIGNMENT_CENTER, false, true])
    return coords


func _hud_chip_style(radius: int = 7, pad_h: float = 8.0, pad_v: float = 2.0) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(0.035, 0.05, 0.075, 0.84)
    sb.border_color = Color(0.80, 0.64, 0.32, 0.94)
    sb.set_border_width_all(1)
    sb.set_corner_radius_all(radius)
    sb.shadow_color = Color(0, 0, 0, 0.45)
    sb.shadow_size = 4
    sb.content_margin_left = pad_h
    sb.content_margin_right = pad_h
    sb.content_margin_top = pad_v
    sb.content_margin_bottom = pad_v
    return sb


func _hud_circle_style(bg: Color, border: Color, radius: int, bw: int = 2, pad: float = 7.0) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = bg
    sb.border_color = border
    sb.set_border_width_all(bw)
    sb.set_corner_radius_all(radius)
    sb.shadow_color = Color(0, 0, 0, 0.5)
    sb.shadow_size = 5
    sb.set_content_margin_all(pad)
    return sb


class HudMiniArt extends Control:
    ## Pass 14: top-right minimap — the delivered painted map inside a gold
    ## framed plate (one canvas item, atlas draw + clean rounded frame).
    var weak: bool = true
    var t_ms: float = 0.0
    var frame_node: Control = null

    func _draw() -> void:
        var w := size.x
        var h := size.y
        if w <= 8.0 or h <= 8.0:
            return
        draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color(0.05, 0.045, 0.04, 0.92), true)
        var tex := KhiyarAssets.atlas_tex(weak)
        if tex != null and KhiyarAssets.has_atlas_sprite("minimap_painted", weak):
            var reg := KhiyarAssets.region_exact("minimap_painted", weak)
            if reg.size.x > 0.0 and reg.size.y > 0.0:
                var glow := 0.5 + 0.5 * sin(t_ms * 1.4)
                draw_texture_rect_region(tex, Rect2(4.0, 4.0, w - 8.0, h - 8.0), reg, Color(0.98 + glow * 0.04, 0.97 + glow * 0.03, 0.94, 1.0))
        var glow2 := 0.5 + 0.5 * sin(t_ms * 1.7)
        draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color(0.92, 0.74 + glow2 * 0.08, 0.38, 1.0), false, 2.4)
        draw_rect(Rect2(3.6, 3.6, w - 7.2, h - 7.2), Color(0.20, 0.13, 0.05, 0.85), false, 1.0)
        # viewport ping marker (roaming red gem like the RoK minimap)
        var px := 14.0 + fposmod(t_ms * 5.0, maxf(1.0, w - 28.0))
        var py := h * 0.5 + sin(t_ms * 0.9) * h * 0.18
        draw_circle(Vector2(px, py), 2.4, Color(1.0, 0.36, 0.26, 0.95))


func _icon_tex(icon_name: String) -> Texture2D:
    if _icon_cache.has(icon_name):
        return _icon_cache[icon_name]
    if _khiyar_mode:
        # Khiyar royal UI icons replace the generated chrome where delivered.
        var khiyar_icon := ""
        match icon_name:
            "icon_food":
                khiyar_icon = "icon_food"
            "icon_wood":
                khiyar_icon = "icon_wood"
            "icon_stone":
                khiyar_icon = "icon_stone"
            "icon_gold":
                khiyar_icon = "icon_gold"
            "icon_vip":
                khiyar_icon = "crown"
            "icon_quest":
                khiyar_icon = "banner"
            "icon_power":
                khiyar_icon = "trophy"
        if khiyar_icon != "":
            var ki := KhiyarAssets.icon_texture(khiyar_icon, KhiyarAssets.weak_for_tier(quality_tier))
            if ki != null:
                _icon_cache[icon_name] = ki
                return ki
    if _icons_atlas == null and ResourceLoader.exists("res://assets/theme/icons_atlas.png"):
        _icons_atlas = load("res://assets/theme/icons_atlas.png")
        var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://assets/theme/icons_atlas.json"))
        if parsed is Dictionary:
            _icons_meta = parsed.get("icons", {})
    if _icons_atlas != null and _icons_meta.has(icon_name):
        var r: Array = _icons_meta[icon_name]
        var at := AtlasTexture.new()
        at.atlas = _icons_atlas
        at.region = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
        _icon_cache[icon_name] = at
        return at
    return _tex("res://assets/theme/%s.png" % icon_name)


func _roundify(btn: Button) -> void:
    # Circular button sprite stretched to a square button (no 9-slice) stays perfectly round.
    for st_name in ["normal", "hover", "pressed"]:
        var sb := StyleBoxTexture.new()
        var tex_path := "res://assets/theme/round_button.png" if st_name == "normal" else "res://assets/theme/round_button_hover.png"
        if ResourceLoader.exists(tex_path):
            sb.texture = load(tex_path)
        sb.content_margin_left = 2
        sb.content_margin_right = 2
        sb.content_margin_top = 2
        sb.content_margin_bottom = 2
        btn.add_theme_stylebox_override(st_name, sb)
    btn.add_theme_color_override("font_color", _color("gold_400"))
    btn.add_theme_font_size_override("font_size", 18)


func _khiyar_button_styles(ui_name: String, pad_h: int = 22, pad_v: int = 8) -> Dictionary:
    var out := {}
    for pair in [["normal", Color(1.0, 1.0, 1.0, 1.0)],
            ["hover", Color(1.14, 1.08, 1.0, 1.0)],
            ["pressed", Color(0.86, 0.82, 0.78, 1.0)],
            ["disabled", Color(0.56, 0.54, 0.52, 1.0)]]:
        var sb := KhiyarAssets.ui9_style(ui_name, 34, 34, 16, 16, pad_h, pad_v)
        sb.modulate_color = pair[1]
        out[pair[0]] = sb
    return out


func _build_theme(rtl: bool) -> Theme:
    var th := Theme.new()
    var ui_font := _font("fa_ui" if rtl else "en_ui")
    th.default_font = ui_font
    th.default_font_size = 18
    if _menu_ui9_ok("btn_crimson"):
        # Khiyar 9-slice button (crimson gem button; hover/pressed via modulate).
        var bs := _khiyar_button_styles("btn_crimson")
        for st_name in bs:
            th.set_stylebox(st_name, "Button", bs[st_name])
    else:
        th.set_stylebox("normal", "Button", _texture_style("res://assets/theme/button_gold.png", 20, 16, 9))
        th.set_stylebox("hover", "Button", _texture_style("res://assets/theme/button_gold_hover.png", 20, 16, 9))
        th.set_stylebox("pressed", "Button", _texture_style("res://assets/theme/button_gold_pressed.png", 20, 16, 9))
        th.set_stylebox("disabled", "Button", _texture_style("res://assets/theme/button_gold_pressed.png", 20, 16, 9))
    th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
    th.set_stylebox("panel", "PanelContainer", _texture_style("res://assets/theme/panel_royal.png", 26, 16, 12))
    th.set_stylebox("panel", "Panel", _texture_style("res://assets/theme/panel_royal.png", 26, 14, 10))
    th.set_color("font_color", "Button", _color("text_primary"))
    th.set_color("font_hover_color", "Button", _color("gold_400"))
    th.set_color("font_pressed_color", "Button", _color("gold_400"))
    th.set_color("font_disabled_color", "Button", _color("stone_500"))
    var edit_normal := _style_box(Color(0.03, 0.06, 0.10, 0.96), _color("gold_700"), 1, 6)
    var edit_focus := _style_box(Color(0.05, 0.09, 0.15, 0.98), _color("gold_400"), 2, 6)
    th.set_stylebox("normal", "LineEdit", edit_normal)
    th.set_stylebox("focus", "LineEdit", edit_focus)
    th.set_color("font_color", "LineEdit", _color("parchment_200"))
    th.set_color("font_placeholder_color", "LineEdit", _color("stone_500"))
    th.set_color("caret_color", "LineEdit", _color("gold_400"))
    return th


func _setup_shell_bg() -> void:
    _khiyar_mode = KhiyarAssets.available()
    if _khiyar_mode:
        # Khiyar royal artwork plate (delivered pack as-is) behind the shell.
        shell_plate = ShellPlate.new()
        shell_plate.name = "ShellKhiyarPlate"
        shell_bg.add_child(shell_plate)
        shell_plate.setup(quality_tier)
        _update_shell_bg(CaptureFreeze.fixed_time if CaptureFreeze.enabled else 0.0)
        shell_bg_ready = true
        shell_stage3d = null
        return
    shell_stage3d = Royal3DStage.new()
    shell_stage3d.name = "ShellRoyalCity3D"
    add_child(shell_stage3d)
    shell_stage3d.setup(Vector2i(1280, 720), quality_tier)
    Royal3DScenes.build_city(shell_stage3d, sim_data)
    shell_stage3d.set_iso_camera(Vector2(40.0, 352.0), 0.88, 0.0)
    if shell_bg != null:
        shell_bg.texture = shell_stage3d.get_texture()
    _update_shell_bg(CaptureFreeze.fixed_time if CaptureFreeze.enabled else 0.0)
    shell_bg_ready = true


func _update_shell_bg(t: float) -> void:
    if not shell_bg_ready:
        return
    if shell_plate != null:
        shell_plate.set_time(t)
        return
    if shell_stage3d == null:
        return
    var drift := Vector2(40.0 + sin(t * 0.07) * 92.0, 352.0 + cos(t * 0.055) * 26.0)
    shell_stage3d.set_iso_camera(drift, 0.88, 0.0)
    if shell_stage3d.units != null:
        var ring: Array = []
        for i in 6:
            var a := TAU * float(i) / 6.0
            ring.append(Vector2(6.95 + cos(a) * 0.86, 6.25 + sin(a) * 0.66))
        var routes: Array = [
            ["citizen", ring, 0.07, 0.0], ["citizen_teal", ring, 0.066, 0.35], ["citizen_red", ring, 0.072, 0.65],
            ["citizen_blue", [Vector2(3.2, 6.9), Vector2(4.9, 6.2), Vector2(4.9, 7.2), Vector2(3.2, 7.6)], 0.06, 0.15],
            ["citizen", [Vector2(3.2, 6.9), Vector2(4.9, 6.2), Vector2(4.9, 7.2), Vector2(3.2, 7.6)], 0.058, 0.7],
            ["soldier", [Vector2(4.6, 10.35), Vector2(6.4, 10.35), Vector2(6.4, 9.7), Vector2(4.6, 9.7)], 0.055, 0.1],
            ["soldier", [Vector2(10.35, 4.6), Vector2(10.35, 6.4), Vector2(9.7, 6.4), Vector2(9.7, 4.6)], 0.052, 0.5],
            ["camel", [Vector2(4.4, 13.2), Vector2(7.4, 13.2), Vector2(7.4, 13.7), Vector2(4.4, 13.7)], 0.045, 0.2],
            ["camel", [Vector2(4.55, 10.9), Vector2(4.55, 12.1), Vector2(6.45, 12.1), Vector2(6.45, 10.9)], 0.04, 0.6],
        ]
        var lists := {"soldier": [], "archer": [], "citizen": [], "citizen_teal": [], "citizen_red": [], "citizen_blue": [], "camel": []}
        for ri in routes.size():
            var r: Array = routes[ri]
            var route: Array = r[1]
            var pos := _shell_route_pos(route, t * float(r[2]) + float(r[3]))
            var pos2 := _shell_route_pos(route, t * float(r[2]) + float(r[3]) + 0.014)
            var dirv := pos2 - pos
            if dirv.length_squared() < 0.000001:
                dirv = Vector2(1, 0)
            lists[str(r[0])].append({"pos": Vector3(pos.x, 0.0, pos.y), "heading": atan2(dirv.y, dirv.x), "phase": float(ri) * 0.9, "scale": 0.44, "moving": 1.0})
        for k in lists.keys():
            shell_stage3d.units.set_instances(k, lists[k])
    if CaptureFreeze.enabled:
        shell_stage3d.freeze_at(CaptureFreeze.fixed_time)


func _shell_route_pos(route: Array, t: float) -> Vector2:
    var n := route.size()
    if n == 0:
        return Vector2.ZERO
    var total_len := 0.0
    for i in n:
        total_len += (route[i] as Vector2).distance_to(route[(i + 1) % n] as Vector2)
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


func _build_ui() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _khiyar_mode = KhiyarAssets.available()

    # Pre-rasterised royal backdrop (single quad, weak-phone friendly)
    var backdrop := TextureRect.new()
    backdrop.name = "Backdrop"
    backdrop.texture = load("res://assets/theme/backdrop.svg")
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    backdrop.stretch_mode = TextureRect.STRETCH_SCALE
    backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(backdrop)

    # Living 3D royal city behind the main menu (real geometry, water, flags, people)
    shell_bg = TextureRect.new()
    shell_bg.name = "Shell3DBackdrop"
    shell_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shell_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    shell_bg.stretch_mode = TextureRect.STRETCH_SCALE
    shell_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(shell_bg)
    shell_shade = ColorRect.new()
    shell_shade.name = "Shell3DShade"
    shell_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shell_shade.color = Color.WHITE
    var vig := ShaderMaterial.new()
    vig.shader = load("res://assets/theme/shell_vignette.gdshader")
    if _khiyar_mode:
        vig.set_shader_parameter("strength", 0.52)
    shell_shade.material = vig
    shell_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(shell_shade)
    _setup_shell_bg()

    var pattern := TextureRect.new()
    pattern.name = "Pattern"
    pattern.texture = load("res://assets/theme/pattern.svg")
    pattern.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    pattern.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    pattern.stretch_mode = TextureRect.STRETCH_TILE
    pattern.modulate = Color(1, 1, 1, 0.07)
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
    if _khiyar_mode:
        # Khiyar plate paints its own city water and fx_fire torches; keep the
        # shader's drifting cloud shadows and gold dust only.
        living_shader.set_shader_parameter("river_amount", 0.0)
        living_shader.set_shader_parameter("sconce_amount", 0.0)
    living_layer.material = living_shader
    add_child(living_layer)

    # Pass 12: calm royal menu plate behind the centre composition — Khiyar's
    # delivered menu_bg_calm frame with the menu_corner_gold ornaments on its
    # four corners, breathing slowly so the shell background never sits still.
    if _khiyar_mode:
        menu_calm_art = MenuCalmArt.new()
        menu_calm_art.name = "MenuCalmPlate"
        menu_calm_art.weak = KhiyarAssets.weak_for_tier(quality_tier)
        menu_calm_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        menu_calm_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(menu_calm_art)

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
    banner_left.texture = _khiyar_tex("banner", "res://assets/theme/banner.svg")
    banner_left.position = Vector2(20, 116)
    banner_left.size = Vector2(104, 178)
    banner_left.pivot_offset = Vector2(56, 8)
    banner_left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    banner_left.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    banner_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(banner_left)

    banner_right = TextureRect.new()
    banner_right.name = "BannerRight"
    banner_right.texture = _khiyar_tex("banner", "res://assets/theme/banner.svg")
    banner_right.position = Vector2(1156, 116)
    banner_right.size = Vector2(104, 178)
    banner_right.pivot_offset = Vector2(56, 8)
    banner_right.flip_h = true
    banner_right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    banner_right.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    banner_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(banner_right)

    # Wall torches flanking the composition (flicker + glow)
    torch_left = TextureRect.new()
    torch_left.name = "TorchLeft"
    torch_left.texture = _khiyar_tex("fx_fire", "res://assets/theme/torch.svg")
    torch_left.position = Vector2(20, 520)
    torch_left.size = Vector2(76, 132)
    torch_left.pivot_offset = Vector2(42, 118)
    torch_left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    torch_left.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    torch_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(torch_left)

    torch_right = TextureRect.new()
    torch_right.name = "TorchRight"
    torch_right.texture = _khiyar_tex("fx_fire", "res://assets/theme/torch.svg")
    torch_right.position = Vector2(1184, 520)
    torch_right.size = Vector2(76, 132)
    torch_right.pivot_offset = Vector2(42, 118)
    torch_right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    torch_right.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    torch_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(torch_right)
    if _khiyar_mode and KhiyarAssets.has_atlas_sprite("menu_bg_no_fire", KhiyarAssets.weak_for_tier(quality_tier)):
        # Pass 13: the calm delivered menu plate replaces the corner flames —
        # hide the fire torches so nothing burns in the corners of the menu.
        torch_left.texture = null
        torch_right.texture = null
        torch_left.visible = false
        torch_right.visible = false

    # Marching royal column along the river road (loop, background layer)
    caravan_a = TextureRect.new()
    caravan_a.name = "CaravanA"
    caravan_a.texture = null if _khiyar_mode else load("res://assets/theme/caravan.svg")
    caravan_a.position = Vector2(180, 574)
    caravan_a.size = Vector2(260, 78)
    caravan_a.modulate = Color(1, 1, 1, 0.82)
    caravan_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    caravan_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    caravan_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(caravan_a)

    caravan_b = TextureRect.new()
    caravan_b.name = "CaravanB"
    caravan_b.texture = null if _khiyar_mode else load("res://assets/theme/caravan.svg")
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
    top_margin.offset_bottom = 118
    top_margin.add_theme_constant_override("margin_left", 36)
    top_margin.add_theme_constant_override("margin_right", 36)
    top_margin.add_theme_constant_override("margin_top", 62)
    add_child(top_margin)

    top_bar = HBoxContainer.new()
    top_bar.name = "TopBar"
    top_bar.add_theme_constant_override("separation", 10 if _menu_ui9_ok("btn_crimson") else 14)
    top_margin.add_child(top_bar)

    stage_badge = Label.new()
    stage_badge.name = "StageBadge"
    stage_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    top_bar.add_child(stage_badge)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_bar.add_child(spacer)

    alliance_button = Button.new()
    alliance_button.name = "AllianceButton"
    alliance_button.focus_mode = Control.FOCUS_NONE
    alliance_button.pressed.connect(open_alliance)
    top_bar.add_child(alliance_button)

    commanders_button = Button.new()
    commanders_button.name = "CommandersButton"
    commanders_button.focus_mode = Control.FOCUS_NONE
    commanders_button.pressed.connect(open_commanders)
    top_bar.add_child(commanders_button)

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

    court_button = Button.new()
    court_button.name = "CourtButton"
    court_button.focus_mode = Control.FOCUS_NONE
    court_button.pressed.connect(func() -> void: open_court("quests"))
    top_bar.add_child(court_button)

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
    if _menu_ui9_ok("btn_crimson"):
        # Khiyar gem buttons have wider framed ends: smaller nav labels keep
        # every shell nav button label fully inside its frame.
        for nav_btn in [alliance_button, commanders_button, city_button, map_button,
                chronicle_button, court_button, language_button_top, settings_button]:
            nav_btn.add_theme_font_size_override("font_size", 15)
            nav_btn.clip_text = false

    # Center composition
    var center := CenterContainer.new()
    center.name = "Center"
    center.anchor_left = 0.0
    center.anchor_right = 1.0
    center.anchor_top = 0.0
    center.anchor_bottom = 1.0
    center.offset_top = 90
    center.offset_bottom = -40
    add_child(center)

    var column := VBoxContainer.new()
    column.name = "CenterColumn"
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 8)
    center.add_child(column)

    var lockup_tex: Texture2D = null
    if _khiyar_mode:
        lockup_tex = _khiyar_tex("title_lockup", "")
    _title_lockup_mode = lockup_tex != null
    if _title_lockup_mode:
        # Khiyar royal title lockup: crown/shield/swords emblem with its own
        # carved plaque; the game title sits inside the plaque.
        var lockup_holder := Control.new()
        lockup_holder.name = "Lockup"
        lockup_holder.custom_minimum_size = Vector2(320, 324)
        lockup_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        lockup_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
        column.add_child(lockup_holder)

        emblem = TextureRect.new()
        emblem.name = "Emblem"
        emblem.texture = lockup_tex
        emblem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
        lockup_holder.add_child(emblem)

        title_label = Label.new()
        title_label.name = "Title"
        title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        title_label.anchor_left = 0.165
        title_label.anchor_right = 0.835
        title_label.anchor_top = 0.776
        title_label.anchor_bottom = 0.893
        title_label.offset_left = 0
        title_label.offset_right = 0
        title_label.offset_top = 0
        title_label.offset_bottom = 0
        title_label.add_theme_color_override("font_color", _color("gold_400"))
        title_label.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.07, 0.9))
        title_label.add_theme_constant_override("outline_size", 3)
        title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
        title_label.add_theme_constant_override("shadow_offset_y", 2)
        title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        lockup_holder.add_child(title_label)
    else:
        emblem = TextureRect.new()
        emblem.name = "Emblem"
        emblem.texture = _khiyar_tex("alliance_emblem", "res://assets/theme/emblem_royal.png")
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
    divider.custom_minimum_size = Vector2(560, 30 if _title_lockup_mode else 38)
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
    gap.custom_minimum_size = Vector2(0, 8 if _title_lockup_mode else 14)
    column.add_child(gap)

    var use_simple_btn := _khiyar_mode and KhiyarAssets.has_atlas_sprite("menu_button_simple", KhiyarAssets.weak_for_tier(quality_tier))
    var enter_holder := Control.new()
    enter_holder.name = "EnterHolder"
    enter_holder.custom_minimum_size = Vector2(470, 94 if use_simple_btn else 76)
    enter_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    enter_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(enter_holder)
    menu_glow_rect = TextureRect.new()
    menu_glow_rect.name = "MenuButtonGlow"
    menu_glow_rect.texture = _khiyar_tex("menu_button_glow")
    menu_glow_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    menu_glow_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    menu_glow_rect.anchor_left = 0.0
    menu_glow_rect.anchor_right = 1.0
    menu_glow_rect.anchor_top = 0.0
    menu_glow_rect.anchor_bottom = 1.0
    menu_glow_rect.offset_left = -10.0
    menu_glow_rect.offset_right = 10.0
    menu_glow_rect.offset_top = -10.0
    menu_glow_rect.offset_bottom = 10.0
    menu_glow_rect.modulate = Color(1.0, 0.92, 0.80, 0.72)
    menu_glow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    enter_holder.add_child(menu_glow_rect)
    enter_button = Button.new()
    enter_button.name = "EnterButton"
    enter_button.custom_minimum_size = Vector2(400, 78) if use_simple_btn else Vector2(340, 58)
    enter_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    enter_button.focus_mode = Control.FOCUS_NONE
    enter_button.pressed.connect(_on_enter_pressed)
    enter_button.position = Vector2(35, 8) if use_simple_btn else Vector2(65, 9)
    enter_button.size = Vector2(400, 78) if use_simple_btn else Vector2(340, 58)
    enter_holder.add_child(enter_button)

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

    _build_hud()
    _build_settings_overlay()
    _build_sim_overlay()
    _build_gate_overlay()
    _build_map_overlay()
    _build_city_overlay()
    _build_commanders_overlay()
    _build_alliance_overlay()
    _build_court_overlay()
    main_shell_nodes = [backdrop, shell_bg, shell_shade, pattern, living_layer, emblem_glow, dust, banner_left, banner_right, torch_left, torch_right, caravan_a, caravan_b, top_margin, center, bottom_margin]
    if menu_calm_art != null:
        main_shell_nodes.push_front(menu_calm_art)
    _wire_button_motion(self)

    # Gentle emblem life (bob + glow pulse), weak-phone friendly tween
    _emblem_tween = create_tween().set_loops()
    _emblem_tween.tween_property(emblem, "position:y", -5.0, 1.9).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    _emblem_tween.tween_property(emblem, "position:y", 5.0, 1.9).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _build_hud() -> void:
    # Top royal resource bar (display-only HUD, fed by the Rust snapshot which loads after locale).
    hud_bar_panel = PanelContainer.new()
    hud_bar_panel.name = "HudResourceBar"
    hud_bar_panel.anchor_left = 0.0
    hud_bar_panel.anchor_right = 1.0
    hud_bar_panel.offset_left = 16
    hud_bar_panel.offset_right = -16
    hud_bar_panel.offset_top = 6
    hud_bar_panel.offset_bottom = 66 if _menu_ui9_ok("panel_bar") else 58
    if _menu_ui9_ok("panel_bar"):
        # Khiyar panel_bar caps are 44px: content margins must clear the frame.
        hud_bar_panel.add_theme_stylebox_override("panel", KhiyarAssets.ui9_style("panel_bar", 44, 44, 20, 20, 46, 7))
    else:
        hud_bar_panel.add_theme_stylebox_override("panel", _texture_style("res://assets/theme/hud_bar.png", 24, 18, 4))
    hud_bar_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(hud_bar_panel)
    var hrow := HBoxContainer.new()
    hrow.name = "HudRow"
    hrow.add_theme_constant_override("separation", 12)
    hrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_bar_panel.add_child(hrow)
    hud_avatar_frame = TextureRect.new()
    if _menu_ui9_ok("avatar_ring"):
        hud_avatar_frame.texture = KhiyarAssets.ui9_texture("avatar_ring")
    else:
        hud_avatar_frame.texture = _tex("res://assets/theme/avatar_frame.png")
    hud_avatar_frame.custom_minimum_size = Vector2(46, 46) if _menu_ui9_ok("avatar_ring") else Vector2(40, 40)
    hud_avatar_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    hud_avatar_frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    hud_avatar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hrow.add_child(hud_avatar_frame)
    var pcol := VBoxContainer.new()
    pcol.add_theme_constant_override("separation", 1)
    pcol.custom_minimum_size = Vector2(330, 0)
    pcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hrow.add_child(pcol)
    var name_row := HBoxContainer.new()
    name_row.add_theme_constant_override("separation", 5)
    name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pcol.add_child(name_row)
    shell_crown = TextureRect.new()
    shell_crown.name = "HudCrown"
    shell_crown.texture = _khiyar_tex("crown_glowing")
    shell_crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    shell_crown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    shell_crown.custom_minimum_size = Vector2(22, 22)
    shell_crown.mouse_filter = Control.MOUSE_FILTER_IGNORE
    name_row.add_child(shell_crown)
    hud_player_name = Label.new()
    hud_player_name.add_theme_color_override("font_color", _color("parchment_200"))
    hud_player_name.add_theme_font_size_override("font_size", 13)
    hud_player_name.clip_text = false
    name_row.add_child(hud_player_name)
    var prow := HBoxContainer.new()
    prow.add_theme_constant_override("separation", 7)
    pcol.add_child(prow)
    var picon := TextureRect.new()
    picon.texture = _icon_tex("icon_power")
    picon.custom_minimum_size = Vector2(18, 18)
    picon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    prow.add_child(picon)
    hud_power_label = Label.new()
    hud_power_label.add_theme_color_override("font_color", _color("gold_400"))
    hud_power_label.add_theme_font_size_override("font_size", 12)
    prow.add_child(hud_power_label)
    var vicon := TextureRect.new()
    vicon.texture = _icon_tex("icon_vip")
    vicon.custom_minimum_size = Vector2(22, 20)
    vicon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    vicon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    prow.add_child(vicon)
    hud_vip_label = Label.new()
    hud_vip_label.add_theme_color_override("font_color", _color("turquoise_400"))
    hud_vip_label.add_theme_font_size_override("font_size", 12)
    prow.add_child(hud_vip_label)
    var sp := Control.new()
    sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hrow.add_child(sp)
    for kind in ["food", "wood", "stone", "gold"]:
        var chip := HBoxContainer.new()
        chip.add_theme_constant_override("separation", 4)
        chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        hrow.add_child(chip)
        var ic := TextureRect.new()
        ic.texture = _icon_tex("icon_" + kind)
        ic.custom_minimum_size = Vector2(28, 28)
        ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
        chip.add_child(ic)
        var amt := Label.new()
        amt.add_theme_color_override("font_color", _color("gold_400"))
        amt.add_theme_font_size_override("font_size", 17)
        amt.custom_minimum_size = Vector2(56, 0)
        chip.add_child(amt)
        hud_res_amount[kind] = amt
    var gem_chip := HBoxContainer.new()
    gem_chip.add_theme_constant_override("separation", 4)
    gem_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    hrow.add_child(gem_chip)
    var gic := TextureRect.new()
    gic.texture = _icon_tex("icon_gem")
    gic.custom_minimum_size = Vector2(26, 26)
    gic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    gic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    gem_chip.add_child(gic)
    hud_gem_amount = Label.new()
    hud_gem_amount.add_theme_color_override("font_color", _color("turquoise_400"))
    hud_gem_amount.add_theme_font_size_override("font_size", 16)
    gem_chip.add_child(hud_gem_amount)

    # Pass 11 liveliness (menu_alive pack): quick icon buttons on the royal bar.
    var quick := HBoxContainer.new()
    quick.name = "HudQuickIcons"
    quick.add_theme_constant_override("separation", 3)
    quick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    hrow.add_child(quick)
    var quick_defs: Array = [
        ["mail_icon", "HudMailButton", "open_alliance"],
        ["alliance_icon", "HudAllianceButton", "open_alliance"],
        ["world_map_icon", "HudWorldMapButton", "open_map"],
        ["reward_chest", "HudRewardButton", "court_quests"],
        ["wheel_fortune", "HudWheelButton", "court_events"],
    ]
    var quick_empty := StyleBoxEmpty.new()
    for qd in quick_defs:
        var qb := Button.new()
        qb.name = str(qd[1])
        qb.focus_mode = Control.FOCUS_NONE
        qb.custom_minimum_size = Vector2(38, 36)
        qb.expand_icon = true
        qb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        qb.icon = _khiyar_tex(str(qd[0]))
        qb.add_theme_stylebox_override("normal", quick_empty)
        qb.add_theme_stylebox_override("hover", quick_empty)
        qb.add_theme_stylebox_override("pressed", quick_empty)
        qb.add_theme_stylebox_override("focus", quick_empty)
        var qact := str(qd[2])
        qb.pressed.connect(_on_hud_quick_pressed.bind(qact))
        quick.add_child(qb)
        shell_quick_buttons.append(qb)
        if str(qd[0]) == "mail_icon":
            hud_badge = TextureRect.new()
            hud_badge.name = "MailBadge"
            hud_badge.texture = _khiyar_tex("notification_badge")
            hud_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            hud_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            hud_badge.position = Vector2(20, -4)
            hud_badge.size = Vector2(20, 20)
            hud_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
            qb.add_child(hud_badge)
    shell_note = TextureRect.new()
    shell_note.name = "MusicNote"
    shell_note.texture = _khiyar_tex("music_note_gold")
    shell_note.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    shell_note.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    shell_note.custom_minimum_size = Vector2(34, 34)
    shell_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    shell_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
    quick.add_child(shell_note)

    # Left: royal missions panel (ornate parchment-dark card).
    hud_quest_panel = PanelContainer.new()
    hud_quest_panel.name = "HudMissions"
    hud_quest_panel.anchor_left = 0.0
    hud_quest_panel.anchor_right = 0.0
    hud_quest_panel.offset_left = 16
    hud_quest_panel.offset_right = 272
    hud_quest_panel.offset_top = 304
    hud_quest_panel.offset_bottom = 486
    hud_quest_panel.add_theme_stylebox_override("panel", _map_hud_style())
    hud_quest_panel.mouse_filter = Control.MOUSE_FILTER_STOP
    hud_quest_panel.gui_input.connect(_on_hud_quest_input)
    add_child(hud_quest_panel)
    var qcol := VBoxContainer.new()
    qcol.add_theme_constant_override("separation", 4)
    qcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_quest_panel.add_child(qcol)
    var qhead := HBoxContainer.new()
    qhead.add_theme_constant_override("separation", 6)
    qcol.add_child(qhead)
    hud_quest_icon = TextureRect.new()
    hud_quest_icon.texture = _icon_tex("icon_quest")
    hud_quest_icon.custom_minimum_size = Vector2(26, 26)
    hud_quest_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    hud_quest_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    hud_quest_icon.pivot_offset = Vector2(13, 13)
    qhead.add_child(hud_quest_icon)
    hud_quest_title = Label.new()
    hud_quest_title.add_theme_color_override("font_color", _color("gold_400"))
    hud_quest_title.add_theme_font_size_override("font_size", 15)
    qhead.add_child(hud_quest_title)
    var star_tex := _tex("res://assets/theme/star.svg")
    for i in 3:
        var mrow := HBoxContainer.new()
        mrow.add_theme_constant_override("separation", 6)
        qcol.add_child(mrow)
        var st := TextureRect.new()
        st.texture = star_tex
        st.custom_minimum_size = Vector2(14, 14)
        st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        st.modulate = Color(1.0, 0.84, 0.36, 0.95)
        mrow.add_child(st)
        var ml := Label.new()
        ml.add_theme_color_override("font_color", _color("parchment_200"))
        ml.add_theme_font_size_override("font_size", 12)
        ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        mrow.add_child(ml)
        hud_quest_lines.append(ml)
    hud_quest_bar = _make_progress_bar(_color("gold_500"))
    hud_quest_bar.custom_minimum_size = Vector2(0, 6)
    hud_quest_bar.value = 42.0
    qcol.add_child(hud_quest_bar)
    hud_quest_reward = Label.new()
    hud_quest_reward.add_theme_color_override("font_color", _color("gold_500"))
    hud_quest_reward.add_theme_font_size_override("font_size", 11)
    qcol.add_child(hud_quest_reward)

    # Right: live kingdom chat ticker card.
    hud_chat_panel = PanelContainer.new()
    hud_chat_panel.name = "HudChat"
    hud_chat_panel.anchor_left = 1.0
    hud_chat_panel.anchor_right = 1.0
    hud_chat_panel.offset_left = -272
    hud_chat_panel.offset_right = -16
    hud_chat_panel.offset_top = 304
    hud_chat_panel.offset_bottom = 456
    hud_chat_panel.add_theme_stylebox_override("panel", _map_hud_style())
    hud_chat_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(hud_chat_panel)
    var ccol := VBoxContainer.new()
    ccol.add_theme_constant_override("separation", 3)
    ccol.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_chat_panel.add_child(ccol)
    var chead := HBoxContainer.new()
    chead.add_theme_constant_override("separation", 6)
    ccol.add_child(chead)
    hud_chat_icon = TextureRect.new()
    hud_chat_icon.texture = _icon_tex("icon_chat")
    hud_chat_icon.custom_minimum_size = Vector2(24, 24)
    hud_chat_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    hud_chat_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    hud_chat_icon.pivot_offset = Vector2(12, 12)
    chead.add_child(hud_chat_icon)
    hud_chat_title = Label.new()
    hud_chat_title.add_theme_color_override("font_color", _color("gold_400"))
    hud_chat_title.add_theme_font_size_override("font_size", 14)
    chead.add_child(hud_chat_title)
    hud_chat_online = Label.new()
    hud_chat_online.add_theme_color_override("font_color", _color("turquoise_400"))
    hud_chat_online.add_theme_font_size_override("font_size", 10)
    ccol.add_child(hud_chat_online)
    hud_chat_preview = Label.new()
    hud_chat_preview.add_theme_color_override("font_color", _color("parchment_200"))
    hud_chat_preview.add_theme_font_size_override("font_size", 11)
    hud_chat_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    ccol.add_child(hud_chat_preview)
    hud_chat_preview2 = Label.new()
    hud_chat_preview2.add_theme_color_override("font_color", _color("sandstone_400"))
    hud_chat_preview2.add_theme_font_size_override("font_size", 11)
    hud_chat_preview2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    ccol.add_child(hud_chat_preview2)

    # Pass 11 liveliness: delivered event banner under the missions card showing
    # the currently active world event.
    shell_event_banner = TextureRect.new()
    shell_event_banner.name = "EventBanner"
    shell_event_banner.texture = _khiyar_tex("event_banner")
    shell_event_banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    shell_event_banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    shell_event_banner.anchor_left = 1.0
    shell_event_banner.anchor_right = 1.0
    shell_event_banner.anchor_top = 0.0
    shell_event_banner.anchor_bottom = 0.0
    shell_event_banner.offset_left = -272.0
    shell_event_banner.offset_right = -16.0
    shell_event_banner.offset_top = 470.0
    shell_event_banner.offset_bottom = 604.0
    shell_event_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(shell_event_banner)
    shell_event_label = Label.new()
    shell_event_label.name = "EventBannerLabel"
    shell_event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    shell_event_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    shell_event_label.add_theme_color_override("font_color", _color("gold_400"))
    shell_event_label.add_theme_font_size_override("font_size", 13)
    shell_event_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.9))
    shell_event_label.add_theme_constant_override("outline_size", 3)
    shell_event_label.anchor_left = 0.10
    shell_event_label.anchor_right = 0.90
    shell_event_label.anchor_top = 0.50
    shell_event_label.anchor_bottom = 0.90
    shell_event_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    shell_event_banner.add_child(shell_event_label)


func _on_hud_quest_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
        open_court("quests")


func _refresh_map_chat() -> void:
    # Pass 14: bottom-left map chat panel + city chat bar show the latest
    # kingdom-channel messages from the authoritative snapshot.
    var recent := _recent_chats(4)
    for i in map_chat_lines.size():
        var tag: Label = map_chat_lines[i][0]
        var msg: Label = map_chat_lines[i][1]
        if i < recent.size():
            tag.text = str(recent[i][0])
            msg.text = str(recent[i][1])
        else:
            tag.text = ""
            msg.text = t("hud.chat_preview") if i == 0 else ""
    if map_chat_label != null:
        map_chat_label.text = t("ally.input_placeholder")
    var last := _recent_chats(1)
    if city_chat_label != null:
        city_chat_label.text = ("%s: %s" % [str(last[0][0]), str(last[0][1])]) if not last.is_empty() else t("hud.chat_preview")


func _update_hud_copy() -> void:
    if hud_player_name == null:
        return
    var live := sim_data is Dictionary and not sim_data.is_empty()
    var pc: Dictionary = sim_data.get("player_city", {}) if live else {}
    var pname := str(pc.get("name", t("hud.player_name")))
    if pname == "chat.governor" or pname == "":
        pname = t("hud.player_name")
    hud_player_name.text = pname
    var power := 1944
    for r in sim_data.get("governor_rankings", []) if live else []:
        if r is Dictionary and bool(r.get("is_player", false)):
            power = int(r.get("power", power))
            break
    hud_power_label.text = "%s %s" % [t("hud.power"), _fmt_int(power)]
    var vip: Dictionary = sim_data.get("vip", {}) if live else {}
    if not vip.is_empty():
        hud_vip_label.text = "%s %s • %s" % [t("hud.vip"), _fmt_int(int(vip.get("level", 0))), _fmt_int(int(vip.get("points", 0)))]
        hud_vip_label.tooltip_text = "%s %s: %s" % [t("court.vip.level"), _fmt_int(int(vip.get("level", 0))), _fmt_int(int(vip.get("points", 0)))]
    else:
        hud_vip_label.text = t("hud.vip")
    hud_quest_title.text = t("hud.missions")
    var quests: Array = sim_data.get("quests", []) if live else []
    if not quests.is_empty():
        var picked: Array = []
        for q in quests:
            if q is Dictionary and not bool(q.get("claimed", false)):
                picked.append(q)
        picked.sort_custom(func(a, b): return bool(a.get("completed", false)) and not bool(b.get("completed", false)))
        for i in hud_quest_lines.size():
            if i < picked.size():
                var q: Dictionary = picked[i]
                hud_quest_lines[i].text = "%s (%s/%s)" % [
                    t(str(q.get("title_key", ""))),
                    _fmt_int(int(q.get("progress", 0))),
                    _fmt_int(int(q.get("target", 1)))
                ]
            else:
                hud_quest_lines[i].text = t("hud.no_missions") if i == picked.size() else "—"
        if not picked.is_empty():
            var q0: Dictionary = picked[0]
            hud_quest_bar.value = clampf(float(q0.get("progress", 0)) / maxf(1.0, float(q0.get("target", 1))), 0.0, 1.0) * 100.0
            var rparts: Array[String] = []
            for rk in ["food", "wood", "stone", "gold"]:
                var ra := int(q0.get("reward_" + rk, 0))
                if ra > 0:
                    rparts.append("%s %s" % [_fmt_int(ra), t("sim.resource_" + rk)])
            if int(q0.get("reward_vip", 0)) > 0:
                rparts.append("VIP +%s" % _fmt_int(int(q0.get("reward_vip", 0))))
            hud_quest_reward.text = "%s: %s" % [t("court.reward"), " • ".join(rparts)]
    else:
        for i in hud_quest_lines.size():
            hud_quest_lines[i].text = t("hud.mission_%d" % (i + 1))
        hud_quest_reward.text = t("hud.mission_reward")
    if shell_event_label != null:
        var ev_name := ""
        for ev in sim_data.get("events", []) if live else []:
            if ev is Dictionary and bool(ev.get("active", false)):
                ev_name = t("event.%s.name" % str(ev.get("kind", "")))
                break
        shell_event_label.text = ev_name if ev_name != "" else t("event.royal_fair.name")
    hud_chat_title.text = t("hud.chat_title")
    hud_chat_online.text = t("hud.chat_online")
    hud_chat_preview.text = t("hud.chat_preview")
    hud_chat_preview2.text = t("hud.chat_preview_2")
    hud_gem_amount.text = _fmt_int(1200)
    if city_name_hud_label != null:
        city_name_hud_label.text = pname
    if city_power_label != null:
        city_power_label.text = _fmt_int(power)
    if city_vip_label != null:
        if not vip.is_empty():
            city_vip_label.text = "%s %s" % [t("hud.vip"), _fmt_int(int(vip.get("level", 0)))]
        else:
            city_vip_label.text = t("hud.vip")
    if city_gem_amount != null:
        city_gem_amount.text = _fmt_int(1200)
    if map_name_hud_label != null:
        map_name_hud_label.text = pname
    if map_power_label != null:
        map_power_label.text = _fmt_int(power)
    if map_vip_label != null:
        if not vip.is_empty():
            map_vip_label.text = "%s %s" % [t("hud.vip"), _fmt_int(int(vip.get("level", 0)))]
        else:
            map_vip_label.text = t("hud.vip")
    var resources: Array = sim_data.get("resources", []) if live else []
    for kind in ["food", "wood", "stone", "gold"]:
        var amt := 0
        var entry := _find_entry(resources, "kind", kind)
        if not entry.is_empty():
            amt = int(entry.get("amount", 0))
        if hud_res_amount.has(kind):
            hud_res_amount[kind].text = _fmt_int(amt)
        if map_res_amount.has(kind):
            map_res_amount[kind].text = _fmt_int(amt)
    if map_gem_amount != null:
        map_gem_amount.text = _fmt_int(7452)
    _refresh_map_chat()


func _animate_motion(_delta: float) -> void:
    var t := _motion_time
    # Pass 14: every HUD round button, portrait ring, minimap and big toggle
    # pulses continuously (frozen time in captures keeps goldens deterministic).
    for ha in hud_anim_art:
        if ha != null and is_instance_valid(ha):
            ha.t_ms = t
            ha.queue_redraw()
    if menu_calm_art != null:
        menu_calm_art.t_ms = t
        menu_calm_art.queue_redraw()
    if settings_corner_art != null and settings_overlay != null and settings_overlay.visible:
        settings_corner_art.t_ms = t
        settings_corner_art.queue_redraw()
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
    if alliance_overlay != null and alliance_overlay.visible:
        if ally_crest != null:
            ally_crest.modulate.a = 0.88 + 0.12 * sin(t * 2.1)
        if ally_crest_art != null:
            ally_crest_art.t_ms = t
            ally_crest_art.queue_redraw()
        if ally_hall_art != null and is_instance_valid(ally_hall_art):
            ally_hall_art.modulate.a = 0.26 + 0.08 * sin(t * 1.3)
        if ally_chat_art != null and is_instance_valid(ally_chat_art):
            ally_chat_art.t_ms = t
            ally_chat_art.pulse_amp = 0.14
            ally_chat_art.queue_redraw()
    if commanders_overlay != null and commanders_overlay.visible:
        if cmd_portrait_glow != null:
            cmd_portrait_glow.modulate.a = 0.20 + 0.10 * sin(t * 1.8)
        if cmd_stage3d != null and not _khiyar_mode:
            cmd_stage3d.set_active(true)
            if not turntable_active:
                _update_cmd_stage_camera(t, false)
            if CaptureFreeze.enabled:
                cmd_stage3d.freeze_at(CaptureFreeze.fixed_time)
        var cur_cmd: Dictionary = _cmd_current()
        if not cur_cmd.is_empty():
            if cmd_star_row != null:
                cmd_star_row.t_ms = t
                cmd_star_row.queue_redraw()
        if cmd_hero_art != null:
            cmd_hero_art.t_ms = t
            cmd_hero_art.queue_redraw()
    if gate_overlay != null and gate_overlay.visible and gate_session_panel != null:
        # Gentle pulse on an open live session panel.
        gate_session_panel.modulate = Color(1, 1, 1, 0.94 + 0.06 * sin(t * 2.4))
    # Living HUD: breathing avatar medallion, quest/chat icons, chat ticker pulse, mission bar shimmer.
    if hud_avatar_frame != null:
        hud_avatar_frame.modulate = Color(1.0, 0.97 + 0.03 * sin(t * 2.0), 0.90 + 0.08 * sin(t * 2.0), 1.0)
    if hud_quest_icon != null:
        hud_quest_icon.scale = Vector2.ONE * (1.0 + 0.07 * sin(t * 3.1))
    if hud_chat_icon != null:
        hud_chat_icon.scale = Vector2.ONE * (1.0 + 0.08 * sin(t * 3.6 + 1.0))
        hud_chat_icon.modulate = Color(1.0, 1.0, 1.0, 0.82 + 0.18 * sin(t * 2.2))
    if hud_quest_bar != null:
        hud_quest_bar.value = 42.0 + 2.0 * sin(t * 1.4)
    # Pass 11 liveliness: menu button glow, mail badge, crown, music note and
    # the event banner all breathe continuously.
    if menu_glow_rect != null:
        var mg := 1.0 + 0.045 * sin(t * 2.3)
        menu_glow_rect.scale = Vector2(mg, mg) if menu_glow_rect.size.x > 0.0 else Vector2.ONE
        menu_glow_rect.pivot_offset = menu_glow_rect.size * 0.5
        menu_glow_rect.modulate.a = 0.58 + 0.22 * sin(t * 2.3)
    if hud_badge != null:
        var bp := 1.0 + 0.12 * sin(t * 4.4)
        hud_badge.scale = Vector2(bp, bp)
        hud_badge.modulate.a = 0.78 + 0.22 * sin(t * 4.4)
    if shell_crown != null:
        shell_crown.modulate = Color(1.0, 0.98 + 0.02 * sin(t * 2.0), 0.88 + 0.10 * sin(t * 2.0), 0.86 + 0.14 * sin(t * 2.4))
    if shell_note != null:
        shell_note.position.y = sin(t * 2.1) * 2.2
        shell_note.modulate.a = 0.72 + 0.28 * sin(t * 3.0)
    if shell_event_banner != null:
        shell_event_banner.modulate = Color(1.0, 0.99, 0.95, 0.92 + 0.08 * sin(t * 1.9))
    for qi in shell_quick_buttons.size():
        var qb2: Button = shell_quick_buttons[qi]
        if qb2 != null:
            qb2.modulate = Color(1.0, 0.97 + 0.03 * sin(t * 2.4 + float(qi) * 0.9), 0.90 + 0.08 * sin(t * 2.4 + float(qi) * 0.9), 1.0)
    if hud_chat_preview2 != null:
        hud_chat_preview2.modulate.a = 0.72 + 0.28 * sin(t * 1.7)
    if cmd_stage3d != null:
        cmd_stage3d.set_active(commanders_overlay != null and commanders_overlay.visible)
    if map_minimap != null and map_overlay != null and map_overlay.visible:
        pass


class StarRow extends Control:
    var stars: int = 0
    var total: int = 5
    var tex: Texture2D = null
    var region: Rect2
    var use_region: bool = false
    var t_ms: float = 0.0
    var px: float = 28.0
    var gap: float = 2.0
    # Pass 07 pack (v5): painted 5-star row (delivered `star_row` sprite). The
    # earned stars stay bright; unearned slots are veiled so the count is honest.
    var art_tex: Texture2D = null
    var art_reg: Rect2
    var art_w: float = 0.0
    var art_weak: bool = true
    var veil_alpha: float = 0.76
    # star slot x-fractions of the delivered 448x206 star_row sheet
    const ART_SLOT_X := [0.0, 0.212, 0.414, 0.619, 0.830]
    const ART_SLOT_W := 0.212
    const ART_SLOT_H := 0.64

    func configure(star_tex: Texture2D, reg: Rect2, use_reg: bool, size_px: float = 28.0) -> void:
        tex = star_tex
        region = reg
        use_region = use_reg
        px = size_px
        custom_minimum_size = Vector2(float(total) * (px + gap), px)
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func configure_painted(art_texture: Texture2D, reg: Rect2, width_px: float, weak: bool = true) -> void:
        art_tex = art_texture
        art_reg = reg
        art_w = width_px
        art_weak = weak
        if art_tex != null and art_reg.size.x > 0.0 and art_reg.size.y > 0.0:
            custom_minimum_size = Vector2(width_px, width_px * art_reg.size.y / art_reg.size.x)
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _draw() -> void:
        if art_tex != null and art_reg.size.x > 0.0 and art_reg.size.y > 0.0 and total == 5:
            var sz := size
            draw_texture_rect_region(art_tex, Rect2(Vector2.ZERO, sz), art_reg)
            # Unearned slots (always the trailing run) are veiled with one dark
            # rect so the painted row stays honest and costs a single draw call.
            var earned := clampi(stars, 0, total)
            if earned < total:
                var x0 := float(ART_SLOT_X[earned]) * sz.x
                draw_rect(Rect2(x0 + sz.x * 0.012, sz.y * 0.03, sz.x - x0 - sz.x * 0.02, sz.y * 0.74), Color(0.03, 0.035, 0.055, veil_alpha), true)
            return
        if tex == null:
            return
        for i in total:
            var pos := Vector2(float(i) * (px + gap), 0.0)
            var sz := Vector2(px, px)
            var col := Color(0.24, 0.23, 0.21, 0.55)
            if i < stars:
                var tw := 0.85 + 0.15 * sin(t_ms * 2.6 + float(i) * 0.7)
                col = Color(1.0, tw, tw * 0.85, 1.0)
            if use_region:
                draw_texture_rect_region(tex, Rect2(pos, sz), region, col)
            else:
                draw_texture_rect(tex, Rect2(pos, sz), false, col)


class CmdPipsRow extends Control:
    ## Pass 10: small lit level pips (gold orbs) showing skill progress filled.
    var filled: int = 1
    var total: int = 5
    var pip: float = 10.0

    func _draw() -> void:
        # Pass 10 perf: lit / unlit pips draw Khiyar's delivered skill_pip_large
        # orb (one atlas-batched quad each) instead of three primitive circles so
        # the four skill cards stay inside the weak draw-call budget.
        if KhiyarAssets.has_atlas_sprite("skill_pip_large", true):
            var step := pip + 3.0
            var cy := size.y * 0.5
            var tex := KhiyarAssets.atlas_tex(true)
            var reg := KhiyarAssets.region_exact("skill_pip_large", true)
            if tex != null and reg.size.x > 0.0:
                var sz := pip * 1.55
                for i in total:
                    var c := Vector2(pip * 0.5 + float(i) * step, cy)
                    var col := Color(1.26, 1.16, 0.80, 1.0) if i < filled else Color(0.34, 0.33, 0.32, 0.78)
                    draw_texture_rect_region(tex, Rect2(c.x - sz * 0.5, c.y - sz * 0.5, sz, sz), reg, col)
                return
        var step := pip + 3.0
        var cy := size.y * 0.5
        for i in total:
            var c := Vector2(pip * 0.5 + float(i) * step, cy)
            if i < filled:
                draw_circle(c, pip * 0.50, Color(0.24, 0.15, 0.05, 1.0))
                draw_circle(c, pip * 0.40, Color(1.0, 0.84, 0.38, 1.0))
                draw_circle(c + Vector2(-pip * 0.12, -pip * 0.14), pip * 0.14, Color(1.0, 0.97, 0.78, 1.0))
            else:
                draw_circle(c, pip * 0.42, Color(0.16, 0.18, 0.24, 1.0))
                draw_arc(c, pip * 0.42, 0.0, TAU, 10, Color(0.50, 0.43, 0.30, 0.9), 1.2)


class CmdHeroInfoArt extends Control:
    ## Pass 15 (draw budget): hero-card info lines painted in one canvas item,
    ## reading their text from hidden Label data holders each redraw.
    var font: Font = null
    var refs: Array = []
    var sizes: Array = []
    var colors: Array = []

    func _draw() -> void:
        var f := font
        if f == null:
            f = get_theme_font("font")
        if f == null:
            return
        var top := 0.0
        for i in refs.size():
            var ref = refs[i]
            var txt := ""
            if ref != null and is_instance_valid(ref) and ref is Label:
                txt = (ref as Label).text
            var fs := int(sizes[i]) if i < sizes.size() else 13
            var h := float(fs) * 1.34
            var asc := f.get_ascent(fs)
            var desc := f.get_descent(fs)
            if txt != "":
                var col: Color = colors[i] if i < colors.size() else Color.WHITE
                draw_string(f, Vector2(0.0, top + (h + asc - desc) * 0.5), txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, col)
            top += h


class CmdLevelArt extends Control:
    ## Pass 15 (draw budget): round gold level medallion painted in ONE canvas
    ## item (disc + ring + "Lv" cap + big number) instead of a PanelContainer
    ## plus two Labels — keeps the commanders screen under the 150-draw gate.
    var font: Font = null
    var cap_ref: Label = null
    var value_ref: Label = null
    var cap_text: String = ""
    var value_text: String = ""
    var value_color: Color = Color(0.97, 0.80, 0.40, 1.0)
    var cap_color: Color = Color(0.99, 0.86, 0.58, 1.0)

    func _draw() -> void:
        var c := size * 0.5
        var rad := minf(size.x, size.y) * 0.5 - 2.0
        draw_circle(c, rad, Color(0.16, 0.115, 0.06, 0.98))
        draw_arc(c, rad, 0.0, TAU, 32, Color(0.70, 0.52, 0.22, 1.0), 4.0)
        draw_arc(c, maxf(2.0, rad - 4.0), 0.0, TAU, 32, Color(0.96, 0.80, 0.42, 1.0), 2.4)
        draw_circle(c + Vector2(-rad * 0.26, -rad * 0.34), rad * 0.46, Color(1.0, 0.92, 0.70, 0.07))
        var f := font
        if f == null:
            f = get_theme_font("font")
        if f == null:
            return
        var cap := cap_text
        if cap_ref != null and is_instance_valid(cap_ref):
            cap = cap_ref.text
        var val := value_text
        if value_ref != null and is_instance_valid(value_ref):
            val = value_ref.text
        if cap != "":
            draw_string(f, Vector2(0.0, c.y - size.y * 0.095), cap, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, cap_color)
        if val != "":
            draw_string(f, Vector2(0.0, c.y + size.y * 0.255), val, HORIZONTAL_ALIGNMENT_CENTER, size.x, 29, value_color)


class CmdRosterCard extends Control:
    ## Pass 10: bright royal commander card painted from Khiyar's delivered
    ## commander_list_card art (single-card split): the commander portrait sits
    ## in the card's portrait slot, the name is drawn on the top band, level and
    ## rarity on the second bar and the earned stars light up over the card's
    ## star gems. One canvas item; all draws come from the weak atlas batch.
    var weak: bool = true
    var font: Font = null
    var rtl: bool = false
    var selected: bool = false
    var portrait: Texture2D = null
    var name_text: String = ""
    var level_text: String = ""
    var stars: int = 0
    var rank: int = 1

    func _atlas() -> Texture2D:
        return KhiyarAssets.atlas_tex(weak)

    func set_portrait(t: Texture2D) -> void:
        portrait = t
        queue_redraw()

    func _draw() -> void:
        var tex := _atlas()
        if tex == null:
            return
        var w := size.x
        var h := size.y
        var aspect := 315.0 / 461.0
        var cw := minf(w, h * aspect)
        var ch := cw / aspect
        var card := Rect2((w - cw) * 0.5, (h - ch) * 0.5, cw, ch)
        if selected:
            draw_rect(card.grow(5.0), Color(1.0, 0.80, 0.36, 0.22), true)
            draw_rect(card.grow(1.5), Color(1.0, 0.88, 0.52, 0.95), false, 2.5)
        var reg := KhiyarAssets.region_exact("commander_list_card_single", weak)
        if reg.size.x <= 0.0:
            return
        # Pass 12: bright list — the whole roster reads lit, the selected card
        # still lifts clearly above the rest.
        var tint := Color(1.16, 1.12, 1.04, 1.0) if selected else Color(1.08, 1.06, 1.01, 1.0)
        draw_texture_rect_region(tex, card, reg, tint)
        if portrait != null:
            var slot := Rect2(card.position.x + 0.050 * cw, card.position.y + 0.098 * ch, 0.462 * cw, 0.615 * ch)
            var tw := float(portrait.get_width())
            var th := float(portrait.get_height())
            if tw > 0.0 and th > 0.0:
                var s_aspect := slot.size.x / slot.size.y
                var t_aspect := tw / th
                var src: Rect2
                if t_aspect > s_aspect:
                    var sw := th * s_aspect
                    src = Rect2((tw - sw) * 0.5, 0.0, sw, th)
                else:
                    var sh2 := tw / s_aspect
                    src = Rect2(0.0, (th - sh2) * 0.5, tw, sh2)
                draw_texture_rect_region(portrait, slot, src, Color(1.02, 1.0, 0.98, 1.0))
        if font != null:
            var nx := card.position.x + 0.500 * cw
            var nw := 0.490 * cw
            # Pass 15: bigger name/level so the roster reads at 720p (Moz: names
            # and stars were illegible dots).
            var fs_name := clampi(int(round(cw * 0.112)), 11, 19)
            # Shrink long names (Kianoush, Daryush) so the roster never trims them.
            while fs_name > 8 and font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_name).x > nw:
                fs_name -= 1
            draw_string(font, Vector2(nx, card.position.y + 0.230 * ch), name_text, HORIZONTAL_ALIGNMENT_CENTER, nw, fs_name, Color(1.0, 0.93, 0.66, 1.0) if selected else Color(0.98, 0.93, 0.82, 1.0))
            if level_text != "":
                var fs_lv := clampi(int(round(cw * 0.074)), 9, 12)
                draw_string(font, Vector2(nx, card.position.y + 0.413 * ch), level_text, HORIZONTAL_ALIGNMENT_CENTER, nw, fs_lv, Color(1.0, 0.90, 0.64, 1.0))
        # Pass 15: the card art carries three empty circles; fill them with
        # Khiyar's star medallion per rarity rank (veteran 1 .. legendary/royal
        # 3) so the roster never reads as empty rings (Moz: "stars render as
        # empty circles").
        var star := KhiyarAssets.region_exact("commander_star", weak)
        if star.size.x > 0.0 and star.size.y > 0.0:
            var slots: Array = [0.579, 0.743, 0.900]
            var st_size := cw * 0.150
            var st_h := st_size * star.size.y / star.size.x
            var lit := clampi(rank, 1, 3)
            for si in 3:
                if si >= lit:
                    break
                var cx := card.position.x + float(slots[si]) * cw
                var cy := card.position.y + 0.560 * ch
                draw_texture_rect_region(tex, Rect2(cx - st_size * 0.5, cy - st_h * 0.5, st_size, st_h), star, Color(1.10, 1.06, 0.94, 1.0))


class CmdEquipRowArt extends Control:
    ## Pass 10: Khiyar's delivered equipment_row_large strip drawn as the
    ## commander's painted equipment display (gold-framed gear slots).
    var weak: bool = true

    func _draw() -> void:
        var tex := KhiyarAssets.atlas_tex(weak)
        var reg := KhiyarAssets.region_exact("equipment_row_large", weak)
        if tex == null or reg.size.x <= 0.0 or size.x <= 2.0:
            return
        var h := size.x * (reg.size.y / reg.size.x)
        draw_texture_rect_region(tex, Rect2(0.0, (size.y - h) * 0.5, size.x, h), reg, Color(1.04, 1.02, 0.98, 1.0))


class CropSprite extends Control:
    ## Pass 13: draws one cropped region of a Khiyar atlas sprite filling this
    ## control (uniform cover-crop, centre anchored). Used for the bright
    ## alliance chat backdrop. One canvas item, atlas-batched lookups.

    var sprite: String = ""
    var weak: bool = true
    var crop_l: float = 0.0
    var crop_t: float = 0.0
    var crop_r: float = 1.0
    var crop_b: float = 1.0
    var tint: Color = Color(1.0, 1.0, 1.0, 1.0)
    var t_ms: float = 0.0
    var pulse_amp: float = 0.0
    var pulse_speed: float = 1.3

    func _draw() -> void:
        var tex := KhiyarAssets.atlas_tex(weak)
        if tex == null or sprite == "":
            return
        var reg := KhiyarAssets.region_exact(sprite, weak)
        if reg.size.x <= 0.0 or reg.size.y <= 0.0:
            return
        var src := Rect2(reg.position.x + reg.size.x * crop_l, reg.position.y + reg.size.y * crop_t,
            reg.size.x * (crop_r - crop_l), reg.size.y * (crop_b - crop_t))
        var w := size.x
        var h := size.y
        if w <= 4.0 or h <= 4.0 or src.size.x <= 0.0 or src.size.y <= 0.0:
            return
        var tr := w / h
        var sr := src.size.x / src.size.y
        if sr < tr:
            var keep_h := src.size.x / tr
            src.position.y += (src.size.y - keep_h) * 0.5
            src.size.y = keep_h
        else:
            var keep_w := src.size.y * tr
            src.position.x += (src.size.x - keep_w) * 0.5
            src.size.x = keep_w
        var c := tint
        if pulse_amp > 0.0:
            c.a *= 1.0 - pulse_amp * 0.5 + pulse_amp * 0.5 * sin(t_ms * pulse_speed)
        draw_texture_rect_region(tex, Rect2(0, 0, w, h), src, c)


class BrightPanel extends PanelContainer:
    ## Pass 13: alliance panel with Khiyar's bright delivered plate painted on
    ## the panel interior behind the content (crop + cover, no distortion).

    var sprite: String = ""
    var weak: bool = true
    var crop_l: float = 0.0
    var crop_t: float = 0.0
    var crop_r: float = 1.0
    var crop_b: float = 1.0
    var art_tint: Color = Color(1.0, 0.97, 0.90, 0.58)
    var inset: float = 3.0

    func _draw() -> void:
        var tex := KhiyarAssets.atlas_tex(weak)
        if tex == null or sprite == "":
            return
        var reg := KhiyarAssets.region_exact(sprite, weak)
        if reg.size.x <= 0.0 or reg.size.y <= 0.0:
            return
        var src := Rect2(reg.position.x + reg.size.x * crop_l, reg.position.y + reg.size.y * crop_t,
            reg.size.x * (crop_r - crop_l), reg.size.y * (crop_b - crop_t))
        var w := size.x - inset * 2.0
        var h := size.y - inset * 2.0
        if w <= 4.0 or h <= 4.0 or src.size.x <= 0.0 or src.size.y <= 0.0:
            return
        var tr := w / h
        var sr := src.size.x / src.size.y
        if sr < tr:
            var keep_h := src.size.x / tr
            src.position.y += (src.size.y - keep_h) * 0.5
            src.size.y = keep_h
        else:
            var keep_w := src.size.y * tr
            src.position.x += (src.size.x - keep_w) * 0.5
            src.size.x = keep_w
        draw_texture_rect_region(tex, Rect2(inset, inset, w, h), src, art_tint)


class MenuCalmArt extends Control:
    ## Pass 12: calm royal menu plate — Khiyar's delivered `menu_bg_calm` frame
    ## behind the centre composition with the `menu_corner_gold` ornaments on
    ## its four corners. Slow breathing keeps the background alive.
    ## Pass 13: prefers the delivered `menu_bg_no_fire` calm plate (no corner
    ## flames) with a soft dark backing so the gold copy stays legible while
    ## the city keeps showing through.

    var weak: bool = true
    var t_ms: float = 0.0
    # When corner_target is set the plate is skipped and only the four gilded
    # corners are drawn on that control's rect (settings panel frame).
    var draw_plate: bool = true
    var corner_target: Control = null

    func _draw_corner(tex: Texture2D, src: Rect2, dest_pos: Vector2, dest_size: Vector2, flip_h: bool, flip_v: bool, tint: Color) -> void:
        var cx := dest_pos.x + dest_size.x * 0.5
        var cy := dest_pos.y + dest_size.y * 0.5
        draw_set_transform(Vector2(cx, cy), 0.0, Vector2(-1.0 if flip_h else 1.0, -1.0 if flip_v else 1.0))
        draw_texture_rect_region(tex, Rect2(-dest_size.x * 0.5, -dest_size.y * 0.5, dest_size.x, dest_size.y), src, tint)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0))

    func _draw() -> void:
        var tex := KhiyarAssets.atlas_tex(weak)
        if tex == null:
            return
        var w := size.x
        var h := size.y
        if w <= 8.0 or h <= 8.0:
            return
        var nf := KhiyarAssets.region_exact("menu_bg_no_fire", weak)
        var use_no_fire := nf.size.x > 0.0 and nf.size.y > 0.0
        var bg_full := nf if use_no_fire else KhiyarAssets.region_exact("menu_bg_calm", weak)
        if bg_full.size.x <= 0.0 or bg_full.size.y <= 0.0:
            return
        # Delivered sheets carry the painted plate in a middle band; the
        # margins (and menu_bg_no_fire's top arch ornament) are outside it.
        var top_frac := 0.252 if use_no_fire else 0.217
        var height_frac := 0.730 if use_no_fire else 0.758
        var bg := Rect2(bg_full.position.x, bg_full.position.y + bg_full.size.y * top_frac, bg_full.size.x, bg_full.size.y * height_frac)
        var panel_w := minf(w * (0.54 if use_no_fire else 0.46), 690.0 if use_no_fire else 620.0)
        var panel_h := panel_w * (bg.size.y / bg.size.x)
        if panel_h > h - 150.0:
            panel_h = h - 150.0
            panel_w = panel_h * (bg.size.x / bg.size.y)
        var px := (w - panel_w) * 0.5
        var py := maxf((h - panel_h) * 0.5 + 16.0, 118.0)
        if corner_target != null and is_instance_valid(corner_target):
            var gr := corner_target.get_global_rect()
            var o := get_global_rect().position
            px = gr.position.x - o.x
            py = gr.position.y - o.y
            panel_w = gr.size.x
            panel_h = gr.size.y
        elif draw_plate:
            if use_no_fire:
                draw_rect(Rect2(px + panel_w * 0.035, py + panel_h * 0.05, panel_w * 0.93, panel_h * 0.90), Color(0.035, 0.05, 0.075, 0.42))
            var breathe := 0.86 + 0.06 * sin(t_ms * 0.9)
            var ptint := Color(1.0, 0.94, 0.83, breathe) if use_no_fire else Color(1.0, 0.98, 0.94, breathe)
            draw_texture_rect_region(tex, Rect2(px, py, panel_w, panel_h), bg, ptint)
        else:
            # corners only, on the four corners of this control (settings frame)
            px = 0.0
            py = 0.0
            panel_w = w
            panel_h = h
        if use_no_fire and draw_plate and corner_target == null:
            # the delivered calm plate already carries its own filigree corners
            return
        var cg := KhiyarAssets.region_exact("menu_corner_gold", weak)
        if cg.size.x > 0.0 and cg.size.y > 0.0:
            # the delivered sheet carries a spare left strip; the corner ornament
            # sits in its right ~78% and is already oriented as a top-right corner.
            var src := Rect2(cg.position.x + cg.size.x * 0.22, cg.position.y, cg.size.x * 0.78, cg.size.y)
            var cw := minf(panel_w * 0.24, 176.0)
            var chh := cw * (src.size.y / src.size.x)
            var pulse := 0.90 + 0.10 * sin(t_ms * 1.6)
            var tint := Color(1.0, 0.98, 0.92, pulse)
            _draw_corner(tex, src, Vector2(px + panel_w - cw, py), Vector2(cw, chh), false, false, tint)
            _draw_corner(tex, src, Vector2(px, py), Vector2(cw, chh), true, false, tint)
            _draw_corner(tex, src, Vector2(px + panel_w - cw, py + panel_h - chh), Vector2(cw, chh), false, true, tint)
            _draw_corner(tex, src, Vector2(px, py + panel_h - chh), Vector2(cw, chh), true, true, tint)


class AllyCrestArt extends Control:
    ## Pass 12: Khiyar's delivered alliance card frame (`alliance_member_frame`)
    ## with the royal flag emblem (`alliance_flag_emblem`) seated in its opening
    ## — the alliance panel header crest. One canvas item, atlas-batched draws.

    var weak: bool = true
    var t_ms: float = 0.0

    func _draw() -> void:
        var tex := KhiyarAssets.atlas_tex(weak)
        if tex == null:
            return
        var fr := KhiyarAssets.region_exact("alliance_member_frame", weak)
        var fl := KhiyarAssets.region_exact("alliance_flag_emblem", weak)
        var w := size.x
        var h := size.y
        if w <= 8.0 or h <= 8.0 or fr.size.x <= 0.0 or fl.size.x <= 0.0:
            return
        # Emblem fitted inside the frame's opening (delivered fractions).
        var ox := 0.105 * w
        var oy := 0.150 * h
        var ow := 0.790 * w
        var oh := 0.720 * h
        var fl_aspect := fl.size.x / fl.size.y
        var ew := ow
        var eh := ew / fl_aspect
        if eh > oh:
            eh = oh
            ew = eh * fl_aspect
        var sway := 1.4 * sin(t_ms * 1.7)
        draw_texture_rect_region(tex, Rect2(ox + (ow - ew) * 0.5 + sway, oy + (oh - eh) * 0.5, ew, eh), fl, Color(1.0, 0.98, 0.94, 0.98))
        draw_texture_rect_region(tex, Rect2(0, 0, w, h), fr, Color(1.04, 1.02, 0.98, 1.0))


class CmdHeroArt extends Control:
    ## Pass 07 pack (v5): paints the hero-column pieces under the portrait from
    ## Khiyar's delivered set — panel_bg_pattern (info backdrop), xp_bar (real
    ## progress), skill_card_frame + talent_tree_frame + equipment_grid summary
    ## tiles (icons + captions), honor_medal and rank_insignia. All from the
    ## tier atlas so the whole block costs a couple of draw calls.
    var col: Control = null
    var frame_node: Control = null
    var xp_node: Control = null
    var xp_parent: Control = null
    var tiles_node: Control = null
    var allow_card: bool = true
    var font: Font = null
    var weak: bool = true
    var rtl: bool = false
    var t_ms: float = 0.0
    var xp_frac: float = 0.0
    var skill_icon: String = "skill_sword"
    var skill_cap_a: String = ""
    var skill_cap_b: String = ""
    var talent_icons: Array = []
    var talent_cap: String = ""
    var talent_cap_b: String = ""
    var equip_icons: Array = []
    var equip_cap: String = ""
    var equip_cap_b: String = ""
    var rank_stars: int = 0

    func _atlas() -> Texture2D:
        return KhiyarAssets.atlas_tex(weak)

    func _spr(name: String, rect: Rect2, anchor: Vector2 = Vector2(0.5, 0.5), tint: Color = Color(1, 1, 1, 1)) -> bool:
        if rect.size.x <= 0.0 or rect.size.y <= 0.0:
            return false
        var tex := _atlas()
        var reg := KhiyarAssets.region_exact(name, weak)
        if tex == null or reg.size.x <= 0.0 or reg.size.y <= 0.0:
            return false
        var p := rect.position + anchor * rect.size
        draw_texture_rect_region(tex, Rect2(p.x - anchor.x * rect.size.x, p.y - anchor.y * rect.size.y, rect.size.x, rect.size.y), reg, tint)
        return true

    func _sub_spr(name: String, src_frac: Rect2, dest: Rect2, tint: Color = Color(1, 1, 1, 1)) -> bool:
        if dest.size.x <= 0.0 or dest.size.y <= 0.0:
            return false
        var tex := _atlas()
        var reg := KhiyarAssets.region_exact(name, weak)
        if tex == null or reg.size.x <= 0.0 or reg.size.y <= 0.0:
            return false
        var src := Rect2(reg.position.x + src_frac.position.x * reg.size.x, reg.position.y + src_frac.position.y * reg.size.y,
            src_frac.size.x * reg.size.x, src_frac.size.y * reg.size.y)
        draw_texture_rect_region(tex, dest, src, tint)
        return true

    func _txt(text: String, x: float, y: float, w: float, fsize: int, col: Color) -> void:
        # Single text draw (no outline pass) keeps the weak draw-call budget:
        # captions sit inside dark card slots so contrast stays readable.
        if font == null or text == "":
            return
        draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_CENTER, w, fsize, col)

    func _draw() -> void:
        if col == null or not is_instance_valid(col):
            return
        # Child coordinates of the hero column in this canvas's local space
        # (CmdHeroArt and hero_col share the panel content rect).
        var org := col.position - position
        var cw := col.size.x
        # Pass 12: Khiyar's delivered `commander_card_full` backs the whole hero
        # column as one unclipped royal card (crest arch, portrait opening and
        # framed foot). The delivered file also carries a spare side strip on
        # its right, so only the card body (left 74.1% of the sprite) is drawn.
        var card_drawn := false
        # Pass 13: `commander_card_clean` (clean gold-framed card, body = left
        # 81.6% of its sheet) replaces the busy pass-12 card; the old card stays
        # the fallback.
        if allow_card and (KhiyarAssets.has_atlas_sprite("commander_card_clean", weak) or KhiyarAssets.has_atlas_sprite("commander_card_full", weak)):
            var ctx_a := _atlas()
            var cname := "commander_card_clean" if KhiyarAssets.has_atlas_sprite("commander_card_clean", weak) else "commander_card_full"
            var creg := KhiyarAssets.region_exact(cname, weak)
            if ctx_a != null and creg.size.x > 4.0 and creg.size.y > 4.0 and cw > 8.0:
                var body_f := 0.816 if cname == "commander_card_clean" else 0.741
                var src := Rect2(creg.position.x, creg.position.y, creg.size.x * body_f, creg.size.y)
                var card_aspect := src.size.x / src.size.y
                var card_w := cw - 2.0
                var card_h := card_w / card_aspect
                if cname == "commander_card_full":
                    card_h = col.size.y - 2.0
                    card_w = card_h * card_aspect
                    if card_w > cw - 2.0:
                        card_w = cw - 2.0
                        card_h = card_w / card_aspect
                var cr := Rect2(org.x + (cw - card_w) * 0.5, org.y + (col.size.y - card_h) * 0.5 if cname == "commander_card_full" else org.y + 1.0, card_w, card_h)
                var br := 0.95 + 0.05 * sin(t_ms * 1.3)
                draw_texture_rect_region(ctx_a, cr, src, Color(br, br * 0.94, br * 0.84, 0.97))
                card_drawn = true
        # 1. Info backdrop: Khiyar's commander_panel_bg dark damask field fills
        # the whole block under the portrait so no dark void remains (pass 09).
        # Pass 12: when the full card is drawn it already carries that dark
        # interior, so the damask slab is skipped (no double backing).
        if not card_drawn and frame_node != null and is_instance_valid(frame_node):
            var info_y := org.y + frame_node.position.y + frame_node.size.y + 2.0
            var ph := org.y + col.size.y - info_y
            if ph > 10.0:
                _sub_spr("commander_panel_bg", Rect2(0.055, 0.075, 0.545, 0.85), Rect2(org.x, info_y, cw, ph), Color(0.96, 0.93, 0.96, 1.0))
        # 2. Painted XP bar (groove + clipped golden fill + end ornaments).
        if xp_node != null and is_instance_valid(xp_node):
            var xpos := org + (xp_parent.position if xp_parent != null and is_instance_valid(xp_parent) else Vector2.ZERO) + xp_node.position
            var xr := Rect2(xpos, xp_node.size)
            if xr.size.x > 20.0 and xr.size.y > 8.0 and KhiyarAssets.has_atlas_sprite("progress_bar_thin", weak):
                # Pass 13: delivered thin progress bar (440x69) with the
                # authoritative XP fraction shown by masking the missing part.
                var bh := minf(xr.size.y, xr.size.x * 69.0 / 440.0)
                var bw := minf(xr.size.x, bh * 440.0 / 69.0)
                var bx := xr.position.x + (xr.size.x - bw) * 0.5
                var by := xr.position.y + (xr.size.y - bh) * 0.5
                var xf := clampf(xp_frac, 0.0, 1.0)
                if xf <= 0.004:
                    # Empty bar: one dimmed draw of the delivered bar (the dark
                    # mask would be a second draw for no visual gain at 0 XP).
                    _sub_spr("progress_bar_thin", Rect2(0.0, 0.0, 1.0, 1.0), Rect2(bx, by, bw, bh), Color(0.62, 0.58, 0.52, 1.0))
                else:
                    _sub_spr("progress_bar_thin", Rect2(0.0, 0.0, 1.0, 1.0), Rect2(bx, by, bw, bh))
                    if xf < 0.995:
                        var ix0 := bx + bw * 0.012
                        var ix1 := bx + bw * 0.862
                        var cut := ix0 + (ix1 - ix0) * xf
                        draw_rect(Rect2(cut, by + bh * 0.16, ix1 - cut, bh * 0.66), Color(0.035, 0.04, 0.05, 0.84), true)
            elif xr.size.x > 20.0 and xr.size.y > 8.0:
                # groove (src x 212..350, y 36..152) and gold bricks (src x 68..204)
                var left_w := xr.size.x * 62.0 / 448.0
                var right_w := xr.size.x * 86.0 / 448.0
                var ix := xr.position.x + left_w * 0.70
                var iw := maxf(1.0, xr.size.x - left_w * 0.70 - right_w * 0.70)
                var iy := xr.position.y + xr.size.y * 36.0 / 189.0
                var ih := xr.size.y * 116.0 / 189.0
                _sub_spr("xp_bar", Rect2(212.0 / 448.0, 36.0 / 189.0, 138.0 / 448.0, 116.0 / 189.0), Rect2(ix, iy, iw, ih))
                var f := clampf(xp_frac, 0.0, 1.0)
                if f > 0.004:
                    var pulse := 0.88 + 0.12 * sin(t_ms * 2.2)
                    _sub_spr("xp_bar", Rect2(68.0 / 448.0, 36.0 / 189.0, 136.0 / 448.0 * f, 116.0 / 189.0), Rect2(ix, iy, iw * f, ih), Color(1.0, pulse, pulse * 0.92, 1.0))
                _sub_spr("xp_bar", Rect2(0.0, 0.0, 62.0 / 448.0, 1.0), Rect2(xr.position.x, xr.position.y, left_w, xr.size.y))
                _sub_spr("xp_bar", Rect2(360.0 / 448.0, 0.0, 88.0 / 448.0, 1.0), Rect2(xr.position.x + xr.size.x - right_w, xr.position.y, right_w, xr.size.y))
        # 3. Summary tiles: skill card / talent tree / equipment grid, sized as
        # large as the hero panel allows so they fill the panel to its foot.
        if tiles_node != null and is_instance_valid(tiles_node):
            var tr := Rect2(org + tiles_node.position, tiles_node.size)
            var gap := 4.0
            var ratio := 0.758 + 0.653 + 0.914
            var th := minf(tr.size.y - 4.0, (tr.size.x - gap * 2.0) / ratio)
            th = maxf(56.0, th)
            var w_skill := th * 0.758
            var w_tal := th * 0.653
            var w_eq := th * 0.914
            var total_w := w_skill + w_tal + w_eq + gap * 2.0
            var x0 := tr.position.x + maxf(0.0, (tr.size.x - total_w) * 0.5)
            var y0 := tr.position.y + maxf(0.0, (tr.size.y - th) * 0.5)
            # --- skill card: icon in the round frame, two caption slots below
            _spr("skill_card_frame", Rect2(x0, y0, w_skill, th))
            var icon_s := w_skill * 0.46
            _spr(str(skill_icon), Rect2(x0 + w_skill * 0.5 - icon_s * 0.5, y0 + th * 0.325 - icon_s * 0.5, icon_s, icon_s))
            var txts: Array = [
                [str(skill_cap_a), x0 + w_skill * 0.03, y0 + th * 0.735, w_skill * 0.94, 12, Color(1.0, 0.94, 0.80, 1.0)],
                [str(skill_cap_b), x0 + w_skill * 0.03, y0 + th * 0.90, w_skill * 0.94, 14, Color(1.0, 0.92, 0.62, 1.0)],
            ]
            x0 += w_skill + gap
            # --- talent tree: four talent icons seated on the delivered node rings
            _spr("talent_tree_frame", Rect2(x0, y0, w_tal, th))
            var tnodes := [Vector2(0.33, 0.21), Vector2(0.67, 0.21), Vector2(0.24, 0.48), Vector2(0.76, 0.48)]
            var tsz := w_tal * 0.26
            for i in mini(tnodes.size(), talent_icons.size()):
                var nd: Vector2 = tnodes[i]
                var ent = talent_icons[i]
                var on_t := true
                var nm := str(ent)
                if ent is Array:
                    nm = str(ent[0])
                    on_t = bool(ent[1])
                var tc := Color(1.08, 1.04, 0.96, 1.0) if on_t else Color(0.74, 0.71, 0.66, 0.88)
                _spr(nm, Rect2(x0 + nd.x * w_tal - tsz * 0.5, y0 + nd.y * th - tsz * 0.5, tsz, tsz), Vector2(0.5, 0.5), tc)
            txts.append([str(talent_cap), x0 + w_tal * 0.02, y0 + th * 0.735, w_tal * 0.96, 12, Color(1.0, 0.94, 0.80, 1.0)])
            txts.append([str(talent_cap_b), x0 + w_tal * 0.02, y0 + th * 0.90, w_tal * 0.96, 14, Color(1.0, 0.92, 0.62, 1.0)])
            x0 += w_tal + gap
            # --- equipment grid: three equipped icons in the top-row slots
            _spr("equipment_grid", Rect2(x0, y0, w_eq, th))
            var eslots := [Vector2(0.20, 0.26), Vector2(0.50, 0.26), Vector2(0.80, 0.26)]
            var esz := w_eq * 0.27
            for i in mini(eslots.size(), equip_icons.size()):
                var sl: Vector2 = eslots[i]
                var nm2 := str(equip_icons[i])
                _spr(nm2, Rect2(x0 + sl.x * w_eq - esz * 0.5, y0 + sl.y * th - esz * 0.5, esz, esz))
            txts.append([str(equip_cap), x0 + w_eq * 0.02, y0 + th * 0.735, w_eq * 0.96, 12, Color(1.0, 0.94, 0.80, 1.0)])
            txts.append([str(equip_cap_b), x0 + w_eq * 0.02, y0 + th * 0.90, w_eq * 0.96, 14, Color(1.0, 0.92, 0.62, 1.0)])
            # Soft dark strips behind the caption slots so the two-line captions
            # read cleanly over the tiles' painted frame art in both Latin and
            # Persian (same-color rects batch into one draw).
            var cap_w := [w_skill, w_tal, w_eq]
            var cap_x0 := tr.position.x + maxf(0.0, (tr.size.x - total_w) * 0.5)
            for i in 3:
                var cx_i := cap_x0 + (w_skill + gap if i >= 1 else 0.0) + (w_tal + gap if i >= 2 else 0.0)
                draw_rect(Rect2(cx_i + 2.0, y0 + th * 0.635, float(cap_w[i]) - 4.0, th * 0.355), Color(0.016, 0.02, 0.032, 0.72))
            # Draw every atlas sprite before every caption so the whole hero block
            # stays one atlas batch plus one caption batch on the weak tier.
            for tline in txts:
                _txt(str(tline[0]), float(tline[1]), float(tline[2]), float(tline[3]), int(tline[4]), tline[5])
        # 4. Pass 10: delivered portrait_frame_gold (gold frame + gems) crowns
        # the hero portrait; the frame node is sized to the sprite aspect and the
        # portrait holder sits inside the frame's opening.
        if frame_node != null and is_instance_valid(frame_node) and frame_node.size.x > 20.0:
            var fr := Rect2(org + frame_node.position, frame_node.size)
            if KhiyarAssets.has_atlas_sprite("portrait_frame_clean", weak):
                # Pass 13: clean gold frame (body = left 80.4% of its sheet; its
                # interior is translucent so the portrait shows through).
                var freg2 := KhiyarAssets.region_exact("portrait_frame_clean", weak)
                if freg2.size.x > 0.0:
                    var fsrc := Rect2(freg2.position.x, freg2.position.y, freg2.size.x * 0.804, freg2.size.y)
                    draw_texture_rect_region(_atlas(), fr, fsrc, Color(1.04, 1.02, 0.98, 1.0))
            else:
                var freg := KhiyarAssets.region_exact("portrait_frame_gold", weak)
                if freg.size.x > 0.0:
                    draw_texture_rect_region(_atlas(), fr, freg, Color(1.05, 1.03, 1.0, 1.0))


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

    # Pass 12: continuous background motion on the settings screen too — the
    # royal living shader keeps drifting clouds and gold dust behind the panel.
    var s_live := ColorRect.new()
    s_live.name = "SettingsLiving"
    s_live.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    s_live.color = Color.WHITE
    s_live.mouse_filter = Control.MOUSE_FILTER_IGNORE
    settings_bg_shader = ShaderMaterial.new()
    settings_bg_shader.shader = load("res://assets/theme/royal_living.gdshader")
    settings_bg_shader.set_shader_parameter("quality", 0)
    settings_bg_shader.set_shader_parameter("intensity", 0.85)
    s_live.material = settings_bg_shader
    settings_overlay.add_child(s_live)

    # Pass 12: Khiyar's delivered golden corner ornaments frame the settings
    # screen (calm royal corners on the dimmed backdrop, above the living
    # shader, behind the panel).
    if _khiyar_mode:
        settings_corner_art = MenuCalmArt.new()
        settings_corner_art.name = "SettingsCornerArt"
        settings_corner_art.weak = KhiyarAssets.weak_for_tier(quality_tier)
        settings_corner_art.draw_plate = false
        settings_corner_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        settings_corner_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        settings_overlay.add_child(settings_corner_art)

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
    box.add_theme_constant_override("separation", 6)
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

    var sep_audio := HSeparator.new()
    box.add_child(sep_audio)

    var audio_row := HBoxContainer.new()
    audio_row.name = "AudioRow"
    audio_row.add_theme_constant_override("separation", 10)
    box.add_child(audio_row)

    audio_title = Label.new()
    audio_title.name = "AudioTitle"
    audio_title.add_theme_color_override("font_color", _color("parchment_200"))
    audio_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    audio_row.add_child(audio_title)

    music_button = Button.new()
    music_button.name = "MusicToggleButton"
    music_button.custom_minimum_size = Vector2(170, 40)
    music_button.focus_mode = Control.FOCUS_NONE
    music_button.pressed.connect(_on_music_toggle_pressed)
    audio_row.add_child(music_button)

    sound_button = Button.new()
    sound_button.name = "SoundToggleButton"
    sound_button.custom_minimum_size = Vector2(170, 40)
    sound_button.focus_mode = Control.FOCUS_NONE
    sound_button.pressed.connect(_on_sound_toggle_pressed)
    audio_row.add_child(sound_button)

    audio_state = Label.new()
    audio_state.name = "AudioState"
    audio_state.clip_text = true
    audio_state.add_theme_color_override("font_color", _color("text_muted"))
    box.add_child(audio_state)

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
    bar.custom_minimum_size = Vector2(0, 16 if _menu_ui9_ok("bar_slot") else 8)
    if _menu_ui9_ok("bar_slot"):
        bar.add_theme_stylebox_override("background", KhiyarAssets.ui9_style("bar_slot", 44, 44, 8, 8, 2, 2))
        var kfg := StyleBoxFlat.new()
        kfg.bg_color = fill
        kfg.set_corner_radius_all(3)
        kfg.content_margin_left = 5
        kfg.content_margin_right = 5
        kfg.content_margin_top = 5
        kfg.content_margin_bottom = 5
        bar.add_theme_stylebox_override("fill", kfg)
        return bar
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color(0.03, 0.06, 0.10, 0.95)
    bg.set_corner_radius_all(4)
    var fg := StyleBoxFlat.new()
    fg.bg_color = fill
    fg.set_corner_radius_all(4)
    bar.add_theme_stylebox_override("background", bg)
    bar.add_theme_stylebox_override("fill", fg)
    return bar


func _small_panel_style(border: Color) -> StyleBox:
    if _menu_ui9_ok("panel_card"):
        # panel_card's baked gold frame is ~16px thick: keep text off it.
        var sb := KhiyarAssets.ui9_style("panel_card", 24, 24, 16, 16, 20, 11)
        sb.modulate_color = Color(1.08, 1.03, 0.95) if border == _color("gold_400") else Color(0.84, 0.84, 0.86)
        return sb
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


func _cmd_panel_style() -> StyleBox:
    if _menu_ui9_ok("panel_big"):
        # Commanders overlay: tighter margins than the map HUD so all four
        # panels breathe inside 720p with no clipped cards.
        return KhiyarAssets.ui9_style("panel_big", 44, 44, 20, 20, 18, 11)
    return _texture_style("res://assets/theme/panel_royal.png", 26, 12, 6)


func _cmd_detail_style() -> StyleBox:
    # Pass 10: same royal panel_big 9-slice as _cmd_panel_style with tighter
    # content padding so the attribute, skill, talent and equipment bands all
    # fit the 720p detail column without scrolling.
    if _menu_ui9_ok("panel_big"):
        # Pass 15: 24/19 content padding clears the painted ~24px frame so
        # headers ("Talent tree", "Commander equipment") sit inside the plate.
        return KhiyarAssets.ui9_style("panel_big", 44, 44, 20, 20, 24, 19)
    return _cmd_panel_style()


func _compact_button_style(btn: Button) -> void:
    # Slim variant of the crimson 9-slice button so dense commander cards fit 720p.
    if not _menu_ui9_ok("btn_crimson"):
        return
    for pair in [["normal", Color(1.0, 1.0, 1.0, 1.0)],
            ["hover", Color(1.14, 1.08, 1.0, 1.0)],
            ["pressed", Color(0.86, 0.82, 0.78, 1.0)],
            ["disabled", Color(0.56, 0.54, 0.52, 1.0)]]:
        # Pass 15: 5px vertical padding keeps the label inside the drawn red
        # field of the 9-slice (the old 2px pad put text on the gold border).
        var sb := KhiyarAssets.ui9_style("btn_crimson", 22, 22, 11, 11, 10, 5)
        sb.modulate_color = pair[1]
        btn.add_theme_stylebox_override(pair[0], sb)


func _tight_button(btn: Button, top: float = 4.0, bottom: float = 4.0, left: float = 10.0, right: float = 10.0) -> void:
    # Pass 15: content margins must clear the 11px 9-slice border art or the
    # glyphs collide with the frame. Defaults keep every dense label fully
    # inside its plate in both fa (taller line metrics) and en.
    if not _menu_ui9_ok("btn_crimson"):
        return
    for pair in [["normal", Color(1.0, 1.0, 1.0, 1.0)],
            ["hover", Color(1.14, 1.08, 1.0, 1.0)],
            ["pressed", Color(0.86, 0.82, 0.78, 1.0)],
            ["disabled", Color(0.56, 0.54, 0.52, 1.0)]]:
        var sb := KhiyarAssets.ui9_style("btn_crimson", 22, 22, 11, 11, 10, 2)
        sb.modulate_color = pair[1]
        sb.content_margin_top = top
        sb.content_margin_bottom = bottom
        sb.content_margin_left = left
        sb.content_margin_right = right
        btn.add_theme_stylebox_override(pair[0], sb)


func _compact_panel_style(border: Color, pad_h: int = 10) -> StyleBox:
    if _menu_ui9_ok("panel_card"):
        # Tighter padding than _small_panel_style so commander grids fit 720p.
        # Pass 15: width-constrained list rows pass pad_h >= 18 so text clears
        # the 24 px 9-slice frame (10 px clipped the power digits).
        var sb := KhiyarAssets.ui9_style("panel_card", 24, 24, 16, 16, pad_h, 6)
        sb.modulate_color = Color(1.08, 1.03, 0.95) if border == _color("gold_400") else Color(0.84, 0.84, 0.86)
        return sb
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.07, 0.13, 0.20, 0.72)
    box.border_color = border
    box.set_border_width_all(1)
    box.set_corner_radius_all(5)
    box.content_margin_left = pad_h
    box.content_margin_right = pad_h
    box.content_margin_top = 4
    box.content_margin_bottom = 4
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


func _recent_chats(n: int, channel: String = "kingdom") -> Array:
    var out: Array = []
    var chats: Array = sim_data.get("chats", []) if sim_data is Dictionary else []
    for m in chats:
        if m is Dictionary and str(m.get("channel", "kingdom")) == channel:
            out.append([_loc_text(str(m.get("sender_name", ""))), _loc_text(str(m.get("text", "")))])
    if out.size() > n:
        out = out.slice(out.size() - n)
    return out


func _build_map_hud() -> void:
    # ---- Pass 14 (AGENT-SIGNAL v17): Khiyar exact RoK-layout world map HUD --
    # Scaled from screen_world_map_exact (1920x1080 -> 1280x720):
    #   top-left circular portrait + power / VIP; top-centre five resource cells
    #   (gold food wood stone gem) with green +; top-right minimap + coordinates
    #   + centre/zoom round buttons; left column five 48px round buttons; right
    #   column six 48px round buttons; bottom-left 4-line chat panel + input;
    #   bottom-right big CITY toggle + army/scroll round buttons; the march
    #   panel sits bottom-centre only while a target is selected.
    # Pass 14b: one HudPaint canvas item paints the whole HUD (~9 draw calls);
    # clicks go through zero-draw hit Buttons, hidden labels keep the plumbing.
    var paint := _hud_paint_new(map_overlay, "MapHudPaint")
    map_hud_paint = paint
    var bind := {}
    _hud_player_block(paint, 64.0, _fmt_int(1944), t("hud.player_name"), t("hud.vip"), map_overlay, Vector2(10, 6), bind)
    map_name_hud_label = bind["name"]
    map_power_label = bind["power"]
    map_vip_label = bind["vip"]
    # Hidden legacy labels stay in the tree (locale plumbing + tests read them).
    map_title = Label.new()
    map_title.visible = false
    map_overlay.add_child(map_title)
    map_subtitle = Label.new()
    map_subtitle.visible = false
    map_overlay.add_child(map_subtitle)
    map_law_label = Label.new()
    map_law_label.visible = false
    map_overlay.add_child(map_law_label)
    map_info_label = Label.new()
    map_info_label.visible = false
    map_overlay.add_child(map_info_label)
    map_metrics_label = Label.new()
    map_metrics_label.visible = false
    map_overlay.add_child(map_metrics_label)
    map_legend_label = Label.new()
    map_legend_label.visible = false
    map_overlay.add_child(map_legend_label)
    map_minimap_title = Label.new()
    map_minimap_title.visible = false
    map_overlay.add_child(map_minimap_title)

    var kinds: Array = ["gold", "food", "wood", "stone"]
    for i in kinds.size():
        var kind: String = kinds[i]
        var ra := Label.new()
        ra.visible = false
        map_overlay.add_child(ra)
        map_res_amount[kind] = ra
        _hud_res_chip(paint, Vector2(346.0 + float(i) * 118.5, 6.0), "icon_" + kind, ra, true, 112.0)
    map_gem_amount = Label.new()
    map_gem_amount.visible = false
    map_gem_amount.text = _fmt_int(7452)
    map_overlay.add_child(map_gem_amount)
    _hud_res_chip(paint, Vector2(346.0 + 4.0 * 118.5, 6.0), "icon_gem", map_gem_amount, true, 112.0)

    var mm_bind := {}
    _hud_minimap(paint, map_overlay, 144.0, 98.0, Vector2(1280.0 - 10.0 - 144.0, 8.0), "X: 512  Y: 768", mm_bind, false)
    map_coords_label = mm_bind["coords"]
    map_minimap = Control.new()
    map_minimap.name = "WorldMinimap"
    map_minimap.position = Vector2(1280.0 - 10.0 - 141.0, 11.0)
    map_minimap.size = Vector2(138.0, 92.0)
    map_minimap.custom_minimum_size = Vector2(138.0, 92.0)
    map_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_minimap.set_script(load("res://scripts/minimap.gd"))
    map_overlay.add_child(map_minimap)
    map_minimap.setup(map_data, map_view)

    map_center_button = _hud_round_button(paint, map_overlay, Vector2(1280.0 - 10.0 - 32.0, 140.0), "compass_royal", 32.0, false, "", t("map.center"), func() -> void: map_view.focus_on_city())
    map_center_button.name = "MapCenterButton"
    map_zoom_in_button = _hud_round_button(paint, map_overlay, Vector2(1280.0 - 10.0 - 32.0 - 36.0, 142.0), "", 29.0, false, "+", "", func() -> void: map_view.zoom_by(1.15))
    map_zoom_in_button.name = "MapZoomIn"
    map_zoom_out_button = _hud_round_button(paint, map_overlay, Vector2(1280.0 - 10.0 - 32.0 - 36.0 - 33.0, 142.0), "", 29.0, false, "\u2212", "", func() -> void: map_view.zoom_by(1.0 / 1.15))
    map_zoom_out_button.name = "MapZoomOut"

    var left_defs: Array = [
        ["event_banner", "orders", "court_quests", true],
        ["honor_medal", "commanders", "open_commanders", false],
        ["potion", "trade", "court_trade", false],
        ["skill_sword", "reports", "court_reports", false],
        ["alliance_chest", "alliance", "open_alliance", false],
    ]
    var ly := 120.0
    for d in left_defs:
        var act := str(d[2])
        var b := _hud_round_button(paint, map_overlay, Vector2(8.0, ly), str(d[0]), 48.0, bool(d[3]), "", "", _on_hud_nav_pressed.bind(act))
        b.name = "MapHudLeft_" + str(d[1])
        ly += 56.0
    var right_defs: Array = [
        ["reward_chest", "events", "court_events", true],
        ["trophy", "rankings", "court_rankings", true],
        ["alliance_emblem", "alliance", "open_alliance", false],
        ["alliance_icon", "members", "open_alliance", false],
        ["court_lute", "morale", "court_events", false],
        ["key_lock", "settings", "open_settings", false],
    ]
    var ry := 178.0
    for d in right_defs:
        var act2 := str(d[2])
        var b2 := _hud_round_button(paint, map_overlay, Vector2(1280.0 - 8.0 - 48.0, ry), str(d[0]), 48.0, bool(d[3]), "", "", _on_hud_nav_pressed.bind(act2))
        b2.name = "MapHudRight_" + str(d[1])
        ry += 56.0

    # Bottom-left: 4-line kingdom chat panel + input row (RoK map chat box).
    var cp := Rect2(8.0, 720.0 - 8.0 - 128.0, 336.0, 128.0)
    paint.fills.append(["rect", cp, Color(0.035, 0.05, 0.075, 0.84)])
    paint.overs.append(["border", cp, Color(0.80, 0.64, 0.32, 0.92), 1.0])
    map_chat_lines = []
    for i in 4:
        var tag := Label.new()
        tag.visible = false
        map_overlay.add_child(tag)
        var msg := Label.new()
        msg.visible = false
        map_overlay.add_child(msg)
        map_chat_lines.append([tag, msg])
        var ry2 := cp.position.y + 6.0 + float(i) * 23.0
        paint.texts.append([tag, Rect2(cp.position.x + 8.0, ry2, 70.0, 20.0), 12, _color("turquoise_400"), HORIZONTAL_ALIGNMENT_LEFT, false, false])
        paint.texts.append([msg, Rect2(cp.position.x + 82.0, ry2, 246.0, 20.0), 12, _color("parchment_200"), HORIZONTAL_ALIGNMENT_LEFT, false, false])
    var in_r := Rect2(cp.position.x + 8.0, cp.position.y + 128.0 - 27.0, 320.0, 22.0)
    paint.fills.append(["rect", in_r, Color(0.03, 0.045, 0.07, 0.9)])
    paint.overs.append(["border", in_r, Color(0.55, 0.45, 0.25, 0.85), 1.0])
    paint.texts.append(["+", Rect2(in_r.position.x + 4.0, in_r.position.y, 18.0, 22.0), 14, _color("gold_500"), HORIZONTAL_ALIGNMENT_CENTER, false, true])
    map_chat_label = Label.new()
    map_chat_label.visible = false
    map_chat_label.text = t("hud.chat_preview")
    map_overlay.add_child(map_chat_label)
    paint.texts.append([map_chat_label, Rect2(in_r.position.x + 26.0, in_r.position.y, in_r.size.x - 62.0, 22.0), 12, _color("text_muted"), HORIZONTAL_ALIGNMENT_LEFT, false, false])
    paint.texts.append(["\u27a4", Rect2(in_r.position.x + in_r.size.x - 30.0, in_r.position.y, 26.0, 22.0), 14, _color("gold_400"), HORIZONTAL_ALIGNMENT_CENTER, false, true])

    # Bottom-right: big CITY toggle + army / orders round buttons + close X.
    var big_at := Vector2(1280.0 - 8.0 - 84.0, 720.0 - 8.0 - 84.0)
    paint.captions["map_big"] = t("nav.city")
    map_city_big_btn = _hud_big_button(paint, map_overlay, big_at, 84.0, "city_medium", "map_big", true, func() -> void:
        close_map()
        open_city()
    )
    map_city_big_btn.name = "MapHudBigCity"
    var map_army_btn := _hud_round_button(paint, map_overlay, Vector2(1280.0 - 8.0 - 84.0 - 10.0 - 46.0, 720.0 - 8.0 - 46.0 - 10.0), "skill_sword", 46.0, false, "", "", _on_hud_nav_pressed.bind("court_reports"))
    map_army_btn.name = "MapHudArmy"
    var map_orders_btn := _hud_round_button(paint, map_overlay, Vector2(1280.0 - 8.0 - 84.0 - 10.0 - 46.0 - 56.0, 720.0 - 8.0 - 46.0 - 10.0), "event_banner", 46.0, false, "", "", _on_hud_nav_pressed.bind("court_quests"))
    map_orders_btn.name = "MapHudOrders"
    map_close_button = _hud_round_button(paint, map_overlay, Vector2(1280.0 - 8.0 - 84.0 - 10.0 - 46.0 - 56.0 - 56.0, 720.0 - 8.0 - 32.0 - 6.0), "", 32.0, false, "\u2715", t("shell.close"), close_map)
    map_close_button.name = "MapCloseButton"

    # Bottom-centre: march panel (only while a camp / node / rival city is selected).
    map_bottom_panel = PanelContainer.new()
    map_bottom_panel.name = "MapBottomPanel"
    map_bottom_panel.anchor_left = 0.5
    map_bottom_panel.anchor_right = 0.5
    map_bottom_panel.anchor_top = 1.0
    map_bottom_panel.anchor_bottom = 1.0
    map_bottom_panel.offset_left = -404.0
    map_bottom_panel.offset_right = 404.0
    # Pass 15: lifted above the 128 px chat panel and the bottom-right round
    # buttons (the old -102..-10 span sat ON TOP of the chat text and close X).
    map_bottom_panel.offset_top = -236.0
    map_bottom_panel.offset_bottom = -144.0
    map_bottom_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
    map_bottom_panel.add_theme_stylebox_override("panel", _panel_big_style(24, 7))
    map_bottom_panel.visible = false
    map_overlay.add_child(map_bottom_panel)
    var bottom_col := VBoxContainer.new()
    bottom_col.add_theme_constant_override("separation", 4)
    map_bottom_panel.add_child(bottom_col)
    map_selected_label = Label.new()
    map_selected_label.name = "MapSelectedLabel"
    map_selected_label.add_theme_color_override("font_color", _color("gold_400"))
    map_selected_label.add_theme_font_size_override("font_size", 12)
    map_selected_label.clip_text = true
    bottom_col.add_child(map_selected_label)
    var march_row := HBoxContainer.new()
    march_row.name = "MapMarchRow"
    march_row.add_theme_constant_override("separation", 6)
    bottom_col.add_child(march_row)
    map_march_label = Label.new()
    map_march_label.name = "MapMarchLabel"
    map_march_label.custom_minimum_size = Vector2(230, 0)
    map_march_label.add_theme_color_override("font_color", _color("sandstone_400"))
    map_march_label.add_theme_font_size_override("font_size", 12)
    map_march_label.clip_text = true
    map_march_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    march_row.add_child(map_march_label)
    for kind in ["infantry", "archer", "cavalry"]:
        var minus := _hud_round_text_button("\u2212", 28.0)
        minus.focus_mode = Control.FOCUS_NONE
        minus.pressed.connect(_on_map_troop_adjust.bind(kind, -10))
        march_row.add_child(minus)
        map_troop_minus[kind] = minus
        var tname := Label.new()
        tname.add_theme_color_override("font_color", _color("text_muted"))
        tname.add_theme_font_size_override("font_size", 11)
        tname.set_meta("troop_kind", kind)
        march_row.add_child(tname)
        var cnt := Label.new()
        cnt.custom_minimum_size = Vector2(38, 0)
        cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        cnt.add_theme_color_override("font_color", _color("gold_400"))
        cnt.add_theme_font_size_override("font_size", 13)
        march_row.add_child(cnt)
        map_troop_labels[kind] = cnt
        var plus := _hud_round_text_button("+", 28.0)
        plus.focus_mode = Control.FOCUS_NONE
        plus.pressed.connect(_on_map_troop_adjust.bind(kind, 10))
        march_row.add_child(plus)
        map_troop_plus[kind] = plus
    map_send_button = Button.new()
    map_send_button.name = "MapSendButton"
    map_send_button.custom_minimum_size = Vector2(126, 32)
    map_send_button.focus_mode = Control.FOCUS_NONE
    map_send_button.add_theme_font_size_override("font_size", 13)
    map_send_button.pressed.connect(_on_map_send_march_pressed)
    march_row.add_child(map_send_button)
    map_status_label = Label.new()
    map_status_label.name = "MapStatusLabel"
    map_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    map_status_label.add_theme_color_override("font_color", _color("gold_500"))
    map_status_label.add_theme_font_size_override("font_size", 11)
    map_status_label.clip_text = true
    bottom_col.add_child(map_status_label)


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

    _build_map_hud()
    _wire_button_motion(map_overlay)


func _menu_ui9_ok(ui_name: String) -> bool:
    return _khiyar_mode and KhiyarAssets.ui9_available(ui_name)


func _panel_bar_style(pad_h: int = 16, pad_v: int = 7) -> StyleBox:
    # Khiyar 9-slice HUD bar (top title / resource / close strips).
    if _menu_ui9_ok("panel_bar"):
        return KhiyarAssets.ui9_style("panel_bar", 44, 44, 20, 20, pad_h, pad_v)
    return _texture_style("res://assets/theme/panel_royal.png", 26, 14, 9)


func _panel_big_style(pad_h: int = 30, pad_v: int = 14) -> StyleBox:
    # Khiyar 9-slice large panel (bottom bars, rosters, detail panels).
    # The baked art carries ~16px transparent padding plus a gold frame: keep
    # content margins clear of the visible border.
    if _menu_ui9_ok("panel_big"):
        return KhiyarAssets.ui9_style("panel_big", 44, 44, 20, 20, pad_h, pad_v)
    return _texture_style("res://assets/theme/panel_royal.png", 26, 14, 9)


func _map_hud_style() -> StyleBox:
    return _panel_big_style()


func _map_title_style() -> StyleBox:
    # Khiyar panel_bar caps are 44px wide: keep content clear of the frame.
    return _panel_bar_style(46, 6)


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
    var camp_id := 0
    var camp_tile := Vector2i(-1, -1)
    var node_id := 0
    for n in sim_data.get("resource_nodes", []):
        if n is Dictionary and int(n.get("x", -1)) == tile.x and int(n.get("y", -1)) == tile.y:
            node_id = int(n.get("id", 0))
            camp_tile = tile
            break
    if node_id > 0:
        map_target_kind = "node"
        parts.append("%s %s" % [t("map.resource_node"), t("sim.resource_" + str(_map_node_by_id(node_id).get("kind", "food")))])
        map_selected_label.text = " • ".join(parts)
    else:
        if info.has("feature"):
            var tf: Dictionary = info["feature"]
            if str(tf.get("kind", "")) == "barbarian_camp":
                camp_tile = tile
                for c in sim_data.get("camps", []):
                    if c is Dictionary and int(c.get("x", -1)) == tile.x and int(c.get("y", -1)) == tile.y:
                        camp_id = int(c.get("id", 0))
                        break
        map_target_kind = "camp" if camp_id > 0 else ""
    var rival_city_id := 0
    if node_id == 0 and camp_id == 0:
        for rc in sim_data.get("rival_cities", []):
            if rc is Dictionary and int(rc.get("x", -1)) == tile.x and int(rc.get("y", -1)) == tile.y:
                rival_city_id = int(rc.get("id", 0))
                break
        if rival_city_id > 0:
            map_target_kind = "city"
            var rcv := _map_rival_city_by_id(rival_city_id)
            parts.append("%s • %s %s • %s %s %s" % [
                t("map.rival_city"), t("sim.troops"),
                _fmt_int(int(rcv.get("total_troops", 0))), t("map.raid_loot"),
                _fmt_int(int(rcv.get("loot_gold", 0))), t("sim.resource_gold")
            ])
            if bool(rcv.get("raided", false)):
                parts.append(t("map.city_raided"))
            map_selected_label.text = " • ".join(parts)
    map_city_id = rival_city_id
    map_camp_id = camp_id
    map_node_id = node_id
    map_camp_tile = camp_tile
    _update_map_march_panel()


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
    if map_coords_label != null:
        map_coords_label.text = "X: %s  Y: %s" % [_fmt_int(tile.x * 12 + 2), _fmt_int(tile.y * 12 + 8)]


func _set_map_status(text: String, is_error: bool) -> void:
    if map_status_label == null:
        return
    map_status_is_error = is_error
    map_status_label.text = text
    map_status_label.add_theme_color_override("font_color", _color("crimson_500") if is_error else _color("gold_500"))


func _map_rival_city_by_id(city_id: int) -> Dictionary:
    for rc in sim_data.get("rival_cities", []):
        if rc is Dictionary and int(rc.get("id", 0)) == city_id:
            return rc
    return {}


func _map_city_battle_active(city_id: int) -> bool:
    for b in sim_data.get("battles", []):
        if b is Dictionary and b.get("city_id", null) != null and int(b.get("city_id", 0)) == city_id:
            return true
    return false


func _map_camp_by_id(camp_id: int) -> Dictionary:
    for c in sim_data.get("camps", []):
        if c is Dictionary and int(c.get("id", 0)) == camp_id:
            return c
    return {}


func _map_node_by_id(node_id: int) -> Dictionary:
    for n in sim_data.get("resource_nodes", []):
        if n is Dictionary and int(n.get("id", 0)) == node_id:
            return n
    return {}


func _select_map_camp_by_id(camp_id: int) -> bool:
    var c := _map_camp_by_id(camp_id)
    if c.is_empty():
        return false
    var tile := Vector2i(int(c.get("x", 0)), int(c.get("y", 0)))
    map_camp_id = camp_id
    map_node_id = 0
    map_target_kind = "camp"
    map_camp_tile = tile
    if map_view != null:
        map_view.selected_tile = tile
        map_view.queue_redraw()
    _update_map_selection(tile)
    return true


func _map_camp_battle_active(camp_id: int) -> bool:
    for b in sim_data.get("battles", []):
        if b is Dictionary and int(b.get("camp_id", 0)) == camp_id:
            return true
    return false


func _update_map_march_panel() -> void:
    if map_march_label == null:
        return
    if map_bottom_panel != null:
        # Pass 14: the march panel sits bottom-centre only while a camp, node or
        # rival city is targeted (the open map stays clear like RoK).
        map_bottom_panel.visible = map_camp_id > 0 or map_node_id > 0 or (map_target_kind == "city" and map_city_id > 0)
    for kind in ["infantry", "archer", "cavalry"]:
        var lbl: Label = map_troop_labels[kind]
        lbl.text = _fmt_int(int(map_troop_sel.get(kind, 0)))
    var camp: Dictionary = _map_camp_by_id(map_camp_id) if map_camp_id > 0 else {}
    if camp.is_empty() and map_node_id > 0:
        var node := _map_node_by_id(map_node_id)
        if not node.is_empty():
            var nkind := str(node.get("kind", "food"))
            var remaining := int(node.get("remaining", 0))
            var under_gather := false
            for m in sim_data.get("marches", []):
                if m is Dictionary and int(m.get("node_id", 0) if m.get("node_id", null) != null else 0) == map_node_id and str(m.get("state", "")) in ["outbound", "gathering"]:
                    under_gather = true
                    break
            map_march_label.text = t("map.node_title") % [t("sim.resource_" + nkind), _fmt_int(int(node.get("level", 1))), _fmt_int(remaining)]
            map_send_button.text = t("map.gather_button")
            var can_g := remaining > 0 and not under_gather and _gate_token != ""
            var total_sel_n := int(map_troop_sel["infantry"]) + int(map_troop_sel["archer"]) + int(map_troop_sel["cavalry"])
            if total_sel_n <= 0:
                can_g = false
            map_send_button.disabled = not can_g
            return
    if camp.is_empty() and map_node_id == 0 and map_target_kind == "city" and map_city_id > 0:
        var rcity := _map_rival_city_by_id(map_city_id)
        var raided := bool(rcity.get("raided", false))
        var under_raid := _map_city_battle_active(map_city_id)
        map_send_button.text = t("map.raid_button")
        map_march_label.text = "%s • %s %s • %s %s %s%s" % [
            t("map.rival_city"), t("sim.troops"),
            _fmt_int(int(rcity.get("total_troops", 0))), t("map.raid_loot"),
            _fmt_int(int(rcity.get("loot_gold", 0))), t("sim.resource_gold"),
            ("  •  " + t("map.city_raided")) if raided else ("  •  " + t("map.city_under_raid") if under_raid else "")
        ]
        var can_raid := (not raided) and (not under_raid) and _gate_token != "" and not map_status_is_error
        var total_sel_c := int(map_troop_sel["infantry"]) + int(map_troop_sel["archer"]) + int(map_troop_sel["cavalry"])
        if total_sel_c <= 0:
            can_raid = false
        map_send_button.disabled = not can_raid
        return
    if camp.is_empty():
        map_march_label.text = t("map.no_camp")
        map_send_button.text = t("map.send_march")
        map_send_button.disabled = true
        return
    map_send_button.text = t("map.send_march")
    var defeated := bool(camp.get("defeated", false))
    var under_attack := _map_camp_battle_active(map_camp_id)
    var defenders := int(camp.get("total_troops", 0))
    var status := t("map.camp_cleared") if defeated else (t("map.camp_under_attack") if under_attack else "%s %s" % [t("sim.troops"), _fmt_int(defenders)])
    map_march_label.text = "%s • %s %s • %s • %s" % [
        t("map.feature.barbarian_camp"),
        t("sim.level"), _fmt_int(int(camp.get("level", 1))),
        status,
        "%s %s" % [_fmt_int(int(camp.get("loot_gold", 0))), t("sim.resource_gold")]
    ]
    var can_send := (not defeated) and (not under_attack) and _gate_token != "" and not map_status_is_error
    var total_sel := int(map_troop_sel["infantry"]) + int(map_troop_sel["archer"]) + int(map_troop_sel["cavalry"])
    if total_sel <= 0:
        can_send = false
    map_send_button.disabled = not can_send


func _on_map_troop_adjust(kind: String, delta: int) -> void:
    var garrison: Dictionary = sim_data.get("garrison", {})
    var max_avail := int(garrison.get(kind, 0))
    var cur := int(map_troop_sel.get(kind, 0))
    map_troop_sel[kind] = clampi(cur + delta, 0, max_avail)
    _update_map_march_panel()


func _map_send_intent(intent: Dictionary) -> Dictionary:
    if _gate_token == "":
        _set_map_status(t("city.login_required"), true)
        return {}
    if not await _tcp_lock_acquire(15000):
        _set_map_status(t("gate.offline"), true)
        return {}
    var req_id := "map_%d_%d" % [int(_gate_player_id), int(Time.get_ticks_usec() % 100000000)]
    var msg := {
        "type": "intent",
        "token": _gate_token,
        "protocol_version": 1,
        "request_id": req_id,
        "intent": intent,
    }
    if not _tcp_send(msg):
        _tcp_lock_release()
        _set_map_status(t("gate.offline"), true)
        return {}
    var reply: Dictionary = await _await_reply(15000)
    _tcp_lock_release()
    if not reply.has("response"):
        _set_map_status(t("gate.failed"), true)
        return {}
    var resp: Dictionary = reply["response"]
    if bool(resp.get("ok", false)):
        if resp.get("snapshot") is Dictionary:
            _apply_city_snapshot(resp["snapshot"])
        _set_map_status(t("map.march_sent"), false)
        _update_map_march_panel()
        return resp
    var err: Dictionary = resp.get("error", {}) if resp.get("error") is Dictionary else {}
    _set_map_status(str(err.get("fa" if _is_rtl() else "en", t("gate.failed"))), true)
    return resp


func _send_map_march_selected() -> bool:
    var target: Dictionary = {}
    if map_camp_id > 0:
        target = _map_camp_by_id(map_camp_id)
    elif map_node_id > 0:
        target = _map_node_by_id(map_node_id)
    elif map_target_kind == "city" and map_city_id > 0:
        target = _map_rival_city_by_id(map_city_id)
    if target.is_empty():
        _set_map_status(t("map.no_camp"), true)
        return false
    var garrison: Dictionary = sim_data.get("garrison", {})
    for kind in ["infantry", "archer", "cavalry", "siege"]:
        if int(map_troop_sel.get(kind, 0)) > int(garrison.get(kind, 0)):
            _set_map_status(t("map.troop_low"), true)
            return false
    var troops := {
        "infantry": int(map_troop_sel["infantry"]),
        "archer": int(map_troop_sel["archer"]),
        "cavalry": int(map_troop_sel["cavalry"]),
        "siege": int(map_troop_sel.get("siege", 0)),
    }
    var intent := {
        "type": "start_march",
        "from": {"x": int(map_data.get("city_x", 20)), "y": int(map_data.get("city_y", 20))},
        "to": {"x": int(target.get("x", 0)), "y": int(target.get("y", 0))},
        "troops": troops,
    }
    var resp: Dictionary = await _map_send_intent(intent)
    return bool(resp.get("ok", false))


func _on_map_send_march_pressed() -> void:
    if map_send_button == null:
        return
    if _gate_token == "":
        _set_map_status(t("city.login_required"), true)
        return
    map_send_button.disabled = true
    await _send_map_march_selected()
    _update_map_march_panel()


func _has_new_battle_report() -> bool:
    for r in sim_data.get("battle_reports", []):
        if r is Dictionary and not map_seen_reports.has(int(r.get("battle_id", 0))):
            return true
    return false


func _check_map_reports() -> void:
    for r in sim_data.get("battle_reports", []):
        if not r is Dictionary:
            continue
        var rid := int(r.get("battle_id", 0))
        if map_seen_reports.has(rid):
            continue
        map_seen_reports[rid] = true
        if bool(r.get("victory", false)):
            _set_map_status(t("map.report_victory") % [_fmt_int(int(r.get("loot_food", 0))), _fmt_int(int(r.get("loot_gold", 0)))], false)
            if audio_director != null:
                audio_director.play_stinger("victory")
                audio_director.sfx("coin")
        else:
            _set_map_status(t("map.report_defeat"), true)
            if audio_director != null:
                audio_director.play_stinger("defeat")


func _map_march_ground_score(px: float, py: float) -> int:
    if map_view == null:
        return 0
    var cx := int(floor(px))
    var cy := int(floor(py))
    var mw: int = map_view.map_width
    var mh: int = map_view.map_height
    var score := 0
    for oy in range(-2, 3):
        for ox in range(-2, 3):
            var tx := cx + ox
            var ty := cy + oy
            if tx < 0 or ty < 0 or tx >= mw or ty >= mh:
                continue
            var idx := ty * mw + tx
            var w := 4 if (abs(ox) <= 1 and abs(oy) <= 1) else 1
            var terr: int = map_view.terrain[idx] if idx < map_view.terrain.size() else 6
            var feat: int = map_view.feature_at[idx] if idx < map_view.feature_at.size() else -1
            if terr == 4 and feat < 0:
                score += w
    return score


func _map_capture_frame_march(m: Dictionary, want_zoom: float) -> void:
    # Capture aid: frame the whole march column (head + ordered ranks) on the
    # screen midpoint with the column length taken into account.
    if map_view == null:
        return
    var fdm: Dictionary = m.get("from", {})
    var tdm: Dictionary = m.get("to", {})
    var recv := float(m.get("recv_at", map_view.elapsed))
    var fprog := 1.0 if CaptureFreeze.enabled else clampf((map_view.elapsed - recv) / 0.75, 0.0, 1.0)
    var prog := lerpf(float(m.get("prev", 0)), float(m.get("target", 0)), fprog) / 1000.0
    var pf := Vector2(float(fdm.get("x", 0)) + 0.5, float(fdm.get("y", 0)) + 0.5).lerp(
        Vector2(float(tdm.get("x", 0)) + 0.5, float(tdm.get("y", 0)) + 0.5), clampf(prog, 0.0, 1.0))
    var troops: Dictionary = m.get("troops", {})
    var n_rows := 0
    if int(troops.get("cavalry", 0)) > 0:
        n_rows += 1 + int(int(troops.get("cavalry", 0)) >= 60)
    if int(troops.get("archer", 0)) > 0:
        n_rows += 1 + int(int(troops.get("archer", 0)) >= 60)
    if int(troops.get("infantry", 0)) > 0:
        n_rows += 1 + int(int(troops.get("infantry", 0)) >= 60)
    if int(troops.get("siege", 0)) > 0:
        n_rows += 1 + int(int(troops.get("siege", 0)) >= 30)
    var rear := 96.0 + float(maxi(0, n_rows - 1)) * 80.0
    # Pass 13: the ordered march column (commander_front_column + march_column_ordered
    # + per-arm blocks) reports its own length so the camera frames all of it.
    if map_view != null and map_view.has_method("khiyar_march_rear"):
        var r13: float = map_view.khiyar_march_rear(troops)
        if r13 > 0.0:
            rear = r13
    var iso_head := Vector2((pf.x - pf.y) * 64.0, (pf.x + pf.y + 1.0) * 32.0)
    var dx_t := float(tdm.get("x", 0)) - float(fdm.get("x", 0))
    var dy_t := float(tdm.get("y", 0)) - float(fdm.get("y", 0))
    var dir_iso := Vector2((dx_t - dy_t) * 64.0, (dx_t + dy_t) * 32.0)
    if dir_iso.length() > 0.001:
        dir_iso = dir_iso.normalized()
    map_view.zoom = want_zoom
    # column midpoint at screen centre: head sits half the column ahead along dir
    map_view.cam_iso = iso_head - dir_iso * (rear * 0.42)
    map_view.queue_redraw()


func _run_battle_live_playtest() -> bool:
    if _gate_token == "":
        print("BATTLE_PLAYTEST_NO_TOKEN")
        return false
    await _city_sync_async()
    var camp_id := 0
    for c in sim_data.get("camps", []):
        if c is Dictionary and not bool(c.get("defeated", false)):
            camp_id = int(c.get("id", 0))
            break
    if camp_id == 0:
        print("BATTLE_PLAYTEST_NO_CAMP")
        return false
    _select_map_camp_by_id(camp_id)
    var start_gold := int(_find_entry(sim_data.get("resources", []), "kind", "gold").get("amount", 0))
    var known_reports: Dictionary = {}
    for r in sim_data.get("battle_reports", []):
        if r is Dictionary:
            known_reports[int(r.get("battle_id", 0))] = true
    var sent_ok: bool = await _send_map_march_selected()
    if not sent_ok:
        print("BATTLE_PLAYTEST_SEND_FAIL %s" % map_status_label.text)
        return false
    var saw_battle := false
    var report: Dictionary = {}
    for _i in 120:
        await get_tree().create_timer(0.12).timeout
        await _city_sync_async()
        if not sim_data.get("battles", []).is_empty():
            saw_battle = true
        for r in sim_data.get("battle_reports", []):
            if r is Dictionary and not known_reports.has(int(r.get("battle_id", 0))):
                report = r
                break
        if not report.is_empty():
            break
    if not saw_battle or report.is_empty():
        print("BATTLE_PLAYTEST_TIMEOUT saw_battle=%s report=%s" % [str(saw_battle), str(report)])
        return false
    if not bool(report.get("victory", false)) or int(report.get("loot_gold", 0)) <= 0:
        print("BATTLE_PLAYTEST_RESULT_FAIL %s" % str(report))
        return false
    var camp: Dictionary = _map_camp_by_id(camp_id)
    if not bool(camp.get("defeated", false)):
        print("BATTLE_PLAYTEST_CAMP_FAIL %s" % str(camp))
        return false
    var end_gold := int(_find_entry(sim_data.get("resources", []), "kind", "gold").get("amount", 0))
    if end_gold <= start_gold:
        print("BATTLE_PLAYTEST_LOOT_FAIL %d -> %d" % [start_gold, end_gold])
        return false
    # Cleared camp rejects another attack with a typed fa/en error.
    var again: Dictionary = await _map_send_intent({
        "type": "start_march",
        "from": {"x": int(map_data.get("city_x", 20)), "y": int(map_data.get("city_y", 20))},
        "to": {"x": int(camp.get("x", 0)), "y": int(camp.get("y", 0))},
        "troops": {"infantry": 10, "archer": 0, "cavalry": 0, "siege": 0},
    })
    var err: Dictionary = again.get("error", {}) if again.get("error") is Dictionary else {}
    if bool(again.get("ok", true)) or str(err.get("code", "")) != "E_CAMP_CLEARED":
        print("BATTLE_PLAYTEST_CLEARED_FAIL %s" % str(again))
        return false
    print("BATTLE_LIVE_PLAYTEST_DETAIL camp=%d rounds=%d victory=true loot_gold=%d camp_cleared=true typed_error=E_CAMP_CLEARED" % [
        camp_id, int(report.get("rounds", 0)), int(report.get("loot_gold", 0))
    ])
    return true


func open_map(duration: float = 0.22) -> void:
    if not _roster3d_ready and not _roster3d_busy:
        _render_roster_3d()
    if map_view == null:
        return
    map_overlay.visible = true
    map_view.set_process(true)
    map_view.ensure_3d()
    map_view.set_locale_data(strings, _is_rtl())
    _apply_map_copy()
    map_overlay.modulate.a = 0.0
    if duration <= 0.0 or not is_inside_tree():
        map_overlay.modulate.a = 1.0
    else:
        var tw := create_tween()
        tw.tween_property(map_overlay, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    map_opened = true
    map_status_is_error = false
    if map_status_label != null:
        map_status_label.text = ""
    _update_map_hud()
    _update_map_selection(map_view.selected_tile)
    _update_map_march_panel()
    if map_view != null and not sim_data.is_empty():
        map_view.update_world_state(sim_data)


func close_map() -> void:
    map_overlay.visible = false


func _apply_map_copy() -> void:
    if map_overlay == null:
        return
    map_title.text = t("map.title")
    map_subtitle.text = t("map.subtitle")
    map_button.text = t("nav.map")
    if map_close_button != null:
        map_close_button.tooltip_text = t("shell.close")
    if map_hud_paint != null:
        map_hud_paint.font = _font("fa_ui" if _is_rtl() else "en_ui")
        map_hud_paint.rtl = _is_rtl()
        map_hud_paint.captions["map_big"] = t("nav.city")
        map_hud_paint.queue_redraw()
    _refresh_map_chat()
    map_legend_label.text = t("map.legend")
    if map_law_label != null:
        map_law_label.text = t("map.territory_law")
    map_send_button.text = t("map.send_march")
    if map_minimap_title != null:
        map_minimap_title.text = t("hud.minimap")
    for kind in ["infantry", "archer", "cavalry"]:
        var lbl: Label = map_troop_labels[kind]
        lbl.text = t("sim.troop_" + kind)
    _apply_direction(map_overlay)
    _update_map_hud()
    _update_map_selection(map_view.selected_tile)
    _update_map_march_panel()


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
    city_view.place_requested.connect(_on_city_place_requested)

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

    _build_city_hud()
    _build_city_bottom_panel()
    _wire_button_motion(city_overlay)


func _on_hud_nav_pressed(action: String) -> void:
    # Pass 14: round HUD buttons route to the real overlays (court tabs,
    # commanders, alliance, settings) and keep the exact RoK HUD composition.
    if audio_director != null:
        audio_director.sfx("click")
    match action:
        "open_settings":
            open_settings()
        "open_commanders":
            open_commanders()
        "open_alliance":
            open_alliance()
        "court_rankings":
            open_court("rankings")
        "court_quests":
            open_court("quests")
        "court_events":
            open_court("events")
        "court_reports":
            open_court("reports")
        "court_trade":
            open_court("trade")


func _hud_round_text_button(symbol: String, px: float) -> Button:
    var b := Button.new()
    b.focus_mode = Control.FOCUS_NONE
    b.custom_minimum_size = Vector2(px, px)
    b.size = Vector2(px, px)
    b.text = symbol
    b.add_theme_font_size_override("font_size", int(px * 0.46))
    b.add_theme_color_override("font_color", Color(1.0, 0.94, 0.80, 1.0))
    var r := int(px * 0.5)
    b.add_theme_stylebox_override("normal", _hud_circle_style(Color(0.10, 0.07, 0.05, 0.90), Color(0.86, 0.68, 0.34, 0.96), r, 2, 0.0))
    b.add_theme_stylebox_override("hover", _hud_circle_style(Color(0.22, 0.10, 0.08, 0.95), Color(1.0, 0.84, 0.46, 1.0), r, 2, 0.0))
    b.add_theme_stylebox_override("pressed", _hud_circle_style(Color(0.16, 0.06, 0.05, 0.96), Color(0.70, 0.52, 0.26, 1.0), r, 2, 0.0))
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    return b


func _build_city_hud() -> void:
    # ---- Pass 14 (AGENT-SIGNAL v17): Khiyar exact RoK-layout city HUD ------
    # Scaled from screen_city_hud_exact (1920x1080 -> 1280x720):
    #   top-left circular portrait + name / power / VIP crown + red gem
    #   top-centre five equal resource cells (food wood stone gold gem) + green +
    #   top-right framed minimap + coordinates + expand round button
    #   left column five 48px round buttons; right column five 48px round buttons
    #   bottom-left wide chat bar; bottom-right big round city + map + army
    #   bottom-centre: scene stays clear, building panel only when a building is picked
    # Pass 14b: the whole HUD is painted by one HudPaint canvas item (~9 draw
    # calls); every interactive control is a zero-draw hit Button, and the
    # hidden labels keep the snapshot/locale plumbing untouched.
    var paint := _hud_paint_new(city_overlay, "CityHudPaint")
    city_hud_paint = paint
    var bind := {}
    _hud_player_block(paint, 64.0, _fmt_int(1944), t("hud.player_name"), t("hud.vip"), city_overlay, Vector2(10, 6), bind)
    city_name_hud_label = bind["name"]
    city_power_label = bind["power"]
    city_vip_label = bind["vip"]
    # Hidden legacy labels stay in the tree for locale/direction plumbing.
    city_title = Label.new()
    city_title.visible = false
    city_overlay.add_child(city_title)
    city_subtitle = Label.new()
    city_subtitle.visible = false
    city_overlay.add_child(city_subtitle)
    city_resources_title = Label.new()
    city_resources_title.visible = false
    city_overlay.add_child(city_resources_title)

    var kinds: Array = ["food", "wood", "stone", "gold"]
    for i in kinds.size():
        var kind: String = kinds[i]
        var rn := Label.new()
        rn.visible = false
        city_overlay.add_child(rn)
        city_res_name[kind] = rn
        var ra := Label.new()
        ra.visible = false
        city_overlay.add_child(ra)
        city_res_amount[kind] = ra
        _hud_res_chip(paint, Vector2(346.0 + float(i) * 118.5, 6.0), "icon_" + kind, ra, true, 112.0)
    city_gem_amount = Label.new()
    city_gem_amount.visible = false
    city_gem_amount.text = _fmt_int(1200)
    city_overlay.add_child(city_gem_amount)
    _hud_res_chip(paint, Vector2(346.0 + 4.0 * 118.5, 6.0), "icon_gem", city_gem_amount, true, 112.0)

    var mm_bind := {}
    _hud_minimap(paint, city_overlay, 138.0, 96.0, Vector2(1280.0 - 10.0 - 138.0, 6.0), "214 : 187", mm_bind)
    city_coords_label = mm_bind["coords"]
    city_map_button = _hud_round_button(paint, city_overlay, Vector2(1280.0 - 8.0 - 32.0, 132.0), "world_map_icon", 32.0, true, "", t("nav.map"), func() -> void:
        close_city()
        open_map()
    )
    city_map_button.name = "CityHudMapButton"

    var left_defs: Array = [
        ["key_lock", "settings", "open_settings", false],
        ["trophy", "rankings", "court_rankings", true],
        ["rank_insignia", "commanders", "open_commanders", false],
        ["skill_book", "tech", "open_commanders", false],
        ["event_banner", "quests", "court_quests", false],
    ]
    var ly := 92.0
    for d in left_defs:
        var act := str(d[2])
        var b := _hud_round_button(paint, city_overlay, Vector2(8.0, ly), str(d[0]), 48.0, bool(d[3]), "", "", _on_hud_nav_pressed.bind(act))
        b.name = "CityHudLeft_" + str(d[1])
        ly += 56.0
    var right_defs: Array = [
        ["wheel_fortune", "events", "court_events", true],
        ["skill_sword", "reports", "court_reports", false],
        ["alliance_icon", "alliance", "open_alliance", true],
        ["mail_icon", "mail", "open_alliance", true],
        ["reward_chest", "trade", "court_trade", false],
    ]
    var ry := 176.0
    for d in right_defs:
        var act2 := str(d[2])
        var b2 := _hud_round_button(paint, city_overlay, Vector2(1280.0 - 8.0 - 48.0, ry), str(d[0]), 48.0, bool(d[3]), "", "", _on_hud_nav_pressed.bind(act2))
        b2.name = "CityHudRight_" + str(d[1])
        ry += 56.0

    # bottom-left chat bar (icon + live preview)
    var chat_r := Rect2(8.0, 720.0 - 8.0 - 36.0 - 44.0, 428.0, 36.0)
    paint.fills.append(["rect", chat_r, Color(0.035, 0.05, 0.075, 0.82)])
    paint.overs.append(["border", chat_r, Color(0.80, 0.64, 0.32, 0.92), 1.0])
    _hud_atlas_sprite(paint, "mail_icon", Rect2(chat_r.position.x + 10.0, chat_r.position.y + 8.0, 20.0, 20.0))
    city_chat_label = Label.new()
    city_chat_label.visible = false
    city_overlay.add_child(city_chat_label)
    paint.texts.append([city_chat_label, Rect2(chat_r.position.x + 38.0, chat_r.position.y + 2.0, 380.0, 32.0), 13, _color("parchment_200"), HORIZONTAL_ALIGNMENT_LEFT, false, false])

    city_close_button = _hud_round_button(paint, city_overlay, Vector2(8.0, 720.0 - 8.0 - 34.0 - 2.0), "", 34.0, false, "\u2715", t("shell.close"), close_city)
    city_close_button.name = "CityCloseButton"

    var big_at := Vector2(1280.0 - 8.0 - 84.0, 720.0 - 8.0 - 84.0)
    paint.captions["city_big"] = t("nav.city")
    city_bottom_btn = _hud_big_button(paint, city_overlay, big_at, 84.0, "city_medium", "city_big", true)
    city_bottom_btn.name = "CityHudBigCity"
    var map_btn2 := _hud_round_button(paint, city_overlay, Vector2(1280.0 - 8.0 - 84.0 - 10.0 - 62.0, 720.0 - 8.0 - 62.0 - 10.0), "world_map_icon", 62.0, true, "", t("nav.map"), func() -> void:
        close_city()
        open_map()
    )
    map_btn2.name = "CityHudBigMap"
    var army_btn := _hud_round_button(paint, city_overlay, Vector2(1280.0 - 8.0 - 84.0 - 10.0 - 62.0 - 10.0 - 46.0, 720.0 - 8.0 - 46.0 - 10.0), "skill_sword", 46.0, false, "", "", _on_hud_nav_pressed.bind("court_reports"))
    army_btn.name = "CityHudArmy"


func _build_city_bottom_panel() -> void:
    # Building panel (RoK: only while a building is selected) — the selected
    # building's name, level/status, production, upgrade cost/queue and actions.
    city_bottom_panel = PanelContainer.new()
    city_bottom_panel.name = "CityBottomPanel"
    city_bottom_panel.anchor_left = 0.5
    city_bottom_panel.anchor_right = 0.5
    city_bottom_panel.anchor_top = 1.0
    city_bottom_panel.anchor_bottom = 1.0
    city_bottom_panel.offset_left = -452.0
    city_bottom_panel.offset_right = 452.0
    city_bottom_panel.offset_top = -110.0
    city_bottom_panel.offset_bottom = -10.0
    city_bottom_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
    city_bottom_panel.add_theme_stylebox_override("panel", _panel_big_style(26, 8))
    city_bottom_panel.visible = false
    city_bottom_panel.mouse_filter = Control.MOUSE_FILTER_STOP
    city_overlay.add_child(city_bottom_panel)
    var bottom_row := HBoxContainer.new()
    bottom_row.add_theme_constant_override("separation", 12)
    city_bottom_panel.add_child(bottom_row)
    var sel_col := VBoxContainer.new()
    sel_col.name = "CitySelectedCol"
    sel_col.custom_minimum_size = Vector2(205, 0)
    sel_col.add_theme_constant_override("separation", 1)
    bottom_row.add_child(sel_col)
    city_sel_name = Label.new()
    city_sel_name.name = "CitySelectedName"
    city_sel_name.add_theme_color_override("font_color", _color("gold_400"))
    city_sel_name.add_theme_font_size_override("font_size", 15)
    sel_col.add_child(city_sel_name)
    city_sel_detail = Label.new()
    city_sel_detail.name = "CitySelectedDetail"
    city_sel_detail.add_theme_color_override("font_color", _color("parchment_200"))
    city_sel_detail.add_theme_font_size_override("font_size", 11)
    city_sel_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    sel_col.add_child(city_sel_detail)
    city_sel_prod = Label.new()
    city_sel_prod.name = "CitySelectedProd"
    city_sel_prod.add_theme_color_override("font_color", _color("sandstone_400"))
    city_sel_prod.add_theme_font_size_override("font_size", 11)
    sel_col.add_child(city_sel_prod)
    var queue_col := VBoxContainer.new()
    queue_col.name = "CityQueueCol"
    queue_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    queue_col.custom_minimum_size = Vector2(230, 0)
    queue_col.add_theme_constant_override("separation", 3)
    bottom_row.add_child(queue_col)
    city_cost_label = Label.new()
    city_cost_label.name = "CityCostLabel"
    city_cost_label.add_theme_color_override("font_color", _color("gold_500"))
    city_cost_label.add_theme_font_size_override("font_size", 10)
    city_cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    queue_col.add_child(city_cost_label)
    city_sel_bar = _make_progress_bar(_color("gold_500"))
    city_sel_bar.custom_minimum_size = Vector2(0, 12 if _menu_ui9_ok("bar_slot") else 10)
    queue_col.add_child(city_sel_bar)
    city_build_queue_label = Label.new()
    city_build_queue_label.name = "CityBuildQueueLabel"
    city_build_queue_label.add_theme_color_override("font_color", _color("sandstone_400"))
    city_build_queue_label.add_theme_font_size_override("font_size", 10)
    city_build_queue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    queue_col.add_child(city_build_queue_label)
    city_status_label = Label.new()
    city_status_label.name = "CityStatusLabel"
    city_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    city_status_label.add_theme_color_override("font_color", _color("text_muted"))
    city_status_label.add_theme_font_size_override("font_size", 10)
    queue_col.add_child(city_status_label)
    var action_col := VBoxContainer.new()
    action_col.name = "CityActionCol"
    action_col.custom_minimum_size = Vector2(150, 0)
    action_col.add_theme_constant_override("separation", 3)
    bottom_row.add_child(action_col)
    city_upgrade_button = Button.new()
    city_upgrade_button.name = "CityUpgradeButton"
    city_upgrade_button.custom_minimum_size = Vector2(146, 31)
    city_upgrade_button.focus_mode = Control.FOCUS_NONE
    city_upgrade_button.add_theme_font_size_override("font_size", 13)
    city_upgrade_button.pressed.connect(_on_city_upgrade_pressed)
    action_col.add_child(city_upgrade_button)
    city_move_button = Button.new()
    city_move_button.name = "CityMoveButton"
    city_move_button.custom_minimum_size = Vector2(146, 25)
    city_move_button.focus_mode = Control.FOCUS_NONE
    city_move_button.add_theme_font_size_override("font_size", 11)
    city_move_button.pressed.connect(_on_city_move_pressed)
    action_col.add_child(city_move_button)
    city_training_title = Label.new()
    city_training_title.add_theme_color_override("font_color", _color("gold_500"))
    city_training_title.add_theme_font_size_override("font_size", 11)
    city_training_title.visible = false
    action_col.add_child(city_training_title)
    city_training_row = HBoxContainer.new()
    city_training_row.add_theme_constant_override("separation", 5)
    city_training_row.visible = false
    action_col.add_child(city_training_row)
    for arm in ["infantry", "archer", "cavalry", "siege"]:
        var tb := Button.new()
        tb.custom_minimum_size = Vector2(88, 26)
        tb.focus_mode = Control.FOCUS_NONE
        tb.add_theme_font_size_override("font_size", 11)
        tb.pressed.connect(_on_city_train_pressed.bind(arm))
        city_training_row.add_child(tb)
        city_train_buttons[arm] = tb
    city_training_queue_label = Label.new()
    city_training_queue_label.add_theme_color_override("font_color", _color("text_muted"))
    city_training_queue_label.add_theme_font_size_override("font_size", 10)
    city_training_queue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    city_training_queue_label.visible = false
    action_col.add_child(city_training_queue_label)
    city_hint = Label.new()
    city_hint.name = "CityHint"
    city_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    city_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    city_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    city_hint.add_theme_color_override("font_color", _color("text_muted"))
    city_hint.add_theme_font_size_override("font_size", 10)
    bottom_row.add_child(city_hint)


func _on_city_building_selected(kind: String) -> void:
    city_selected_kind = kind
    city_panel_user = true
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
    # Build queue (authoritative)
    if city_build_queue_label != null:
        var bq: Array = sim_data.get("build_queue", []) if sim_data is Dictionary else []
        if bq.is_empty():
            city_build_queue_label.text = "%s: %s" % [t("city.build_queue"), t("city.queue_empty")]
        else:
            var parts: Array[String] = []
            for q in bq:
                if q is Dictionary:
                    parts.append(t("city.queue_item") % [t("sim.building_" + str(q.get("building", ""))), _fmt_int(int(q.get("target_level", 2)))])
            city_build_queue_label.text = "%s: %s" % [t("city.build_queue"), " | ".join(parts)]
    # Barracks training controls
    var is_barracks := kind == "barracks"
    if city_training_title != null:
        city_training_title.visible = is_barracks
        city_training_title.text = t("city.training_title")
    if city_training_row != null:
        city_training_row.visible = is_barracks
        for arm in city_train_buttons.keys():
            var tb: Button = city_train_buttons[arm]
            tb.text = t("city.train_btn") % t("arm." + str(arm))
            tb.disabled = not city_live_connected or _gate_token == ""
    if city_training_queue_label != null:
        city_training_queue_label.visible = is_barracks
        if is_barracks:
            var tq: Array = sim_data.get("training_queue", []) if sim_data is Dictionary else []
            if tq.is_empty():
                city_training_queue_label.text = "%s: %s" % [t("city.training_queue"), t("city.training_empty")]
            else:
                var tparts: Array[String] = []
                for item in tq:
                    if item is Dictionary:
                        var secs := int(ceil(float(int(item.get("remaining_ticks", 0))) * 0.25))
                        tparts.append(t("city.training_item") % [t("arm." + str(item.get("arm", ""))), _fmt_int(int(item.get("count", 0))), _fmt_int(secs)])
                city_training_queue_label.text = "%s: %s" % [t("city.training_queue"), " | ".join(tparts)]
    if city_move_button != null:
        city_move_button.text = t("city.move_button")
        city_move_button.disabled = not city_live_connected or _gate_token == "" or upgrading
    if city_status_label != null and city_status_label.text == "":
        _update_city_connection_label()
    # Pass 14: the building panel sits at the bottom-centre only while the
    # player has picked a building (the default city view stays clear scene).
    if city_bottom_panel != null:
        city_bottom_panel.visible = city_panel_user


func _on_city_move_pressed() -> void:
    if city_view == null:
        return
    city_move_mode = true
    city_view.place_mode_kind = city_selected_kind
    _set_city_status(t("city.place_mode"), false)


func _on_city_place_requested(tile: Vector2i) -> void:
    if city_view == null:
        return
    city_view.place_mode_kind = ""
    city_move_mode = false
    if tile.x < 2 or tile.x > 9 or tile.y < 2 or tile.y > 9:
        _set_city_status(_resp_error_text({"error": {"fa": "این جایگاه برای ساخت‌وساز درون حصار نیست.", "en": "That tile is outside the buildable city grid."}}), true)
        return
    var resp: Dictionary = await _send_intent_generic({
        "type": "place_building", "building": city_selected_kind, "pos_x": tile.x, "pos_y": tile.y
    })
    if bool(resp.get("ok", false)):
        _set_city_status(t("city.placed"), false)
        if city_view != null:
            city_view.update_snapshot(sim_data)
            city_view.rebuild_3d()
        _update_city_selected()
    else:
        _set_city_status(_resp_error_text(resp), true)


func _on_city_train_pressed(arm: String) -> void:
    var resp: Dictionary = await _send_intent_generic({"type": "train_troops", "arm": arm, "count": 20})
    if bool(resp.get("ok", false)):
        _set_city_status(t("city.train_sent"), false)
    else:
        _set_city_status(_resp_error_text(resp), true)
    _update_city_selected()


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
    _update_hud_copy()
    if court_overlay != null and court_overlay.visible:
        _refresh_court_ui()
    city_live_connected = true
    if map_view != null:
        map_view.update_world_state(snapshot)
        _check_map_reports()
        if not snapshot.get("battles", []).is_empty() and not map_status_is_error and map_overlay != null and map_overlay.visible:
            _set_map_status(t("map.battle_active"), false)
        if map_camp_id > 0 or map_node_id > 0:
            _update_map_march_panel()
    if cmd_detail_col != null:
        _refresh_commanders_ui()
        _update_commander_detail(false)
    if ally_messages_box != null:
        _refresh_alliance_ui(false)
    _refresh_map_chat()


func _send_intent_generic(intent: Dictionary) -> Dictionary:
    if _gate_token == "":
        return {"ok": false, "error": {"fa": t("city.login_required"), "en": t("city.login_required")}}
    var req_id := "ui_%d_%d_%d" % [int(_gate_player_id), int(Time.get_ticks_usec()), randi() % 997]
    var resp: Dictionary = {}
    # Transport-level rate limiting is retried with the same idempotency key;
    # the server does not cache rejected-external requests, so a retry is safe.
    for attempt in 4:
        if not await _tcp_lock_acquire(15000):
            return {"ok": false, "error": {"fa": t("gate.offline"), "en": t("gate.offline")}}
        var msg := {
            "type": "intent",
            "token": _gate_token,
            "protocol_version": 1,
            "request_id": req_id,
            "intent": intent,
        }
        if not _tcp_send(msg):
            _tcp_lock_release()
            return {"ok": false, "error": {"fa": t("gate.offline"), "en": t("gate.offline")}}
        var reply: Dictionary = await _await_reply(15000)
        _tcp_lock_release()
        if not reply.has("response"):
            return {"ok": false, "error": {"fa": t("gate.failed"), "en": t("gate.failed")}}
        resp = reply["response"]
        var err: Dictionary = resp.get("error", {}) if resp.get("error") is Dictionary else {}
        if bool(resp.get("ok", false)) or str(err.get("code", "")) != "E_RATE_LIMITED":
            break
        await get_tree().create_timer(0.15).timeout
    if bool(resp.get("ok", false)) and resp.get("snapshot") is Dictionary:
        _apply_city_snapshot(resp["snapshot"])
    return resp


func _resp_error_text(resp: Dictionary) -> String:
    var err: Dictionary = resp.get("error", {}) if resp.get("error") is Dictionary else {}
    return str(err.get("fa" if _is_rtl() else "en", t("gate.failed")))


func _city_sync_async() -> void:
    if city_sync_busy or _gate_token == "" or _tcp == null:
        return
    if _tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
        return
    city_sync_busy = true
    if await _tcp_lock_acquire(15000):
        if _tcp_send({"type": "sync", "token": _gate_token, "protocol_version": 1}):
            var reply: Dictionary = await _await_reply(15000)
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
    if not await _tcp_lock_acquire(15000):
        _set_city_status(t("gate.offline"), true)
        return false
    var send_ok := _tcp_send(msg)
    if not send_ok:
        _tcp_lock_release()
        _set_city_status(t("gate.offline"), true)
        return false
    var reply: Dictionary = await _await_reply(15000)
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
    if city_close_button != null:
        city_close_button.tooltip_text = t("shell.close")
    city_resources_title.text = t("city.resources_title")
    city_button.text = t("nav.city")
    city_hint.text = t("city.hint")
    if not city_status_is_error:
        _update_city_connection_label()
    for kind in ["food", "wood", "stone", "gold"]:
        city_res_name[kind].text = t("sim.resource_" + kind)
    if city_coords_label != null:
        var pc_c: Dictionary = sim_data.get("player_city", {}) if sim_data is Dictionary else {}
        city_coords_label.text = "%s : %s" % [_fmt_int(214 + int(pc_c.get("x", 12)) * 2), _fmt_int(187 + int(pc_c.get("y", 9)) * 2)]
    if city_chat_label != null:
        city_chat_label.text = t("hud.chat_preview")
    if city_hud_paint != null:
        city_hud_paint.font = _font("fa_ui" if _is_rtl() else "en_ui")
        city_hud_paint.rtl = _is_rtl()
        city_hud_paint.captions["city_big"] = t("nav.city")
        city_hud_paint.queue_redraw()
    if city_view != null:
        city_view.set_locale_data(strings, _font("fa_ui" if _is_rtl() else "en_ui"), _font("fa_ui_semibold" if _is_rtl() else "en_ui"), _is_rtl())
    _apply_direction(city_overlay)
    _update_city_counters(true)
    _update_city_selected()


func open_city(duration: float = 0.22) -> void:
    if city_view == null:
        return
    city_overlay.visible = true
    city_view.ensure_3d()
    city_panel_user = false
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


class HudBarArt extends Control:
    ## Pass 15: RoK-style progress bar drawn from flat HUD primitives — dark
    ## rounded track, coloured fill with a gloss line, gold frame. The pass-14
    ## version scaled the delivered 440x69 `progress_bar_thin` to fit the row
    ## height, which collapsed the commander XP bar to ~127px wide (invisible
    ## under the name plate) and made the alliance treasury bar look broken.
    var frac: float = 0.0
    var weak: bool = true
    var t_ms: float = 0.0
    var fill_color: Color = Color(0.84, 0.24, 0.14, 0.98)
    var track_color: Color = Color(0.075, 0.06, 0.045, 0.95)
    var frame_color: Color = Color(0.86, 0.68, 0.34, 0.98)
    var detailed: bool = true

    func _draw() -> void:
        var w := size.x
        var h := size.y
        if w < 8.0 or h < 4.0:
            return
        draw_rect(Rect2(0.0, 0.0, w, h), track_color, true)
        var xf := clampf(frac, 0.0, 1.0)
        var inner := Rect2(2.0, 2.0, w - 4.0, h - 4.0)
        if xf > 0.002 and inner.size.x > 2.0:
            var fw := minf(inner.size.x, maxf(inner.size.y * 0.55, inner.size.x * xf))
            draw_rect(Rect2(inner.position.x, inner.position.y, fw, inner.size.y), fill_color, true)
            if detailed:
                draw_rect(Rect2(inner.position.x, inner.position.y, fw, inner.size.y * 0.44), Color(1.0, 0.86, 0.62, 0.30), true)
                var gloss := 0.55 + 0.45 * sin(t_ms * 2.4)
                draw_rect(Rect2(inner.position.x, inner.position.y + inner.size.y * 0.12, minf(fw, h * 2.2), inner.size.y * 0.26), Color(1.0, 0.94, 0.78, 0.16 * gloss), true)
        var bw := maxf(1.0, minf(1.6, h * 0.12))
        draw_rect(Rect2(0.0, 0.0, w, bw), frame_color, true)
        draw_rect(Rect2(0.0, h - bw, w, bw), frame_color.darkened(0.28), true)
        draw_rect(Rect2(0.0, 0.0, bw, h), frame_color.darkened(0.14), true)
        draw_rect(Rect2(w - bw, 0.0, bw, h), frame_color.darkened(0.14), true)


class BigActionBtn extends Button:
    ## Pass 15 (draw budget): the delivered icon and the caption are painted in
    ## the button's own canvas item (one draw per big action) instead of a child
    ## HBox + TextureRect + Label — commanders drops from 154 to <150 draws.
    var accent: Color = Color(0.42, 0.08, 0.06, 0.96)
    var icon_tex: Texture2D = null
    var icon_px: float = 30.0
    var caption: String = ""
    var caption_fs: int = 15

    func _draw() -> void:
        var f := get_theme_font("font")
        var fsz := caption_fs
        var tw := 0.0
        if f != null and caption != "":
            tw = f.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
        var isz := icon_px if icon_tex != null else 0.0
        var gap := 6.0 if isz > 0.0 and tw > 0.0 else 0.0
        var total := isz + gap + tw
        var max_w := maxf(8.0, size.x - 14.0)
        if total > max_w:
            var sc := max_w / total
            fsz = maxi(9, int(round(float(fsz) * sc)))
            if f != null and caption != "":
                tw = f.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
            isz *= sc
            gap *= sc
            total = isz + gap + tw
        var x0 := (size.x - total) * 0.5
        if icon_tex != null and isz > 0.0:
            var ih := minf(isz, maxf(4.0, size.y - 10.0))
            draw_texture_rect(icon_tex, Rect2(x0, (size.y - ih) * 0.5, isz, ih), false, Color(1, 1, 1, 0.55 if disabled else 1.0))
        if f != null and caption != "":
            var col := Color(0.80, 0.76, 0.68, 0.82) if disabled else Color(1.0, 0.95, 0.82, 1.0)
            var asc := f.get_ascent(fsz)
            var desc := f.get_descent(fsz)
            draw_string(f, Vector2(x0 + isz + gap, (size.y + asc - desc) * 0.5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)


func _style_cmd_big_action(btn: Button, accent: Color, icon_name: String, label_fs: int = 15, icon_px: int = 30) -> void:
    # Pass 15: big coloured action buttons (RoK red / blue / green blocks).
    # The delivered icon + caption live in an HBox inside the button: the old
    # pass-14 expand_icon put the icon on top of the text ("Train" was drawn
    # over the sword icon, the alliance captions were unreadable).
    btn.focus_mode = Control.FOCUS_NONE
    btn.custom_minimum_size = Vector2(0, 58)
    btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    btn.clip_text = true
    btn.text = ""
    btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82, 1.0))
    btn.add_theme_color_override("font_color_disabled", Color(0.80, 0.76, 0.68, 0.80))
    btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.88, 1.0))
    btn.add_theme_stylebox_override("normal", _hud_circle_style(accent, Color(0.90, 0.74, 0.38, 0.96), 9, 2, 4.0))
    btn.add_theme_stylebox_override("hover", _hud_circle_style(Color(minf(1.0, accent.r + 0.12), minf(1.0, accent.g + 0.10), minf(1.0, accent.b + 0.08), 0.98), Color(1.0, 0.86, 0.48, 1.0), 9, 2, 4.0))
    btn.add_theme_stylebox_override("pressed", _hud_circle_style(Color(accent.r * 0.7, accent.g * 0.7, accent.b * 0.7, 0.98), Color(0.72, 0.56, 0.28, 1.0), 9, 2, 4.0))
    btn.add_theme_stylebox_override("disabled", _hud_circle_style(Color(accent.r * 0.45 + 0.04, accent.g * 0.45 + 0.04, accent.b * 0.45 + 0.04, 0.90), Color(0.55, 0.46, 0.28, 0.85), 9, 2, 4.0))
    btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    if btn is BigActionBtn:
        var bb := btn as BigActionBtn
        bb.accent = accent
        bb.icon_tex = KhiyarAssets.icon_texture(icon_name, KhiyarAssets.weak_for_tier(quality_tier))
        bb.icon_px = float(icon_px)
        bb.caption_fs = label_fs
        bb.queue_redraw()


func _big_btn_caption(btn: Button, text: String, font_px: int = -1) -> void:
    # Pass 15: the caption is painted by the child Label (icon + text row).
    # Button.text stays empty so the engine never double-draws the caption.
    if btn == null:
        return
    btn.set_meta("caption", text)
    if btn is BigActionBtn:
        var bb := btn as BigActionBtn
        bb.caption = text
        if font_px > 0:
            bb.caption_fs = font_px
        bb.queue_redraw()
    if btn.has_meta("caption_lbl"):
        var lbl = btn.get_meta("caption_lbl")
        if lbl != null and is_instance_valid(lbl):
            lbl.text = text
            if font_px > 0:
                lbl.add_theme_font_size_override("font_size", font_px)


func _build_commanders_overlay() -> void:
    commanders_overlay = Control.new()
    commanders_overlay.name = "CommandersOverlay"
    commanders_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    commanders_overlay.visible = false
    add_child(commanders_overlay)

    commanders_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    var solid := ColorRect.new()
    solid.name = "CommandersSolid"
    solid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    solid.color = Color(0.022, 0.04, 0.065, 0.98)
    solid.mouse_filter = Control.MOUSE_FILTER_IGNORE
    commanders_overlay.add_child(solid)
    var bg := ColorRect.new()
    bg.name = "CommandersBackdrop"
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.color = Color.WHITE
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cmd_bg_shader = ShaderMaterial.new()
    cmd_bg_shader.shader = load("res://assets/theme/royal_living.gdshader")
    cmd_bg_shader.set_shader_parameter("quality", 0)
    cmd_bg_shader.set_shader_parameter("intensity", 0.92)
    bg.material = cmd_bg_shader
    commanders_overlay.add_child(bg)

    # ---- Pass 14 (AGENT-SIGNAL v17): Khiyar exact RoK-layout commander ------
    # Scaled from screen_commander_exact (1920x1080 -> 1280x720):
    #   left third: big framed portrait card + stars + talent points
    #   top-centre: level badge, name plate, thin XP bar + gem
    #   centre: four equal skill cards in one row over three big action buttons
    #   right: talent tree panel over the equipment slots row
    #   bottom: horizontal roster strip; top-right help + close round buttons.
    cmd_title = Label.new()
    cmd_title.visible = false
    commanders_overlay.add_child(cmd_title)
    cmd_subtitle = Label.new()
    cmd_subtitle.visible = false
    commanders_overlay.add_child(cmd_subtitle)
    cmd_roster_title = Label.new()
    cmd_roster_title.visible = false
    commanders_overlay.add_child(cmd_roster_title)
    cmd_status_label = Label.new()
    cmd_status_label.add_theme_color_override("font_color", _color("gold_500"))
    cmd_status_label.add_theme_font_size_override("font_size", 11)
    cmd_status_label.clip_text = true
    cmd_status_label.position = Vector2(12.0, 704.0)
    cmd_status_label.size = Vector2(420.0, 12.0)
    commanders_overlay.add_child(cmd_status_label)
    # Hidden stat band stays in the tree so the attribute values keep updating
    # from the authoritative snapshot (the RoK commander screen shows them via
    # the power line + detail values; no visible stat grid in the target).
    cmd_stats_title = Label.new()
    cmd_stats_title.visible = false
    commanders_overlay.add_child(cmd_stats_title)
    cmd_detail_col = VBoxContainer.new()
    cmd_detail_col.visible = false
    commanders_overlay.add_child(cmd_detail_col)
    for stat_key in CMD_STAT_KEYS:
        var scell := RichTextLabel.new()
        scell.bbcode_enabled = true
        scell.visible = false
        commanders_overlay.add_child(scell)
        cmd_stat_value[stat_key] = scell
        cmd_stat_name_labels[stat_key] = scell
        _set_cmd_stat_value(stat_key, 0)

    var cmd_help_btn := _hud_round_text_button("?", 34.0)
    cmd_help_btn.name = "CommandersHelpButton"
    cmd_help_btn.position = Vector2(1280.0 - 12.0 - 34.0 - 42.0, 8.0)
    cmd_help_btn.tooltip_text = t("cmd.title")
    commanders_overlay.add_child(cmd_help_btn)
    cmd_close_button = _hud_round_text_button("✕", 34.0)
    cmd_close_button.name = "CommandersCloseButton"
    cmd_close_button.position = Vector2(1280.0 - 12.0 - 34.0, 8.0)
    cmd_close_button.pressed.connect(close_commanders)
    commanders_overlay.add_child(cmd_close_button)

    # --- LEFT: hero card (big framed portrait, stars, talent points) ---------
    var hero_card := Control.new()
    hero_card.name = "CmdHeroCard"
    hero_card.position = Vector2(8.0, 8.0)
    hero_card.size = Vector2(296.0, 556.0)
    hero_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    commanders_overlay.add_child(hero_card)
    cmd_hero_art = CmdHeroArt.new()
    cmd_hero_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cmd_hero_art.weak = KhiyarAssets.weak_for_tier(quality_tier)
    cmd_hero_art.font = _font("fa_ui" if _is_rtl() else "en_ui")
    cmd_hero_art.rtl = _is_rtl()
    cmd_hero_art.visible = _khiyar_mode
    hero_card.add_child(cmd_hero_art)
    var hero_col := VBoxContainer.new()
    hero_col.position = Vector2(0.0, 0.0)
    hero_col.size = Vector2(296.0, 556.0)
    hero_col.add_theme_constant_override("separation", 0)
    hero_card.add_child(hero_col)
    cmd_hero_art.col = hero_col

    var clean_frame := _khiyar_mode and KhiyarAssets.has_atlas_sprite("portrait_frame_clean", KhiyarAssets.weak_for_tier(quality_tier))
    cmd_hero_art.allow_card = not clean_frame
    var frame_sz := Vector2(280, 352) if clean_frame else Vector2(264, 290)
    var open_fr := Rect2(0.125, 0.195, 0.741, 0.639) if clean_frame else Rect2(0.2386, 0.1483, 0.6023, 0.6414)
    var hero_top := Control.new()
    hero_top.custom_minimum_size = Vector2(0.0, 6.0)
    hero_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hero_col.add_child(hero_top)
    var frame := Control.new()
    frame.name = "CmdPortraitFrame"
    frame.custom_minimum_size = frame_sz
    frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    hero_col.add_child(frame)
    cmd_hero_art.frame_node = frame
    var frame_mat := ColorRect.new()
    frame_mat.color = Color(0.022, 0.026, 0.038, 1.0)
    frame_mat.position = Vector2(frame_sz.x * open_fr.position.x, frame_sz.y * open_fr.position.y)
    frame_mat.size = Vector2(frame_sz.x * open_fr.size.x, frame_sz.y * open_fr.size.y)
    frame_mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
    frame.add_child(frame_mat)
    var portrait_holder := Control.new()
    portrait_holder.position = frame_mat.position
    portrait_holder.size = frame_mat.size
    portrait_holder.clip_contents = true
    frame.add_child(portrait_holder)
    cmd_portrait_glow = TextureRect.new()
    cmd_portrait_glow.texture = load("res://assets/theme/ember.svg")
    cmd_portrait_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    cmd_portrait_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    cmd_portrait_glow.stretch_mode = TextureRect.STRETCH_SCALE
    cmd_portrait_glow.modulate = Color(1.0, 0.78, 0.36, 0.22)
    cmd_portrait_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var glow_mat := CanvasItemMaterial.new()
    glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    cmd_portrait_glow.material = glow_mat
    cmd_portrait_glow.visible = not _khiyar_mode
    portrait_holder.add_child(cmd_portrait_glow)
    cmd_portrait = TextureRect.new()
    cmd_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    cmd_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    cmd_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    cmd_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
    portrait_holder.add_child(cmd_portrait)
    cmd_particles = CPUParticles2D.new()
    cmd_particles.texture = load("res://assets/theme/ember.svg")
    cmd_particles.amount = 18
    cmd_particles.lifetime = 6.0
    cmd_particles.preprocess = 4.0
    cmd_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
    cmd_particles.emission_rect_extents = Vector2(72, 80)
    cmd_particles.position = Vector2(80, 94)
    cmd_particles.direction = Vector2(0.2, -1.0)
    cmd_particles.spread = 60.0
    cmd_particles.gravity = Vector2(0, -5.0)
    cmd_particles.initial_velocity_min = 4.0
    cmd_particles.initial_velocity_max = 13.0
    cmd_particles.scale_amount_min = 0.05
    cmd_particles.scale_amount_max = 0.20
    cmd_particles.color = Color(1.0, 0.82, 0.42, 0.5)
    var part_mat := CanvasItemMaterial.new()
    part_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    cmd_particles.material = part_mat
    portrait_holder.add_child(cmd_particles)
    cmd_particles.visible = not _khiyar_mode

    # Pass 15 (draw budget): the five hero-card info lines (title, role,
    # talent points, power, xp) are painted by ONE CmdHeroInfoArt canvas item
    # (same font atlas -> one batched text draw) instead of five Labels.
    # Hidden Labels stay in the tree as data holders for refresh/snapshot code.
    cmd_title_label = Label.new()
    cmd_title_label.visible = false
    commanders_overlay.add_child(cmd_title_label)
    cmd_hero_role_label = Label.new()
    cmd_hero_role_label.visible = false
    commanders_overlay.add_child(cmd_hero_role_label)
    # Stars sit over the portrait foot (RoK: stars inside the hero card), so
    # the row is anchored on the card itself instead of the info column below.
    cmd_stars_row = HBoxContainer.new()
    cmd_stars_row.add_theme_constant_override("separation", 0)
    cmd_stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
    cmd_stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cmd_stars_row.position = Vector2(63.0, 222.0)
    cmd_stars_row.size = Vector2(170.0, 78.0)
    hero_card.add_child(cmd_stars_row)
    var star_tex: Texture2D = _khiyar_tex("commander_star", "res://assets/theme/star.svg")
    cmd_star_row = StarRow.new()
    var star_reg := KhiyarAssets.region_exact("commander_star", KhiyarAssets.weak_for_tier(quality_tier)) if (_khiyar_mode and star_tex != null) else Rect2()
    cmd_star_row.configure(star_tex, star_reg, star_reg.size.x > 0.0, 30.0)
    if _khiyar_mode:
        var art_stars := KhiyarAssets.atlas_tex(KhiyarAssets.weak_for_tier(quality_tier))
        var art_stars_reg := KhiyarAssets.region_exact("star_row", KhiyarAssets.weak_for_tier(quality_tier))
        if art_stars != null and art_stars_reg.size.x > 0.0:
            cmd_star_row.configure_painted(art_stars, art_stars_reg, 170.0, KhiyarAssets.weak_for_tier(quality_tier))
            cmd_star_row.veil_alpha = 0.32
    cmd_stars_row.add_child(cmd_star_row)
    cmd_points_label = Label.new()
    cmd_points_label.visible = false
    commanders_overlay.add_child(cmd_points_label)
    cmd_hero_power_label = Label.new()
    cmd_hero_power_label.visible = false
    commanders_overlay.add_child(cmd_hero_power_label)
    cmd_xp_bar = _make_progress_bar(_color("gold_500"))
    cmd_xp_bar.custom_minimum_size = Vector2(0, 10)
    cmd_xp_bar.visible = false
    commanders_overlay.add_child(cmd_xp_bar)
    cmd_xp_label = Label.new()
    cmd_xp_label.visible = false
    commanders_overlay.add_child(cmd_xp_label)
    cmd_hero_info = CmdHeroInfoArt.new()
    cmd_hero_info.name = "CmdHeroInfoArt"
    cmd_hero_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cmd_hero_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
    cmd_hero_info.custom_minimum_size = Vector2(0.0, 92.0)
    cmd_hero_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cmd_hero_info.font = _font("fa_ui" if _is_rtl() else "en_ui")
    cmd_hero_info.refs = [cmd_title_label, cmd_hero_role_label, cmd_points_label, cmd_hero_power_label, cmd_xp_label]
    cmd_hero_info.sizes = [13, 12, 13, 15, 13]
    cmd_hero_info.colors = [_color("sandstone_400"), _color("turquoise_400"), _color("gold_500"), _color("gold_400"), _color("sandstone_400")]
    hero_col.add_child(cmd_hero_info)

    # --- TOP-CENTRE: level badge + name plate + XP bar ------------------------
    # Pass 15: round gold medallion with a "Lv" cap over the big number — the
    # pass-14 square panel read as an empty box (Moz).
    # Pass 15 (draw budget): one CmdLevelArt canvas item paints the medallion;
    # the labels stay as hidden data holders so refresh/snapshot code is intact.
    var lvl_badge := PanelContainer.new()
    lvl_badge.name = "CmdLevelBadge"
    lvl_badge.position = Vector2(318.0, 10.0)
    lvl_badge.custom_minimum_size = Vector2(74.0, 74.0)
    lvl_badge.size = Vector2(74.0, 74.0)
    lvl_badge.add_theme_stylebox_override("panel", _hud_circle_style(Color(0.16, 0.115, 0.06, 0.98), Color(0.96, 0.80, 0.42, 1.0), 37, 3, 4.0))
    commanders_overlay.add_child(lvl_badge)
    var lvl_col := VBoxContainer.new()
    lvl_col.alignment = BoxContainer.ALIGNMENT_CENTER
    lvl_col.add_theme_constant_override("separation", -6)
    lvl_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
    lvl_badge.add_child(lvl_col)
    var lvl_cap := Label.new()
    lvl_cap.text = t("cmd.level_short")
    lvl_cap.add_theme_color_override("font_color", Color(0.99, 0.86, 0.58, 1.0))
    lvl_cap.add_theme_font_size_override("font_size", 11)
    lvl_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lvl_cap.set_meta("align_center", true)
    lvl_col.add_child(lvl_cap)
    cmd_level_cap = lvl_cap
    cmd_level_value = Label.new()
    cmd_level_value.add_theme_color_override("font_color", _color("gold_400"))
    cmd_level_value.add_theme_font_size_override("font_size", 29)
    cmd_level_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    cmd_level_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    cmd_level_value.set_meta("align_center", true)
    lvl_col.add_child(cmd_level_value)
    cmd_power_value = Label.new()
    cmd_power_value.visible = false
    commanders_overlay.add_child(cmd_power_value)

    var name_panel := PanelContainer.new()
    name_panel.name = "CmdNamePlate"
    name_panel.position = Vector2(400.0, 12.0)
    name_panel.custom_minimum_size = Vector2(430.0, 42.0)
    name_panel.size = Vector2(430.0, 42.0)
    name_panel.add_theme_stylebox_override("panel", _hud_chip_style(8, 12.0, 5.0))
    commanders_overlay.add_child(name_panel)
    cmd_name_label = Label.new()
    cmd_name_label.add_theme_color_override("font_color", _color("gold_400"))
    cmd_name_label.add_theme_font_size_override("font_size", 22)
    cmd_name_label.clip_text = true
    cmd_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    cmd_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    cmd_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    cmd_name_label.set_meta("align_center", true)
    name_panel.add_child(cmd_name_label)
    cmd_meta_label = Label.new()
    cmd_meta_label.visible = false
    commanders_overlay.add_child(cmd_meta_label)

    cmd_xp_art = HudBarArt.new()
    cmd_xp_art.name = "CmdXpBarArt"
    cmd_xp_art.weak = KhiyarAssets.weak_for_tier(quality_tier)
    cmd_xp_art.fill_color = Color(0.86, 0.26, 0.12, 0.98)
    cmd_xp_art.position = Vector2(402.0, 60.0)
    cmd_xp_art.size = Vector2(414.0, 18.0)
    cmd_xp_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    commanders_overlay.add_child(cmd_xp_art)
    hud_anim_art.append(cmd_xp_art)
    var xp_gem = null
    if xp_gem != null:
        xp_gem.position = Vector2(822.0, 57.0)
        commanders_overlay.add_child(xp_gem)

    # --- CENTRE: four equal skill cards + three big action buttons -----------
    cmd_skills_title = Label.new()
    cmd_skills_title.visible = false
    commanders_overlay.add_child(cmd_skills_title)
    cmd_skills_box = GridContainer.new()
    cmd_skills_box.name = "CmdSkillsBox"
    cmd_skills_box.columns = 4
    cmd_skills_box.position = Vector2(318.0, 94.0)
    cmd_skills_box.size = Vector2(522.0, 0.0)
    cmd_skills_box.add_theme_constant_override("h_separation", 6)
    cmd_skills_box.add_theme_constant_override("v_separation", 2)
    commanders_overlay.add_child(cmd_skills_box)

    cmd_actions_title = Label.new()
    cmd_actions_title.visible = false
    commanders_overlay.add_child(cmd_actions_title)
    var actions_row := HBoxContainer.new()
    actions_row.name = "CmdActionsRow"
    actions_row.position = Vector2(318.0, 342.0)
    actions_row.size = Vector2(522.0, 58.0)
    actions_row.add_theme_constant_override("separation", 8)
    commanders_overlay.add_child(actions_row)
    cmd_train_button = BigActionBtn.new()
    cmd_train_button.name = "CmdTrainButton"
    _style_cmd_big_action(cmd_train_button, Color(0.42, 0.08, 0.06, 0.96), "skill_sword")
    cmd_train_button.pressed.connect(_on_cmd_train_pressed)
    actions_row.add_child(cmd_train_button)
    cmd_star_button = BigActionBtn.new()
    cmd_star_button.name = "CmdStarButton"
    _style_cmd_big_action(cmd_star_button, Color(0.10, 0.16, 0.38, 0.96), "commander_star")
    cmd_star_button.pressed.connect(_on_cmd_star_pressed)
    actions_row.add_child(cmd_star_button)
    cmd_active_button = BigActionBtn.new()
    cmd_active_button.name = "CmdActiveButton"
    _style_cmd_big_action(cmd_active_button, Color(0.08, 0.26, 0.12, 0.96), "skill_shield")
    cmd_active_button.pressed.connect(_on_cmd_active_pressed)
    actions_row.add_child(cmd_active_button)

    var costs_row := HBoxContainer.new()
    costs_row.position = Vector2(318.0, 406.0)
    costs_row.size = Vector2(522.0, 34.0)
    costs_row.add_theme_constant_override("separation", 8)
    commanders_overlay.add_child(costs_row)
    cmd_train_cost_label = Label.new()
    cmd_train_cost_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cmd_train_cost_label.add_theme_color_override("font_color", _color("text_muted"))
    cmd_train_cost_label.add_theme_font_size_override("font_size", 11)
    cmd_train_cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    costs_row.add_child(cmd_train_cost_label)
    cmd_star_cost_label = Label.new()
    cmd_star_cost_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cmd_star_cost_label.add_theme_color_override("font_color", _color("text_muted"))
    cmd_star_cost_label.add_theme_font_size_override("font_size", 11)
    cmd_star_cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    costs_row.add_child(cmd_star_cost_label)

    # --- RIGHT: talent tree panel over the equipment slots row ---------------
    var talent_panel := PanelContainer.new()
    talent_panel.name = "CmdTalentPanel"
    talent_panel.position = Vector2(852.0, 44.0)
    talent_panel.custom_minimum_size = Vector2(420.0, 330.0)
    talent_panel.size = Vector2(420.0, 330.0)
    talent_panel.add_theme_stylebox_override("panel", _cmd_detail_style())
    commanders_overlay.add_child(talent_panel)
    var talent_col := VBoxContainer.new()
    talent_col.add_theme_constant_override("separation", 4)
    talent_panel.add_child(talent_col)
    var talent_head := HBoxContainer.new()
    talent_head.add_theme_constant_override("separation", 6)
    talent_col.add_child(talent_head)
    var talent_icon = null
    if talent_icon != null:
        talent_head.add_child(talent_icon)
    cmd_talents_title = Label.new()
    cmd_talents_title.add_theme_color_override("font_color", _color("gold_500"))
    cmd_talents_title.add_theme_font_size_override("font_size", 16)
    talent_head.add_child(cmd_talents_title)
    cmd_talents_grid = GridContainer.new()
    cmd_talents_grid.columns = 2
    cmd_talents_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cmd_talents_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
    cmd_talents_grid.add_theme_constant_override("h_separation", 6)
    cmd_talents_grid.add_theme_constant_override("v_separation", 4)
    talent_col.add_child(cmd_talents_grid)

    var equip_panel := PanelContainer.new()
    equip_panel.name = "CmdEquipPanel"
    equip_panel.position = Vector2(852.0, 382.0)
    equip_panel.custom_minimum_size = Vector2(420.0, 190.0)
    equip_panel.size = Vector2(420.0, 190.0)
    equip_panel.add_theme_stylebox_override("panel", _cmd_detail_style())
    commanders_overlay.add_child(equip_panel)
    var equip_col := VBoxContainer.new()
    equip_col.add_theme_constant_override("separation", 3)
    equip_panel.add_child(equip_col)
    cmd_equip_title = Label.new()
    cmd_equip_title.add_theme_color_override("font_color", _color("gold_500"))
    cmd_equip_title.add_theme_font_size_override("font_size", 15)
    equip_col.add_child(cmd_equip_title)
    cmd_equip_box = HBoxContainer.new()
    cmd_equip_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cmd_equip_box.add_theme_constant_override("separation", 8)
    equip_col.add_child(cmd_equip_box)
    # Six square gear slots in one row (RoK composition): the three forgeable
    # slots carry the live equipment icons, the three remaining slots the
    # delivered helmet/boots/necklace art veiled (server carries 3 forgeable
    # slots today — see PROGRESS partials).
    var equip_slots_row := HBoxContainer.new()
    equip_slots_row.name = "CmdEquipSlotsRow"
    equip_slots_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    equip_slots_row.add_theme_constant_override("separation", 5)
    equip_col.add_child(equip_slots_row)
    var slot_icons: Array = [
        ["skill_sword", true], ["equip_armor", true], ["equip_ring", true],
        ["equip_helmet", false], ["equip_boots", false], ["equip_necklace", false],
    ]
    for si in slot_icons.size():
        var sent: Array = slot_icons[si]
        var sbox := PanelContainer.new()
        sbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        sbox.custom_minimum_size = Vector2(0.0, 44.0)
        # Pass 15: live slots read bright (light backing + full-colour icon);
        # the three veiled slots stay clearly legible instead of near-black.
        var live_slot := bool(sent[1])
        sbox.add_theme_stylebox_override("panel", _hud_circle_style(Color(0.16, 0.115, 0.065, 0.96) if live_slot else Color(0.085, 0.075, 0.065, 0.92), _color("gold_500") if live_slot else _color("gold_700"), 6, 2, 3.0))
        equip_slots_row.add_child(sbox)
        var sic := _khiyar_icon(str(sent[0]), 30.0)
        if sic != null:
            sic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
            sic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
            sic.modulate = Color(1.06, 1.02, 0.94, 1.0) if live_slot else Color(0.86, 0.84, 0.80, 0.94)
            sbox.add_child(sic)
    var equip_rows := VBoxContainer.new()
    equip_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    equip_rows.add_theme_constant_override("separation", 2)
    equip_col.add_child(equip_rows)
    var equip_icon_names: Array = ["equip_gloves", "equip_necklace", "equip_ring"]
    for slot in 3:
        var tile := HBoxContainer.new()
        tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tile.add_theme_constant_override("separation", 5)
        equip_rows.add_child(tile)
        var eicon = null
        if eicon != null:
            tile.add_child(eicon)
        var elbl := Label.new()
        elbl.add_theme_color_override("font_color", _color("parchment_200"))
        elbl.add_theme_font_size_override("font_size", 12)
        elbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        elbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        elbl.clip_text = true
        elbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        tile.add_child(elbl)
        var ebtn := Button.new()
        ebtn.custom_minimum_size = Vector2(200, 24)
        ebtn.focus_mode = Control.FOCUS_NONE
        ebtn.add_theme_font_size_override("font_size", 11)
        ebtn.clip_text = true
        _compact_button_style(ebtn)
        _tight_button(ebtn, 4.0, 4.0, 10.0, 10.0)
        ebtn.pressed.connect(_on_cmd_equip_pressed.bind(slot))
        tile.add_child(ebtn)
        cmd_equip_labels[slot] = elbl
        cmd_equip_buttons[slot] = ebtn

    # --- BOTTOM: horizontal roster strip -------------------------------------
    var roster_strip := PanelContainer.new()
    roster_strip.name = "CmdRosterStrip"
    roster_strip.position = Vector2(184.0, 574.0)
    roster_strip.custom_minimum_size = Vector2(912.0, 138.0)
    roster_strip.size = Vector2(912.0, 138.0)
    roster_strip.add_theme_stylebox_override("panel", _compact_panel_style(_color("gold_700")))
    commanders_overlay.add_child(roster_strip)
    var roster_stage := Control.new()
    roster_stage.custom_minimum_size = Vector2(0, 118)
    roster_strip.add_child(roster_stage)
    var roster_scroll := ScrollContainer.new()
    roster_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    roster_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    roster_stage.add_child(roster_scroll)
    cmd_roster_box = GridContainer.new()
    cmd_roster_box.columns = 8
    cmd_roster_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cmd_roster_box.add_theme_constant_override("h_separation", 6)
    cmd_roster_box.add_theme_constant_override("v_separation", 2)
    roster_scroll.add_child(cmd_roster_box)
    _wire_button_motion(commanders_overlay)


func _cmd_by_template(template: String) -> Dictionary:
    for c in cmd_data:
        if c is Dictionary and str(c.get("template", "")) == template:
            return c
    return {}


func _cmd_current() -> Dictionary:
    return _cmd_by_template(cmd_selected_template)


func _ensure_cmd_stage3d(template: String) -> void:
    var v := CMD_TEMPLATES.find(template)
    if v < 0:
        v = 0
    if cmd_stage3d == null:
        cmd_stage3d = Royal3DStage.new()
        cmd_stage3d.name = "RoyalCommander3D"
        add_child(cmd_stage3d)
        cmd_stage3d.setup(Vector2i(640, 640), quality_tier)
        cmd_stage3d.set_active(false)
    if v != cmd_stage_variant:
        cmd_stage_variant = v
        Royal3DScenes.build_commander_bust(cmd_stage3d, v)
        _update_cmd_stage_camera(0.0, false)
    if cmd_portrait != null:
        cmd_portrait.texture = cmd_stage3d.get_texture()


func _update_cmd_stage_camera(t: float, force_az: bool = false, az_deg: float = 0.0) -> void:
    if cmd_stage3d == null:
        return
    var az := az_deg if force_az else (8.0 + sin(t * 0.42) * 6.0)
    cmd_stage3d.orbit_camera(Vector3(0.0, 2.38, 0.0), az, 4.0, 26.0, 3.55)


func _render_roster_3d_wait() -> void:
    if not _roster3d_ready and not _roster3d_busy:
        await _render_roster_3d()
    for _i in 180:
        if _roster3d_ready:
            return
        await get_tree().process_frame


func _render_roster_3d() -> void:
    if _roster3d_ready or _roster3d_busy:
        return
    if _khiyar_mode:
        # Khiyar commander portraits (delivered pack, as-is): roster, hero and
        # map medallions all share the same portraits; no 3D bust rendering.
        for template in CMD_TEMPLATES:
            var ktex := KhiyarAssets.texture(KhiyarAssets.commander_portrait_name(template), KhiyarAssets.weak_for_tier(quality_tier))
            if ktex != null:
                _roster3d_cache[template] = ktex
        _roster3d_ready = true
        if map_view != null:
            map_view.commander_3d_portraits = _roster3d_cache
        return
    _roster3d_busy = true
    var stage = Royal3DStage.new()
    stage.name = "Roster3DRender"
    add_child(stage)
    stage.setup(Vector2i(320, 320), quality_tier)
    for i in CMD_TEMPLATES.size():
        var template: String = CMD_TEMPLATES[i]
        stage.set_active(true)
        Royal3DScenes.build_commander_bust(stage, i)
        stage.freeze_at(CaptureFreeze.fixed_time)
        stage.orbit_camera(Vector3(0.0, 2.38, 0.0), 12.0, 4.0, 26.0, 3.55)
        for _w in 2:
            await get_tree().process_frame
        await RenderingServer.frame_post_draw
        var img: Image = stage.viewport.get_texture().get_image()
        if img != null:
            _roster3d_cache[template] = ImageTexture.create_from_image(img)
            if cmd_roster_portraits.has(template) and is_instance_valid(cmd_roster_portraits[template]):
                var pnode = cmd_roster_portraits[template]
                if pnode is TextureRect:
                    (pnode as TextureRect).texture = _roster3d_cache[template]
                elif pnode != null and pnode.has_method("set_portrait"):
                    pnode.set_portrait(_roster3d_cache[template])
    stage.queue_free()
    await get_tree().process_frame
    _roster3d_ready = true
    _roster3d_busy = false
    if map_view != null:
        map_view.commander_3d_portraits = _roster3d_cache


func _portrait_tex(template: String) -> Texture2D:
    if _roster3d_cache.has(template):
        return _roster3d_cache[template]
    if _portrait_cache.has(template):
        return _portrait_cache[template]
    if _khiyar_mode:
        var ktex := KhiyarAssets.texture(KhiyarAssets.commander_portrait_name(template), KhiyarAssets.weak_for_tier(quality_tier))
        if ktex != null:
            _portrait_cache[template] = ktex
            return ktex
    var path := "res://assets/commanders/%s.png" % template
    if ResourceLoader.exists(path):
        var tex: Texture2D = load(path)
        _portrait_cache[template] = tex
        return tex
    return null


func _clear_container(node: Node) -> void:
    for ch in node.get_children():
        node.remove_child(ch)
        ch.queue_free()


func _refresh_commanders_ui() -> void:
    if cmd_roster_box == null:
        return
    cmd_data = sim_data.get("commanders", [])
    if cmd_data.is_empty():
        return
    if _cmd_by_template(cmd_selected_template).is_empty():
        cmd_selected_template = str(cmd_data[0].get("template", "ardeshir"))
    # Roster cards (pass 10): bright delivered commander_list_card cards in a
    # two-column grid; CmdRosterCard paints the card art, portrait, name,
    # level/rarity and the lit stars in one atlas-batched canvas item.
    _clear_container(cmd_roster_box)
    cmd_roster_buttons.clear()
    cmd_roster_portraits.clear()
    for template in CMD_ORDER:
        var c: Dictionary = _cmd_by_template(template)
        if c.is_empty():
            continue
        var selected: bool = str(template) == cmd_selected_template
        var btn := Button.new()
        btn.custom_minimum_size = Vector2(104, 132)
        btn.focus_mode = Control.FOCUS_NONE
        btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
        btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
        btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
        btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
        btn.pressed.connect(_select_commander.bind(template))
        cmd_roster_box.add_child(btn)
        cmd_roster_buttons[template] = btn
        var card := CmdRosterCard.new()
        card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        card.mouse_filter = Control.MOUSE_FILTER_IGNORE
        card.weak = KhiyarAssets.weak_for_tier(quality_tier)
        card.font = _font("fa_ui" if _is_rtl() else "en_ui")
        card.rtl = _is_rtl()
        card.selected = selected
        card.portrait = _portrait_tex(template)
        card.name_text = t("cmd.%s.name" % template)
        card.level_text = "%s %s" % [t("cmd.level_short"), _fmt_int(int(c.get("level", 1)))]
        card.stars = int(c.get("stars", 0))
        var rar := str(c.get("rarity", "veteran"))
        card.rank = 1 if rar == "veteran" else (2 if rar == "elite" else 3)
        btn.add_child(card)
        cmd_roster_portraits[template] = card

    # Skill cards (pass 14): four equal vertical cards in one row — delivered
    # skill art on top, name, level badge, lit pips and the upgrade button
    # (RoK composition; the rule text lives in the card tooltip).
    _clear_container(cmd_skills_box)
    var cur: Dictionary = _cmd_current()
    var skill_levels: Array = cur.get("skill_levels", [])
    var skill_upgrades: Array = cur.get("skill_upgrades", [])
    var template_sel := cmd_selected_template
    var skill_icon_names: Array = ["skill_sword", "skill_shield", "skill_bow", "skill_spear"]
    for idx in 4:
        var lvl := int(skill_levels[idx]) if idx < skill_levels.size() else 1
        var upg: Dictionary = skill_upgrades[idx] if idx < skill_upgrades.size() and skill_upgrades[idx] is Dictionary else {}
        var panel := PanelContainer.new()
        panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        panel.custom_minimum_size = Vector2(0, 236)
        panel.add_theme_stylebox_override("panel", _compact_panel_style(_color("gold_400") if lvl > 1 else _color("gold_700")))
        panel.tooltip_text = t("cmd.skill.%s.%d.desc" % [template_sel, idx])
        cmd_skills_box.add_child(panel)
        var info := VBoxContainer.new()
        info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        info.size_flags_vertical = Control.SIZE_EXPAND_FILL
        info.alignment = BoxContainer.ALIGNMENT_CENTER
        info.add_theme_constant_override("separation", 4)
        panel.add_child(info)
        var sicon := _khiyar_icon(str(skill_icon_names[idx]), 60.0)
        if sicon != null:
            sicon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
            info.add_child(sicon)
        var nm := Label.new()
        nm.text = t("cmd.skill.%s.%d.name" % [template_sel, idx])
        nm.add_theme_color_override("font_color", _color("parchment_200"))
        nm.add_theme_font_size_override("font_size", 13)
        nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        nm.clip_text = true
        nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        info.add_child(nm)
        var lv_lbl := Label.new()
        lv_lbl.text = "%s %s/%s" % [t("cmd.level_short"), _fmt_int(lvl), _fmt_int(int(cur.get("skill_max_level", 5)))]
        lv_lbl.add_theme_color_override("font_color", _color("gold_400"))
        lv_lbl.add_theme_font_size_override("font_size", 14)
        lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        info.add_child(lv_lbl)
        var pips := CmdPipsRow.new()
        var pips_total := maxi(1, int(cur.get("skill_max_level", 5)))
        pips.filled = lvl
        pips.total = pips_total
        pips.custom_minimum_size = Vector2(pips_total * 10.0 + (pips_total - 1) * 3.0, 12)
        pips.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
        info.add_child(pips)
        var sp := Control.new()
        sp.custom_minimum_size = Vector2(0.0, 4.0)
        sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
        info.add_child(sp)
        var btn := Button.new()
        btn.custom_minimum_size = Vector2(0, 28)
        btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        btn.clip_text = true
        btn.focus_mode = Control.FOCUS_NONE
        btn.add_theme_font_size_override("font_size", 11)
        _compact_button_style(btn)
        _tight_button(btn, 4.0, 4.0, 10.0, 10.0)
        btn.pressed.connect(_on_cmd_skill_pressed.bind(idx))
        if lvl >= int(cur.get("skill_max_level", 5)):
            btn.text = t("cmd.maxed")
            btn.disabled = true
        elif not bool(upg.get("can_upgrade", false)):
            btn.text = "%s %s" % [t("cmd.level_short"), _fmt_int(int(upg.get("required_level", 0)))]
            btn.tooltip_text = "%s %s" % [t("cmd.need_level"), _fmt_int(int(upg.get("required_level", 0)))]
            btn.disabled = true
        else:
            btn.text = "%s %s" % [t("cmd.upgrade"), _fmt_int(int(upg.get("gold_cost", 0)))]
            btn.disabled = cmd_busy
        info.add_child(btn)
    _wire_button_motion(cmd_skills_box)

    # Talent cards: one row of four (icon, name, rule, unlock action)
    _clear_container(cmd_talents_grid)
    var talents_unlocked: Array = cur.get("talents_unlocked", [])
    var talents_req: Array = cur.get("talent_required_stars", [])
    var talent_icon_names: Array = ["equip_helmet", "equip_armor", "potion", "equip_boots"]
    for idx in 4:
        var unlocked := idx < talents_unlocked.size() and bool(talents_unlocked[idx])
        var req := int(talents_req[idx]) if idx < talents_req.size() else 0
        var star_count := int(cur.get("stars", 0))
        var points := int(cur.get("talent_points", 0))
        var card := PanelContainer.new()
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.size_flags_vertical = Control.SIZE_EXPAND_FILL
        var card_style := _compact_panel_style(_color("gold_400") if unlocked else _color("gold_700"))
        if card_style is StyleBoxFlat:
            (card_style as StyleBoxFlat).bg_color = Color(0.11, 0.10, 0.055, 0.88) if unlocked else Color(0.05, 0.09, 0.14, 0.75)
        card_style.content_margin_left = 9
        card_style.content_margin_right = 9
        card_style.content_margin_top = 6
        card_style.content_margin_bottom = 6
        card.add_theme_stylebox_override("panel", card_style)
        cmd_talents_grid.add_child(card)
        var col := VBoxContainer.new()
        col.add_theme_constant_override("separation", 2)
        card.add_child(col)
        var talent_head := HBoxContainer.new()
        talent_head.add_theme_constant_override("separation", 4)
        col.add_child(talent_head)
        var ticon := _khiyar_icon(str(talent_icon_names[idx]), 22.0)
        if ticon != null:
            talent_head.add_child(ticon)
        var nm := Label.new()
        nm.text = t("cmd.talent.%d.name" % idx)
        nm.add_theme_color_override("font_color", _color("gold_400") if unlocked else _color("parchment_200"))
        nm.add_theme_font_size_override("font_size", 14)
        nm.clip_text = true
        nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        talent_head.add_child(nm)
        # Pass 15: RichTextLabel with fit_content (the Label autowrap min height
        # collapsed to one line in the card, cutting fa descriptions mid-line).
        var desc := RichTextLabel.new()
        desc.text = t("cmd.talent.%d.desc" % idx)
        desc.bbcode_enabled = false
        desc.fit_content = true
        desc.scroll_active = false
        desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
        desc.add_theme_font_override("normal_font", _font("fa_ui" if _is_rtl() else "en_ui"))
        # Pass 15: fa descriptions ran a few px past the card frame at 12px —
        # one step smaller and explicit RTL direction keeps every line inside.
        desc.add_theme_font_size_override("normal_font_size", 11 if _is_rtl() else 12)
        desc.text_direction = _direction()
        desc.add_theme_color_override("default_color", _color("text_muted"))
        desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        desc.custom_minimum_size = Vector2(0, 34)
        desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
        col.add_child(desc)
        var btn := Button.new()
        btn.custom_minimum_size = Vector2(0, 28)
        btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        btn.clip_text = true
        btn.focus_mode = Control.FOCUS_NONE
        btn.add_theme_font_size_override("font_size", 12)
        _compact_button_style(btn)
        _tight_button(btn, 4.0, 4.0, 10.0, 10.0)
        btn.pressed.connect(_on_cmd_talent_pressed.bind(idx))
        if unlocked:
            btn.text = t("cmd.unlocked")
            btn.disabled = true
        elif star_count < req:
            btn.text = "%s %s" % [t("cmd.need_stars"), _fmt_int(req)]
            btn.disabled = true
        elif points <= 0:
            btn.text = t("cmd.no_points")
            btn.disabled = true
        else:
            btn.text = "%s (%s 1)" % [t("cmd.unlock"), t("cmd.point")]
            btn.disabled = cmd_busy
        col.add_child(btn)
    _wire_button_motion(cmd_talents_grid)

func _cmd_hero_full_name(template: String) -> String:
    # Pass 08: the four delivered full-frame portraits (khiyar_assets joins the
    # commander_full_1..4 halves into commander_full_hero_1..4):
    # 1 = turbaned king, 2 = helmeted champion, 3 = bearded vizier, 4 = veiled heroine.
    match template:
        "ardeshir", "kianoush":
            return "commander_full_hero_1"
        "shapur":
            return "commander_full_hero_2"
        "farrokh":
            return "commander_full_hero_3"
        # pass 09 pack: each remaining commander got his/her own full-frame portrait
        "mahin":
            return "commander_full_5"
        "arash":
            return "commander_full_6"
        "daryush":
            return "commander_full_7"
        "kaveh":
            return "commander_full_8"
    return "commander_full_hero_1"


func _update_commander_detail(animate_stats: bool = true) -> void:
    if cmd_name_label == null:
        return
    var cur: Dictionary = _cmd_current()
    if cur.is_empty():
        return
    var template := cmd_selected_template
    cmd_name_label.text = t("cmd.%s.name" % template)
    cmd_title_label.text = t("cmd.%s.title" % template)
    if cmd_hero_role_label != null:
        cmd_hero_role_label.text = "%s • %s" % [
            t("cmd.rarity." + str(cur.get("rarity", "veteran"))),
            t("cmd.role." + str(cur.get("role", "guardian")))
        ]
    cmd_meta_label.text = "%s • %s" % [
        t("cmd.rarity." + str(cur.get("rarity", "veteran"))),
        t("cmd.role." + str(cur.get("role", "guardian")))
    ]
    var ptex := _portrait_tex(template)
    if _khiyar_mode:
        # Pass 08 pack: full-frame square hero portraits (joined commander_full
        # halves) — no cropped eyes/forehead, fills the whole portrait frame.
        var full_tex := KhiyarAssets.texture(_cmd_hero_full_name(template), KhiyarAssets.weak_for_tier(quality_tier))
        if full_tex != null:
            cmd_portrait.texture = full_tex
        elif ptex != null:
            cmd_portrait.texture = ptex
    elif ptex != null:
        cmd_portrait.texture = ptex
    if not _khiyar_mode:
        _ensure_cmd_stage3d(template)
    var stars := int(cur.get("stars", 0))
    if cmd_star_row != null:
        cmd_star_row.stars = stars
        cmd_star_row.queue_redraw()
    cmd_level_label_text(cur)
    var stars_now := int(cur.get("stars", 0))
    var lvl_now := int(cur.get("level", 1))
    if cmd_level_value != null:
        cmd_level_value.text = _fmt_int(lvl_now)
        cmd_level_value.tooltip_text = t("cmd.level")
        if cmd_level_art != null and is_instance_valid(cmd_level_art):
            cmd_level_art.queue_redraw()
    if cmd_power_value != null:
        # Power = a transparent aggregate of the authoritative combat stats.
        var atk := int(cur.get("attack", 0))
        var dfn := int(cur.get("defense", 0))
        var hp := int(cur.get("troop_health", 0))
        var cap := int(cur.get("command_capacity", 0))
        var power := atk * 2 + dfn * 2 + int(float(hp) * 0.24) + int(float(cap) * 0.2) + lvl_now * 40 + stars_now * 55
        cmd_power_value.text = "%s %s" % [t("cmd.power"), _fmt_int(power)]
        if cmd_hero_power_label != null:
            cmd_hero_power_label.text = "%s %s" % [t("cmd.power"), _fmt_int(power)]
        if cmd_hero_info != null and is_instance_valid(cmd_hero_info):
            cmd_hero_info.queue_redraw()
    _refresh_cmd_summary(cur)
    var xp := int(cur.get("xp", 0))
    var xp_need := maxi(1, int(cur.get("xp_needed", 1)))
    cmd_xp_bar.value = clampf(float(xp) / float(xp_need), 0.0, 1.0)
    if cmd_xp_art != null:
        cmd_xp_art.frac = cmd_xp_bar.value
    if cmd_hero_art != null:
        cmd_hero_art.xp_frac = clampf(float(xp) / float(xp_need), 0.0, 1.0)
        cmd_hero_art.queue_redraw()
    cmd_xp_label.text = "%s %s/%s" % [t("cmd.xp"), _fmt_int(xp), _fmt_int(xp_need)]
    cmd_points_label.text = "%s: %s" % [t("cmd.talent_points"), _fmt_int(int(cur.get("talent_points", 0)))]
    if cmd_hero_info != null and is_instance_valid(cmd_hero_info):
        cmd_hero_info.queue_redraw()
    var active := bool(cur.get("active", false))
    _big_btn_caption(cmd_active_button, t("cmd.active") if active else t("cmd.set_active"))
    # The active commander already holds that state; showing a disabled
    # "Active commander" button would spend two draws (stylebox + text) on the
    # weak tier for no new information.
    cmd_active_button.visible = not active
    cmd_active_button.disabled = cmd_busy
    cmd_active_button.queue_redraw()
    _big_btn_caption(cmd_train_button, t("cmd.train"))
    cmd_train_button.disabled = not bool(cur.get("can_train", true)) or cmd_busy
    cmd_train_button.queue_redraw()
    cmd_train_cost_label.text = "%s: %s %s + %s %s → +%s %s" % [
        t("cmd.cost"),
        _fmt_int(int(cur.get("train_food_cost", 0))), t("sim.resource_food"),
        _fmt_int(int(cur.get("train_gold_cost", 0))), t("sim.resource_gold"),
        _fmt_int(int(cur.get("train_xp_gain", 80))), t("cmd.xp")
    ]
    _big_btn_caption(cmd_star_button, "%s %s" % [t("cmd.star_up"), _fmt_int(stars + 1)])
    cmd_star_button.disabled = not bool(cur.get("can_star_upgrade", false)) or cmd_busy or stars >= 5
    cmd_star_button.queue_redraw()
    cmd_star_cost_label.text = "%s: %s %s + %s %s • %s %s" % [
        t("cmd.cost"),
        _fmt_int(int(cur.get("star_stone_cost", 0))), t("sim.resource_stone"),
        _fmt_int(int(cur.get("star_gold_cost", 0))), t("sim.resource_gold"),
        t("cmd.need_level"), _fmt_int(int(cur.get("star_required_level", 1)))
    ]
    # Equipment slots
    var eq_levels: Array = cur.get("equipment_levels", [])
    var eq_max := int(cur.get("equipment_max_level", 5))
    var eq_costs: Array = cur.get("equipment_next_costs", [])
    var slot_names := ["weapon", "armor", "trinket"]
    for slot in 3:
        var lvl := int(eq_levels[slot]) if slot < eq_levels.size() else 0
        var lbl: Label = cmd_equip_labels.get(slot, null)
        if lbl != null:
            lbl.text = "%s • %s" % [t("cmd.equip." + slot_names[slot]), t("cmd.equip_level") % [_fmt_int(lvl), _fmt_int(eq_max)]]
        var eb: Button = cmd_equip_buttons.get(slot, null)
        if eb != null:
            if lvl >= eq_max:
                eb.text = t("cmd.equip_max")
                eb.disabled = true
            else:
                var cp: Array = eq_costs[slot] if slot < eq_costs.size() and eq_costs[slot] is Array else []
                var parts_e: Array[String] = []
                for c in cp:
                    if c is Array and c.size() >= 2:
                        parts_e.append("%s %s" % [_fmt_int(int(c[1])), t("sim.resource_" + str(c[0]))])
                eb.text = "%s: %s" % [t("cmd.forge"), " + ".join(parts_e)]
                eb.disabled = cmd_busy
    # stats with animated counter
    for stat_key in CMD_STAT_KEYS:
        var target := int(cur.get(stat_key, 0))
        if cmd_stat_tweens.has(stat_key):
            var old: Tween = cmd_stat_tweens[stat_key]
            if old != null and old.is_valid():
                old.kill()
        if animate_stats:
            var from := float(cmd_stat_shown.get(stat_key, 0))
            var tw := create_tween()
            tw.tween_method(func(v: float) -> void:
                cmd_stat_shown[stat_key] = int(v)
                _set_cmd_stat_value(stat_key, int(v))
            , from, float(target), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
            cmd_stat_tweens[stat_key] = tw
        else:
            cmd_stat_shown[stat_key] = target
            _set_cmd_stat_value(stat_key, target)
    if not cmd_status_is_error:
        _set_cmd_status(t("cmd.live_connected") if city_live_connected else t("cmd.live_offline"), false)


func cmd_level_label_text(cur: Dictionary) -> void:
    # Level already sits in the hero stat line; the title line carries the
    # title, rarity and role (one label instead of two on the weak tier).
    cmd_meta_label.text = "%s • %s" % [
        t("cmd.rarity." + str(cur.get("rarity", "veteran"))),
        t("cmd.role." + str(cur.get("role", "guardian")))
    ]
    if cmd_title_label != null:
        cmd_title_label.text = t("cmd.%s.title" % cmd_selected_template)
        if cmd_hero_info != null and is_instance_valid(cmd_hero_info):
            cmd_hero_info.queue_redraw()


func _refresh_cmd_summary(cur: Dictionary) -> void:
    # Pass 07 pack (v5): the delivered skill card / talent tree / equipment grid
    # tiles carry the hero summary; fill CmdHeroArt with the commander's icons
    # and captions (no per-icon nodes, so the weak draw budget stays low).
    var skill_icons := ["skill_sword", "skill_shield", "skill_bow", "skill_spear"]
    var slv: Array = cur.get("skill_levels", [])
    var s_parts: Array[String] = []
    var first_skill := "skill_sword"
    for i in 4:
        var lv := int(slv[i]) if i < slv.size() else 1
        if i == 0:
            first_skill = str(skill_icons[i])
        s_parts.append(_fmt_int(lv))
    var talent_icons := ["equip_helmet", "equip_armor", "potion", "equip_boots"]
    var tun: Array = cur.get("talents_unlocked", [])
    var t_icons: Array = []
    var t_open := 0
    for i in 4:
        var on := i < tun.size() and bool(tun[i])
        t_icons.append([str(talent_icons[i]), on])
        if on:
            t_open += 1
    var equip_icons := ["skill_sword", "equip_armor", "equip_ring"]
    var elv: Array = cur.get("equipment_levels", [])
    var e_icons: Array = []
    var e_parts: Array[String] = []
    for i in 3:
        var lv := int(elv[i]) if i < elv.size() else 0
        e_icons.append(str(equip_icons[i]))
        e_parts.append(_fmt_int(lv))
    if cmd_hero_art != null:
        cmd_hero_art.skill_icon = first_skill
        cmd_hero_art.skill_cap_a = t("cmd.sum_skills")
        cmd_hero_art.skill_cap_b = " · ".join(s_parts)
        cmd_hero_art.talent_icons = t_icons
        cmd_hero_art.talent_cap = t("cmd.sum_talents")
        cmd_hero_art.talent_cap_b = "%s/%s" % [_fmt_int(t_open), _fmt_int(4)]
        cmd_hero_art.equip_icons = e_icons
        cmd_hero_art.equip_cap = t("cmd.sum_equipment")
        cmd_hero_art.equip_cap_b = " · ".join(e_parts)
        cmd_hero_art.rank_stars = int(cur.get("stars", 0))
        cmd_hero_art.queue_redraw()


func _set_cmd_stat_value(stat_key: String, value: int) -> void:
    var cell = cmd_stat_value.get(stat_key, null)
    if cell == null or not is_instance_valid(cell):
        return
    var nm := t("cmd.stat." + stat_key)
    var val_txt := _fmt_int(value)
    if _is_rtl():
        cell.text = "[color=#%s]%s[/color]  [color=#%s]%s[/color]" % [
            _color("text_muted").to_html(false), nm, _color("gold_400").to_html(false), val_txt]
    else:
        cell.text = "[color=#%s]%s[/color]  [color=#%s]%s[/color]" % [
            _color("text_muted").to_html(false), nm, _color("gold_400").to_html(false), val_txt]


func _apply_commanders_copy() -> void:
    if commanders_overlay == null:
        return
    cmd_title.text = t("cmd.title")
    cmd_subtitle.text = t("cmd.subtitle")
    if cmd_close_button != null:
        cmd_close_button.tooltip_text = t("shell.close")
    cmd_roster_title.text = t("cmd.roster")
    if cmd_level_cap != null:
        cmd_level_cap.text = t("cmd.level_short")
        if cmd_level_art != null and is_instance_valid(cmd_level_art):
            cmd_level_art.queue_redraw()
    if cmd_equip_title != null:
        cmd_equip_title.text = t("cmd.equipment")
    if cmd_stats_title != null:
        cmd_stats_title.text = t("cmd.stats_title")
    cmd_actions_title.text = t("cmd.actions_title")
    cmd_skills_title.text = t("cmd.skills_title")
    cmd_talents_title.text = t("cmd.talents_title")
    commanders_button.text = t("nav.commanders")
    # stat cells draw name + value in one RichTextLabel; refresh both on locale
    for stat_key in CMD_STAT_KEYS:
        _set_cmd_stat_value(stat_key, int(cmd_stat_shown.get(stat_key, 0)))
    if cmd_skills_box != null:
        _refresh_commanders_ui()
        _update_commander_detail(false)


func open_commanders(duration: float = 0.22) -> void:
    if not _roster3d_ready and not _roster3d_busy:
        _render_roster_3d()
    if commanders_overlay == null:
        return
    commanders_overlay.visible = true
    cmd_status_is_error = false
    cmd_status_label.text = ""
    _apply_commanders_copy()
    _refresh_commanders_ui()
    _update_commander_detail(false)
    cmd_cycle_accum = 0.0
    commanders_overlay.modulate.a = 0.0
    if duration <= 0.0 or not is_inside_tree():
        commanders_overlay.modulate.a = 1.0
    else:
        var tw := create_tween()
        tw.tween_property(commanders_overlay, "modulate.a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func close_commanders() -> void:
    commanders_overlay.visible = false


func _select_commander(template: String) -> void:
    if _cmd_by_template(template).is_empty():
        return
    cmd_selected_template = template
    _refresh_commanders_ui()
    _update_commander_detail(true)
    if cmd_status_is_error:
        return


func _set_cmd_status(text: String, is_error: bool) -> void:
    if cmd_status_label == null:
        return
    cmd_status_is_error = is_error
    cmd_status_label.text = text
    cmd_status_label.add_theme_color_override("font_color", _color("crimson_500") if is_error else _color("gold_500"))


func _cmd_send_intent(intent: Dictionary) -> Dictionary:
    if _gate_token == "":
        _set_cmd_status(t("cmd.login_required"), true)
        return {}
    if not await _tcp_lock_acquire(15000):
        _set_cmd_status(t("gate.offline"), true)
        return {}
    var req_id := "cmd_%d_%d" % [int(_gate_player_id), int(Time.get_ticks_usec() % 100000000)]
    var msg := {
        "type": "intent",
        "token": _gate_token,
        "protocol_version": 1,
        "request_id": req_id,
        "intent": intent,
    }
    if not _tcp_send(msg):
        _tcp_lock_release()
        _set_cmd_status(t("gate.offline"), true)
        return {}
    var reply: Dictionary = await _await_reply(15000)
    _tcp_lock_release()
    if not reply.has("response"):
        _set_cmd_status(t("gate.failed"), true)
        return {}
    var resp: Dictionary = reply["response"]
    if bool(resp.get("ok", false)):
        if resp.get("snapshot") is Dictionary:
            _apply_city_snapshot(resp["snapshot"])
        _set_cmd_status(t("cmd.action_ok"), false)
        return resp
    var err: Dictionary = resp.get("error", {}) if resp.get("error") is Dictionary else {}
    _set_cmd_status(str(err.get("fa" if _is_rtl() else "en", t("gate.failed"))), true)
    return resp


func _commander_selected_id() -> int:
    var cur: Dictionary = _cmd_current()
    return int(cur.get("id", 0))


func _on_cmd_active_pressed() -> void:
    var id := _commander_selected_id()
    if id <= 0 or cmd_busy:
        return
    cmd_busy = true
    _refresh_commanders_ui()
    _update_commander_detail(false)
    await _cmd_send_intent({"type": "set_active_commander", "commander": id})
    cmd_busy = false
    _refresh_commanders_ui()
    _update_commander_detail(false)


func _on_cmd_train_pressed() -> void:
    var id := _commander_selected_id()
    if id <= 0 or cmd_busy:
        return
    cmd_busy = true
    _refresh_commanders_ui()
    _update_commander_detail(false)
    await _cmd_send_intent({"type": "train_commander", "commander": id})
    cmd_busy = false
    _refresh_commanders_ui()
    _update_commander_detail(true)


func _on_cmd_star_pressed() -> void:
    var id := _commander_selected_id()
    if id <= 0 or cmd_busy:
        return
    cmd_busy = true
    _refresh_commanders_ui()
    _update_commander_detail(false)
    await _cmd_send_intent({"type": "star_upgrade_commander", "commander": id})
    cmd_busy = false
    _refresh_commanders_ui()
    _update_commander_detail(true)


func _on_cmd_skill_pressed(idx: int) -> void:
    var id := _commander_selected_id()
    if id <= 0 or cmd_busy:
        return
    cmd_busy = true
    _refresh_commanders_ui()
    _update_commander_detail(false)
    await _cmd_send_intent({"type": "upgrade_skill", "commander": id, "skill": idx})
    cmd_busy = false
    _refresh_commanders_ui()
    _update_commander_detail(false)


func _on_cmd_talent_pressed(idx: int) -> void:
    var id := _commander_selected_id()
    if id <= 0 or cmd_busy:
        return
    cmd_busy = true
    _refresh_commanders_ui()
    _update_commander_detail(false)
    await _cmd_send_intent({"type": "unlock_talent", "commander": id, "talent": idx})
    cmd_busy = false
    _refresh_commanders_ui()
    _update_commander_detail(true)


func _on_cmd_equip_pressed(slot: int) -> void:
    var cid := _commander_selected_id()
    if cid <= 0 or cmd_busy:
        return
    var resp: Dictionary = await _send_intent_generic({"type": "forge_equipment", "commander": cid, "slot": slot})
    if bool(resp.get("ok", false)):
        _set_cmd_status(t("cmd.forged"), false)
    else:
        _set_cmd_status(_resp_error_text(resp), true)
    cmd_busy = false
    _refresh_commanders_ui()
    _update_commander_detail(false)


func _run_cmd_cli_action(action: String) -> void:
    var id := _commander_selected_id()
    if id <= 0:
        return
    var parts := action.split(":")
    var kind := parts[0]
    var arg := int(parts[1]) if parts.size() > 1 and parts[1].is_valid_int() else 0
    match kind:
        "train":
            await _cmd_send_intent({"type": "train_commander", "commander": id})
        "star":
            await _cmd_send_intent({"type": "star_upgrade_commander", "commander": id})
        "skill":
            await _cmd_send_intent({"type": "upgrade_skill", "commander": id, "skill": arg})
        "talent":
            await _cmd_send_intent({"type": "unlock_talent", "commander": id, "talent": arg})
        "active":
            await _cmd_send_intent({"type": "set_active_commander", "commander": id})
    _refresh_commanders_ui()
    _update_commander_detail(false)


func _run_commander_live_playtest() -> bool:
    if _gate_token == "":
        print("CMD_PLAYTEST_NO_TOKEN")
        return false
    _select_commander("farrokh")
    _refresh_commanders_ui()
    _update_commander_detail(false)
    var farrokh: Dictionary = _cmd_current()
    if farrokh.is_empty():
        print("CMD_PLAYTEST_NO_FARROKH")
        return false
    var id := int(farrokh.get("id", 0))
    var start_gold := int(_find_entry(sim_data.get("resources", []), "kind", "gold").get("amount", 0))
    for i in 3:
        var r: Dictionary = await _cmd_send_intent({"type": "train_commander", "commander": id})
        if not bool(r.get("ok", false)):
            print("CMD_TRAIN_FAIL %s" % str(r))
            return false
    farrokh = _cmd_current()
    if int(farrokh.get("level", 0)) < 4:
        print("CMD_LEVEL_FAIL level=%d" % int(farrokh.get("level", 0)))
        return false
    var gold_after_train := int(_find_entry(sim_data.get("resources", []), "kind", "gold").get("amount", 0))
    if gold_after_train >= start_gold:
        print("CMD_COST_FAIL gold %d->%d" % [start_gold, gold_after_train])
        return false
    var r_skill: Dictionary = await _cmd_send_intent({"type": "upgrade_skill", "commander": id, "skill": 1})
    farrokh = _cmd_current()
    var skills: Array = farrokh.get("skill_levels", [])
    if not bool(r_skill.get("ok", false)) or skills.size() < 2 or int(skills[1]) != 2:
        print("CMD_SKILL_FAIL %s" % str(r_skill))
        return false
    var r_star: Dictionary = await _cmd_send_intent({"type": "star_upgrade_commander", "commander": id})
    farrokh = _cmd_current()
    if not bool(r_star.get("ok", false)) or int(farrokh.get("stars", 0)) != 1:
        print("CMD_STAR_FAIL %s" % str(r_star))
        return false
    var r_talent: Dictionary = await _cmd_send_intent({"type": "unlock_talent", "commander": id, "talent": 1})
    farrokh = _cmd_current()
    var talents: Array = farrokh.get("talents_unlocked", [])
    if not bool(r_talent.get("ok", false)) or talents.size() < 2 or not bool(talents[1]):
        print("CMD_TALENT_FAIL %s" % str(r_talent))
        return false
    var r_locked: Dictionary = await _cmd_send_intent({"type": "unlock_talent", "commander": id, "talent": 2})
    var err: Dictionary = r_locked.get("error", {}) if r_locked.get("error") is Dictionary else {}
    if bool(r_locked.get("ok", true)) or str(err.get("code", "")) != "E_TALENT_LOCKED":
        print("CMD_LOCKED_FAIL %s" % str(r_locked))
        return false
    _select_commander("shapur")
    _refresh_commanders_ui()
    _update_commander_detail(false)
    var shapur_id := _commander_selected_id()
    var r_active: Dictionary = await _cmd_send_intent({"type": "set_active_commander", "commander": shapur_id})
    if not bool(r_active.get("ok", false)) or int(sim_data.get("active_commander", -1)) != shapur_id:
        print("CMD_ACTIVE_FAIL %s" % str(r_active))
        return false
    _select_commander("farrokh")
    _refresh_commanders_ui()
    _update_commander_detail(false)
    await _city_sync_async()
    farrokh = _cmd_current()
    var final_skills: Array = farrokh.get("skill_levels", [0, 0])
    print("COMMANDER_LIVE_PLAYTEST_DETAIL level=%d stars=%d skill=%d talents=%s active_shapur=true typed_locked_error=true" % [
        int(farrokh.get("level", 0)), int(farrokh.get("stars", 0)),
        int(final_skills[1]),
        str(farrokh.get("talents_unlocked", []))
    ])
    return true


func _loc_text(raw: String) -> String:
    if strings.has(raw):
        return t(raw)
    if raw.begins_with("@player"):
        return t("chat.governor")
    return raw


func _style_ally_tab(btn: Button, icon_name: String) -> void:
    # Pass 14: RoK alliance header tabs — equal-width banner buttons with the
    # delivered icon; the active page lights gold on crimson.
    btn.focus_mode = Control.FOCUS_NONE
    btn.custom_minimum_size = Vector2(0.0, 46.0)
    btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    btn.clip_text = true
    btn.add_theme_font_size_override("font_size", 13)
    btn.add_theme_constant_override("icon_max_width", 24)
    btn.expand_icon = true
    btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
    var itex := KhiyarAssets.icon_texture(icon_name, KhiyarAssets.weak_for_tier(quality_tier))
    if itex != null:
        btn.icon = itex


func _paint_ally_tab_buttons() -> void:
    for page in ally_tab_buttons:
        var b: Button = ally_tab_buttons[page]
        if b == null or not is_instance_valid(b):
            continue
        var active := str(page) == ally_page
        var bg := Color(0.34, 0.07, 0.05, 0.96) if active else Color(0.05, 0.065, 0.085, 0.92)
        var border := _color("gold_400") if active else _color("gold_700")
        b.add_theme_stylebox_override("normal", _hud_circle_style(bg, border, 8, 2, 5.0))
        b.add_theme_stylebox_override("hover", _hud_circle_style(bg.lightened(0.10), _color("gold_400"), 8, 2, 5.0))
        b.add_theme_stylebox_override("pressed", _hud_circle_style(bg.darkened(0.15), border, 8, 2, 5.0))
        b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
        b.add_theme_color_override("font_color", _color("gold_400") if active else _color("parchment_200"))
        b.add_theme_color_override("font_hover_color", _color("gold_400"))


func _on_ally_page(page: String) -> void:
    ally_page = page
    _ally_show_page()


func _ally_show_page() -> void:
    for key in ally_page_nodes:
        var node: Control = ally_page_nodes[key]
        if node != null and is_instance_valid(node):
            node.visible = str(key) == ally_page
    if ally_page_title != null:
        ally_page_title.text = t("ally.tab." + ally_page)
    _paint_ally_tab_buttons()
    if ally_page == "chat":
        call_deferred("_scroll_ally_bottom")


func _build_alliance_overlay() -> void:
    # ---- Pass 14 (AGENT-SIGNAL v17): Khiyar exact RoK-layout alliance ------
    # Scaled from screen_alliance_exact (1920x1080 -> 1280x720):
    #   top: six equal section tabs (members / tech / help / territory /
    #        diplomacy / chat) + round close X
    #   left: big emblem + flag, name, tag/leader, three stat boxes
    #   centre: the active page (member rows / tech / help / territory /
    #        diplomacy / chat log)
    #   right: painted territory map over the treasury chest panel
    #   bottom: chat bar (portrait, two live preview lines, channel chips,
    #        input, send) + four big action buttons + status line.
    alliance_overlay = Control.new()
    alliance_overlay.name = "AllianceOverlay"
    alliance_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    alliance_overlay.visible = false
    alliance_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(alliance_overlay)
    var solid := ColorRect.new()
    solid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    solid.color = Color(0.022, 0.04, 0.065, 0.98)
    solid.mouse_filter = Control.MOUSE_FILTER_IGNORE
    alliance_overlay.add_child(solid)
    var bg := ColorRect.new()
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.color = Color.WHITE
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ally_bg_shader = ShaderMaterial.new()
    ally_bg_shader.shader = load("res://assets/theme/royal_living.gdshader")
    ally_bg_shader.set_shader_parameter("quality", 0)
    ally_bg_shader.set_shader_parameter("intensity", 0.9)
    bg.material = ally_bg_shader
    alliance_overlay.add_child(bg)

    # Legacy title labels stay in the tree (locale copy + direction plumbing).
    ally_title = Label.new()
    ally_title.visible = false
    alliance_overlay.add_child(ally_title)
    ally_subtitle = Label.new()
    ally_subtitle.visible = false
    alliance_overlay.add_child(ally_subtitle)

    # --- TOP: six equal section tabs + close X -------------------------------
    var top_row := HBoxContainer.new()
    top_row.name = "AllyTopTabs"
    top_row.position = Vector2(14.0, 8.0)
    top_row.size = Vector2(1204.0, 46.0)
    top_row.add_theme_constant_override("separation", 6)
    alliance_overlay.add_child(top_row)
    var tab_defs: Array = [
        ["members", "alliance_icon"], ["tech", "skill_book"], ["help", "trophy"],
        ["territory", "alliance_territory_map"], ["diplomacy", "diplomacy_shield"], ["chat", "mail_icon"],
    ]
    for td in tab_defs:
        var tb := Button.new()
        tb.name = "AllyTab_" + str(td[0])
        _style_ally_tab(tb, str(td[1]))
        tb.pressed.connect(_on_ally_page.bind(str(td[0])))
        top_row.add_child(tb)
        ally_tab_buttons[str(td[0])] = tb
    ally_close_button = _hud_round_text_button("✕", 40.0)
    ally_close_button.name = "AllianceCloseButton"
    ally_close_button.position = Vector2(1280.0 - 14.0 - 40.0, 11.0)
    ally_close_button.tooltip_text = t("shell.close")
    ally_close_button.pressed.connect(close_alliance)
    alliance_overlay.add_child(ally_close_button)

    # --- BODY: left emblem column | centre page | right map + treasury -------
    var body := HBoxContainer.new()
    body.name = "AllyBody"
    body.position = Vector2(14.0, 60.0)
    body.size = Vector2(1252.0, 568.0)
    body.add_theme_constant_override("separation", 10)
    alliance_overlay.add_child(body)

    var crest_weak := KhiyarAssets.weak_for_tier(quality_tier)
    var ally_bright := _khiyar_mode and KhiyarAssets.has_atlas_sprite("alliance_panel_bright", crest_weak) and KhiyarAssets.has_atlas_sprite("alliance_chat_frame", crest_weak)

    # LEFT
    var left_panel := _make_ally_panel(ally_bright, "alliance_chat_frame", 0.0, 0.715, 0.58)
    left_panel.custom_minimum_size = Vector2(304.0, 0.0)
    body.add_child(left_panel)
    var lcol := VBoxContainer.new()
    lcol.add_theme_constant_override("separation", 4)
    left_panel.add_child(lcol)
    if _khiyar_mode and KhiyarAssets.has_atlas_sprite("alliance_member_frame", crest_weak) and KhiyarAssets.has_atlas_sprite("alliance_flag_emblem", crest_weak):
        ally_crest_art = AllyCrestArt.new()
        ally_crest_art.weak = crest_weak
        ally_crest_art.custom_minimum_size = Vector2(268.0, 194.0)
        ally_crest_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        ally_crest_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        lcol.add_child(ally_crest_art)
        ally_crest = ally_crest_art
    else:
        ally_crest = TextureRect.new()
        ally_crest.texture = load("res://assets/theme/alliance_crest.svg")
        ally_crest.custom_minimum_size = Vector2(86, 104)
        ally_crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        ally_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        ally_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        lcol.add_child(ally_crest)
    ally_name_label = Label.new()
    ally_name_label.add_theme_color_override("font_color", _color("gold_400"))
    ally_name_label.add_theme_font_size_override("font_size", 21)
    ally_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ally_name_label.clip_text = true
    ally_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    ally_name_label.set_meta("align_center", true)
    lcol.add_child(ally_name_label)
    ally_tag_label = Label.new()
    ally_tag_label.add_theme_color_override("font_color", _color("turquoise_400"))
    ally_tag_label.add_theme_font_size_override("font_size", 13)
    ally_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ally_tag_label.clip_text = true
    ally_tag_label.set_meta("align_center", true)
    lcol.add_child(ally_tag_label)
    ally_leader_label = Label.new()
    ally_leader_label.add_theme_color_override("font_color", _color("sandstone_400"))
    ally_leader_label.add_theme_font_size_override("font_size", 12)
    ally_leader_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ally_leader_label.clip_text = true
    ally_leader_label.set_meta("align_center", true)
    lcol.add_child(ally_leader_label)
    ally_meta_label = Label.new()
    ally_meta_label.visible = false
    lcol.add_child(ally_meta_label)

    var stats_row := HBoxContainer.new()
    stats_row.name = "AllyStatsRow"
    stats_row.add_theme_constant_override("separation", 5)
    lcol.add_child(stats_row)
    var stat_defs: Array = [["alliance_icon", _color("gold_400")], ["skill_sword", _color("gold_400")], ["alliance_flag_emblem", _color("gold_400")]]
    var stat_labels: Array = []
    for sd in stat_defs:
        var sp := PanelContainer.new()
        sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        sp.custom_minimum_size = Vector2(0.0, 42.0)
        sp.add_theme_stylebox_override("panel", _compact_panel_style(_color("gold_700")))
        stats_row.add_child(sp)
        var sh := HBoxContainer.new()
        sh.add_theme_constant_override("separation", 3)
        sh.alignment = BoxContainer.ALIGNMENT_CENTER
        sp.add_child(sh)
        var sic := _khiyar_icon(str(sd[0]), 20.0)
        if sic != null:
            sh.add_child(sic)
        var sl := Label.new()
        sl.add_theme_color_override("font_color", sd[1])
        sl.add_theme_font_size_override("font_size", 13)
        sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        sl.set_meta("align_center", true)
        sh.add_child(sl)
        stat_labels.append(sl)
    ally_stat_members = stat_labels[0]
    ally_stat_power = stat_labels[1]
    ally_stat_flags = stat_labels[2]

    # Pass 15: RichTextLabel with fit_content — wrapped height is measured
    # against the real panel width so the fa hint never spills over the panel.
    ally_hint = RichTextLabel.new()
    ally_hint.bbcode_enabled = false
    ally_hint.fit_content = true
    ally_hint.scroll_active = false
    ally_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ally_hint.add_theme_font_override("normal_font", _font("fa_ui" if _is_rtl() else "en_ui"))
    ally_hint.add_theme_font_size_override("normal_font_size", 12)
    ally_hint.add_theme_color_override("default_color", _color("text_muted"))
    ally_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    ally_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ally_hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
    lcol.add_child(ally_hint)
    ally_create_row = HBoxContainer.new()
    ally_create_row.add_theme_constant_override("separation", 5)
    lcol.add_child(ally_create_row)
    ally_create_name = LineEdit.new()
    ally_create_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ally_create_name.custom_minimum_size = Vector2(0, 30)
    ally_create_name.max_length = 24
    ally_create_name.add_theme_font_size_override("font_size", 12)
    ally_create_row.add_child(ally_create_name)
    ally_create_tag = LineEdit.new()
    ally_create_tag.custom_minimum_size = Vector2(54, 30)
    ally_create_tag.max_length = 5
    ally_create_tag.add_theme_font_size_override("font_size", 12)
    ally_create_row.add_child(ally_create_tag)
    ally_create_button = Button.new()
    ally_create_button.custom_minimum_size = Vector2(70, 30)
    ally_create_button.focus_mode = Control.FOCUS_NONE
    ally_create_button.add_theme_font_size_override("font_size", 12)
    _compact_button_style(ally_create_button)
    _tight_button(ally_create_button, 4.0, 4.0, 10.0, 10.0)
    ally_create_button.pressed.connect(_on_ally_create_pressed)
    ally_create_row.add_child(ally_create_button)
    ally_join_button = Button.new()
    ally_join_button.custom_minimum_size = Vector2(0, 30)
    ally_join_button.focus_mode = Control.FOCUS_NONE
    ally_join_button.add_theme_font_size_override("font_size", 12)
    _compact_button_style(ally_join_button)
    _tight_button(ally_join_button, 4.0, 4.0, 10.0, 10.0)
    ally_join_button.pressed.connect(_on_ally_join_pressed)
    lcol.add_child(ally_join_button)
    ally_leave_button = Button.new()
    ally_leave_button.custom_minimum_size = Vector2(0, 32)
    ally_leave_button.focus_mode = Control.FOCUS_NONE
    ally_leave_button.add_theme_font_size_override("font_size", 13)
    _compact_button_style(ally_leave_button)
    _tight_button(ally_leave_button, 4.0, 4.0, 10.0, 10.0)
    ally_leave_button.pressed.connect(_on_ally_leave_pressed)
    lcol.add_child(ally_leave_button)

    # CENTRE
    var centre_panel := _make_ally_panel(ally_bright, "alliance_chat_frame", 0.755, 1.0, 0.64)
    centre_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.add_child(centre_panel)
    var ccol := VBoxContainer.new()
    ccol.add_theme_constant_override("separation", 4)
    centre_panel.add_child(ccol)
    var chead := HBoxContainer.new()
    chead.add_theme_constant_override("separation", 6)
    ccol.add_child(chead)
    var chead_icon := _khiyar_icon("alliance_member_frame", 26.0)
    if chead_icon != null:
        chead.add_child(chead_icon)
    ally_page_title = Label.new()
    ally_page_title.add_theme_color_override("font_color", _color("gold_400"))
    ally_page_title.add_theme_font_size_override("font_size", 16)
    ally_page_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    chead.add_child(ally_page_title)
    var pages := VBoxContainer.new()
    pages.name = "AllyPages"
    pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
    pages.add_theme_constant_override("separation", 4)
    ccol.add_child(pages)

    # members page
    var page_members := VBoxContainer.new()
    page_members.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page_members.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page_members.add_theme_constant_override("separation", 4)
    pages.add_child(page_members)
    ally_page_nodes["members"] = page_members
    ally_members_title = Label.new()
    ally_members_title.visible = false
    page_members.add_child(ally_members_title)
    ally_members_stage = Control.new()
    ally_members_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
    ally_members_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ally_members_stage.custom_minimum_size = Vector2(0, 200)
    page_members.add_child(ally_members_stage)
    ally_members_scroll = ScrollContainer.new()
    ally_members_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ally_members_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    ally_members_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    ally_members_stage.add_child(ally_members_scroll)
    ally_members_box = VBoxContainer.new()
    ally_members_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ally_members_box.add_theme_constant_override("separation", 4)
    ally_members_scroll.add_child(ally_members_box)

    # tech page
    var page_tech := VBoxContainer.new()
    page_tech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page_tech.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page_tech.add_theme_constant_override("separation", 4)
    pages.add_child(page_tech)
    ally_page_nodes["tech"] = page_tech
    ally_tech_title = Label.new()
    ally_tech_title.add_theme_color_override("font_color", _color("gold_500"))
    ally_tech_title.add_theme_font_size_override("font_size", 14)
    page_tech.add_child(ally_tech_title)
    ally_donate_button = Button.new()
    ally_donate_button.custom_minimum_size = Vector2(0, 30)
    ally_donate_button.focus_mode = Control.FOCUS_NONE
    ally_donate_button.add_theme_font_size_override("font_size", 13)
    _compact_button_style(ally_donate_button)
    _tight_button(ally_donate_button, 4.0, 4.0, 10.0, 10.0)
    ally_donate_button.pressed.connect(_on_ally_donate_pressed)
    page_tech.add_child(ally_donate_button)
    ally_tech_box = VBoxContainer.new()
    ally_tech_box.add_theme_constant_override("separation", 3)
    page_tech.add_child(ally_tech_box)
    for idx in 4:
        var trow := PanelContainer.new()
        trow.add_theme_stylebox_override("panel", _compact_panel_style(_color("gold_700"), 18))
        ally_tech_box.add_child(trow)
        var th := HBoxContainer.new()
        th.add_theme_constant_override("separation", 6)
        trow.add_child(th)
        var tl := Label.new()
        tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        tl.add_theme_color_override("font_color", _color("parchment_200"))
        tl.add_theme_font_size_override("font_size", 14)
        th.add_child(tl)
        var tbtn := Button.new()
        tbtn.custom_minimum_size = Vector2(116, 26)
        tbtn.focus_mode = Control.FOCUS_NONE
        tbtn.add_theme_font_size_override("font_size", 12)
        _compact_button_style(tbtn)
        _tight_button(tbtn, 4.0, 4.0, 10.0, 10.0)
        tbtn.pressed.connect(_on_ally_tech_pressed.bind(idx))
        th.add_child(tbtn)
        ally_tech_labels.append(tl)
        ally_tech_buttons.append(tbtn)

    # help page
    var page_help := VBoxContainer.new()
    page_help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page_help.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page_help.add_theme_constant_override("separation", 4)
    pages.add_child(page_help)
    ally_page_nodes["help"] = page_help
    ally_help_title = Label.new()
    ally_help_title.add_theme_color_override("font_color", _color("gold_500"))
    ally_help_title.add_theme_font_size_override("font_size", 14)
    page_help.add_child(ally_help_title)
    ally_help_box = VBoxContainer.new()
    ally_help_box.add_theme_constant_override("separation", 3)
    page_help.add_child(ally_help_box)

    # territory page
    var page_terr := VBoxContainer.new()
    page_terr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page_terr.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page_terr.add_theme_constant_override("separation", 4)
    pages.add_child(page_terr)
    ally_page_nodes["territory"] = page_terr
    var terr_row := HBoxContainer.new()
    terr_row.add_theme_constant_override("separation", 8)
    page_terr.add_child(terr_row)
    if _khiyar_mode:
        var tmap_icon := _khiyar_icon("alliance_territory_map", 78.0)
        if tmap_icon != null:
            terr_row.add_child(tmap_icon)
    var terr_col := VBoxContainer.new()
    terr_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    terr_col.add_theme_constant_override("separation", 2)
    terr_row.add_child(terr_col)
    ally_flag_title = Label.new()
    ally_flag_title.add_theme_color_override("font_color", _color("gold_500"))
    ally_flag_title.add_theme_font_size_override("font_size", 15)
    terr_col.add_child(ally_flag_title)
    ally_flag_label = Label.new()
    ally_flag_label.add_theme_color_override("font_color", _color("sandstone_400"))
    ally_flag_label.add_theme_font_size_override("font_size", 13)
    ally_flag_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    terr_col.add_child(ally_flag_label)
    ally_law_label = Label.new()
    ally_law_label.name = "AllyLawLabel"
    ally_law_label.add_theme_color_override("font_color", _color("gold_500"))
    ally_law_label.add_theme_font_size_override("font_size", 12)
    ally_law_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    terr_col.add_child(ally_law_label)
    ally_flag_button = Button.new()
    ally_flag_button.custom_minimum_size = Vector2(0, 32)
    ally_flag_button.focus_mode = Control.FOCUS_NONE
    ally_flag_button.add_theme_font_size_override("font_size", 13)
    _compact_button_style(ally_flag_button)
    _tight_button(ally_flag_button, 4.0, 4.0, 10.0, 10.0)
    ally_flag_button.pressed.connect(_on_ally_flag_pressed)
    page_terr.add_child(ally_flag_button)

    # diplomacy page
    var page_diplo := VBoxContainer.new()
    page_diplo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page_diplo.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page_diplo.add_theme_constant_override("separation", 4)
    pages.add_child(page_diplo)
    ally_page_nodes["diplomacy"] = page_diplo
    ally_diplo_title = Label.new()
    ally_diplo_title.add_theme_color_override("font_color", _color("gold_500"))
    ally_diplo_title.add_theme_font_size_override("font_size", 14)
    page_diplo.add_child(ally_diplo_title)
    var diplo_row := HBoxContainer.new()
    diplo_row.add_theme_constant_override("separation", 8)
    page_diplo.add_child(diplo_row)
    if _khiyar_mode:
        var shield_icon := _khiyar_icon("diplomacy_shield", 46.0)
        if shield_icon != null:
            shield_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
            diplo_row.add_child(shield_icon)
    ally_diplo_label = Label.new()
    ally_diplo_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    ally_diplo_label.add_theme_color_override("font_color", _color("sandstone_400"))
    ally_diplo_label.add_theme_font_size_override("font_size", 13)
    ally_diplo_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    diplo_row.add_child(ally_diplo_label)

    # chat page
    var page_chat := VBoxContainer.new()
    page_chat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page_chat.size_flags_vertical = Control.SIZE_EXPAND_FILL
    pages.add_child(page_chat)
    ally_page_nodes["chat"] = page_chat
    var chat_stage := Control.new()
    chat_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
    chat_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    chat_stage.custom_minimum_size = Vector2(0, 200)
    chat_stage.clip_contents = true
    page_chat.add_child(chat_stage)
    if ally_bright:
        ally_chat_art = CropSprite.new()
        ally_chat_art.name = "AllyChatBackdrop"
        ally_chat_art.sprite = "alliance_panel_bright"
        ally_chat_art.weak = crest_weak
        ally_chat_art.crop_l = 0.0
        ally_chat_art.crop_r = 0.795
        ally_chat_art.tint = Color(1.0, 0.97, 0.90, 0.52)
        ally_chat_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        ally_chat_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        chat_stage.add_child(ally_chat_art)
    ally_scroll = ScrollContainer.new()
    ally_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    ally_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    chat_stage.add_child(ally_scroll)
    ally_messages_box = VBoxContainer.new()
    ally_messages_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ally_messages_box.add_theme_constant_override("separation", 5)
    ally_scroll.add_child(ally_messages_box)

    # RIGHT: painted territory map over the treasury chest panel
    var right_panel := PanelContainer.new()
    right_panel.name = "AllyRightPanel"
    right_panel.custom_minimum_size = Vector2(398.0, 0.0)
    right_panel.add_theme_stylebox_override("panel", _compact_panel_style(_color("gold_700")))
    body.add_child(right_panel)
    var rcol := VBoxContainer.new()
    rcol.add_theme_constant_override("separation", 6)
    right_panel.add_child(rcol)
    var map_panel := PanelContainer.new()
    map_panel.name = "AllyTerritoryMap"
    map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    map_panel.custom_minimum_size = Vector2(0.0, 290.0)
    map_panel.add_theme_stylebox_override("panel", _hud_circle_style(Color(0.07, 0.06, 0.045, 0.96), _color("gold_500"), 6, 2, 4.0))
    rcol.add_child(map_panel)
    var map_stage := Control.new()
    map_stage.custom_minimum_size = Vector2(0.0, 276.0)
    map_stage.clip_contents = true
    map_panel.add_child(map_stage)
    var map_art := CropSprite.new()
    map_art.name = "AllyMapArt"
    map_art.sprite = "alliance_territory_map"
    map_art.weak = crest_weak
    map_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_stage.add_child(map_art)
    var chest_panel := PanelContainer.new()
    chest_panel.name = "AllyChestPanel"
    chest_panel.custom_minimum_size = Vector2(0.0, 232.0)
    # Pass 15: flat framed chest card (same frame as the territory map above)
    # so the treasury line sits inside the plate instead of on a 9-slice rim.
    chest_panel.add_theme_stylebox_override("panel", _hud_circle_style(Color(0.075, 0.062, 0.048, 0.96), _color("gold_500"), 6, 2, 8.0))
    rcol.add_child(chest_panel)
    var chcol := VBoxContainer.new()
    chcol.add_theme_constant_override("separation", 4)
    chest_panel.add_child(chcol)
    var chhead := HBoxContainer.new()
    chhead.add_theme_constant_override("separation", 6)
    chcol.add_child(chhead)
    var chest_icon := _khiyar_icon("alliance_chest", 26.0)
    if chest_icon != null:
        chhead.add_child(chest_icon)
    ally_treasury_label = Label.new()
    ally_treasury_label.add_theme_color_override("font_color", _color("gold_400"))
    ally_treasury_label.add_theme_font_size_override("font_size", 12)
    ally_treasury_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    ally_treasury_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    chhead.add_child(ally_treasury_label)
    var ch_items := HBoxContainer.new()
    ch_items.add_theme_constant_override("separation", 4)
    ch_items.alignment = BoxContainer.ALIGNMENT_CENTER
    chcol.add_child(ch_items)
    var chest_layout: Array = ["potion", "skill_book", "_chest", "key_lock", "wheel_fortune"]
    for ce in chest_layout:
        if str(ce) == "_chest":
            var ci := _khiyar_icon("reward_chest", 100.0)
            if ci != null:
                ch_items.add_child(ci)
        else:
            var sp2 := PanelContainer.new()
            sp2.custom_minimum_size = Vector2(58.0, 58.0)
            sp2.add_theme_stylebox_override("panel", _hud_circle_style(Color(0.05, 0.05, 0.06, 0.94), _color("gold_700"), 6, 2, 4.0))
            ch_items.add_child(sp2)
            var sic2 := _khiyar_icon(str(ce), 40.0)
            if sic2 != null:
                sic2.modulate = Color(1.12, 1.07, 0.96, 1.0)
                sic2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
                sic2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
                sp2.add_child(sic2)
    ally_treasury_bar = HudBarArt.new()
    ally_treasury_bar.name = "AllyTreasuryBar"
    ally_treasury_bar.weak = crest_weak
    ally_treasury_bar.fill_color = Color(0.94, 0.74, 0.30, 0.98)
    ally_treasury_bar.custom_minimum_size = Vector2(0.0, 20.0)
    ally_treasury_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    chcol.add_child(ally_treasury_bar)
    hud_anim_art.append(ally_treasury_bar)

    # --- BOTTOM: status line, chat bar, four big action buttons --------------
    ally_status_label = Label.new()
    ally_status_label.add_theme_color_override("font_color", _color("gold_500"))
    ally_status_label.add_theme_font_size_override("font_size", 11)
    ally_status_label.clip_text = true
    ally_status_label.add_theme_font_size_override("font_size", 12)
    ally_status_label.position = Vector2(14.0, 627.0)
    ally_status_label.size = Vector2(740.0, 16.0)
    alliance_overlay.add_child(ally_status_label)

    var bottom := HBoxContainer.new()
    bottom.name = "AllyBottom"
    bottom.position = Vector2(14.0, 648.0)
    bottom.size = Vector2(1252.0, 64.0)
    bottom.add_theme_constant_override("separation", 8)
    alliance_overlay.add_child(bottom)
    var chat_panel := PanelContainer.new()
    chat_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    chat_panel.add_theme_stylebox_override("panel", _compact_panel_style(_color("gold_700")))
    bottom.add_child(chat_panel)
    var brow := HBoxContainer.new()
    brow.add_theme_constant_override("separation", 6)
    chat_panel.add_child(brow)
    var bar_avatar := _hud_portrait(42.0, false)
    bar_avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    brow.add_child(bar_avatar)
    var prev_col := VBoxContainer.new()
    prev_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    prev_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    prev_col.add_theme_constant_override("separation", 0)
    brow.add_child(prev_col)
    ally_preview_a = Label.new()
    ally_preview_a.add_theme_color_override("font_color", _color("gold_400"))
    ally_preview_a.add_theme_font_size_override("font_size", 12)
    ally_preview_a.clip_text = true
    ally_preview_a.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    prev_col.add_child(ally_preview_a)
    ally_preview_b = Label.new()
    ally_preview_b.add_theme_color_override("font_color", _color("parchment_200"))
    ally_preview_b.add_theme_font_size_override("font_size", 12)
    ally_preview_b.clip_text = true
    ally_preview_b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    prev_col.add_child(ally_preview_b)
    var chips_col := VBoxContainer.new()
    chips_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    chips_col.add_theme_constant_override("separation", 2)
    brow.add_child(chips_col)
    ally_tab_kingdom = Button.new()
    ally_tab_kingdom.custom_minimum_size = Vector2(98, 24)
    ally_tab_kingdom.focus_mode = Control.FOCUS_NONE
    ally_tab_kingdom.add_theme_font_size_override("font_size", 10)
    ally_tab_kingdom.pressed.connect(_on_ally_tab.bind("kingdom"))
    chips_col.add_child(ally_tab_kingdom)
    ally_tab_alliance = Button.new()
    ally_tab_alliance.custom_minimum_size = Vector2(98, 24)
    ally_tab_alliance.focus_mode = Control.FOCUS_NONE
    ally_tab_alliance.add_theme_font_size_override("font_size", 10)
    ally_tab_alliance.pressed.connect(_on_ally_tab.bind("alliance"))
    chips_col.add_child(ally_tab_alliance)
    ally_input = LineEdit.new()
    ally_input.custom_minimum_size = Vector2(176, 34)
    ally_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ally_input.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    ally_input.max_length = 200
    ally_input.add_theme_font_size_override("font_size", 13)
    brow.add_child(ally_input)
    ally_send_button = Button.new()
    ally_send_button.custom_minimum_size = Vector2(86, 34)
    ally_send_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    ally_send_button.focus_mode = Control.FOCUS_NONE
    ally_send_button.add_theme_font_size_override("font_size", 12)
    ally_send_button.clip_text = true
    _compact_button_style(ally_send_button)
    _tight_button(ally_send_button, 4.0, 4.0, 10.0, 10.0)
    ally_send_button.pressed.connect(_on_ally_send_pressed)
    brow.add_child(ally_send_button)
    var acts := [
        ["event_banner", Color(0.24, 0.19, 0.07, 0.96), "help"],
        ["alliance_chest", Color(0.42, 0.08, 0.06, 0.96), "_donate"],
        ["skill_book", Color(0.10, 0.16, 0.38, 0.96), "tech"],
        ["alliance_flag_emblem", Color(0.08, 0.26, 0.12, 0.96), "_flag"],
    ]
    var big_buttons: Array = []
    for ad in acts:
        var ab := BigActionBtn.new()
        _style_cmd_big_action(ab, ad[1], str(ad[0]), 12, 24)
        ab.custom_minimum_size = Vector2(112.0, 64.0)
        ab.size_flags_horizontal = Control.SIZE_SHRINK_END
        ab.size_flags_vertical = Control.SIZE_EXPAND_FILL
        var act_key := str(ad[2])
        if act_key == "_donate":
            ab.pressed.connect(_on_ally_donate_pressed)
        elif act_key == "_flag":
            ab.pressed.connect(_on_ally_flag_pressed)
        else:
            ab.pressed.connect(_on_ally_page.bind(act_key))
        bottom.add_child(ab)
        big_buttons.append(ab)
    ally_big_buttons = big_buttons
    _wire_button_motion(alliance_overlay)
    _ally_show_page()


func _set_ally_status(text: String, is_error: bool) -> void:
    if ally_status_label == null:
        return
    ally_status_is_error = is_error
    ally_status_label.text = text
    ally_status_label.add_theme_color_override("font_color", _color("crimson_500") if is_error else _color("gold_500"))


func _my_alliance_id() -> int:
    var raw = sim_data.get("my_alliance_id", null)
    if raw == null:
        return 0
    return int(raw)


func _my_alliance() -> Dictionary:
    var mid := _my_alliance_id()
    if mid <= 0:
        return {}
    for a in sim_data.get("alliances", []):
        if a is Dictionary and int(a.get("id", 0)) == mid:
            return a
    return {}


func _first_other_alliance() -> Dictionary:
    var mid := _my_alliance_id()
    for a in sim_data.get("alliances", []):
        if a is Dictionary and int(a.get("id", 0)) != mid:
            return a
    return {}


func _paint_ally_tabs() -> void:
    # Pass 14: channel chips in the bottom chat bar (slim margins so the 9px
    # captions fit inside the 22px chips in both locales).
    for pair in [[ally_tab_kingdom, ally_channel == "kingdom"], [ally_tab_alliance, ally_channel == "alliance"]]:
        var b: Button = pair[0]
        var act: bool = pair[1]
        var bg := Color(0.16, 0.13, 0.07, 0.95) if act else Color(0.07, 0.12, 0.19, 0.9)
        b.add_theme_stylebox_override("normal", _hud_circle_style(bg, _color("gold_400") if act else _color("gold_700"), 5, 1, 3.0))
        b.add_theme_stylebox_override("hover", _hud_circle_style(bg.lightened(0.08), _color("gold_400"), 5, 1, 3.0))
        b.add_theme_stylebox_override("pressed", _hud_circle_style(bg, _color("gold_400"), 5, 1, 3.0))
        b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
        b.add_theme_color_override("font_color", _color("gold_400") if act else _color("text_primary"))
    _paint_ally_tab_buttons()


func _refresh_alliance_ui(force_messages: bool = false) -> void:
    if ally_messages_box == null:
        return
    var my_id := _my_alliance_id()
    var mine := _my_alliance()
    var other := _first_other_alliance()
    if mine.is_empty():
        ally_name_label.text = t("ally.no_alliance")
        ally_tag_label.text = t("ally.no_alliance_hint")
        ally_leader_label.text = ""
        ally_meta_label.text = t("ally.alliances_count") % _fmt_int((sim_data.get("alliances", []) as Array).size())
    else:
        ally_name_label.text = _loc_text(str(mine.get("name", "")))
        ally_tag_label.text = "[%s]" % str(mine.get("tag", ""))
        ally_leader_label.text = "%s: %s" % [t("ally.leader"), _loc_text(str(mine.get("leader_name", "")))]
        ally_meta_label.text = "%s: %s • %s: %s" % [
            t("ally.members"), _fmt_int(int(mine.get("member_count", 0))),
            t("ally.power"), _fmt_int(int(mine.get("total_power", 0)))
        ]
    # member list
    _clear_container(ally_members_box)
    var members_list: Array = mine.get("members", []) if not mine.is_empty() else []
    var max_power := 1
    for m in members_list:
        if m is Dictionary:
            max_power = maxi(max_power, int(m.get("power", 0)))
    if not mine.is_empty():
        # Pass 15: RoK member rows — framed portrait chip, name + role + power
        # line, and a second power bar under the name. The pass-14 rows had no
        # portraits and no second bar (Moz).
        for mi in members_list.size():
            var m = members_list[mi]
            if not m is Dictionary:
                continue
            var is_self := int(m.get("player_id", 0)) == int(_gate_player_id) and not bool(m.get("npc", false))
            var row := PanelContainer.new()
            row.custom_minimum_size = Vector2(0.0, 64.0)
            row.add_theme_stylebox_override("panel", _compact_panel_style(_color("gold_400") if is_self else _color("gold_700"), 20))
            ally_members_box.add_child(row)
            var hl := HBoxContainer.new()
            hl.add_theme_constant_override("separation", 8)
            row.add_child(hl)
            var pbox := PanelContainer.new()
            pbox.custom_minimum_size = Vector2(46.0, 46.0)
            pbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
            pbox.add_theme_stylebox_override("panel", _hud_circle_style(Color(0.08, 0.06, 0.04, 0.96), _color("gold_500") if is_self else _color("gold_700"), 6, 2, 2.0))
            hl.add_child(pbox)
            var pname := str(m.get("name", ""))
            var ptmpl := str(CMD_ORDER[mi % CMD_ORDER.size()])
            var bare := pname.trim_prefix("npc.")
            if bare in CMD_ORDER:
                ptmpl = bare
            var ptex := _portrait_tex(ptmpl)
            if ptex != null:
                var pt := TextureRect.new()
                pt.texture = ptex
                pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
                pt.custom_minimum_size = Vector2(40.0, 40.0)
                pt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
                pt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
                pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
                pbox.add_child(pt)
            var mcol := VBoxContainer.new()
            mcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            mcol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
            mcol.add_theme_constant_override("separation", 3)
            hl.add_child(mcol)
            var top := HBoxContainer.new()
            top.add_theme_constant_override("separation", 6)
            mcol.add_child(top)
            var nl := Label.new()
            nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            nl.text = _loc_text(pname)
            nl.clip_text = true
            nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
            nl.add_theme_color_override("font_color", _color("gold_400") if is_self else (_color("parchment_200") if not bool(m.get("npc", false)) else _color("sandstone_400")))
            nl.add_theme_font_size_override("font_size", 15)
            top.add_child(nl)
            var rl := Label.new()
            rl.text = t("ally.role." + str(m.get("role", "member")))
            rl.add_theme_color_override("font_color", _color("gold_500"))
            rl.add_theme_font_size_override("font_size", 13)
            top.add_child(rl)
            var pl := Label.new()
            pl.text = _fmt_int(int(m.get("power", 0)))
            pl.add_theme_color_override("font_color", _color("text_muted"))
            pl.add_theme_font_size_override("font_size", 13)
            top.add_child(pl)
            var bar2 := HudBarArt.new()
            bar2.weak = KhiyarAssets.weak_for_tier(quality_tier)
            bar2.frac = clampf(float(int(m.get("power", 0))) / float(max_power), 0.0, 1.0)
            bar2.fill_color = Color(0.94, 0.74, 0.30, 0.98)
            bar2.detailed = false
            bar2.custom_minimum_size = Vector2(0.0, 10.0)
            bar2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            bar2.mouse_filter = Control.MOUSE_FILTER_IGNORE
            mcol.add_child(bar2)
    else:
        var hint := Label.new()
        hint.text = t("ally.join_hint")
        hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        hint.add_theme_color_override("font_color", _color("text_muted"))
        hint.add_theme_font_size_override("font_size", 14)
        ally_members_box.add_child(hint)
    ally_create_row.visible = my_id <= 0
    ally_join_button.visible = my_id <= 0
    ally_leave_button.visible = my_id > 0
    ally_leave_button.disabled = _gate_token == ""
    ally_leave_button.text = t("ally.leave")
    if not other.is_empty():
        ally_join_button.text = "%s: %s [%s]" % [t("ally.join"), _loc_text(str(other.get("name", ""))), str(other.get("tag", ""))]
        ally_join_button.disabled = _gate_token == ""
    else:
        ally_join_button.text = t("ally.no_other_alliances")
        ally_join_button.disabled = true
    _paint_ally_tabs()
    # Pass 14: left stat boxes (members / power / flags) read the live snapshot.
    if ally_stat_members != null:
        ally_stat_members.text = _fmt_int(int(mine.get("member_count", 0))) if not mine.is_empty() else "0"
    if ally_stat_power != null:
        ally_stat_power.text = _fmt_int(int(mine.get("total_power", 0))) if not mine.is_empty() else "0"
    # messages
    var chats: Array = sim_data.get("chats", [])
    var filtered: Array = []
    for m in chats:
        if m is Dictionary and str(m.get("channel", "kingdom")) == ally_channel:
            filtered.append(m)
    var last_id := 0
    if not filtered.is_empty():
        last_id = int(filtered[filtered.size() - 1].get("id", 0))
    var sig := "%s|%d|%d|%d|%s" % [ally_channel, my_id, filtered.size(), last_id, locale_code]
    if force_messages or sig != ally_msg_sig:
        ally_msg_sig = sig
        _clear_container(ally_messages_box)
        if ally_channel == "alliance" and my_id <= 0:
            var lock_lbl := Label.new()
            lock_lbl.text = t("ally.chat_need_alliance")
            lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            lock_lbl.add_theme_color_override("font_color", _color("text_muted"))
            lock_lbl.add_theme_font_size_override("font_size", 15)
            ally_messages_box.add_child(lock_lbl)
        else:
            var start: int = maxi(0, filtered.size() - 26)
            for i in range(start, filtered.size()):
                var m: Dictionary = filtered[i]
                var row2 := PanelContainer.new()
                var own := str(m.get("sender_name", "")) != "" and not str(m.get("sender_name", "")).begins_with("npc.")
                var st := _small_panel_style(_color("gold_700"))
                if st is StyleBoxFlat:
                    (st as StyleBoxFlat).bg_color = Color(0.09, 0.08, 0.045, 0.82) if own else Color(0.05, 0.09, 0.14, 0.72)
                else:
                    (st as StyleBoxTexture).modulate_color = Color(1.08, 1.0, 0.88) if own else Color(0.84, 0.86, 0.90)
                row2.add_theme_stylebox_override("panel", st)
                ally_messages_box.add_child(row2)
                var mc := VBoxContainer.new()
                mc.add_theme_constant_override("separation", 1)
                row2.add_child(mc)
                var sender_row := HBoxContainer.new()
                sender_row.add_theme_constant_override("separation", 8)
                mc.add_child(sender_row)
                var sn := Label.new()
                sn.text = _loc_text(str(m.get("sender_name", "")))
                sn.add_theme_color_override("font_color", _color("gold_400") if own else _color("turquoise_400"))
                sn.add_theme_font_size_override("font_size", 14)
                sender_row.add_child(sn)
                var tick_lbl := Label.new()
                tick_lbl.text = t("ally.tick") + " " + _fmt_int(int(m.get("tick", 0)))
                tick_lbl.add_theme_color_override("font_color", _color("stone_500"))
                tick_lbl.add_theme_font_size_override("font_size", 12)
                sender_row.add_child(tick_lbl)
                var tl := Label.new()
                tl.text = _loc_text(str(m.get("text", "")))
                tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
                tl.add_theme_color_override("font_color", _color("parchment_200"))
                tl.add_theme_font_size_override("font_size", 15)
                mc.add_child(tl)
        _apply_direction(ally_messages_box)
        call_deferred("_scroll_ally_bottom")
    # Pass 14: two live preview lines in the bottom chat bar (RoK layout).
    if ally_preview_a != null and ally_preview_b != null:
        if ally_channel == "alliance" and my_id <= 0:
            ally_preview_a.text = t("ally.chat_need_alliance")
            ally_preview_b.text = ""
        elif filtered.is_empty():
            ally_preview_a.text = t("ally.input_placeholder")
            ally_preview_b.text = ""
        else:
            var pa: Dictionary = filtered[filtered.size() - 1]
            ally_preview_a.text = "%s: %s" % [_loc_text(str(pa.get("sender_name", ""))), _loc_text(str(pa.get("text", "")))]
            if filtered.size() >= 2:
                var pb: Dictionary = filtered[filtered.size() - 2]
                ally_preview_b.text = "%s: %s" % [_loc_text(str(pb.get("sender_name", ""))), _loc_text(str(pb.get("text", "")))]
            else:
                ally_preview_b.text = ""
    _refresh_ally_management()


func _refresh_ally_management() -> void:
    if ally_tech_title == null:
        return
    var mine := _my_alliance()
    var joined := not mine.is_empty()
    var treasury := int(mine.get("treasury", 0))
    var tech_levels: Array = mine.get("tech_levels", [])
    var contrib_list: Array = mine.get("contributions", [])
    var my_contrib := 0
    var pid := int(_gate_player_id)
    var members: Array = mine.get("members", [])
    for i in members.size():
        if members[i] is Dictionary and int(members[i].get("player_id", 0)) == pid and i < contrib_list.size():
            my_contrib = int(contrib_list[i])
            break
    ally_treasury_label.text = "%s: %s • %s: %s" % [t("ally.treasury"), _fmt_int(treasury), t("ally.contribution"), _fmt_int(my_contrib)]
    if ally_treasury_bar != null:
        var min_lvl := 5
        for lv in tech_levels:
            min_lvl = mini(min_lvl, int(lv))
        var next_cost := maxi(100, (min_lvl + 1) * 100)
        ally_treasury_bar.frac = clampf(float(treasury) / float(next_cost), 0.0, 1.0)
    if ally_stat_flags != null:
        ally_stat_flags.text = "%s/%s" % [_fmt_int(int(mine.get("flag_count", 0)) if joined else 0), _fmt_int(6)]
    ally_donate_button.text = t("ally.donate")
    ally_donate_button.disabled = not joined or _gate_token == ""
    ally_tech_title.text = t("ally.tech_title")
    var keys := ["economy", "military", "defense", "gathering"]
    for idx in 4:
        var lvl := int(tech_levels[idx]) if idx < tech_levels.size() else 0
        var lbl: Label = ally_tech_labels[idx]
        var btn: Button = ally_tech_buttons[idx]
        lbl.text = "%s • %s %s/%s" % [t("ally.tech." + keys[idx]), t("sim.level"), _fmt_int(lvl), _fmt_int(5)]
        if lvl >= 5:
            btn.text = t("cmd.maxed")
            btn.disabled = true
        else:
            btn.text = "%s • %s" % [t("ally.tech_upgrade"), _fmt_int((lvl + 1) * 100)]
            btn.disabled = not joined or _gate_token == "" or treasury < (lvl + 1) * 100
    ally_help_title.text = t("ally.help_title")
    _clear_container(ally_help_box)
    var reqs: Array = mine.get("help_requests", []) if joined else []
    if not joined:
        var hint := Label.new()
        hint.text = t("ally.join_hint")
        hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        hint.add_theme_color_override("font_color", _color("text_muted"))
        hint.add_theme_font_size_override("font_size", 13)
        ally_help_box.add_child(hint)
    elif reqs.is_empty():
        var empty_lbl := Label.new()
        empty_lbl.text = t("ally.help_empty")
        empty_lbl.add_theme_color_override("font_color", _color("text_muted"))
        empty_lbl.add_theme_font_size_override("font_size", 13)
        ally_help_box.add_child(empty_lbl)
    else:
        for req in reqs:
            if not req is Dictionary:
                continue
            var row := PanelContainer.new()
            row.add_theme_stylebox_override("panel", _compact_panel_style(_color("gold_700"), 18))
            ally_help_box.add_child(row)
            var hl := HBoxContainer.new()
            hl.add_theme_constant_override("separation", 6)
            row.add_child(hl)
            var rl := Label.new()
            rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            rl.add_theme_color_override("font_color", _color("parchment_200"))
            rl.add_theme_font_size_override("font_size", 13)
            # Pass 12: a single clipped line — an auto-wrapping label reports a
            # huge minimum height at unknown width and pushes the column past
            # the bottom of the screen.
            rl.clip_text = true
            rl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
            var kk := str(req.get("kind", "build"))
            rl.text = "%s • %s • %s/%s" % [
                _loc_text(str(req.get("player_name", ""))),
                t("ally.help_kind." + kk) if kk in ["build", "training"] else kk,
                _fmt_int(int(req.get("helpers", 0))),
                _fmt_int(int(req.get("max_helpers", 3)))
            ]
            hl.add_child(rl)
            var rid := int(req.get("id", 0))
            var own_req := int(req.get("player_id", 0)) == pid
            var hb := Button.new()
            hb.custom_minimum_size = Vector2(80, 26)
            hb.focus_mode = Control.FOCUS_NONE
            hb.add_theme_font_size_override("font_size", 12)
            hb.text = t("ally.help_btn")
            hb.disabled = own_req or _gate_token == ""
            hb.pressed.connect(_on_ally_help_pressed.bind(rid))
            hl.add_child(hb)
    ally_flag_title.text = t("ally.flag_title")
    ally_flag_label.text = "%s: %s / %s" % [t("ally.flags_count"), _fmt_int(int(mine.get("flag_count", 0)) if joined else 0), _fmt_int(6)]
    if ally_law_label != null:
        ally_law_label.text = t("ally.territory_law_short")
    ally_flag_button.text = t("ally.flag_plant")
    ally_flag_button.disabled = not joined or _gate_token == ""
    # Pass 12: diplomacy block — every other kingdom power with its current
    # stance. No treaty exists on the server yet, so each reads Neutral and
    # PROGRESS lists the treaty intents as still partial.
    if ally_diplo_title != null:
        ally_diplo_title.text = t("ally.diplomacy_title")
    if ally_diplo_label != null:
        var lines: Array = []
        var own_id := _my_alliance_id()
        for a in sim_data.get("alliances", []):
            if a is Dictionary:
                if int(a.get("id", 0)) == own_id:
                    continue
                var atag := str(a.get("tag", ""))
                lines.append("%s [%s] · %s" % [_loc_text(str(a.get("name", ""))), atag, t("ally.diplomacy_neutral")])
                if lines.size() >= 2:
                    break
        ally_diplo_label.text = "\n".join(lines) if not lines.is_empty() else t("ally.diplomacy_empty")
    for tb in ally_tech_buttons:
        var btn2: Button = tb
        btn2.text = btn2.text


func _on_ally_donate_pressed() -> void:
    var resp: Dictionary = await _send_intent_generic({"type": "donate_alliance", "resource": "gold", "amount": 100})
    if bool(resp.get("ok", false)):
        _set_ally_status(t("ally.donated"), false)
    else:
        _set_ally_status(_resp_error_text(resp), true)


func _on_ally_tech_pressed(idx: int) -> void:
    var resp: Dictionary = await _send_intent_generic({"type": "upgrade_alliance_tech", "tech": idx})
    if bool(resp.get("ok", false)):
        _set_ally_status(t("ally.tech_done"), false)
    else:
        _set_ally_status(_resp_error_text(resp), true)


func _on_ally_help_pressed(request_id: int) -> void:
    var resp: Dictionary = await _send_intent_generic({"type": "help_alliance", "request": request_id})
    if bool(resp.get("ok", false)):
        _set_ally_status(t("ally.helped"), false)
    else:
        _set_ally_status(_resp_error_text(resp), true)


func _on_ally_flag_pressed() -> void:
    # Pick the nearest valid free tile around the player's city (server validates).
    var candidates := [
        Vector2i(21, 20), Vector2i(20, 21), Vector2i(19, 20), Vector2i(20, 19),
        Vector2i(22, 21), Vector2i(18, 19), Vector2i(22, 18), Vector2i(18, 22),
        Vector2i(23, 20), Vector2i(17, 20), Vector2i(20, 23), Vector2i(20, 17)
    ]
    var existing: Array = sim_data.get("alliance_flags", [])
    var my_tag := str(sim_data.get("player_city", {}).get("alliance_tag", "")) if sim_data.get("player_city") is Dictionary else ""
    var pick := Vector2i(21, 20)
    for cand in candidates:
        var ok := true
        for f in existing:
            if f is Dictionary and str(f.get("alliance_tag", "")) == my_tag:
                var dx := float(cand.x - int(f.get("x", 0)))
                var dy := float(cand.y - int(f.get("y", 0)))
                if dx * dx + dy * dy < 4.0:
                    ok = false
                    break
        if ok:
            pick = cand
            break
    var resp: Dictionary = await _send_intent_generic({"type": "plant_alliance_flag", "pos": {"x": pick.x, "y": pick.y}})
    if bool(resp.get("ok", false)):
        _set_ally_status(t("ally.flag_planted"), false)
    else:
        _set_ally_status(_resp_error_text(resp), true)


func _scroll_ally_bottom() -> void:
    if ally_scroll != null:
        await get_tree().process_frame
        ally_scroll.scroll_vertical = int(ally_scroll.get_v_scroll_bar().max_value)


func _apply_alliance_copy() -> void:
    if alliance_overlay == null:
        return
    ally_title.text = t("ally.title")
    ally_subtitle.text = t("ally.subtitle")
    if ally_close_button != null:
        ally_close_button.tooltip_text = t("shell.close")
    for page in ally_tab_buttons:
        var tb: Button = ally_tab_buttons[page]
        if tb != null and is_instance_valid(tb):
            tb.text = t("ally.tab." + str(page))
    if ally_big_buttons.size() == 4:
        var big_keys := ["ally.act.help", "ally.act.donate", "ally.act.tech", "ally.act.flag"]
        for bi in 4:
            var bb: Button = ally_big_buttons[bi]
            if bb != null and is_instance_valid(bb):
                _big_btn_caption(bb, t(str(big_keys[bi])), 12)
    ally_members_title.text = t("ally.members_title")
    ally_hint.text = t("ally.hint")
    if ally_diplo_title != null:
        ally_diplo_title.text = t("ally.diplomacy_title")
    ally_create_name.placeholder_text = t("ally.name_placeholder")
    ally_create_tag.placeholder_text = t("ally.tag_placeholder")
    ally_create_button.text = t("ally.create")
    ally_tab_kingdom.text = t("ally.channel.kingdom")
    ally_tab_alliance.text = t("ally.channel.alliance")
    ally_input.placeholder_text = t("ally.input_placeholder")
    ally_send_button.text = t("ally.send")
    alliance_button.text = t("nav.alliance")
    _apply_direction(alliance_overlay)
    _ally_show_page()
    _refresh_alliance_ui(true)


func open_alliance(duration: float = 0.22) -> void:
    if alliance_overlay == null:
        return
    alliance_overlay.visible = true
    ally_status_is_error = false
    ally_status_label.text = ""
    ally_msg_sig = ""
    _apply_alliance_copy()
    _refresh_alliance_ui(true)
    ally_cycle_accum = 0.0
    alliance_overlay.modulate.a = 0.0
    if duration <= 0.0 or not is_inside_tree():
        alliance_overlay.modulate.a = 1.0
    else:
        var tw := create_tween()
        tw.tween_property(alliance_overlay, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func close_alliance() -> void:
    alliance_overlay.visible = false


func _on_ally_tab(channel: String) -> void:
    ally_channel = channel
    _refresh_alliance_ui(true)


func _ally_send_intent(intent: Dictionary) -> Dictionary:
    if _gate_token == "":
        _set_ally_status(t("city.login_required"), true)
        return {}
    if not await _tcp_lock_acquire(15000):
        _set_ally_status(t("gate.offline"), true)
        return {}
    var req_id := "ally_%d_%d" % [int(_gate_player_id), int(Time.get_ticks_usec() % 100000000)]
    var msg := {
        "type": "intent",
        "token": _gate_token,
        "protocol_version": 1,
        "request_id": req_id,
        "intent": intent,
    }
    if not _tcp_send(msg):
        _tcp_lock_release()
        _set_ally_status(t("gate.offline"), true)
        return {}
    var reply: Dictionary = await _await_reply(15000)
    _tcp_lock_release()
    if not reply.has("response"):
        _set_ally_status(t("gate.failed"), true)
        return {}
    var resp: Dictionary = reply["response"]
    if bool(resp.get("ok", false)):
        if resp.get("snapshot") is Dictionary:
            _apply_city_snapshot(resp["snapshot"])
        _set_ally_status(t("ally.action_ok"), false)
        return resp
    var err: Dictionary = resp.get("error", {}) if resp.get("error") is Dictionary else {}
    _set_ally_status(str(err.get("fa" if _is_rtl() else "en", t("gate.failed"))), true)
    return resp


func _on_ally_create_pressed() -> void:
    var nm := ally_create_name.text.strip_edges()
    var tg := ally_create_tag.text.strip_edges().to_upper()
    var resp: Dictionary = await _ally_send_intent({"type": "create_alliance", "name": nm, "tag": tg})
    if bool(resp.get("ok", false)):
        ally_create_name.text = ""
        ally_create_tag.text = ""
    _refresh_alliance_ui(true)


func _on_ally_join_pressed() -> void:
    var other := _first_other_alliance()
    if other.is_empty():
        return
    await _ally_send_intent({"type": "join_alliance", "alliance_id": int(other.get("id", 0))})
    _refresh_alliance_ui(true)


func _on_ally_leave_pressed() -> void:
    await _ally_send_intent({"type": "leave_alliance"})
    _refresh_alliance_ui(true)


func _on_ally_send_pressed() -> void:
    var text := ally_input.text.strip_edges()
    if text == "":
        _set_ally_status(t("ally.empty_message"), true)
        return
    var resp: Dictionary = await _ally_send_intent({"type": "send_chat", "channel": ally_channel, "text": text})
    if bool(resp.get("ok", false)):
        ally_input.text = ""
    _refresh_alliance_ui(true)


func _run_ally_cli_action(action: String) -> void:
    match action:
        "kingdom_msg":
            await _ally_send_intent({"type": "send_chat", "channel": "kingdom", "text": t("ally.demo_message")})
        "join":
            var other := _first_other_alliance()
            if not other.is_empty():
                await _ally_send_intent({"type": "join_alliance", "alliance_id": int(other.get("id", 0))})
        "alliance_msg":
            await _ally_send_intent({"type": "send_chat", "channel": "alliance", "text": t("ally.demo_alliance_message")})
        "donate":
            await _send_intent_generic({"type": "donate_alliance", "resource": "gold", "amount": 100})
        "tech":
            await _send_intent_generic({"type": "upgrade_alliance_tech", "tech": 0})
        "help":
            await _send_intent_generic({"type": "help_alliance", "request": 900001})
        "flag":
            await _send_intent_generic({"type": "plant_alliance_flag", "pos": {"x": 21, "y": 21}})
    _refresh_alliance_ui(true)


func _run_alliance_live_playtest() -> bool:
    if _gate_token == "":
        print("ALLIANCE_PLAYTEST_NO_TOKEN")
        return false
    await _city_sync_async()
    var seeded: Array = sim_data.get("alliances", [])
    if seeded.is_empty():
        print("ALLIANCE_PLAYTEST_NO_SEED")
        return false
    var r_chat: Dictionary = await _ally_send_intent({"type": "send_chat", "channel": "kingdom", "text": "Playtest kingdom hail"})
    if not bool(r_chat.get("ok", false)):
        print("ALLIANCE_KINGDOM_CHAT_FAIL %s" % str(r_chat))
        return false
    var r_empty: Dictionary = await _ally_send_intent({"type": "send_chat", "channel": "kingdom", "text": ""})
    if bool(r_empty.get("ok", true)) or str(r_empty.get("error", {}).get("code", "")) != "E_INVALID_CHAT_MESSAGE":
        print("ALLIANCE_EMPTY_FAIL %s" % str(r_empty))
        return false
    var r_long: Dictionary = await _ally_send_intent({"type": "send_chat", "channel": "kingdom", "text": "x".repeat(240)})
    if bool(r_long.get("ok", true)) or str(r_long.get("error", {}).get("code", "")) != "E_INVALID_CHAT_MESSAGE":
        print("ALLIANCE_LONG_FAIL %s" % str(r_long))
        return false
    var r_gate: Dictionary = await _ally_send_intent({"type": "send_chat", "channel": "alliance", "text": "Not joined yet"})
    if bool(r_gate.get("ok", true)) or str(r_gate.get("error", {}).get("code", "")) != "E_NOT_IN_ALLIANCE":
        print("ALLIANCE_GATE_FAIL %s" % str(r_gate))
        return false
    var r_join: Dictionary = await _ally_send_intent({"type": "join_alliance", "alliance_id": int(seeded[0].get("id", 1))})
    if not bool(r_join.get("ok", false)) or _my_alliance_id() != int(seeded[0].get("id", 1)):
        print("ALLIANCE_JOIN_FAIL %s" % str(r_join))
        return false
    var r_ally: Dictionary = await _ally_send_intent({"type": "send_chat", "channel": "alliance", "text": "Shield wall ready"})
    if not bool(r_ally.get("ok", false)):
        print("ALLIANCE_CHAT_FAIL %s" % str(r_ally))
        return false
    var r_leave: Dictionary = await _ally_send_intent({"type": "leave_alliance"})
    if not bool(r_leave.get("ok", false)) or _my_alliance_id() != 0:
        print("ALLIANCE_LEAVE_FAIL %s" % str(r_leave))
        return false
    var r_after: Dictionary = await _ally_send_intent({"type": "send_chat", "channel": "alliance", "text": "After leave"})
    if bool(r_after.get("ok", true)) or str(r_after.get("error", {}).get("code", "")) != "E_NOT_IN_ALLIANCE":
        print("ALLIANCE_AFTER_LEAVE_FAIL %s" % str(r_after))
        return false
    var r_create: Dictionary = await _ally_send_intent({"type": "create_alliance", "name": "Hawk Banner", "tag": "HAWK"})
    if not bool(r_create.get("ok", false)) or _my_alliance_id() == 0:
        print("ALLIANCE_CREATE_FAIL %s" % str(r_create))
        return false
    var r_dup: Dictionary = await _ally_send_intent({"type": "create_alliance", "name": "Another", "tag": "OTR"})
    if bool(r_dup.get("ok", true)) or str(r_dup.get("error", {}).get("code", "")) != "E_ALREADY_IN_ALLIANCE":
        print("ALLIANCE_DUP_FAIL %s" % str(r_dup))
        return false
    await _ally_send_intent({"type": "leave_alliance"})
    _refresh_alliance_ui(true)
    print("ALLIANCE_LIVE_PLAYTEST_DETAIL kingdom_chat=true invalid_chat_typed=true membership_gate=true join_send_leave=true create_once=true")
    return true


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


func _tcp_lock_acquire(timeout_ms: int = 15000) -> bool:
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


func gate_connect(timeout_ms: int = 15000) -> bool:
    if _tcp != null and _tcp.get_status() == StreamPeerTCP.STATUS_CONNECTED:
        return true
    if not _ensure_tcp():
        return false
    var started := Time.get_ticks_msec()
    # Poll before checking the deadline: a slow first 3D frame on weak/CI
    # software renderers must not make a healthy TCP connect look offline.
    while true:
        _tcp.poll()
        var status := _tcp.get_status()
        if status == StreamPeerTCP.STATUS_CONNECTED:
            return true
        if status == StreamPeerTCP.STATUS_ERROR or status == StreamPeerTCP.STATUS_NONE:
            return false
        if Time.get_ticks_msec() - started >= timeout_ms:
            return false
        await get_tree().process_frame
    return false


func _await_reply(timeout_ms: int = 15000) -> Dictionary:
    var started := Time.get_ticks_msec()
    while true:
        _poll_tcp_read()
        if not _tcp_replies.is_empty():
            return _tcp_replies.pop_front()
        if Time.get_ticks_msec() - started >= timeout_ms:
            return {}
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


func _run_slice_live_playtest() -> bool:
    if _gate_token == "":
        print("SLICE_PLAYTEST_NO_TOKEN")
        return false
    await _city_sync_async()
    var start_tick := int(sim_data.get("tick", -1))
    var start_food := int(_find_entry(sim_data.get("resources", []), "kind", "food").get("amount", -1))
    var start_wood := int(_find_entry(sim_data.get("resources", []), "kind", "wood").get("amount", -1))
    await get_tree().create_timer(1.1).timeout
    await _city_sync_async()
    var mid_tick := int(sim_data.get("tick", -1))
    var mid_food := int(_find_entry(sim_data.get("resources", []), "kind", "food").get("amount", -1))
    if mid_tick <= start_tick or mid_food <= start_food:
        print("SLICE_ECONOMY_FAIL tick %d->%d food %d->%d" % [start_tick, mid_tick, start_food, mid_food])
        return false
    # Upgrade farm through the authoritative server.
    var wood_before_upgrade := int(_find_entry(sim_data.get("resources", []), "kind", "wood").get("amount", 0))
    var r_up: Dictionary = await _map_send_intent({"type": "start_upgrade", "building": "farm"})
    var farm: Dictionary = _find_entry(sim_data.get("buildings", []), "kind", "farm")
    if not bool(r_up.get("ok", false)) or not bool(farm.get("upgrading", false)):
        print("SLICE_UPGRADE_FAIL %s" % str(r_up))
        return false
    var wood_after_upgrade := int(_find_entry(sim_data.get("resources", []), "kind", "wood").get("amount", 0))
    if wood_after_upgrade >= wood_before_upgrade:
        print("SLICE_UPGRADE_COST_FAIL %d->%d" % [wood_before_upgrade, wood_after_upgrade])
        return false
    # Train and skill-up commander Farrokh.
    _select_commander("farrokh")
    var cmd_id := _commander_selected_id()
    if cmd_id <= 0:
        print("SLICE_COMMANDER_MISSING")
        return false
    for _i in 3:
        var rt: Dictionary = await _cmd_send_intent({"type": "train_commander", "commander": cmd_id})
        if not bool(rt.get("ok", false)):
            print("SLICE_TRAIN_FAIL %s" % str(rt))
            return false
    var rs: Dictionary = await _cmd_send_intent({"type": "upgrade_skill", "commander": cmd_id, "skill": 1})
    var farrokh: Dictionary = _cmd_by_template("farrokh")
    var skills: Array = farrokh.get("skill_levels", [])
    if not bool(rs.get("ok", false)) or int(farrokh.get("level", 0)) < 4 or skills.size() < 2 or int(skills[1]) != 2:
        print("SLICE_COMMANDER_FAIL %s" % str(farrokh))
        return false
    # Join the seeded alliance and chat on both channels.
    var rj: Dictionary = await _ally_send_intent({"type": "join_alliance", "alliance_id": 1})
    var rk: Dictionary = await _ally_send_intent({"type": "send_chat", "channel": "kingdom", "text": "Slice playtest hail"})
    var ra: Dictionary = await _ally_send_intent({"type": "send_chat", "channel": "alliance", "text": "Sun Shield ready"})
    if not bool(rj.get("ok", false)) or _my_alliance_id() != 1 or not bool(rk.get("ok", false)) or not bool(ra.get("ok", false)):
        print("SLICE_ALLIANCE_FAIL join=%s kingdom=%s alliance=%s" % [str(rj), str(rk), str(ra)])
        return false
    # March on camp 1 and win the real-time battle.
    if not _select_map_camp_by_id(1):
        print("SLICE_CAMP_MISSING")
        return false
    var gold_before_battle := int(_find_entry(sim_data.get("resources", []), "kind", "gold").get("amount", 0))
    var sent: bool = await _send_map_march_selected()
    if not sent:
        print("SLICE_MARCH_FAIL %s" % map_status_label.text)
        return false
    var saw_battle := false
    var report: Dictionary = {}
    var known_reports: Dictionary = {}
    for r in sim_data.get("battle_reports", []):
        if r is Dictionary:
            known_reports[int(r.get("battle_id", 0))] = true
    for _j in 130:
        await get_tree().create_timer(0.1).timeout
        await _city_sync_async()
        if not sim_data.get("battles", []).is_empty():
            saw_battle = true
        for r in sim_data.get("battle_reports", []):
            if r is Dictionary and not known_reports.has(int(r.get("battle_id", 0))):
                report = r
                break
        if not report.is_empty():
            break
    if not saw_battle or report.is_empty() or not bool(report.get("victory", false)):
        print("SLICE_BATTLE_FAIL saw=%s report=%s" % [str(saw_battle), str(report)])
        return false
    var camp: Dictionary = {}
    for c in sim_data.get("camps", []):
        if c is Dictionary and int(c.get("id", 0)) == 1:
            camp = c
    if camp.is_empty() or not bool(camp.get("defeated", false)):
        print("SLICE_CAMP_CLEAR_FAIL %s" % str(camp))
        return false
    var gold_after := int(_find_entry(sim_data.get("resources", []), "kind", "gold").get("amount", 0))
    if gold_after <= gold_before_battle or int(report.get("loot_gold", 0)) <= 0:
        print("SLICE_LOOT_FAIL %d->%d loot=%s" % [gold_before_battle, gold_after, str(report)])
        return false
    for res in sim_data.get("resources", []):
        if int(res.get("amount", 0)) < 0 or int(res.get("amount", 0)) > int(res.get("cap", 0)):
            print("SLICE_RESOURCE_BOUND_FAIL %s" % str(res))
            return false
    print("SLICE_PLAYTEST_DETAIL food=%d->%d farm_upgrading=true commander_level=%d commander_skill=%d alliance=1 chat=true battle_rounds=%d battle_victory=true camp_cleared=true loot_gold=%d" % [
        start_food, mid_food, int(farrokh.get("level", 0)), int(skills[1]),
        int(report.get("rounds", 0)), int(report.get("loot_gold", 0))
    ])
    return true


func _sync_until(pred: Callable, max_ms: int = 8000) -> bool:
    var deadline := Time.get_ticks_msec() + max_ms
    while Time.get_ticks_msec() < deadline:
        await get_tree().create_timer(0.15).timeout
        await _city_sync_async()
        if pred.call():
            return true
    return false


func _intent_send(intent: Dictionary) -> Dictionary:
    return await _send_intent_generic(intent)


func _parity_find_building(kind: String) -> Dictionary:
    return _find_entry(sim_data.get("buildings", []), "kind", kind)


func _run_parity_live_playtest() -> bool:
    if _gate_token == "":
        return false
    await _city_sync_async()
    if sim_data.is_empty():
        return false
    var fail_detail := ""
    # 1. Building placement
    var r1: Dictionary = await _intent_send({"type": "place_building", "building": "farm", "pos_x": 5, "pos_y": 2})
    if not bool(r1.get("ok", false)):
        fail_detail = "place_valid"
    var r1b: Dictionary = await _intent_send({"type": "place_building", "building": "farm", "pos_x": 1, "pos_y": 1})
    if fail_detail == "" and bool(r1b.get("ok", true)):
        fail_detail = "place_invalid_accepted"
    await _intent_send({"type": "place_building", "building": "farm", "pos_x": 3, "pos_y": 3})
    # 2. Build queue + timers
    var rk: Dictionary = await _intent_send({"type": "start_upgrade", "building": "keep"})
    if fail_detail == "" and not bool(rk.get("ok", false)):
        fail_detail = "upgrade_keep"
    var rf: Dictionary = await _intent_send({"type": "start_upgrade", "building": "farm"})
    if fail_detail == "" and not bool(rf.get("ok", false)):
        fail_detail = "upgrade_farm_queue"
    if fail_detail == "" and (sim_data.get("build_queue", []) as Array).size() != 1:
        fail_detail = "build_queue_len"
    var rbusy: Dictionary = await _intent_send({"type": "start_upgrade", "building": "farm"})
    if fail_detail == "" and bool(rbusy.get("ok", true)):
        fail_detail = "busy_error_missing"
    var queue_ok: bool = await _sync_until(func() -> bool:
        return int(_parity_find_building("keep").get("level", 1)) >= 2 and int(_parity_find_building("farm").get("level", 1)) >= 2, 9000)
    if fail_detail == "" and not queue_ok:
        fail_detail = "queue_completion"
    # 3. Troop training queue
    var inf_before := int(sim_data.get("garrison", {}).get("infantry", 0))
    var rt: Dictionary = await _intent_send({"type": "train_troops", "arm": "infantry", "count": 20})
    if fail_detail == "" and (not bool(rt.get("ok", false)) or (sim_data.get("training_queue", []) as Array).is_empty()):
        fail_detail = "train_queue"
    var train_ok: bool = await _sync_until(func() -> bool:
        return int(sim_data.get("garrison", {}).get("infantry", 0)) >= inf_before + 20, 5000)
    if fail_detail == "" and not train_ok:
        fail_detail = "train_complete"
    # 4. Gather march to resource node 1 (24,18) and return
    var node_before := {}
    for n in sim_data.get("resource_nodes", []):
        if n is Dictionary and int(n.get("id", 0)) == 1:
            node_before = n
            break
    var rg: Dictionary = await _intent_send({
        "type": "start_march", "from": {"x": 20, "y": 20}, "to": {"x": 24, "y": 18},
        "troops": {"infantry": 20, "archer": 0, "cavalry": 0, "siege": 0}
    })
    if fail_detail == "" and not bool(rg.get("ok", false)):
        fail_detail = "gather_march_send"
    var gather_ok: bool = await _sync_until(func() -> bool:
        var rem := -1
        for n in sim_data.get("resource_nodes", []):
            if n is Dictionary and int(n.get("id", 0)) == 1:
                rem = int(n.get("remaining", 0))
        var delivered := false
        for nt in sim_data.get("notifications", []):
            if nt is Dictionary and str(nt.get("text_key", "")) == "notify.gather_done":
                delivered = true
        return rem >= 0 and rem < int(node_before.get("max", 0)) and delivered, 9000)
    if fail_detail == "" and not gather_ok:
        fail_detail = "gather_return"
    # 5. Commander equipment real effect
    var cid := 0
    var atk_before := 0
    for c in sim_data.get("commanders", []):
        if c is Dictionary and str(c.get("template", "")) == "ardeshir":
            cid = int(c.get("id", 0))
            atk_before = int(c.get("attack", 0))
            break
    var re: Dictionary = await _intent_send({"type": "forge_equipment", "commander": cid, "slot": 0})
    if fail_detail == "" and not bool(re.get("ok", false)):
        fail_detail = "forge_equipment"
    var atk_after := 0
    for c in sim_data.get("commanders", []):
        if c is Dictionary and int(c.get("id", 0)) == cid:
            atk_after = int(c.get("attack", 0))
            if (c.get("equipment_levels", []) as Array).size() > 0 and int(c["equipment_levels"][0]) != 1:
                if fail_detail == "":
                    fail_detail = "equip_level"
    if fail_detail == "" and atk_after <= atk_before:
        fail_detail = "equip_no_stat"
    var rtc: Dictionary = await _intent_send({"type": "train_commander", "commander": cid})
    if fail_detail == "" and not bool(rtc.get("ok", false)):
        fail_detail = "train_commander"
    # 6. Real-time battle vs camp 1 (25,17)
    var rb: Dictionary = await _intent_send({
        "type": "start_march", "from": {"x": 20, "y": 20}, "to": {"x": 25, "y": 17},
        "troops": {"infantry": 90, "archer": 60, "cavalry": 35, "siege": 5}
    })
    if fail_detail == "" and not bool(rb.get("ok", false)):
        fail_detail = "battle_march_send"
    var battle_ok: bool = await _sync_until(func() -> bool:
        for r in sim_data.get("battle_reports", []):
            if r is Dictionary and bool(r.get("victory", false)):
                return true
        return false, 9000)
    if fail_detail == "" and not battle_ok:
        fail_detail = "battle_victory"
    # 7. Quests + VIP + events
    var q1: Dictionary = await _intent_send({"type": "claim_quest", "quest": 1})
    if fail_detail == "" and not bool(q1.get("ok", false)):
        fail_detail = "claim_quest_1"
    var q1b: Dictionary = await _intent_send({"type": "claim_quest", "quest": 1})
    if fail_detail == "" and bool(q1b.get("ok", true)):
        fail_detail = "quest_double_claim"
    for qid in [2, 3, 4, 6]:
        var rq: Dictionary = await _intent_send({"type": "claim_quest", "quest": qid})
        if fail_detail == "" and not bool(rq.get("ok", false)):
            fail_detail = "claim_quest_%d" % qid
    var vip_level := int(sim_data.get("vip", {}).get("level", 0))
    if fail_detail == "" and vip_level < 1:
        fail_detail = "vip_level"
    var tick_ok: bool = await _sync_until(func() -> bool: return int(sim_data.get("tick", 0)) >= 505, 9000)
    if fail_detail == "" and not tick_ok:
        fail_detail = "event_tick"
    var re1: Dictionary = await _intent_send({"type": "claim_event", "event": 1})
    if fail_detail == "" and not bool(re1.get("ok", false)):
        fail_detail = "claim_event"
    var re1b: Dictionary = await _intent_send({"type": "claim_event", "event": 1})
    if fail_detail == "" and bool(re1b.get("ok", true)):
        fail_detail = "event_double_claim"
    # 8. Alliance join, donate, tech, help, flags, chat
    var rj: Dictionary = await _intent_send({"type": "join_alliance", "alliance_id": 1})
    if fail_detail == "" and not bool(rj.get("ok", false)):
        fail_detail = "join_alliance"
    var rq5: Dictionary = await _intent_send({"type": "claim_quest", "quest": 5})
    if fail_detail == "" and not bool(rq5.get("ok", false)):
        fail_detail = "claim_quest_5_%s" % str(rq5.get("error", {}).get("code", "unknown"))
    var treasury_before := 0
    for a in sim_data.get("alliances", []):
        if a is Dictionary and int(a.get("id", 0)) == 1:
            treasury_before = int(a.get("treasury", 0))
    var rd: Dictionary = await _intent_send({"type": "donate_alliance", "resource": "gold", "amount": 100})
    if fail_detail == "" and not bool(rd.get("ok", false)):
        fail_detail = "donate"
    var rtech: Dictionary = await _intent_send({"type": "upgrade_alliance_tech", "tech": 0})
    if fail_detail == "" and not bool(rtech.get("ok", false)):
        fail_detail = "alliance_tech"
    var rh: Dictionary = await _intent_send({"type": "help_alliance", "request": 900001})
    if fail_detail == "" and not bool(rh.get("ok", false)):
        fail_detail = "help"
    var rq7: Dictionary = await _intent_send({"type": "claim_quest", "quest": 7})
    if fail_detail == "" and not bool(rq7.get("ok", false)):
        fail_detail = "claim_quest_7"
    var rmine: Dictionary = await _intent_send({"type": "start_upgrade", "building": "gold_mine"})
    if fail_detail == "" and not bool(rmine.get("ok", false)):
        fail_detail = "upgrade_gold_mine"
    # NPC auto-help is observable either as an open request with helpers > 0 or,
    # if the 5-help request already closed between polls, as the authoritative
    # help_received notification emitted when a helper shortens the timer.
    var own_help_ok: bool = await _sync_until(func() -> bool:
        for a in sim_data.get("alliances", []):
            if a is Dictionary and int(a.get("id", 0)) == 1:
                for req in a.get("help_requests", []):
                    if req is Dictionary and int(req.get("player_id", 0)) == int(_gate_player_id) and int(req.get("helpers", 0)) > 0:
                        return true
        for nt in sim_data.get("notifications", []):
            if nt is Dictionary and str(nt.get("text_key", "")) == "notify.help_received":
                return true
        return false, 5000)
    if fail_detail == "" and not own_help_ok:
        fail_detail = "own_help_autoclose"
    # Pass 10: Royal Market trade + alliance rally (server-authoritative).
    var rtr: Dictionary = await _intent_send({"type": "trade_resource", "give": "food", "want": "gold", "amount": 200})
    if fail_detail == "" and not bool(rtr.get("ok", false)):
        fail_detail = "trade_resource"
    var trade_view: Dictionary = sim_data.get("trade", {}) if sim_data.get("trade") is Dictionary else {}
    if fail_detail == "" and int(trade_view.get("trades_used", 0)) < 1:
        fail_detail = "trade_snapshot"
    var rally_x := -1
    var rally_y := -1
    for c in sim_data.get("camps", []):
        if c is Dictionary and not bool(c.get("defeated", false)):
            rally_x = int(c.get("x", -1))
            rally_y = int(c.get("y", -1))
            break
    var rally_start: Dictionary = await _intent_send({"type": "start_rally", "from": {"x": 20, "y": 20}, "to": {"x": rally_x, "y": rally_y}})
    if fail_detail == "" and not bool(rally_start.get("ok", false)):
        fail_detail = "start_rally"
    var rally_list: Array = sim_data.get("rallies", []) if sim_data.get("rallies") is Array else []
    if fail_detail == "" and rally_list.is_empty():
        fail_detail = "rally_snapshot"
    if fail_detail == "" and not rally_list.is_empty():
        var rally_id := int((rally_list[0] as Dictionary).get("id", 0))
        var rally_join: Dictionary = await _intent_send({"type": "join_rally", "rally": rally_id, "troops": {"infantry": 20, "archer": 10, "cavalry": 0, "siege": 0}})
        if fail_detail == "" and not bool(rally_join.get("ok", false)):
            fail_detail = "join_rally"
        var rally_launch: Dictionary = await _intent_send({"type": "launch_rally", "rally": rally_id})
        if fail_detail == "" and not bool(rally_launch.get("ok", false)):
            fail_detail = "launch_rally"
    if fail_detail == "" and (sim_data.get("rallies", []) as Array).size() != 0:
        fail_detail = "rally_launch_snapshot"
    var rflag: Dictionary = await _intent_send({"type": "plant_alliance_flag", "pos": {"x": 21, "y": 21}})
    if fail_detail == "" and not bool(rflag.get("ok", false)):
        fail_detail = "plant_flag"
    var rfar: Dictionary = await _intent_send({"type": "plant_alliance_flag", "pos": {"x": 40, "y": 40}})
    if fail_detail == "" and bool(rfar.get("ok", true)):
        fail_detail = "flag_far_accepted"
    var rchat: Dictionary = await _intent_send({"type": "send_chat", "channel": "kingdom", "text": "Parity caravan ready"})
    if fail_detail == "" and not bool(rchat.get("ok", false)):
        fail_detail = "chat"
    if fail_detail == "" and int(sim_data.get("alliance_flags", []).size()) < 3:
        fail_detail = "alliance_flags_snapshot"
    if fail_detail == "" and (sim_data.get("governor_rankings", []) as Array).is_empty():
        fail_detail = "rankings"
    if fail_detail == "" and (sim_data.get("notifications", []) as Array).is_empty():
        fail_detail = "notifications"
    var hist_count := (sim_data.get("battle_reports", []) as Array).size()
    if fail_detail == "" and hist_count == 0:
        fail_detail = "battle_reports"
    var note_count := (sim_data.get("notifications", []) as Array).size()
    var flag_count := (sim_data.get("alliance_flags", []) as Array).size()
    var vip_pts := int(sim_data.get("vip", {}).get("points", 0))
    print("PARITY_LIVE_PLAYTEST_DETAIL tick=%d vip_lv=%d vip_pts=%d flags=%d reports=%d notifications=%d treasury=%d->%d" % [
        int(sim_data.get("tick", 0)), vip_level, vip_pts, flag_count, hist_count, note_count,
        treasury_before, treasury_before + 50 - 100
    ])
    if fail_detail != "":
        print("PARITY_LIVE_PLAYTEST_FAIL %s" % fail_detail)
        return false
    return true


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
    _update_hud_copy()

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
                # Godot flips LEFT/RIGHT for RTL text direction: LEFT renders at
                # the right (start) edge for fa, so the UI reads start-aligned.
                lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _is_rtl() else HORIZONTAL_ALIGNMENT_LEFT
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
    if _title_lockup_mode:
        title_label.add_theme_font_size_override("font_size", 30 if _is_rtl() else 25)
    else:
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
    # Primary button: crimson royal frame with antique gold trim
    var pn := _texture_style("res://assets/theme/button_crimson.png", 22, 20, 13)
    var ph := _texture_style("res://assets/theme/button_crimson_hover.png", 22, 20, 13)
    var pp := _texture_style("res://assets/theme/button_crimson_pressed.png", 22, 20, 13)
    # Pass 13: Khiyar's delivered simple menu button replaces the old frame.
    var khi_btn := _khiyar_region_style("menu_button_simple", 0.095, 0.810, 0.276, 0.688, 60, 60, 50, 50, 40, 8)
    if khi_btn != null:
        pn = khi_btn
        var kh := khi_btn.duplicate() as StyleBoxTexture
        kh.modulate_color = Color(1.14, 1.09, 1.0)
        ph = kh
        var kp := khi_btn.duplicate() as StyleBoxTexture
        kp.modulate_color = Color(0.84, 0.80, 0.76)
        pp = kp
        enter_button.add_theme_constant_override("outline_size", 4)
        enter_button.add_theme_color_override("font_outline_color", Color(0.10, 0.02, 0.02, 0.88))
    enter_button.add_theme_stylebox_override("normal", pn)
    enter_button.add_theme_stylebox_override("hover", ph)
    enter_button.add_theme_stylebox_override("pressed", pp)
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


func _fit_lockup_title() -> void:
    if not _title_lockup_mode or title_label == null:
        return
    var fnt := title_label.get_theme_font("font")
    if fnt == null:
        return
    var max_w := 320.0 * 0.66 - 14.0
    var fs := 30 if _is_rtl() else 25
    var max_fs := fs
    while fs > 14:
        var sz := fnt.get_string_size(title_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
        if sz.x <= max_w:
            break
        fs -= 1
    title_label.add_theme_font_size_override("font_size", fs)
    title_label.add_theme_constant_override("outline_size", 3 if fs >= 22 else 2)


func _apply_copy() -> void:
    title_label.text = t("game.title")
    _fit_lockup_title()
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
    _refresh_audio_ui()
    about_title.text = t("shell.about_title")
    about_body.text = t("shell.about_body")
    creator_label.text = t("shell.creator_label")
    creator_text.text = t("shell.creator_text")
    close_button.text = t("shell.close")
    _apply_sim_copy()
    _update_hud_copy()
    _apply_gate_copy()
    _apply_map_copy()
    _apply_city_copy()
    _apply_commanders_copy()
    _apply_alliance_copy()
    _apply_court_copy()


func _on_music_toggle_pressed() -> void:
    if audio_director != null:
        audio_director.toggle_music()
        audio_director.sfx("click")
    _refresh_audio_ui()


func _on_sound_toggle_pressed() -> void:
    if audio_director != null:
        audio_director.toggle_sound()
        audio_director.sfx("click")
    _refresh_audio_ui()


func _on_hud_quick_pressed(action: String) -> void:
    if audio_director != null:
        audio_director.sfx("click")
    match action:
        "open_alliance":
            open_alliance()
        "open_map":
            open_map()
        "court_quests":
            open_court("quests")
        "court_events":
            open_court("events")


func _refresh_audio_ui() -> void:
    if audio_title == null:
        return
    audio_title.text = t("shell.audio_title")
    var m_on: bool = audio_director != null and audio_director.music_enabled
    var s_on: bool = audio_director != null and audio_director.sound_enabled
    music_button.text = t("shell.music_on") if m_on else t("shell.music_off")
    sound_button.text = t("shell.sound_on") if s_on else t("shell.sound_off")
    var mstate := t("shell.audio_off")
    if m_on and audio_director != null:
        var tr_key := str(audio_director.playing_track)
        if tr_key == "":
            tr_key = str(audio_director.scene)
        if tr_key == "":
            tr_key = "menu"
        mstate = t("shell.audio_on") + " · " + t("audio.track." + tr_key)
    audio_state.text = t("shell.audio_state") % [mstate, (t("shell.audio_on") if s_on else t("shell.audio_off"))]


func _toggle_language() -> void:
    set_locale("en" if locale_code == "fa" else "fa")


func set_quality(tier: String) -> void:
    if tier in ["weak", "balanced", "ultra"]:
        quality_tier = tier
        _paint_buttons()
        if shell_plate != null:
            shell_plate.setup(tier)
        if city_view != null:
            city_view.set_quality_tier(tier)
        if map_view != null:
            map_view.set_quality_tier(tier)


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

func _build_court_overlay() -> void:
    court_overlay = Control.new()
    court_overlay.name = "CourtOverlay"
    court_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    court_overlay.visible = false
    court_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(court_overlay)
    var solid := ColorRect.new()
    solid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    solid.color = Color(0.022, 0.04, 0.065, 0.965)
    solid.mouse_filter = Control.MOUSE_FILTER_IGNORE
    court_overlay.add_child(solid)
    var cbg := ColorRect.new()
    cbg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    cbg.color = Color.WHITE
    cbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    court_bg_shader = ShaderMaterial.new()
    court_bg_shader.shader = load("res://assets/theme/royal_living.gdshader")
    court_bg_shader.set_shader_parameter("quality", 0)
    court_bg_shader.set_shader_parameter("intensity", 0.9)
    cbg.material = court_bg_shader
    court_overlay.add_child(cbg)
    var top_margin := MarginContainer.new()
    top_margin.anchor_right = 1.0
    top_margin.offset_bottom = 86
    top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top_margin.add_theme_constant_override("margin_left", 24)
    top_margin.add_theme_constant_override("margin_right", 24)
    top_margin.add_theme_constant_override("margin_top", 12)
    court_overlay.add_child(top_margin)
    var top_row := HBoxContainer.new()
    top_row.add_theme_constant_override("separation", 12)
    top_margin.add_child(top_row)
    var title_panel := PanelContainer.new()
    title_panel.add_theme_stylebox_override("panel", _map_title_style())
    top_row.add_child(title_panel)
    var tcol := VBoxContainer.new()
    tcol.add_theme_constant_override("separation", 0)
    title_panel.add_child(tcol)
    court_title = Label.new()
    court_title.add_theme_color_override("font_color", _color("gold_400"))
    court_title.add_theme_font_size_override("font_size", 23)
    tcol.add_child(court_title)
    court_subtitle = Label.new()
    court_subtitle.add_theme_color_override("font_color", _color("text_muted"))
    court_subtitle.add_theme_font_size_override("font_size", 12)
    tcol.add_child(court_subtitle)
    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_row.add_child(spacer)
    var cp := PanelContainer.new()
    cp.add_theme_stylebox_override("panel", _map_title_style())
    top_row.add_child(cp)
    court_close_button = Button.new()
    court_close_button.custom_minimum_size = Vector2(72, 40)
    court_close_button.focus_mode = Control.FOCUS_NONE
    court_close_button.pressed.connect(close_court)
    cp.add_child(court_close_button)

    var body_margin := MarginContainer.new()
    body_margin.anchor_right = 1.0
    body_margin.anchor_bottom = 1.0
    body_margin.offset_top = 92
    body_margin.offset_bottom = -16
    body_margin.add_theme_constant_override("margin_left", 24)
    body_margin.add_theme_constant_override("margin_right", 24)
    court_overlay.add_child(body_margin)
    var body := VBoxContainer.new()
    body.add_theme_constant_override("separation", 8)
    body_margin.add_child(body)
    var tabs := HBoxContainer.new()
    tabs.add_theme_constant_override("separation", 8)
    body.add_child(tabs)
    for tab in ["quests", "events", "rankings", "reports", "notifications", "vip", "trade"]:
        var b := Button.new()
        b.custom_minimum_size = Vector2(150, 38)
        b.focus_mode = Control.FOCUS_NONE
        b.pressed.connect(_on_court_tab.bind(tab))
        tabs.add_child(b)
        court_tabs[tab] = b
    var panel := PanelContainer.new()
    panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    panel.add_theme_stylebox_override("panel", _map_hud_style())
    body.add_child(panel)
    var pcol := VBoxContainer.new()
    pcol.add_theme_constant_override("separation", 6)
    panel.add_child(pcol)
    court_scroll = ScrollContainer.new()
    court_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    court_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    pcol.add_child(court_scroll)
    court_content = VBoxContainer.new()
    court_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    court_content.add_theme_constant_override("separation", 8)
    court_scroll.add_child(court_content)
    court_status_label = Label.new()
    court_status_label.add_theme_color_override("font_color", _color("gold_500"))
    court_status_label.add_theme_font_size_override("font_size", 12)
    pcol.add_child(court_status_label)
    _wire_button_motion(court_overlay)


func _set_court_status(text: String, is_error: bool = false) -> void:
    if court_status_label == null:
        return
    court_status_is_error = is_error
    court_status_label.text = text
    court_status_label.add_theme_color_override("font_color", _color("crimson_500") if is_error else _color("gold_500"))


func _on_court_tab(tab: String) -> void:
    court_tab = tab
    _refresh_court_ui()


func _apply_court_copy() -> void:
    if court_overlay == null:
        return
    if court_button != null:
        court_button.text = t("nav.court")
    court_title.text = t("court.title")
    court_subtitle.text = t("court.subtitle")
    court_close_button.text = t("court.close")
    for tab in court_tabs.keys():
        court_tabs[tab].text = t("court.tab." + str(tab))
    _apply_direction(court_overlay)
    _paint_court_tabs()
    if court_overlay.visible:
        _refresh_court_ui()


func _paint_court_tabs() -> void:
    for tab in court_tabs.keys():
        var b: Button = court_tabs[tab]
        if b != null:
            _paint_chip(b, str(tab) == court_tab)


func open_court(tab: String = "quests", duration: float = 0.2) -> void:
    if court_overlay == null:
        return
    court_tab = tab
    _apply_court_copy()
    court_overlay.visible = true
    _set_court_status("")
    _refresh_court_ui()
    court_overlay.modulate.a = 0.0
    if duration <= 0.0 or not is_inside_tree():
        court_overlay.modulate.a = 1.0
    else:
        var tw := create_tween()
        tw.tween_property(court_overlay, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func close_court() -> void:
    if court_overlay != null:
        court_overlay.visible = false


func _court_add_row(parts: Array, with_button: bool = false, btn_text: String = "", btn_disabled: bool = false, cb: Callable = Callable()) -> void:
    var row_panel := PanelContainer.new()
    row_panel.add_theme_stylebox_override("panel", _small_panel_style(_color("gold_700")))
    court_content.add_child(row_panel)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    row_panel.add_child(row)
    var lbl := Label.new()
    lbl.text = "  •  ".join(parts)
    lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    lbl.add_theme_color_override("font_color", _color("parchment_200"))
    lbl.add_theme_font_size_override("font_size", 13)
    row.add_child(lbl)
    if with_button:
        var b := Button.new()
        b.text = btn_text
        b.custom_minimum_size = Vector2(150, 34)
        b.focus_mode = Control.FOCUS_NONE
        b.disabled = btn_disabled
        if cb.is_valid():
            b.pressed.connect(cb)
        row.add_child(b)


func _refresh_court_ui() -> void:
    if court_content == null:
        return
    _paint_court_tabs()
    _clear_container(court_content)
    var live := sim_data is Dictionary and not sim_data.is_empty()
    match court_tab:
        "quests":
            var quests: Array = sim_data.get("quests", []) if live else []
            if quests.is_empty():
                _court_add_row([t("court.empty")])
                return
            for q in quests:
                if not q is Dictionary:
                    continue
                var id := int(q.get("id", 0))
                var done := bool(q.get("completed", false))
                var claimed := bool(q.get("claimed", false))
                var state_txt := t("court.claimed") if claimed else (t("court.complete") if done else t("court.in_progress"))
                var parts := [
                    t(str(q.get("title_key", ""))),
                    t(str(q.get("desc_key", ""))),
                    "%s/%s" % [_fmt_int(int(q.get("progress", 0))), _fmt_int(int(q.get("target", 1)))],
                    state_txt,
                    "%s %s" % [t("court.reward"), _fmt_int(int(q.get("reward_gold", 0)))]
                ]
                var cb := _on_court_claim_quest.bind(id)
                _court_add_row(parts, not claimed, t("court.claim"), not done or claimed, cb)
        "events":
            var events: Array = sim_data.get("events", []) if live else []
            if events.is_empty():
                _court_add_row([t("court.empty")])
                return
            for ev in events:
                if not ev is Dictionary:
                    continue
                var id := int(ev.get("id", 0))
                var kind := str(ev.get("kind", ""))
                var active := bool(ev.get("active", false))
                var completed := bool(ev.get("completed", false))
                var claimed := bool(ev.get("claimed", false))
                var st := t("court.events.active") if active else (t("court.events.completed") if completed else t("court.events.upcoming"))
                var boost_key := "court.events.boost_gather"
                if kind == "muster":
                    boost_key = "court.events.boost_train"
                elif kind == "royal_fair":
                    boost_key = "court.events.boost_loot"
                var parts := [
                    t("event.%s.name" % kind),
                    t("event.%s.desc" % kind),
                    t(boost_key),
                    st,
                    "%s %s" % [t("court.reward"), _fmt_int(int(ev.get("reward_gold", 0)))]
                ]
                var cb := _on_court_claim_event.bind(id)
                _court_add_row(parts, completed and not claimed, t("court.claim"), not completed or claimed, cb)
        "rankings":
            var gov: Array = sim_data.get("governor_rankings", []) if live else []
            _court_add_row([t("court.rank.governors") + ":", t("court.rank.rank"), t("court.rank.name"), t("court.rank.alliance"), t("court.rank.power")])
            for row in gov:
                if not row is Dictionary:
                    continue
                var nm := _loc_text(str(row.get("name", "")))
                _court_add_row([_fmt_int(int(row.get("rank", 0))), nm, "[" + str(row.get("alliance_tag", "")) + "]", _fmt_int(int(row.get("power", 0)))])
            var ally_rows: Array = sim_data.get("alliance_rankings", []) if live else []
            _court_add_row([t("court.rank.alliances") + ":", t("court.rank.rank"), t("court.rank.name"), t("court.rank.members"), t("court.rank.power")])
            for row in ally_rows:
                if not row is Dictionary:
                    continue
                var an := str(row.get("name", ""))
                if an.begins_with("alliance."):
                    an = t(an)
                _court_add_row([_fmt_int(int(row.get("rank", 0))), "%s [%s]" % [an, str(row.get("tag", ""))], _fmt_int(int(row.get("member_count", 0))), _fmt_int(int(row.get("power", 0)))])
        "reports":
            var reports: Array = sim_data.get("battle_reports", []) if live else []
            if reports.is_empty():
                _court_add_row([t("court.empty")])
                return
            for idx in range(reports.size() - 1, -1, -1):
                var r: Dictionary = reports[idx]
                if not r is Dictionary:
                    continue
                var win := bool(r.get("victory", false))
                _court_add_row([
                    t("court.report.victory") if win else t("court.report.defeat"),
                    "%s %s %s" % [t("court.report.rounds"), _fmt_int(int(r.get("rounds", 0))), ""],
                    "%s %s/%s" % [t("court.report.losses"), _fmt_int(int(r.get("attacker_losses", 0))), _fmt_int(int(r.get("defender_losses", 0)))],
                    "%s %s %s + %s %s" % [t("court.report.loot"), _fmt_int(int(r.get("loot_food", 0))), t("sim.resource_food"), _fmt_int(int(r.get("loot_gold", 0))), t("sim.resource_gold")]
                ])
        "notifications":
            var notes: Array = sim_data.get("notifications", []) if live else []
            if notes.is_empty():
                _court_add_row([t("court.empty")])
                return
            for n in notes:
                if not n is Dictionary:
                    continue
                var key := str(n.get("text_key", ""))
                var txt := t(key)
                if txt.contains("%s"):
                    txt = txt % _fmt_int(int(n.get("arg", 0)))
                _court_add_row(["%s  •  %s" % [txt, t(str(n.get("kind", "")))]])
        "trade":
            # Pass 10: Royal Market — real server-authoritative resource
            # exchange (fee, VIP discount, quota window) with sell/buy orders.
            var trade: Dictionary = sim_data.get("trade", {}) if live else {}
            if trade.is_empty():
                _court_add_row([t("court.empty")])
                return
            var worth: Array = trade.get("worth", [1, 1, 2, 4])
            var fee := int(trade.get("fee_pct", 15))
            var used := int(trade.get("trades_used", 0))
            var cap := int(trade.get("trades_cap", 12))
            _court_add_row([
                "%s %s/%s" % [t("court.trade.quota"), _fmt_int(used), _fmt_int(cap)],
                "%s %s%%" % [t("court.trade.fee"), _fmt_int(fee)],
                "%s %s" % [t("court.trade.window"), _fmt_int(int(trade.get("window_remaining_ticks", 0)))]
            ])
            var res_keys := ["food", "wood", "stone"]
            var gold_worth := maxi(1, int(worth[3]))
            for idx in 3:
                var rk: String = res_keys[idx]
                var rw := maxi(1, int(worth[idx]))
                var sell_amt := 200
                var sell_got := sell_amt * rw * (100 - fee) / (gold_worth * 100)
                var buy_amt := 200
                var buy_cost := int(ceil(float(buy_amt * rw * 100) / float(maxi(1, (100 - fee) * gold_worth))))
                var can := used < cap and sell_got > 0
                var rname := t("sim.resource_" + rk)
                _court_add_row([
                    "%s %s %s" % [t("court.trade.sell"), _fmt_int(sell_amt), rname],
                    "+%s %s" % [_fmt_int(sell_got), t("sim.resource_gold")]
                ], can, t("court.trade.sell_btn"), not can, _on_court_trade.bind(rk, "gold", sell_amt))
                _court_add_row([
                    "%s %s %s" % [t("court.trade.buy"), _fmt_int(buy_amt), rname],
                    "-%s %s" % [_fmt_int(buy_cost), t("sim.resource_gold")]
                ], can, t("court.trade.buy_btn"), not can, _on_court_trade.bind("gold", rk, buy_amt))
        "vip":
            var vip: Dictionary = sim_data.get("vip", {}) if live else {}
            if vip.is_empty():
                _court_add_row([t("court.empty")])
                return
            _court_add_row([
                "%s %s" % [t("court.vip.level"), _fmt_int(int(vip.get("level", 0)))],
                "%s %s" % [t("court.vip.points"), _fmt_int(int(vip.get("points", 0)))],
                "%s %s" % [t("court.vip.next"), _fmt_int(int(vip.get("next_threshold", 0)))]
            ])
            for pk in ["priv_prod", "priv_build", "priv_march", "priv_gather"]:
                _court_add_row([t("court.vip." + pk), t("court.vip." + pk)])
            _court_add_row(["+" + _fmt_int(int(vip.get("production_bonus_pct", 0))) + "% " + t("court.vip.priv_prod").split(" ")[0], "+" + _fmt_int(int(vip.get("build_speed_pct", 0))) + "%", "+" + _fmt_int(int(vip.get("march_speed_pct", 0))) + "%", "+" + _fmt_int(int(vip.get("gather_bonus_pct", 0))) + "%"])


func _on_court_trade(give: String, want: String, amount: int) -> void:
    var resp: Dictionary = await _send_intent_generic({
        "type": "trade_resource", "give": give, "want": want, "amount": amount
    })
    if bool(resp.get("ok", false)):
        _set_court_status(t("court.trade.done"), false)
    else:
        _set_court_status(_resp_error_text(resp), true)


func _on_court_claim_quest(id: int) -> void:
    var resp: Dictionary = await _send_intent_generic({"type": "claim_quest", "quest": id})
    if bool(resp.get("ok", false)):
        _set_court_status(t("notify.quest_claimed"), false)
    else:
        _set_court_status(_resp_error_text(resp), true)


func _on_court_claim_event(id: int) -> void:
    var resp: Dictionary = await _send_intent_generic({"type": "claim_event", "event": id})
    if bool(resp.get("ok", false)):
        _set_court_status(t("notify.event_claimed"), false)
    else:
        _set_court_status(_resp_error_text(resp), true)
