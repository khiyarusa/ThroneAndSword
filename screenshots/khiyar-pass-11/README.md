# Khiyar Pass 11 — liveliness pack, original music, city attack, alliance territory law

Real running Godot 4.8 client, 1280x720, weak preset, software llvmpipe. Every image is
rendered by the client from the Khiyar graphics pack (`assets/khiyar/`, 342 files incl.
`MANIFEST.md` and `MUSIC-DIRECTION.md`, copied as-is). No stage 10+ work and no replacement
art painted by the agent: missing assets stay listed under **KHIYAR ASSET REQUESTS** in
`PROGRESS.md`.

## Khiyar pass 11 pack integrated (AGENT-SIGNAL v12, commit `d686165`)

New delivered pieces wired this pass (all as-is, no repaint):

- `menu_alive`: `menu_button_glow`, `notification_badge`, `reward_chest`, `wheel_fortune`,
  `event_banner`, `mail_icon`, `alliance_icon`, `world_map_icon`
- `city_alive`: `fountain_spray`, `windmill_turning`, `forge_smoke`, `city_flags_wind`,
  `market_crowd_lights`, `clock_tower`, `city_gate_open`, `street_lamps_lit`
- `map_alive`: `alliance_border_red`, `alliance_border_blue`, `cloud_moving`, `birds_flying`,
  `river_boat_waves`, `mountain_mist`, `forest_dense`, `volcano_distant`
- `music_celebration`: `war_drum`, `command_trumpet`, `court_lute`, `fireworks_gold`,
  `coin_rain`, `victory_light_ring`, `crown_glowing`, `music_note_gold`

## What changed in this pass (AGENT-SIGNAL v12, Pass 11)

1. **Alive shell / menu** (`main_menu.gd`): `menu_button_glow` sits behind the "Open the Kingdom
   Gate" button and breathes (scale + alpha sine 2.3); the royal bar gains a 5-icon quick row
   (`mail_icon` with a pulsing `notification_badge` on its corner, `alliance_icon`,
   `world_map_icon`, `reward_chest`, `wheel_fortune`) with per-icon shimmer, `crown_glowing`
   beside the player name and `music_note_gold` bobbing at the end of the row; `event_banner`
   hangs under the missions card and shows the active world event name.
2. **City life** (`city_view.gd`): main gate is the delivered `city_gate_open`; inside the wall
   `clock_tower`, `fountain_spray`, `windmill_turning`, `forge_smoke`, `city_flags_wind`,
   `market_crowd_lights` and two `street_lamps_lit` are added to `life_list` with a per-kind
   animation branch in `_draw_khiyar_obj` (windmill/flags sway about the base, forge and
   water/lantern flicker).
3. **Living map** (`world_map_view.gd`): `_draw_khiyar_map_alive` adds two drifting
   `cloud_moving` layers, up to 16 `forest_dense` groves on forest tiles, 14 `mountain_mist`
   veils on mountain tiles and one `volcano_distant` on the farthest mountain with its own
   rising `fx_smoke` plume; `birds_flying` flocks replace the line-bird flock; the river boat
   carries `river_boat_waves`; battles are flanked by `war_drum` (left, pulsing on the beat)
   and `command_trumpet` (right, lifting); victory report flashes add `victory_light_ring`,
   `fireworks_gold` and `coin_rain` layered over the flash.
4. **Original music and sound** (`scripts/gen_music.py`, `client/scripts/audio_director.gd`):
   every stream is synthesised from scratch, 22050 Hz mono 16-bit WAV, no samples:
   `strings()`, `brass()`, `pluck()` (oud), `ney()`, `drum()`, `daf()`, `bell()`, `wind()`,
   `bird()`, `coin()`, `firework()`. Compositions: `music_city.wav` 90 s loop at 72 bpm (oud /
   ney / daf / strings), `music_map.wav` 48 s (soft drums, epic strings, wind + birds),
   `music_battle.wav` 32 s at 120 bpm (war drums, trumpet, fast strings, commander skill peak),
   `music_menu.wav` 24 s (lute, strings, bell), `victory.wav` 7 s (trumpet fanfare + fireworks +
   coin rain), `defeat.wav` 5 s (low drum + falling strings + trail-off); 9 SFX
   (`sfx_click`, `sfx_panel_open`, `sfx_panel_close`, `sfx_coin`, `sfx_drum`, `sfx_trumpet`,
   `sfx_lute`, `sfx_bell`, `sfx_skill`). `Loop(seconds, tail)` wraps the tails so the loops are
   seamless; `_load_stream` sets `LOOP_FORWARD` with `loop_begin = 0` and
   `loop_end = round(length * mix_rate)`.
   `AudioDirector.TRACK_FILES` maps menu/city/map/battle, `STINGER_FILES` victory/defeat,
   `SFX_FILES` the 9 sfx; `main_menu._process` picks the track from the visible overlay
   (menu default, city, map, battle when `sim_data.battles` is non-empty) and fires `skill` on a
   new skill round; `_check_map_reports` fires `victory`/`defeat` (+ `coin` on victory);
   settings shows the `Music` / `Sound` buttons and the live state line.
5. **City attack (`shared/src/sim.rs`, `lib.rs`, `world.rs`, `sim_tests.rs`)**: `RivalCity`
   (id, name key, pos, level, garrison, initial garrison, loot food/gold, `raided_tick`;
   `CITY_RAID_COOLDOWN_TICKS = 600`) seeded from the shared `GOVERNOR_CITY_SITES` in
   `world.rs`; `MarchKind::CityAttack` with `March.city_id` → `Battle.city_id` →
   `BattleReport.city_id` and `RivalCityView` in `SimSnapshot.rival_cities`; raid validation
   returns `E_CITY_RAIDED` / `E_CITY_UNDER_ATTACK`; victory loots the city's food/gold (x1.5
   during the Royal Fair event), sets the garrison to the battle survivors and starts the
   cooldown, a timeout restores the surviving garrison; `sim_tests.rs` adds
   `city_attack_raids_a_rival_governor_city`.
6. **Alliance territory law**: `gen_territory_overlay.py` `ALLIANCE_BORDER` palettes are sampled
   from the delivered `alliance_border_red`/`_blue` glow and used both for the dotted frontier
   beads and the capital seal (Lions → red, Eagles → blue, others → `border_dotted_gold_loop`);
   the rule text is shown live in the map header (`map.territory_law`) and on the alliance
   management column (`ally.territory_law`) in both locales.
7. **Map UI**: selecting a rival governor city sets `map_target_kind = "city"` /
   `map_city_id`, shows the rival city line (`map.rival_city`, troops, loot) with the
   `map.raid_button` label, disables while the city is raided or under an active city battle,
   and sends the march at that tile.

## Verification (local, this pass)

- `SHELL_TEST_PASS` (incl. audio director load/loop/scene checks), locale parity 554 keys,
  Rust 45 shared + 20 server tests green, clippy `-D warnings` + `cargo fmt --check`, playtests
  02/05/06/07/08/09 + parity PASS (`PARITY_LIVE_PLAYTEST_PASS`), golden verify 22/22
  `mean_diff 0.000`, capture_parity 22 fa/en screenshots.
- Weak perf (`docs/perf/stage-09-slice-weak.md`): draws shell 92, chronicle 75, gate 92,
  map 133, city 134, city live 134, commanders 150, map march 136, battle 127, alliance 79
  (all <= 150); RAM 78.3-80.1 MB (<= 800); texture 223.9-224.8 MB (<= 256); client assets
  105.91 MB (raw files; initial download/size budget <= 500 MB).
