# Khiyar Pass 09 — art iteration evidence pack (stages 00-09 frozen)

Real running Godot 4.8 client, 1280x720, weak preset, software llvmpipe. Every image is
rendered by the client from the Khiyar graphics pack (`assets/khiyar/`, 282 PNGs after the
pass-09 pack commit `8814c99`, copied as-is). No stage 10+ work and no replacement art
painted by the agent: missing assets stay listed under **KHIYAR ASSET REQUESTS** in
`PROGRESS.md`.

## Khiyar pass 09 pack integrated (AGENT-SIGNAL v9, commit `8814c99`, 28 new PNGs)

- 4 full-frame commander portraits: `commander_full_5..8` (mahin, arash, daryush, kaveh)
- 5 battle / march pieces: `squad_barbarian_archers`, `squad_barbarian_spearmen`,
  `march_column_full`, `march_column_infantry`, `selection_ring_gold`, `commander_marker`,
  `army_banner_crimson`, `army_banner_turquoise`
- 5 city fill pieces: `dense_houses_row`, `busy_market`, `city_square_crowd`,
  `commander_panel_bg`, `frame_corner_gold`
- 6 ground pieces: `plowed_field`, `rocky_ground`, `forest_strip`, `canal_tile`,
  `coast_edge`, `seamless_grass`, `seamless_desert`, `seamless_paving`
- 3 UI button states: `button_state_normal`, `button_state_pressed`, `button_state_disabled`

All 28 ride the weak atlas (`atlas_weak` 2048x8192, 216 sprites); wired this pass:
`commander_full_5..8`, `squad_barbarian_archers`, `squad_barbarian_spearmen`,
`dense_houses_row`, `busy_market`, `city_square_crowd`, `commander_panel_bg`,
`army_banner_crimson/turquoise`; the rest are packed in the built bundle as candidates.

## What changed in this pass (AGENT-SIGNAL v9, Pass 09)

1. **Battle readable, not a dark blob** — `fa_battle_map.png`, `en_battle_map.png`,
   `motion/living_battle.gif`: one depth row per arm with real spacing (row step 112,
   gap 140): royal front spearmen / royal guard / infantry, then cavalry, archers, catapult;
   warband infantry, archers (`squad_barbarian_archers`), cavalry. The warm sand plate now
   hugs each army (per-side widths), the royal commander and barbarian chief stand large and
   clearly in front of their ranks (horse feet above the HUD), FX sit behind/above the ranks
   and never cover them, HP bars (150-230 px) carry numeric totals with the round caption and
   pips in the gap between them, the skill pill fits the gap, patrols stay off the plate, and
   no river / territory paint / city plate sits inside the frame.

2. **City filled, one dense royal city** — `fa_city.png`, `en_city.png`,
   `fa_city_live.png`, `en_city_live.png`, `motion/living_city.gif`, `motion/living_economy.gif`:
   larger buildings spread across the walled area plus the delivered fill pieces
   (`dense_houses_row` x3, `busy_market`, `city_square_crowd`), more city life, 12 outer
   scene islets + trees/palms outside the walls and ground decals in every gap; labels are
   measured with the semibold font and drawn unclamped, so `Farm`, `Gold Mine`,
   `Lumber Mill`, `Quarry`, `Royal Keep` (and their Persian equivalents) render complete,
   never overlapping each other or covering buildings.

3. **Territory subtle, map scale** — `fa_map.png`, `en_map.png`, `fa_map_overview.png`,
   `en_map_overview.png`, `fa_march_city.png`, `en_march_city.png`, `fa_march_mid.png`,
   `en_march_mid.png`, `motion/living_map.gif`: the alliance frontier is now a thin
   semi-transparent royal band (ribbon 14 -> 9 px, rgb x0.70, alpha x0.36, soft shadow) with
   a faint wash inside so living terrain stays visible; live border flags/torches/fences
   scaled down; cities smaller toward the reference scale with smaller non-overlapping
   labels; the minimap is a painted realm (per-city heraldic washes, no raw grid lines).

