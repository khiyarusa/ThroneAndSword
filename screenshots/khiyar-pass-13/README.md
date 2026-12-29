# Khiyar Pass 13 — fix Pass 12 defects, slice 00-09 (AGENT-SIGNAL v14)

Real running Godot 4.8 client, 1280x720, weak preset, software llvmpipe. Every image is
rendered by the client from the Khiyar graphics pack (`assets/khiyar/`, 406 PNGs incl.
`MANIFEST.md` and `MUSIC-DIRECTION.md`, copied as-is). No stage 10+ work and no replacement
art painted by the agent: missing assets stay listed under **KHIYAR ASSET REQUESTS** in
`PROGRESS.md`.

## Khiyar pass 13 pack integrated (AGENT-SIGNAL v14, pack commits `c64f25c` / `efa9cac` / `79c5293` / `01c728c` / `8704bcf`, 32 assets, all as-is)

- `border_thin_ground`: `border_red_thin`, `border_blue_thin`, `border_red_thin_corner`,
  `border_blue_thin_corner`, `border_gold_dotted_thin`, `alliance_plaque_small`,
  `border_stone_tiny`, `border_torch_tiny`
- `battle_march_readable`: `march_column_ordered`, `commander_front_column`,
  `hp_bar_small_green`, `hp_bar_small_red`, `commander_marker_bright`,
  `selection_ring_small`, `army_flag_crimson`, `army_flag_turquoise`
- `city_outside_alive`: `city_plate_tiny2`, `wheat_farm_farmer`, `dirt_road_caravan`,
  `village_outside`, `watermill_river`, `orchard_trees`, `market_outside_gate`,
  `stone_bridge_river`, `watch_hill_flag`
- `ui_clean`: `commander_card_clean`, `portrait_frame_clean`, `progress_bar_thin`,
  `alliance_chat_frame`, `alliance_panel_bright`, `menu_bg_no_fire`, `menu_button_simple`

The 32 `.b64` transfer files Khiyar pushed with the pack were decoded to the real PNGs and
removed from git; the PNGs are the tracked assets.

## What changed in this pass (AGENT-SIGNAL v14, Pass 13)

1. **Alliance border — thin flat ground lines** (`scripts/gen_territory_overlay.py`,
   `world_map_view.gd`): the pass-12 wall/fence and giant plaque are retired. Real frontier
   runs are baked from the delivered thin strips `border_red_thin` (Lions), `border_blue_thin`
   (Eagles) and `border_gold_dotted_thin` (other realms) in 2.4-tile chunks lying on the
   terrain, with `border_red_thin_corner` / `border_blue_thin_corner` turn caps,
   `alliance_plaque_small` capital seals, and small `border_stone_tiny` (26) / `border_torch_tiny`
   (25) props along the line. Never a wall, never giant — the city beside the border stays
   fully visible (`fa/en_map.png`, `fa/en_map_overview.png`).
2. **Battle** (`world_map_view.gd`): `hp_bar_small_green` / `hp_bar_small_red` cropped to the
   pill fill with a dark mask, 88-116 px wide, drawn right above each army's own drawn top
   rank (tracked from real sprite bounds — `159 / 165` above the royal host, `71 / 85` above
   the warband, never a giant detached bar); `commander_marker_bright` (+
   `selection_ring_small`) leads the royal line large and mirrored, the barbarian chief leads
   the warband; dense facing ranks read by type (`column_cavalry/archers/infantry_ordered`,
   `squad_siege`, squads); tall `army_flag_crimson` / `army_flag_turquoise` flank the lines;
   round caption / skill pill sits in the gap between the bars. `fa/en_battle_map.png`.
3. **March** (`world_map_view.gd`): ordered column — `commander_front_column` leads
   (commander in front, guards behind), 1-3 `march_column_ordered` bodies, then one ordered
   block per arm (`column_cavalry/archers/infantry_ordered`) trailing by type, army flag at
   the head, light dust, ground cover so the column is fully visible on open ground; camera
   framing uses `khiyar_march_rear`. `fa/en_march_city.png`, `fa/en_march_mid.png`,
   `motion/living_march.gif`.
