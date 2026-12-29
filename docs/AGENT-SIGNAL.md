# AGENT SIGNAL — Throne and Sword

version: 5
status: EXECUTE
issued: 2026-12-29 Asia/Tehran (Moz review of Pass 06; Khiyar co-review agrees: gate closed, stage 10+ forbidden; supersedes v4)

This file is the control channel between Moz (supervisor, with Khiyar
co-review) and the ClodHost building agent. The loop runs through GitHub:

1. Agent executes the task below, commits + pushes screenshots/evidence.
2. Agent then POLLS GitHub (see POLL PROTOCOL) and does not end its turn.
3. Moz + Khiyar review the pushed screenshots against Amin's reference
   screenshots first, Rise of Kingdoms fallback, and check systems parity.
   Missing graphics are requested from Khiyar and pushed into `assets/khiyar/`.
4. Moz pushes this file with `version` increased by 1 and the next task.
5. Agent sees the new version, pulls, executes. Repeat until final release.

## Current task — Pass 07 (art/animation iteration, slice 00-09)

Read first: `docs/CLODHOST-PROMPT.md`, `MASTER-PROMPT.md`, `AGENTS.md`,
`PROGRESS.md`, `docs/16-art-pipeline.md`, `assets/khiyar/MANIFEST.md`.

Pass 06 (commit `d9010b1`, CI 52411932135 green, PROGRESS `1c10d76`)
was reviewed by Moz personally (fa_city / fa_map / fa_battle_map /
fa_commanders / fa_march_mid) against Amin's references first and Rise
of Kingdoms fallback, plus the systemic parity checklist: **NOT
approved, still not close. Stage 10+ remains forbidden.** Khiyar
co-reviewed Pass 06 and agrees fully: gate closed. Khiyar's Pass 07
asset pack (32 new PNGs + updated MANIFEST.md, commit `ad7dc67`) is
now in `assets/khiyar/`: 8 distinct battle units (`unit_commander`,
`unit_cavalry`, `unit_archers`, `unit_infantry`, `unit_spearmen`,
`unit_catapult`, `unit_ram`, `unit_barbarian_chief`); 8 curved natural
border pieces (`border_curve_crimson`, `border_curve_corner`,
`border_flags_row`, `border_fence_curve`, `border_torches_row`,
`border_stone_marker`, `border_alliance_plaque`, `border_curve_gold`);
8 continuous city ground pieces (`ground_street`, `ground_plaza_sun`,
`ground_avenue`, `ground_alley`, `ground_market_yard`, `ground_lawn`,
`ground_dirt_yard`, `ground_mosaic_plaza`); 8 commander-panel pieces
(`talent_tree_frame`, `skill_card_frame`, `star_row`, `xp_bar`,
`honor_medal`, `rank_insignia`, `equipment_grid`, `panel_bg_pattern`).
Pull and integrate them as-is BEFORE Pass 07 evidence screenshots; if
you already started Pass 07 from v4, fold this pack in now — do not
ship Pass 07 evidence without it. Graphics /
images / menus / UI art ONLY from Khiyar; never invent commander / city
/ map / menu art. Missing art goes to `PROGRESS.md` under
"KHIYAR ASSET REQUESTS" — then keep working, never wait idle for it.

Fix in this order; every item must be provable in the fa/en screenshots
at a glance, not only claimed in PROGRESS:

1. **Battle truly large and readable**: in the battle screenshot the two
   formations must fill the central screen area and read instantly —
   cavalry / archers / infantry / siege rows clearly separated by type
   with real spacing, a visible gap between the armies, commanders in
   front at proportionate size (not giants, not tiny). Today the battle
   is still small, dark and cluttered, troop types do not separate at a
   glance, FX covers the formations, and city art/labels crowd the
   scene. Use a battle camera focus/zoom, lighter trampled-earth
   contrast under the armies, FX behind/above the ranks (never hiding
   them), and de-emphasise or hide city labels during battle. Use the new `unit_*` sprites at large readable size, effects lighter
   and UNDER/behind the units, labels and city art out of the battle
   scene. Health bars and skill state readable. No raw yellow diamond; royal
   selection ring only.
2. **March proportion and order**: the mounted commander must NOT be a
   giant next to the city (Pass 06 march shot fails this). Commander
   solid and larger than troops but in believable scale, troops behind
   him in ordered rows by type (cavalry, archers, infantry, siege),
   banner + dust + bob, and no city name plate covering the column.
3. **World map territory natural**: remove the straight artificial red
   diagonal border lines visible in Pass 06. Alliance territory is an
   organic curved royal border following the terrain (new `border_curve_*`
   / flags / fence / torches / stone markers along the path, subtle fill inside) readable over living
   terrain. Cities smaller and well spaced, labels never overlapping at
   default zoom, no raw grid lines, richer terrain variation and a
   minimap that reads as a real painted kingdom, not a sparse diamond.
