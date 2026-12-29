# Khiyar Pass 07 — art iteration evidence pack (stages 00-09 frozen)

Real running Godot 4.8 client, 1280x720, weak preset, software llvmpipe. Every image is
rendered by the client from the Khiyar graphics pack (`assets/khiyar/`, 226 PNGs after the
pass-07 pack commit `ad7dc67`, copied as-is). No stage 10+ work and no replacement art
painted by the agent: missing assets stay listed under **KHIYAR ASSET REQUESTS** in
`PROGRESS.md`.

## Khiyar pass 07 pack integrated (AGENT-SIGNAL v5, commit `ad7dc67`, 32 new PNGs)

- 8 readable battle units: `unit_commander`, `unit_cavalry`, `unit_archers`,
  `unit_infantry`, `unit_spearmen`, `unit_catapult`, `unit_ram`, `unit_barbarian_chief`
- 8 curved natural border pieces: `border_curve_crimson`, `border_curve_gold`,
  `border_curve_corner`, `border_flags_row`, `border_fence_curve`, `border_torches_row`,
  `border_stone_marker`, `border_alliance_plaque`
- 8 continuous city ground tiles: `ground_street`, `ground_plaza_sun`, `ground_avenue`,
  `ground_alley`, `ground_market_yard`, `ground_lawn`, `ground_dirt_yard`,
  `ground_mosaic_plaza`
- 8 commander-panel pieces: `talent_tree_frame`, `skill_card_frame`, `star_row`, `xp_bar`,
  `honor_medal`, `rank_insignia`, `equipment_grid`, `panel_bg_pattern`

All 32 ride the weak atlas (`atlas_weak` stays 2048x8192) so the new art batches.

## What changed in this pass (AGENT-SIGNAL v5, Pass 07)

1. **Battle truly large and readable** — `fa_battle_map.png`, `en_battle_map.png`,
   `motion/living_battle.gif`: `world_map_view.gd` frames the clash with one shared
   `_khiyar_battle_frame` (battle camera zoom 1.7, `bu` fitted to the play area, bars and
   skill pill kept below the top HUD). Every squad now uses the delivered `unit_*` sprites
   at large size — rows clearly separated by type (cavalry / archers / infantry+spearmen /
   siege, 74-unit row step), commander (`unit_commander`) and warband chief
   (`unit_barbarian_chief`) at proportionate size in the visible gap; a soft warm
   trampled-earth glow pool sits under the armies, all FX render behind/above the ranks
   (`fx_smoke_fire`, banners, clash ring, `fx_arrow_volley`, slash/spark in the gap, skill
   `fx_golden_lightning`), nearby cities/features are dimmed and city name plates kept off
   the battle; health bars with numeric totals and 3 skill pips / "Skill ready" pill; only
   the royal `ring_gold` selection ring, no raw yellow diamond.

2. **March proportion and order** — `fa_march_city.png`, `en_march_city.png`,
   `fa_march_mid.png`, `en_march_mid.png`: solid mounted commander (104·mu) at believable
   scale over the troops, rows behind by type now using the `unit_*` sprites, banner +
   dust + bob, no city plate over the column.

3. **World map territory natural** — `fa_map.png`, `en_map.png`, `fa_map_overview.png`,
   `en_map_overview.png`, `motion/living_map.gif`: the baked border line is gone;
   `scripts/gen_territory_overlay.py` keeps the subtle heraldic fill (0.30+0.06*grain) and
   emits the curved natural border pieces along the real frontier path —
   `border_flags_row`, `border_curve_crimson/gold`, `border_torches_row`,
   `border_fence_curve` alternate per ~3-tile chunk (121 pieces), `border_stone_marker`
   sits at the turns and `border_alliance_plaque` at each realm's capital; all drawn live
   by `_draw_khiyar_territory_borders` (flags sway, torches flicker). The minimap is the
   repainted kingdom map (compass, relief, rivers, roads, territory wash).

4. **City continuous, not islands** — `fa_city.png`, `en_city.png`, `fa_city_live.png`,
   `en_city_live.png`, `motion/living_city.gif`, `motion/living_economy.gif`: the delivered
   `ground_*` pieces are laid as iso-diamond decals on the continuous ground — mosaic
   plaza around the keep/fountain, sun plaza + avenue from the royal gate, ring streets on
   the four arcs, market yard, lawn, dirt yard and alleys between districts — all from the
   weak atlas and warm-graded to sit in the city. Core + 12 district buildings inside the
   enclosing wall, contact shadows, city-life props, small non-overlapping labels, filled
   bottom panel.