4. **Commander panel filled, no overlap** — `fa_commanders.png`, `en_commanders.png`,
   `motion/living_commanders.gif`: hero column rebuilt — 272x272 portrait, large name, star
   row with a veil over unearned slots, XP bar, Level / Power / talent points, stat cards,
   and `commander_panel_bg` behind large skill-card / talent-tree / equipment-grid tiles
   with icons and 11-13 px captions filling the panel to its foot; roster cards 234x54 with
   44x50 portraits; commanders 5-8 now use their own pass-09 full-frame portraits
   (`commander_full_5..8`); zero clipping or overlap in fa RTL and en (145 draw calls).

5. **March column visible** — `fa_march_city.png`, `en_march_city.png`, `fa_march_mid.png`,
   `en_march_mid.png`: the column is now a tight ordered formation — mounted commander
   (134*mu, glow + royal ring) at the head, rows by arm at a 64 px step behind him, crimson
   army banner + rolling dust + bob, screen-sorted so nearer ranks always draw on top; the
   capture follows the departing column on open ground (city zoom 1.12, mid 1.02) and now
   snapshots the authoritative march state (and waits a frame after framing), so the whole
   column is framed with no name plate, mountain or trees over it.

6. **Living motion everywhere** — 9 fresh GIFs and 4 march captures; torches/fire, flags,
   clouds & cloud shadows, water, smoke, particles, caravans, patrols, birds, march
   animation with banner + dust, animated buttons/panels/resource counting; slice systems
   (battle report, quests, VIP, rankings, alliance help/tech) filled and royal where shown.

7. **Budgets kept** — weak bundle 83.42 MB raw client assets (inside the <=150 MB target,
   cap 250 MB); every measured screen <=145 draw calls (<=150); RAM ~77-79 MB (<=600 MB);
   texture memory ~215-216 MB (<=256 MB). No test or budget was weakened.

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
| Shell | 80 | 77.4 | 215.0 |
| Chronicle | 72 | 77.7 | 215.5 |
| Gate / session | 80 | 77.4 | 215.0 |
| World map | 130 | 78.0 | 215.6 |
| City | 140 | 77.9 | 215.7 |
| City live economy | 140 | 77.9 | 215.7 |
| Commanders | 145 | 78.3 | 215.5 |
| Map march HUD | 130 | 78.0 | 215.6 |
| Map battle active | 111 | 78.6 | 215.8 |
| Alliance & chat | 75 | 77.5 | 215.3 |

See `docs/perf/stage-09-slice-weak.md` and `docs/perf/stage-0*-weak.json`.
Client art/audio/font asset footprint: **83.42 MB** raw files (inside the <=150 MB
initial-download target and the 250 MB hard cap). llvmpipe CPU FPS is reported honestly as
a software floor; the 2 GB Android 60 fps / cold-start gates still need device hardware.

## Honest notes / still open
- Closed by the pass-09 pack: item 16 (`commander_full_5..8`), item 17
  (`squad_barbarian_archers` / `squad_barbarian_spearmen`).
- Still open asks (KHIYAR ASSET REQUESTS): item 14 `commander_march_5..8` (commanders 5-8
  still ride `commander_march_solid_1..4`), item 2 remainder (128x64 seamless map-grid
  terrain variants), item 3 remainder (2-frame citizen walk, guard, worker, camel, boat),
  and wiring of the pass-09 `button_state_*` / `frame_corner_gold` / seamless sheets into
  `ui9_style` and the map ground on a later pass.
- Goldens refreshed to pass-09: 22/22 `mean_diff 0.000`; `SHELL_TEST_PASS`; locale parity
  522 keys; playtests 02/05/06/07/08/09 + parity PASS locally; CI Rust + Godot jobs on the
  pass commit (see PROGRESS.md evidence row for the run link).

## Provenance
Khiyar-authored pack copied from `assets/khiyar/` (282 PNGs); generated derivatives
(`weak/`, `ui9/`, `city_ground_khiyar.png` + `.json`, `atlas/`, `khiyar_assets.json`,
`SHA256SUMS`, `SOURCES.md`) recorded by `scripts/prepare_khiyar.py` under
`client/assets/khiyar/` (untracked, rebuilt in CI). No replacement art by the agent; no
Lilith/Rise of Kingdoms assets or names.
