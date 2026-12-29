# Khiyar Pass 08 — art iteration evidence pack (stages 00-09 frozen)

Real running Godot 4.8 client, 1280x720, weak preset, software llvmpipe. Every image is
rendered by the client from the Khiyar graphics pack (`assets/khiyar/`, 254 PNGs after the
pass-08 pack commit `8122ce1`, copied as-is). No stage 10+ work and no replacement art
painted by the agent: missing assets stay listed under **KHIYAR ASSET REQUESTS** in
`PROGRESS.md`.

## Khiyar pass 08 pack integrated (AGENT-SIGNAL v7, commit `8122ce1`, 28 new PNGs)

- 8 dense multi-soldier squad blocks: `squad_cavalry`, `squad_archers`, `squad_infantry`,
  `squad_spearmen`, `squad_royal_guard`, `squad_siege`, `squad_barbarians`,
  `squad_barbarian_cavalry`
- 8 continuous wall-ring pieces: `wall_segment`, `wall_corner_tower`, `wall_tower_tall`,
  `wall_main_gate`, `wall_side_gate`, `wall_moat_segment`, `wall_curve`, `wall_platform`
- 4 full-frame commander portraits: `commander_full_1..4` (delivered as 400x1600 half
  columns; `prepare_khiyar.py` joins the halves into square 800x800 `commander_full_hero_1..4`)
- 8 minimap / border pieces: `minimap_painted`, `minimap_frame`, `minimap_city_marker`,
  `minimap_army_marker`, `compass_royal`, `border_strip_crimson`, `border_strip_turquoise`,
  `world_map_frame`

All 28 ride the weak atlas (`atlas_weak` 2048x8192, 192 sprites) so the new art batches;
the four joined hero portraits are derivative PNGs (`weak/commander_full_hero_1..4.png`).

## What changed in this pass (AGENT-SIGNAL v7, Pass 08)

1. **Battle = two dense armies** — `fa_battle_map.png`, `en_battle_map.png`,
   `motion/living_battle.gif`: every rank is now one dense `squad_*` block (royal:
   `squad_cavalry`, `squad_archers`, `squad_infantry` + `squad_royal_guard`,
   `squad_spearmen`, `squad_siege`; warband: `squad_barbarian_cavalry`,
   `squad_barbarians`, `squad_siege`) with two squads abreast per depth row, two solid
   armies facing each other filling the screen centre with a visible gap; mounted
   commanders in front at proportionate size, banners/FX behind and above the ranks,
   health bars with numeric totals + skill pips, only the royal selection ring, no empty
   gold rings (feature auras are soft glows now), no city or name plate inside the frame.

2. **City = one dense walled city** — `fa_city.png`, `en_city.png`, `fa_city_live.png`,
   `en_city_live.png`, `motion/living_city.gif`, `motion/living_economy.gif`: the
   districts were re-packed inside a continuous wall ring built from the eight delivered
   `wall_*` pieces — moat segments, crenellated segments, tall towers at the corners,
   the main gate (twin towers) and side gates, corner curves and a wall platform — with
   streets/plazas/canals connecting the packed buildings with no empty gaps; labels are
   small name-only captions beside/below each building with a small gold level badge
   (never a plate over it); city-life props, wall banners, smoke, torches, walkers; the
   bottom panel is filled (selected building, level/state/output, live build progress and
   queue, move/build actions).

3. **Map scale + readable territory** — `fa_map.png`, `en_map.png`, `fa_map_overview.png`,
   `en_map_overview.png`, `fa_march_city.png`, `en_march_city.png`, `fa_march_mid.png`,
   `en_march_mid.png`, `motion/living_map.gif`: the home city is shrunk to the other
   governor cities' scale; the frontier is now one continuous organic royal border drawn
   along the real path from the delivered `border_strip_crimson` / `border_strip_turquoise`
   strips plus curved pieces, flags, torches and plaques over the subtle heraldic fill;
   the minimap is the painted kingdom (`minimap_painted` inside `minimap_frame`, city
   medallions + army markers, `compass_royal`, live camera box) instead of a sparse
   diamond; cities spaced, labels never overlapping, no raw grid lines.

