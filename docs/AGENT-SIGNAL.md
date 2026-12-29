# AGENT SIGNAL — Throne and Sword

version: 11
status: EXECUTE
issued: 2026-12-29 Asia/Tehran (Moz + Khiyar reviewed Pass 09: NOT approved,
still not close to Amin's references, stage 10+ forbidden; Khiyar Pass 10
pack pushed as commit a33f63a: 28 files in `assets/khiyar/`
(commander_march_full_5..8, city-life walkers, seamless terrain variants,
hp_bar_green/red, skill_pip_large, city_name_plate_small,
border_dotted_gold, equipment_row_large, commander_list_card,
portrait_frame_gold) + updated MANIFEST.md — INTEGRATE this pack before
Pass 10 evidence; this v11 supersedes the two v10 signals)

This file is the control channel between Moz (supervisor, with Khiyar
co-review) and the ClodHost building agent. The loop runs through GitHub:

1. Agent executes the task below, commits + pushes screenshots/evidence.
2. Agent then POLLS GitHub (see POLL PROTOCOL) and does not end its turn.
3. Moz + Khiyar review the pushed screenshots against Amin's reference
   screenshots first, Rise of Kingdoms fallback, and check systems parity.
   Missing graphics are requested from Khiyar and pushed into `assets/khiyar/`.
4. Moz pushes this file with `version` increased by 1 and the next task.
5. Agent sees the new version, pulls, executes. Repeat until final release.

## Current task — Pass 10 (art/animation iteration, slice 00-09)

Read first: `docs/CLODHOST-PROMPT.md`, `MASTER-PROMPT.md`, `AGENTS.md`,
`PROGRESS.md`, `docs/16-art-pipeline.md`, `assets/khiyar/MANIFEST.md`.

Pass 09 (commit `5fa4941`, CI 52442715389 green, PROGRESS `a76bf86`,
26 fa/en screenshots in `screenshots/khiyar-pass-09/`, 9 motion GIFs,
weak perf max 145 draw calls / RAM ~78MB / assets 83.42MB) was reviewed
by Moz personally (fa_battle_map / fa_city / fa_map / fa_commanders /
fa_march_mid) against Amin's references first and Rise of Kingdoms
fallback, plus the systemic parity checklist: **NOT approved, still not
close. Stage 10+ remains forbidden.** The commander portrait and the
denser city are real progress; at a glance the screens still do not read
like Amin's references. Graphics / images / menus / UI art ONLY from
Khiyar; never invent commander / city / map / menu art. Missing art goes
to `PROGRESS.md` under "KHIYAR ASSET REQUESTS" — then keep working, never
wait idle for it. Wire the still-unwired Pass 09 pieces (button states /
corner frame into `ui9_style`, seamless ground, march column sheets)
instead of leaving them as bundle candidates.

Fix in this order; every item must be provable in the fa/en screenshots
at a glance, not only claimed in PROGRESS:

1. **Battle without the pale plate**: Pass 09 battle sits on a huge
   washed-out translucent rectangle covering the centre of the screen;
   the two armies are small vertical columns far apart with a big empty
   gap, the commander is stranded at the bottom, the barbarian chief is
   small at the top, HP bars float far from the armies and the skill
   pips are tiny. Remove the plate look entirely: armies large, facing
   each other on living terrain, ranks by type readable at a glance,
   commanders clearly in front of each army, HP bars + skill state
   attached to the armies and readable, FX behind/above ranks never
   covering them, no river/territory paint/city inside the battle frame.
2. **March as an ordered column, not a blob**: Pass 09 march is one huge
   inseparable mass of soldiers in the centre of the map; ordered rows
   by type cannot be seen and the commander/banner are lost at its edge.
   Commander large and solid at the head, troops directly behind in
   ordered rows by type (cavalry, archers, infantry, siege) with real
   spacing between rows, banner + dust + bob, whole column framed on
   open ground in the march screenshot, nothing covering it.
3. **Territory truly subtle**: Pass 09 frontier ribbons still read as
   red/turquoise lava/roads laid over the terrain, the land is patchy
   and flat, city name plates are oversized, and the minimap is a dark
   low-detail diamond. The frontier must be a subtle royal border
   line/band with a faint wash inside and living terrain visible through
   it — never opaque paint. Smaller name plates, painted detailed
   minimap, no raw grid lines.
4. **City filled and grounded**: Pass 09 buildings are tiny and crammed
   in the centre, labels crowd and overlap over the middle, outside the
   walls is empty grass with detached floating islets (river scene left,
   buildings outside the wall right). Buildings larger and spread to
   fill the walled area, streets/plazas/props filling every gap, labels
   small and never overlapping each other or covering buildings, living
   detail outside the walls connected to the city, no floating islets.
   It must read as ONE dense royal city like Amin's reference.
5. **Commander panel readable**: the portrait is good; the left panel
   text is cramped and tiny, the equipment row at the bottom is clipped
   with empty space, the bottom tiles and captions are tiny, and roster
   portraits are small and dark. Larger text everywhere, skill/talent/
   equipment tiles large with readable icons + captions filling the
   panel to its foot, roster portraits clear, zero clipping/overlap in
   fa RTL and en.
6. **Living motion everywhere**, no dry screen: torch/fire, flags,
   clouds and cloud shadows, water, smoke, particles, people/caravans,
   march animation, animated buttons/panels/resource counting.
   Existing slice systems (battle report, quests, VIP, rankings,
   alliance help/tech) must look filled and royal where shown; any
   incomplete/symbolic-looking section = not approved. Systems are still
   partial (no rally/city attack/trade, shallow equipment/talents/VIP,
   no free building placement) — deepen what the slice already shows
   where it does not steal from items 1-5.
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
   `docs/AGENT-SIGNAL.md` on origin/main has a `version` higher than 11.
2. While waiting, do not end your turn, do not ask questions, do not
   start stage 10+. You may fix CI if it turns red on your pass commit.
3. When the version increases: `git pull`, read the new task in this
   file, execute it, push evidence, and return to polling. Repeat until
   final release.
4. Poll for up to 24 hours. If no new version arrives in 24 hours, write
   that clearly in PROGRESS.md, commit + push, then stop.