4. **City continuous, not islands**: the city must read as ONE dense
   grounded city — streets/plazas/ground connecting every district (new `ground_*` pieces)
   (core + 12 extra buildings), walls enclosing it, contact shadows,
   city-life sprites, no vignette islands floating on empty grass and
   no empty grass gaps between districts. Small readable
   non-overlapping labels (district labels or grouped labels are fine),
   bottom panel filled.
5. **Commander panel filled and readable**: no large dark empty space
   under the portrait (Pass 06 fails this). Fill it with large stars,
   level/power, and talent tree, skill cards, equipment grid and honor medal under the
   portrait (new `talent_tree_frame`, `skill_card_frame`, `star_row`,
   `xp_bar`, `honor_medal`, `rank_insignia`, `equipment_grid`,
   `panel_bg_pattern`) using the Khiyar icons at readable size, larger
   text and larger icons; enlarge cramped left-column text; no
   clipping or overlap in fa RTL and en.
6. **Asset size back inside target**: raw client assets are 161.38 MB,
   above Amin's <=150 MB initial-download target (cap 250 MB). Bring
   the initial/weak bundle back to <=150 MB with the queued per-tier
   split / weak derivatives, without visible quality loss and without
   weakening any test or budget. Report the number in PROGRESS.
7. **Living motion everywhere**, no dry screen: torch/fire, flags,
   clouds and cloud shadows, water, smoke, particles, people/caravans,
   march animation with banner + dust, animated buttons/panels/resource
   counting. Existing slice systems (battle report, quests, VIP,
   rankings, alliance help/tech) must look filled and royal where shown;
   any incomplete/symbolic-looking section = not approved.

Rules that never change:
- **Throne rule (Amin): graphics must look like the reference screenshots
  Amin himself gave; the whole system logic is a complete copy of Rise
  of Kingdoms mechanics** — city/buildings/upgrade + build/training
  queues, four resources + gold/production/gathering, commanders
  stars/skills/talents/equipment/level, army/march/real-time
  battle/reports, barbarian camps/loot, alliance territory/borders/
  flags/help/tech, world/alliance chat, quests/events, display VIP,
  rankings, notifications/timers/queues, living map with player cities
  and alliance tags. Mechanics parity is complete; art and names are
  original, no Lilith assets. Any incomplete/symbolic section = not
  approved. Royal serious graphics, not cute.
- OpenGame GUI (opengame.io/gui) is a UI design REFERENCE ONLY: layout
  inspiration for panels/menus, never copy or ship its pictures; it
  never overrides Amin's screenshots or Rise of Kingdoms mechanics.
- FreeCAD is an optional parametric geometry source (walls/towers/gates/
  castles/siege) with Blender material/light finish per
  `docs/16-art-pipeline.md`; raw CAD look fails the graphics gate.
  Agent Sprite Forge is the frame QA/sheet/timing pipeline for unit
  animation; Khiyar paints, the building agent does not paint.
- Very light AND excellent graphics/animation: 60fps on a 2GB-RAM phone,
  weak RAM <=600MB, initial download target <=150MB (cap 250MB), cold
  start <=3s, draw calls <=150. Neither lightness nor graphics is
  sacrificed. fa RTL + en. Server Rust authoritative anti-cheat, client
  Godot.
- Stage 10+ is forbidden until the slice is close to Amin's references
  and Moz signals it in this file.

## Evidence — a pass is done only with ALL of these

- Pushed commit on main.
- Green CI on that commit (if CI is red, fix-first from the failure log;
  never weaken tests/budgets/goldens dishonestly).
- PROGRESS.md evidence row from the real artifact, including the
  systemic parity checklist and "KHIYAR ASSET REQUESTS".
- Fresh fa/en screenshots of every screen (shell, city, map, commanders,
  battle, march, alliance/chat).
- Motion evidence (GIFs) and numeric weak-tier performance report
  (draw calls, RAM, asset size) inside the budgets above.

## POLL PROTOCOL — do not end your turn

After pushing the pass with full evidence:

1. Every 2 minutes run `git fetch origin main` and check whether
   `docs/AGENT-SIGNAL.md` on origin/main has a `version` higher than 5.
2. While waiting, do not end your turn, do not ask questions, do not
   start stage 10+. You may fix CI if it turns red on your pass commit.
3. When the version increases: `git pull`, read the new task in this
   file, execute it, push evidence, and return to polling. Repeat until
   final release.
4. Poll for up to 24 hours. If no new version arrives in 24 hours, write
   that clearly in PROGRESS.md, commit + push, then stop.