4. **Commander panel portrait + fill** — `fa_commanders.png`, `en_commanders.png`,
   `motion/living_commanders.gif`: hero portrait is the joined full-frame
   `commander_full_hero_*` at 272x272 inside a square gold double frame (head, eyes and
   forehead fully visible, no cropping); stars, XP bar, talent points / Level / Power line
   readable; the panel under the portrait is filled with the delivered pattern and the
   skill-card / talent-tree / equipment-grid tiles with the commander's icons and captions
   down to the foot; right-hand bands carry the large skill/talent/equipment cards; larger
   text, no clipping/overlap in fa RTL and en (142 draw calls).

5. **March column visible and ordered** — `fa_march_city.png`, `en_march_city.png`,
   `fa_march_mid.png`, `en_march_mid.png`: mounted commander solid at the head of the
   column, troop rows directly behind him ordered by type (cavalry, archers, infantry,
   spearmen/siege) with banner, dust and bob; the capture frames the column at the city
   gate and mid-route on open ground so the whole formation is visible with no name plate
   over it and no empty gold ring under it.

6. **Living motion everywhere** — 9 fresh GIFs and 4 march captures; torches/fire, flags,
   clouds & cloud shadows, water, smoke, particles, caravans, patrols, birds, march
   animation with banner + dust, animated buttons/panels/resource counting; slice systems
   (battle report, quests, VIP, rankings, alliance help/tech) filled and royal where shown.

7. **Budgets kept** — weak bundle 78.06 MB raw client assets (inside the <=150 MB target,
   cap 250 MB); every measured screen <=142 draw calls (<=150); RAM ~77-78 MB (<=600 MB);
   texture memory ~216-217 MB (<=256 MB). No test or budget was weakened.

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

## Numeric weak-tier performance (1280x720, quality=weak, fa, llvmpipe software floor)
| Screen | Draw calls (<=150) | RAM MB (<=600) | Texture MB (<=256) |
|---|---:|---:|---:|
| Shell | 80 | 77.3 | 215.9 |
| Chronicle | 72 | 77.5 | 216.4 |
| Gate / session | 80 | 77.3 | 215.9 |
| World map | 138 | 77.9 | 216.5 |
| City | 140 | 77.7 | 216.7 |
| City live economy | 140 | 77.7 | 216.7 |
| Commanders | 142 | 78.1 | 216.4 |
| Map march HUD | 138 | 77.9 | 216.5 |
| Map battle active | 121 | 78.2 | 216.6 |
| Alliance & chat | 75 | 77.3 | 216.3 |

See `docs/perf/stage-09-slice-weak.md` and `docs/perf/stage-0*-weak.json`.
Client art/audio/font asset footprint: **78.06 MB** raw files (inside the <=150 MB
initial-download target and the 250 MB hard cap). llvmpipe CPU FPS is reported honestly as
a software floor; the 2 GB Android 60 fps / cold-start gates still need device hardware.

## Honest notes / still open
- Still open asks (KHIYAR ASSET REQUESTS): item 16 `commander_full_5..8` (full-frame
  square portraits for the 4 extra commanders — today they borrow hero 1-4; and next time
  deliver single square PNGs, not half-column strips), item 17 `squad_barbarian_archers` /
  `squad_barbarian_spearmen` (warband archers today reuse `squad_barbarians`), plus the
  standing remainders: item 2 map-grid seamless terrain variants, item 7 remainder (corner
  ornament sheet, pressed/disabled button state), item 12/15 remainder (tree-line strip,
  shoreline/canal edge).
- Goldens refreshed to pass-08: 22/22 `mean_diff 0.000`; `SHELL_TEST_PASS`; locale parity
  522 keys; playtests 02/05/06/07/08/09 + parity PASS locally; CI Rust + Godot jobs on the
  pass commit (see PROGRESS.md evidence row for the run link).

## Provenance
Khiyar-authored pack copied from `assets/khiyar/` (254 PNGs); generated derivatives
(`weak/`, `ui9/`, `city_ground_khiyar.png` + `.json`, `atlas/`, `khiyar_assets.json`,
`SHA256SUMS`, `SOURCES.md`) recorded by `scripts/prepare_khiyar.py` under
`client/assets/khiyar/` (untracked, rebuilt in CI). No replacement art by the agent; no
Lilith/Rise of Kingdoms assets or names.