4. **City** (`city_view.gd`): larger, denser buildings (keep 0.86, farm 0.68,
   lumber/quarry/gold_mine/barracks 0.66, market/hospital/temple/warehouse 0.54-0.58,
   districts 0.50-0.54, fill rows 0.45-0.58); clean labels from `city_plate_tiny2`; the
   countryside outside the wall is alive with 16 placements: `wheat_farm_farmer` ×2,
   `dirt_road_caravan` ×2, `village_outside` ×2, `watermill_river` ×2, `orchard_trees` ×2,
   `market_outside_gate` ×2, `stone_bridge_river`, `watch_hill_flag` ×3.
   `fa/en_city.png`, `fa/en_city_live.png`.
5. **Commander screen** (`main_menu.gd`): `commander_card_clean` (warm clean card, body
   81.6%) backs the hero column, `portrait_frame_clean` (body 0.125..0.866 x 0.195..0.834,
   236x302) frames the portrait, `progress_bar_thin` (440:69, one dim draw at 0 XP, masked fill
   above) is the XP bar; large readable text (title 20, name 25+, attributes 15-16, skill /
   talent / equipment titles 16), detail panel compressed so all 3 equipment rows and the
   whole card fit 1280x720 with nothing clipped; bright lit roster cards. `fa/en_commanders.png`.
6. **Alliance panel** (`main_menu.gd`): new `BrightPanel` + `CropSprite` draw the delivered
   bright plates (`alliance_chat_frame` left / mid, `alliance_panel_bright` right and behind
   the chat messages, breathing alpha); every section on one bright screen — members, ranks,
   help, tech, territory & flags, diplomacy, chat; fonts raised (title 26, members 25,
   role/power 14-17, section titles 15-16, chat 14-15) and the management column compressed so
   all three panels and their bottom buttons fit inside 720p. `fa/en_alliance.png`.
7. **Calm royal menu** (`main_menu.gd`): `menu_bg_no_fire` calm city plate (band rows
   0.252..0.982, plate min(w·0.54, 690) up to h-150, dark backing + breathing warm tint), the
   pass-11 corner torches hidden; entry button is the delivered `menu_button_simple` 9-slice
   (400x78 on a 470x94 holder, hover/pressed tint + outline). Settings keeps gold corners +
   `royal_living` shader; every screen keeps continuous background motion. Original music/sound
   (15 WAVs, `scripts/gen_music.py`, `audio_director.gd`) unchanged from pass 11:
   `docs/audio-evidence-pass-11.md`. `fa/en.png`, `fa/en_settings.png`, `motion/living_shell.gif`.
8. **Honest partials**: systems parity is unchanged this pass (no server code changed); see
   the Pass 13 parity checklist in `PROGRESS.md` — diplomacy treaties, rally window, equipment
   sets / deeper talents, VIP depth, one interactive home city and world scale stay partial.

## Verification (local, this pass)

- `SHELL_TEST_PASS`; locale parity 558 keys; golden verify 22/22 `mean_diff 0.000`; Rust
  workspace unchanged this pass (fmt/clippy/tests re-run in CI); playtests 02/05/06/07/08/09 +
  parity PASS.
- Weak perf (`docs/perf/stage-09-slice-weak.md`): draws shell 93, chronicle 75, gate 93, map
  128, city 134, city live 134, commanders 150, map march 128, battle 129, alliance 84 (all
  <= 150); RAM 79.5-81.4 MB (<= 800); texture 240.8-241.7 MB (<= 256); client assets 116.58 MB
  (raw files; size budget <= 500 MB).
- Motion GIFs (10): shell, chronicle, gate, map, march, city, economy, commanders, battle,
  alliance — in `motion/` and `screenshots/stage-02..08/motion/`.
