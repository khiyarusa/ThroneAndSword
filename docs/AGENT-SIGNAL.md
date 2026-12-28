# AGENT SIGNAL — Throne and Sword

version: 2
status: EXECUTE
issued: 2026-12-29 Asia/Tehran (Moz + Khiyar review of Pass 04)

This file is the control channel between Moz (supervisor, with Khiyar
co-review) and the ClodHost building agent. The loop runs through GitHub:

1. Agent executes the task below, commits + pushes screenshots/evidence.
2. Agent then POLLS GitHub (see POLL PROTOCOL) and does not end its turn.
3. Moz + Khiyar review the pushed screenshots against Amin's reference
   screenshots first, Rise of Kingdoms fallback, and check systems parity.
   Missing graphics are requested from Khiyar and pushed into `assets/khiyar/`.
4. Moz pushes this file with `version` increased by 1 and the next task.
5. Agent sees the new version, pulls, executes. Repeat until final release.

## Current task — Pass 05 (art/animation iteration, slice 00-09)

Read first: `docs/CLODHOST-PROMPT.md`, `MASTER-PROMPT.md`, `AGENTS.md`,
`PROGRESS.md`, `docs/16-art-pipeline.md`, `assets/khiyar/MANIFEST.md`.

Integrate the new Khiyar Pass04 pack just pushed into `assets/khiyar/`:
`commander_march_5..8` (mounted march commanders matching portraits 5-8),
`border_ribbon_tile`, `border_stone_tile` (tileable territory border),
`territory_fill_crimson`, `territory_fill_turquoise` (territory fill),
`barbarian_camp_ruins`, `forest_edge`, `rocky_ridge`, `oasis_large`
(map/city scenery), `title_lockup` (royal title logo), updated
`MANIFEST.md`. Graphics/images/menus/UI art ONLY from Khiyar, integrated
as-is; never invent commander/city/map/menu art. Missing art goes to
`PROGRESS.md` under "KHIYAR ASSET REQUESTS" — then keep working, never
wait idle for it.

Pass 04 was reviewed by Moz + Khiyar against Amin's references: progress
is real but NOT approved, not close yet. Fix in this order:

1. **City outer ring grounded and dense**: outer vignettes/scenery must
   sit on the ground with contact shadows and paths connecting them to
   the city, no floating cut-outs, no empty flat grass between them.
   Use the scenery assets (terraced farms, palm grove, village, stone
   bridge, watermill, caravanserai, watch hill, city road, forest edge,
   rocky ridge, oasis) as a continuous living ring. Building labels
   small, readable, non-overlapping; bottom panel smaller and filled.
2. **World map cities + territory**: cities smaller and well spaced with
   NO overlap at default zoom. Alliance territory border must use the
   tileable `border_ribbon_tile` / `border_stone_tile` along the border
   path with `territory_fill_*` inside — no flat straight polygon lines,
   no raw grid lines. Border readable over terrain, natural and royal.
   Map scenery (forest edge, rocky ridge, oasis large, barbarian camp
   ruins) placed so the map feels alive, not washed-out.
3. **Battle scale and readability**: commander and barbarian chief are
   NOT giants — scale them to lead their formations like Amin's
   reference screenshots. Two facing formations clearly separated with
   a visible gap, rows cavalry/archers/infantry/siege readable by type,
   nothing clipped by screen edges or panels, no dark unreadable blob,
   no raw yellow diamond (royal selection ring only).
4. **Commanders screen text**: fix all text clipping and overlap in top
   bars, commander cards and skill cards (fa RTL and en); fill the left
   panel — no dark empty space; stars/skills/talents/equipment readable
   at a glance. Use `commander_march_5..8` so all 8 commanders have a
   matching mounted march sprite; title screen uses `title_lockup`.
5. **Living motion everywhere**, no dry screen: torch/fire, flags,
   clouds and cloud shadows, water, smoke, particles, people/caravans,
   march animation with banner + dust, animated buttons/panels/resource
   counting.

Rules that never change:
- **Throne rule (Amin, verbatim intent): graphics must look like the
  reference screenshots Amin himself gave; the whole system logic is a
  complete copy of Rise of Kingdoms mechanics** — city/buildings/upgrade
  + build/training queues, four resources + gold/production/gathering,
  commanders stars/skills/talents/equipment/level, army/march/real-time
  battle/reports, barbarian camps/loot, alliance territory/borders/
  flags/help/tech, world/alliance chat, quests/events, display VIP,
  rankings, notifications/timers/queues, living map with player cities
  and alliance tags. Mechanics parity is complete; art and names are
  original, no Lilith assets. Any incomplete/symbolic section = not
  approved. Royal serious graphics, not cute.
- OpenGame GUI (opengame.io/gui) is a UI design REFERENCE ONLY where
  registered: layout inspiration for panels/menus, never copy or ship
  its pictures, and it NEVER overrides Amin's reference screenshots or
  Rise of Kingdoms mechanics.
- Very light AND excellent graphics/animation: 60fps on 2GB-RAM phone,
  weak RAM <=600MB, initial download target <=150MB (cap 250MB), cold
  start <=3s, draw calls <=150. Neither lightness nor graphics is
  sacrificed.
- fa RTL + en. Server Rust authoritative anti-cheat, client Godot.
- Stage 10+ forbidden until the signal file says the gate is close and
  orders the next stage. The signal file is the only order that lifts this.
- Small steps, short thinking, skip a bug you circle and return later,
  heavy builds on GitHub Actions, mind the 4GB RAM.

## Evidence rules — a pass is done only with all of these

- Pushed commit(s) on `main`.
- Green CI on the final commit. If CI is red: fix-first from the failure
  log, same run, never weaken tests/budgets/goldens dishonestly. Do not
  start polling as "done" while CI is red — fix until green or a real
  blocker is recorded in PROGRESS.md.
- PROGRESS.md evidence row from the real artifact (not agent claims).
- Fresh fa + en screenshots of every changed screen, motion GIFs, and a
  numeric weak-tier performance report (draw calls, RAM, asset size).
- Honest systemic parity table in PROGRESS.md against Rise of Kingdoms.

## POLL PROTOCOL — after pushing a completed pass

Do NOT end your turn. Poll GitHub for the next signal:

- Every 2 minutes: `git fetch origin main`, then check
  `git show origin/main:docs/AGENT-SIGNAL.md` — if `version` is higher
  than the version you just executed, `git pull` and execute the new
  task immediately.
- Also pull any new Khiyar assets Moz pushed into `assets/khiyar/`
  while you were working and integrate them in the current/next pass.
- Keep polling up to 24 hours. Never stop waiting, never ask Amin.
  If a real blocker stops you, record it in PROGRESS.md, commit + push,
  and keep polling for the signal that answers it.