5. **Commander panel filled and readable** — `fa_commanders.png`, `en_commanders.png`,
   `motion/living_commanders.gif`: the hero column under the portrait is now painted with
   the delivered set — `panel_bg_pattern` backdrop, `star_row` (earned stars bright,
   unearned veiled), `xp_bar` (real progress fill + end ornaments), and a row of
   `skill_card_frame` / `talent_tree_frame` / `equipment_grid` tiles carrying the
   commander's Khiyar icons and captions (skills · talents · equipment), flanked by
   `honor_medal` and `rank_insignia`; Level / Power / talent points on one bold line;
   readable in fa RTL and en, no clipping/overlap.

6. **Asset size back inside target** — `scripts/prepare_khiyar.py` per-tier split
   (`--tier weak|full|all`, default weak): the weak/initial bundle ships weak derivatives +
   weak atlas (2048x8192) + ui9 + city ground only. Client assets are **71.00 MB** (raw
   files, MiB; 74.44 MB decimal) — inside the <=150 MB initial-download target. Full-tier
   `--tier all` builds the 4096 atlas for later; balanced/ultra fall back to the weak art
   until that full pack ships (stated honestly). No test or budget was weakened.

7. **Living motion everywhere** — 9 fresh GIFs and 4 march captures; torches/fire, flags,
   clouds & cloud shadows, water, smoke, particles, caravans, patrols, birds, march
   animation with banner + dust, animated buttons/panels/counters; slice systems (battle
   report, quests, VIP, rankings, alliance help/tech) filled and royal where shown.

## Screens (fa RTL + en)
`fa.png`, `en.png`, `fa_settings.png`, `en_settings.png`, `fa_chronicle.png`,
`en_chronicle.png`, `fa_gate.png`, `en_gate.png`, `fa_map.png`, `en_map.png`,
`fa_map_overview.png`, `en_map_overview.png`, `fa_march_city.png`, `en_march_city.png`,
`fa_march_mid.png`, `en_march_mid.png`, `fa_city.png`, `en_city.png`, `fa_city_live.png`,
`en_city_live.png`, `fa_commanders.png`, `en_commanders.png`, `fa_battle_map.png`,
`en_battle_map.png`, `fa_alliance.png`, `en_alliance.png` (26 PNGs).

## Motion evidence (animated GIFs from real client frames)
`motion/living_shell.gif`, `motion/living_chronicle.gif`, `motion/live_gate.gif`,
`motion/living_map.gif`, `motion/living_city.gif`, `motion/living_economy.gif`,
`motion/living_commanders.gif`, `motion/living_battle.gif`, `motion/living_alliance.gif`
(also refreshed in `screenshots/stage-0*/motion/`).

## Numeric weak-tier performance
See `docs/perf/khiyar-pass-07-weak.md` and `docs/perf/khiyar-07-*.json`.
All measured screens are within the hard gates (see the perf doc for the exact table);
raw client asset footprint is **71.00 MB** (MiB; 74.44 MB decimal), inside the <=150 MB
initial-download target and the 250 MB hard cap. llvmpipe CPU FPS is reported honestly as a
software floor; the 2 GB Android 60 fps / cold-start gates still need device hardware.

## Honest notes / still open
- Still open asks (KHIYAR ASSET REQUESTS): item 2 map-grid seamless terrain variants,
  item 7 remainder (corner ornament sheet, pressed/disabled button state), item 12/15
  remainder (tree-line strip, shoreline/canal edge). Items 1, 5, 6, 8, 9 closed by the
  pass-05 pack; the pass-07 pack delivered items 1-5's remaining art asks.
- Goldens refreshed to pass-07: 22/22 `mean_diff 0.000`; `SHELL_TEST_PASS`; locale parity
  522 keys; playtests 02/05/06/07/08/09 + parity PASS locally; CI Rust + Godot jobs on the
  pass commit (see PROGRESS.md evidence row for the run link).

## Provenance
Khiyar-authored pack copied from `assets/khiyar/` (226 PNGs); generated derivatives
(`weak/`, `ui9/`, `city_ground_khiyar.png` + `.json`, `atlas/`, `khiyar_assets.json`,
`SHA256SUMS`, `SOURCES.md`) recorded by `scripts/prepare_khiyar.py` under
`client/assets/khiyar/` (untracked, rebuilt in CI). No replacement art by the agent; no
Lilith/Rise of Kingdoms assets or names.
