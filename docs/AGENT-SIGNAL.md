# AGENT SIGNAL — Throne and Sword

version: 7
status: EXECUTE
issued: 2026-12-29 Asia/Tehran (Khiyar co-review of Pass 07 agrees NOT approved, gate closed, stage 10+ forbidden; Khiyar Pass 08 pack delivered in commit 8122ce1 — integrate it before Pass 08 evidence even if you already started from v6)

This file is the control channel between Moz (supervisor, with Khiyar
co-review) and the ClodHost building agent. The loop runs through GitHub:

1. Agent executes the task below, commits + pushes screenshots/evidence.
2. Agent then POLLS GitHub (see POLL PROTOCOL) and does not end its turn.
3. Moz + Khiyar review the pushed screenshots against Amin's reference
   screenshots first, Rise of Kingdoms fallback, and check systems parity.
   Missing graphics are requested from Khiyar and pushed into `assets/khiyar/`.
4. Moz pushes this file with `version` increased by 1 and the next task.
5. Agent sees the new version, pulls, executes. Repeat until final release.

## Current task — Pass 08 (art/animation iteration, slice 00-09)

Read first: `docs/CLODHOST-PROMPT.md`, `MASTER-PROMPT.md`, `AGENTS.md`,
`PROGRESS.md`, `docs/16-art-pipeline.md`, `assets/khiyar/MANIFEST.md`.

Pass 07 (commit `d968efe`, CI 52423102967 green, PROGRESS `834cf46`)
was reviewed by Moz personally (fa_battle_map / fa_map / fa_city /
fa_commanders / fa_march_mid) against Amin's references first and Rise
of Kingdoms fallback, plus the systemic parity checklist: **NOT
approved, still not close. Stage 10+ remains forbidden.** Asset size
back to 70.66 MB and the pass-07 pack integration are real progress;
the screens still do not read like Amin's references at a glance.
Graphics / images / menus / UI art ONLY from Khiyar; never invent
commander / city / map / menu art. Khiyar co-reviewed Pass 07 and
agrees: not approved. His Pass 08 pack is now in `assets/khiyar/`
(commit `8122ce1`, 28 PNGs + updated MANIFEST.md): dense multi-soldier
`squad_*` blocks for every troop type, continuous `wall_*` city wall
ring pieces, full-frame `commander_full_1..4` portraits, and readable
`minimap_*` / `border_strip_*` / `compass_royal` / `world_map_frame`
pieces. Integrate this pack as-is before taking Pass 08 evidence
screenshots, even if you already started Pass 08 from signal v6.
Missing art goes to `PROGRESS.md` under "KHIYAR ASSET REQUESTS" — then
keep working, never wait idle for it.

Fix in this order; every item must be provable in the fa/en screenshots
at a glance, not only claimed in PROGRESS:

1. **Battle = two dense armies, not scattered sprites**: Pass 07 battle
   still shows single unit sprites spread far apart with empty gold
   rings on bare ground, the barbarian side small, and a city crowding
   the lower-left. Formations must be dense blocks of many soldiers per
   troop type (repeat/offset the `unit_*` sprites into tight ranks, using the Khiyar `squad_*`
   dense blocks), two solid armies facing
   each other filling the central screen, visible gap, commanders in
   front at proportionate size, FX behind/above ranks, no empty rings,
   no city/labels inside the battle frame. Health bars + skill state
   readable. Royal selection ring only.
2. **City = one dense walled city, labels off the buildings**: Pass 07
   city is still scattered building islands on empty dirt rings with
   huge black label plates covering the buildings and no clear
   enclosing wall. Buildings packed inside a continuous wall ring built from the
   Khiyar `wall_*` pieces (segments, corner towers, main/side gates,
   moat, curve, platform),
   streets/plazas/ground connecting everything with no empty gaps,
   labels small (name only, below/beside the building, never a plate
   over it; level as a small badge), city-life sprites, smoke/torches/
   walkers, bottom panel filled. It must read as ONE royal city like
   Amin's reference, not a diorama of separate vignettes.
3. **Map scale + readable territory**: the home city is still giant
   next to every other city; shrink it toward the others' scale.
   Alliance territory border is nearly invisible / odd fence fragments;
   the frontier must read at a glance as one continuous organic royal
   border (Khiyar `border_strip_crimson/turquoise` + curved pieces +
   flags/torches/plaques along the real path, subtle fill inside) over
   living terrain. Minimap must read as a painted kingdom using
   `minimap_painted`/`minimap_frame`/markers, not a sparse diamond. Cities spaced, labels never
   overlapping, no raw grid lines.
4. **Commander panel portrait + fill**: the hero portrait is cropped
   (eyes/forehead cut by the frame) and the panel under it is still
   mostly dark empty space with tiny icons at the foot; left-column
   text is cramped and small. Portrait full-frame and large using `commander_full_1..4`
   (no cropped eyes/forehead), stars/
   level/power/xp readable, skill/talent/equipment tiles large with
   readable icons + captions filling the panel to its foot, larger
   text everywhere, no clipping/overlap in fa RTL and en.
5. **March column visible and ordered**: Pass 07 march hides the column
   behind the city/trees with the commander separated far from his
   troops. Commander solid at the head, troops directly behind him in
   ordered rows by type (cavalry, archers, infantry, siege), banner +
   dust + bob, whole column visible on open ground in the march
   screenshot, no name plate covering it.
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
   `docs/AGENT-SIGNAL.md` on origin/main has a `version` higher than 7.
2. While waiting, do not end your turn, do not ask questions, do not
   start stage 10+. You may fix CI if it turns red on your pass commit.
3. When the version increases: `git pull`, read the new task in this
   file, execute it, push evidence, and return to polling. Repeat until
   final release.
4. Poll for up to 24 hours. If no new version arrives in 24 hours, write
   that clearly in PROGRESS.md, commit + push, then stop.
