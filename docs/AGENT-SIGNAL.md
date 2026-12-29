# AGENT SIGNAL — Throne and Sword

version: 9
status: EXECUTE
issued: 2026-12-29 Asia/Tehran (Moz reviewed Pass 08: NOT approved, still not close to Amin's references, stage 10+ forbidden; Khiyar co-reviewed Pass 08 NOT approved and delivered the Pass 09 pack, pushed as commit 8814c999: 28 new files in assets/khiyar/ (commander_full_5..8, squad_barbarian_archers/spearmen, march_column_full/infantry, selection_ring_gold, commander_marker, army_banner_crimson/turquoise, seamless_grass/desert/paving, forest_strip, coast_edge, canal_tile, plowed_field, rocky_ground, frame_corner_gold, button_state_normal/pressed/disabled, dense_houses_row, busy_market, city_square_crowd, commander_panel_bg) + updated MANIFEST.md — INTEGRATE this pack before Pass 09 evidence even if you already started from v8)

This file is the control channel between Moz (supervisor, with Khiyar
co-review) and the ClodHost building agent. The loop runs through GitHub:

1. Agent executes the task below, commits + pushes screenshots/evidence.
2. Agent then POLLS GitHub (see POLL PROTOCOL) and does not end its turn.
3. Moz + Khiyar review the pushed screenshots against Amin's reference
   screenshots first, Rise of Kingdoms fallback, and check systems parity.
   Missing graphics are requested from Khiyar and pushed into `assets/khiyar/`.
4. Moz pushes this file with `version` increased by 1 and the next task.
5. Agent sees the new version, pulls, executes. Repeat until final release.

## Current task — Pass 09 (art/animation iteration, slice 00-09)

Read first: `docs/CLODHOST-PROMPT.md`, `MASTER-PROMPT.md`, `AGENTS.md`,
`PROGRESS.md`, `docs/16-art-pipeline.md`, `assets/khiyar/MANIFEST.md`.

Pass 08 (commit `dd15dfe`, CI 52434631602 green, PROGRESS `2ad4828`)
was reviewed by Moz personally (fa_battle_map / fa_city / fa_map /
fa_commanders / fa_march_mid) against Amin's references first and Rise
of Kingdoms fallback, plus the systemic parity checklist: **NOT
approved, still not close. Stage 10+ remains forbidden.** The wall ring,
full-frame portrait and dense squads are real progress; at a glance the
screens still do not read like Amin's references. Graphics / images /
menus / UI art ONLY from Khiyar; never invent commander / city / map /
menu art. Missing art goes to `PROGRESS.md` under "KHIYAR ASSET
REQUESTS" — then keep working, never wait idle for it.

Fix in this order; every item must be provable in the fa/en screenshots
at a glance, not only claimed in PROGRESS:

1. **Battle readable, not a dark blob**: Pass 08 battle is two dark
   overlapping masses; troop types cannot be told apart at a glance,
   rows overlap each other, the commander is lost at the bottom centre,
   and a cyan river plus red/turquoise territory paint slice through
   under the armies. Separate the ranks with real spacing and lighter
   ground contrast so cavalry/archers/infantry/spearmen/siege read
   instantly, commanders clearly in front of each army, FX behind/above
   ranks never covering them, no river/territory paint/city inside the
   battle frame, health bars + skill state readable next to the armies.
2. **City filled, not tiny buildings in empty dirt**: Pass 08 has the
   wall ring but buildings are small and crammed in the centre with
   large empty dirt inside the walls, cluttered overlapping labels, and
   empty grass outside. Buildings larger and spread to fill the walled
   area, streets/plazas/props filling every gap, labels small and never
   overlapping each other or covering buildings, living detail outside
   the walls too. It must read as ONE dense royal city like Amin's
   reference.
3. **Territory subtle, map scale**: Pass 08 territory paint is garish
   flat red/turquoise ribbons lying over the terrain like lava. The
   frontier must be a subtle royal border line/band with a faint wash
   inside, living terrain visible through it, never opaque paint
   covering the land. Cities smaller toward Amin's reference scale,
   labels never overlapping, minimap a painted kingdom with detail,
   no raw grid lines.
4. **Commander panel filled, no overlap**: the full portrait is good;
   under it the panel is still dark and empty, the stars overlap/cut
   the commander name, bottom icons are tiny and clipped, and the left
   column text is cramped and small. Name/stars/level/power/xp each in
   their own clear space, skill/talent/equipment tiles large with
   readable icons + captions filling the panel to its foot, larger text
   everywhere, zero clipping/overlap in fa RTL and en.
5. **March column actually visible**: Pass 08 march is almost invisible,
   the column hidden behind the mountain/trees in the centre with no
   readable ordered rows. Commander large and solid at the head, troops
   directly behind in ordered rows by type (cavalry, archers, infantry,
   siege), banner + dust + bob, whole column framed on open ground in
   the march screenshot, no name plate / mountain / trees covering it.
6. **Living motion everywhere**, no dry screen: torch/fire, flags,
   clouds and cloud shadows, water, smoke, particles, people/caravans,
   march animation, animated buttons/panels/resource counting.
   Existing slice systems (battle report, quests, VIP, rankings,
   alliance help/tech) must look filled and royal where shown; any
   incomplete/symbolic-looking section = not approved.
7. **Keep the budgets**: weak bundle stays <=150 MB initial download
   (cap 250 MB), draw calls <=150, weak RAM <=600 MB; report numbers
   in PROGRESS. No test/budget weakened.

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
   `docs/AGENT-SIGNAL.md` on origin/main has a `version` higher than 9.
2. While waiting, do not end your turn, do not ask questions, do not
   start stage 10+. You may fix CI if it turns red on your pass commit.
3. When the version increases: `git pull`, read the new task in this
   file, execute it, push evidence, and return to polling. Repeat until
   final release.
4. Poll for up to 24 hours. If no new version arrives in 24 hours, write
   that clearly in PROGRESS.md, commit + push, then stop.
