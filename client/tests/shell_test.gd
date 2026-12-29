extends SceneTree
## Headless shell verification: fa RTL / en copy, settings overlay and creator
## corner, language/quality switching. Run with:
##   godot --headless --path client -s res://tests/shell_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
    if not condition:
        failures.append(message)
        printerr("FAIL: " + message)


func _initialize() -> void:
    var scene: PackedScene = load("res://scenes/main_menu.tscn")
    check(scene != null, "main menu scene loads")
    var menu := scene.instantiate()
    root.add_child(menu)
    await process_frame
    await process_frame

    # Persian default, RTL, real title and font shaping direction
    check(menu.locale_code == "fa", "default locale is fa")
    check(menu.title_label.text == "تخت و شمشیر", "fa title copy")
    check(menu.title_label.text_direction == Control.TEXT_DIRECTION_RTL, "fa title is RTL")
    check(menu.layout_direction == Control.LAYOUT_DIRECTION_RTL, "fa root layout is RTL")
    check(menu.title_label.get_theme_font("font") != null, "fa display font loaded")
    check(menu.footer_note.text.find("سرور اختیار") >= 0, "fa footer copy")
    check(not menu.settings_overlay.visible, "settings overlay starts closed")

    # Settings overlay: language, quality, about, creator corner
    menu.open_settings(0.0)
    check(menu.settings_overlay.visible, "settings overlay opens")
    check(menu.settings_overlay.layout_direction == Control.LAYOUT_DIRECTION_RTL, "settings overlay is RTL in fa")
    check(menu.creator_text.text.find("امین") >= 0, "fa creator corner mentions Amin discreetly")
    check(menu.about_body.text.length() > 40, "fa about copy present")
    check(menu.quality_buttons.size() == 3, "three quality tiers present")
    menu.set_quality("balanced")
    check(menu.quality_tier == "balanced", "quality tier switches")

    # Switch to English
    menu.set_locale("en", 0.0)
    check(menu.locale_code == "en", "locale switches to en")
    check(menu.title_label.text == "Throne and Sword", "en title copy")
    check(menu.title_label.text_direction == Control.TEXT_DIRECTION_LTR, "en title is LTR")
    check(menu.layout_direction == Control.LAYOUT_DIRECTION_LTR, "en root layout is LTR")
    check(menu.creator_text.text.find("Amin") >= 0, "en creator corner mentions Amin discreetly")
    check(menu.footer_note.text.find("authoritative server") >= 0, "en footer copy")
    check(menu.enter_button.text == "Open the Kingdom Gate", "en enter button copy")

    # Enter button opens the real server gate overlay (stage 02)
    menu._on_enter_pressed()
    check(menu.enter_note.modulate.a > 0.9, "enter note becomes visible")
    check(menu.gate_overlay.visible, "kingdom gate overlay opens")
    check(menu.gate_title.text == "Kingdom Gate", "en gate title on enter")
    check(menu.gate_title.text_direction == Control.TEXT_DIRECTION_LTR, "en gate LTR")
    check(menu.gate_register_button.text == "Create commander", "en register copy")
    menu.close_gate()
    check(not menu.gate_overlay.visible, "kingdom gate closes")

    # Every localization key in fa must exist in en and vice versa
    var fa_text := FileAccess.get_file_as_string("res://data/locales/fa.json")
    var en_text := FileAccess.get_file_as_string("res://data/locales/en.json")
    var fa: Dictionary = JSON.parse_string(fa_text)
    var en: Dictionary = JSON.parse_string(en_text)
    check(fa.size() == en.size() and fa.size() >= 25, "fa/en locale key parity")
    for key in fa.keys():
        check(en.has(key), "en has key: " + str(key))
        check(str(fa[key]).strip_edges() != "", "fa copy not empty: " + str(key))
        check(str(en[key]).strip_edges() != "", "en copy not empty: " + str(key))

    menu.close_settings()
    check(not menu.settings_overlay.visible, "settings overlay closes")

    # Stage 01: deterministic Rust snapshot rendered in the Kingdom Chronicle
    menu.set_locale("fa", 0.0)
    menu.open_chronicle(0.0)
    check(menu.sim_overlay.visible, "chronicle overlay opens")
    check(int(menu.sim_data.get("tick", -1)) == 40, "sim demo snapshot tick is 40")
    check(menu.sim_resource_amount["food"].text == "۱۳۲۰", "fa food amount localized")
    check(menu.sim_building_name["keep"].text == "کاخ شاهی", "fa keep name")
    check(menu.sim_building_bar["keep"].visible, "keep upgrade progress visible")
    check(not menu.sim_building_bar["farm"].visible, "queued farm upgrade not started yet")
    check(menu.sim_marches_box.get_child_count() == 2, "two marches rendered")
    check(menu.sim_garrison_label.text.find("پیاده") >= 0, "fa garrison copy")
    check(menu.sim_title.text_direction == Control.TEXT_DIRECTION_RTL, "fa chronicle RTL")
    menu.set_locale("en", 0.0)
    check(menu.sim_title.text == "Kingdom Chronicle", "en chronicle title")
    check(menu.sim_resource_amount["food"].text == "1320", "en food amount")
    check(menu.sim_building_name["keep"].text == "Royal Keep", "en keep name")
    check(menu.sim_title.text_direction == Control.TEXT_DIRECTION_LTR, "en chronicle LTR")
    check(menu.sim_marches_box.get_child_count() == 2, "en marches rendered")
    menu.close_chronicle()
    check(not menu.sim_overlay.visible, "chronicle overlay closes")

    # Stage 02 gate copy in English + motion layers exist
    menu.open_gate(0.0)
    check(menu.gate_title.text == "Kingdom Gate", "en gate title")
    check(menu.gate_title.text_direction == Control.TEXT_DIRECTION_LTR, "en gate LTR")
    check(menu.gate_login_button.text == "Enter the kingdom", "en login copy")
    check(menu.gate_order_button.text == "Send farm upgrade order", "en order copy")
    check(menu.living_layer != null and menu.living_layer.material != null, "living backdrop shader active")
    check(menu.banner_left != null and menu.torch_left != null and menu.caravan_a != null, "motion sprites present")
    menu.close_gate()

    # Stage 03: isometric world map from the Rust server snapshot
    menu.set_locale("fa", 0.0)
    menu.open_map(0.0)
    await process_frame
    await process_frame
    check(menu.map_overlay.visible, "map overlay opens")
    check(menu.map_title.text == "نقشهٔ پادشاهی", "fa map title")
    check(menu.map_title.text_direction == Control.TEXT_DIRECTION_RTL, "fa map RTL")
    check(menu.map_button.text == "نقشه", "fa map top button")
    check(int(menu.map_data.get("width", 0)) == 40 and int(menu.map_data.get("height", 0)) == 40, "map snapshot dimensions")
    check(menu.map_data.get("terrain", []).size() == 1600, "map terrain grid loaded")
    check(menu.map_view.draw_order.size() == 1600, "map draw order precomputed")
    check(menu.map_view.features.size() >= 10, "map features loaded")
    var city_info: Dictionary = menu.map_view.get_tile_info(Vector2i(20, 20))
    check(city_info.has("feature") and str(city_info["feature"].get("kind", "")) == "royal_city", "royal city on map center tile")
    var terrain_seen: Dictionary = {}
    for t in menu.map_data.get("terrain", []):
        terrain_seen[int(t)] = true
    check(terrain_seen.size() >= 6, "map has multiple terrain kinds")
    var zm_before: float = menu.map_view.zoom
    menu.map_view.zoom_by(1.3)
    check(menu.map_view.zoom > zm_before, "map zoom in works")
    menu.map_view.zoom_by(0.01)
    check(absf(menu.map_view.zoom - 0.55) < 0.001, "map zoom clamps to far LOD minimum")
    menu.map_view.focus_on_city()
    check(absf(menu.map_view.zoom - 0.55) < 0.02, "zoom persists after centering")
    menu.map_view.zoom = 1.0
    menu.map_view.queue_redraw()
    menu.close_map()
    check(not menu.map_overlay.visible, "map overlay closes")
    menu.set_locale("en", 0.0)
    menu.open_map(0.0)
    await process_frame
    check(menu.map_title.text == "Kingdom Map", "en map title")
    check(menu.map_title.text_direction == Control.TEXT_DIRECTION_LTR, "en map LTR")
    check(menu.map_button.text == "Map", "en map top button")
    if menu.map_view._3d_ready and menu.map_view.stage3d != null:
        var map_stats: Dictionary = menu.map_view.stage3d.count_stats()
        check(menu.map_view.stage3d.get_texture() != null, "map 3D stage renders to texture")
        check(int(map_stats.get("triangles", 0)) > 1000, "map 3D terrain/cities have geometry")
        check(menu.map_view.stage3d.units != null, "map 3D living units active")
    else:
        check(menu.map_view.last_visible_tiles > 0, "map drew visible tiles")
        check(menu.map_view.last_chunks_visible > 0, "map chunk culling tracked")
    check(menu.map_view.last_lod == 0, "map full LOD at 100%")
    menu.close_map()

    # Stage 04: living royal city from authoritative server snapshot
    menu.set_locale("fa", 0.0)
    menu.open_city(0.0)
    await process_frame
    await process_frame
    check(menu.city_overlay.visible, "city overlay opens")
    check(menu.city_title.text == "شهر شاهی", "fa city title")
    check(menu.city_title.text_direction == Control.TEXT_DIRECTION_RTL, "fa city RTL")
    check(menu.city_button.text == "شهر", "fa city top button")
    check(menu.city_view.building_states.size() == 6, "six authoritative buildings loaded")
    check(menu.city_view.building_objects.size() == 6, "six city buildings placed")
    if menu.city_view._khiyar_mode:
        check(menu.city_view.objects.size() >= 16, "city structures and walls placed (Khiyar royal city set)")
        check(menu.city_view.objects.filter(func(o): return str(o.get("source", "")) == "khiyar").size() == menu.city_view.objects.size(), "every city object uses the Khiyar pack")
    else:
        check(menu.city_view.objects.size() >= 25, "city structures and walls placed")
    check(menu.city_res_amount["food"].text == "۱۳۲۰", "fa city food from Rust snapshot")
    check(menu.city_sel_name.text == "کاخ شاهی", "fa keep selected by default")
    check(menu.city_sel_bar.visible, "fa keep upgrade progress bar visible")
    check(menu.city_upgrade_button.disabled, "fa upgrading keep disables upgrade button")
    check(menu.city_view._pick_building(menu.city_view.tile_to_screen(Vector2(6.0, 5.0))) == "keep", "city click hit-test finds keep")
    menu.city_view.selected_kind = "barracks"
    menu._on_city_building_selected("barracks")
    check(menu.city_sel_name.text == "سربازخانه", "fa barracks selection updates panel")
    check(not menu.city_sel_bar.visible, "idle barracks hides progress bar")
    check(not menu.city_upgrade_button.disabled, "idle barracks enables upgrade button")
    check(menu.city_cost_label.text.find("هزینه") >= 0, "fa upgrade cost shown")
    check(menu.city_view.last_ground_draws > 0, "city ground tiles drawn")
    if menu.city_view._3d_ready and menu.city_view.stage3d != null:
        var city_stats: Dictionary = menu.city_view.stage3d.count_stats()
        check(menu.city_view.stage3d.get_texture() != null, "city 3D stage renders to texture")
        check(int(city_stats.get("triangles", 0)) > 1000, "city 3D buildings/walls have geometry")
        check(menu.city_view.stage3d.units != null, "city 3D living units active")
    else:
        check(menu.city_view.last_sprite_draws > 10, "city sprites drawn")
    menu.close_city()

    menu.set_locale("en", 0.0)
    menu.open_city(0.0)
    await process_frame
    check(menu.city_title.text == "Royal City", "en city title")
    check(menu.city_title.text_direction == Control.TEXT_DIRECTION_LTR, "en city LTR")
    check(menu.city_button.text == "City", "en city top button")
    check(menu.city_res_amount["food"].text == "1320", "en city food from Rust snapshot")
    check(menu.city_sel_name.text == "Barracks", "en selected building name")
    check(menu.city_hint.text.find("Click a building") >= 0, "en city hint")
    check(menu.city_cost_label.text.find("Cost") >= 0, "en upgrade cost shown")
    menu.close_city()

    # Stage 06: royal commanders (stars, skills, talents) from authoritative snapshot
    menu.set_locale("fa", 0.0)
    menu.open_commanders(0.0)
    await process_frame
    check(menu.commanders_overlay.visible, "commanders overlay opens")
    check(menu.cmd_title.text == "فرماندهان پادشاهی", "fa commanders title")
    check(menu.cmd_title.text_direction == Control.TEXT_DIRECTION_RTL, "fa commanders RTL")
    check(menu.commanders_button.text == "فرماندهان", "fa commanders top button")
    check(menu.cmd_data.size() == 8, "eight commanders from Rust snapshot")
    check(menu.cmd_name_label.text == "اردشیر", "fa ardeshir selected by default")
    check(menu.cmd_star_row != null and menu.cmd_star_row.total == 5 and menu.cmd_star_row.tex != null and menu.cmd_star_row.stars >= 1, "five star slots rendered")
    check(menu.cmd_skills_box.get_child_count() == 4, "four skills rendered")
    check(menu.cmd_talents_grid.get_child_count() == 4, "four talents rendered")
    check(menu.cmd_stat_shown.get("attack", 0) > 0, "commander stats populated")
    menu._select_commander("farrokh")
    await process_frame
    check(menu.cmd_name_label.text == "فرخ", "fa selecting farrokh updates hero")
    check(menu.cmd_xp_bar.value >= 0.0 and menu.cmd_xp_bar.value <= 1.0, "xp bar in bounds")
    menu._select_commander("ardeshir")
    menu.close_commanders()
    check(not menu.commanders_overlay.visible, "commanders overlay closes")

    menu.set_locale("en", 0.0)
    menu.open_commanders(0.0)
    await process_frame
    check(menu.cmd_title.text == "Royal Commanders", "en commanders title")
    check(menu.cmd_title.text_direction == Control.TEXT_DIRECTION_LTR, "en commanders LTR")
    check(menu.commanders_button.text == "Commanders", "en commanders top button")
    check(menu.cmd_name_label.text == "Ardeshir", "en selected commander name")
    check(menu.cmd_points_label.text.find("Talent points") >= 0, "en talent points label")
    menu.close_commanders()

    # Stage 08: alliance & chat from authoritative snapshot
    menu.set_locale("fa", 0.0)
    menu.open_alliance(0.0)
    await process_frame
    await process_frame
    check(menu.alliance_overlay.visible, "alliance overlay opens")
    check(menu.ally_title.text == "اتحاد و چت پادشاهی", "fa alliance title")
    check(menu.ally_title.text_direction == Control.TEXT_DIRECTION_RTL, "fa alliance RTL")
    check(menu.alliance_button.text == "اتحاد و چت", "fa alliance top button")
    check(menu.ally_join_button.text.find("سپر آفتاب") >= 0, "fa seeded alliance join label")
    check(menu.ally_messages_box.get_child_count() >= 3, "fa seeded kingdom messages rendered")
    check(menu.ally_messages_box.get_child_count() > 0 and menu.ally_name_label.text.find("اتحاد") >= 0, "fa no-alliance state honest")
    menu._on_ally_tab("alliance")
    await process_frame
    check(menu.ally_messages_box.get_child_count() == 1, "fa alliance chat gated when not member")
    menu._on_ally_tab("kingdom")
    menu.close_alliance()
    check(not menu.alliance_overlay.visible, "alliance overlay closes")
    menu.set_locale("en", 0.0)
    menu.open_alliance(0.0)
    await process_frame
    check(menu.ally_title.text == "Alliance & Kingdom Chat", "en alliance title")
    check(menu.ally_title.text_direction == Control.TEXT_DIRECTION_LTR, "en alliance LTR")
    check(menu.alliance_button.text == "Alliance & Chat", "en alliance top button")
    check(menu.ally_join_button.text.find("Sun Shield") >= 0, "en seeded alliance join label")
    check(menu.ally_messages_box.get_child_count() >= 3, "en seeded kingdom messages rendered")
    menu.close_alliance()

    # Parity systems from authoritative snapshot: court, equipment, guild mgmt, map nodes
    check((menu.sim_data.get("quests", []) as Array).size() == 7, "seven authoritative quests")
    check((menu.sim_data.get("events", []) as Array).size() == 3, "three timed world events")
    check((menu.sim_data.get("resource_nodes", []) as Array).size() == 8, "eight gather resource nodes")
    check((menu.sim_data.get("governor_rankings", []) as Array).size() >= 2, "governor rankings populated")
    check((menu.sim_data.get("alliance_rankings", []) as Array).size() >= 1, "alliance rankings populated")
    check(menu.sim_data.get("vip", {}).has("level"), "vip view present")
    check((menu.sim_data.get("build_queue", []) as Array).size() == 1, "build queue from Rust snapshot")
    menu.set_locale("fa", 0.0)
    menu.open_court("quests", 0.0)
    await process_frame
    check(menu.court_overlay.visible, "fa court overlay opens")
    check(menu.court_button.text == "دیوان پادشاهی", "fa court button")
    check(menu.court_tabs.size() == 7, "seven court tabs")
    check(menu.court_content.get_child_count() == 7, "seven quest rows rendered")
    menu._on_court_tab("rankings")
    await process_frame
    check(menu.court_content.get_child_count() >= 3, "rankings rows rendered")
    menu._on_court_tab("events")
    await process_frame
    check(menu.court_content.get_child_count() == 3, "event rows rendered")
    menu._on_court_tab("vip")
    await process_frame
    check(menu.court_content.get_child_count() >= 4, "vip privileges rendered")
    menu._on_court_tab("trade")
    await process_frame
    check(menu.court_content.get_child_count() >= 1, "trade rows rendered")
    menu.close_court()
    check(not menu.court_overlay.visible, "court closes")
    menu.open_court("quests", 0.0)
    menu.set_locale("en", 0.0)
    await process_frame
    check(menu.court_title.text == "Royal Court", "en court title")
    check(menu.court_title.text_direction == Control.TEXT_DIRECTION_LTR, "en court LTR")
    menu.close_court()
    check(menu.cmd_equip_labels.size() == 3, "three commander equipment slots")
    check(menu.ally_tech_labels.size() == 4, "four alliance technologies")
    check(menu.ally_flag_button != null and menu.city_train_buttons.size() == 4, "training and alliance flag controls wired")

    # Audio director: original synthesised music + sfx wired to the scene
    var ad = menu.audio_director
    check(ad != null, "audio director created")
    if ad != null:
        for tr in ["menu", "city", "map", "battle"]:
            check(ad.TRACK_FILES.has(tr), "track %s mapped" % tr)
            check(ResourceLoader.exists("res://assets/audio/" + str(ad.TRACK_FILES[tr])), "track file %s exists" % tr)
        for sk in ad.SFX_FILES.keys():
            check(ResourceLoader.exists("res://assets/audio/" + str(ad.SFX_FILES[sk])), "sfx %s exists" % str(sk))
        for sg in ad.STINGER_FILES.keys():
            check(ResourceLoader.exists("res://assets/audio/" + str(ad.STINGER_FILES[sg])), "stinger %s exists" % str(sg))
        ad.set_scene("city", true)
        check(ad.playing_track == "city", "scene music switches to city")
        var w = ad._load_stream("music_city.wav", true)
        check(w is AudioStreamWAV, "city music stream loads")
        if w is AudioStreamWAV:
            check(w.loop_mode == AudioStreamWAV.LOOP_FORWARD, "city loop wraps forward")
            check(w.loop_begin == 0 and w.loop_end == int(round(w.get_length() * w.mix_rate)), "loop covers the full track")
        check(ad.music_state_text().find("oud") >= 0, "music state text names current track")
        var sfx_before: int = ad.sfx_played
        ad.sfx("click")
        check(ad.sfx_played == sfx_before + 1, "sfx call counted")
        ad.set_music_enabled(false)
        check(ad.music_state_text() == "off", "music toggle state text off")
        ad.set_music_enabled(true)

    menu.queue_free()
    await process_frame
    if failures.is_empty():
        print("SHELL_TEST_PASS")
        quit(0)
    else:
        printerr("SHELL_TEST_FAIL %d" % failures.size())
        quit(1)
