# AGENT SIGNAL — Throne and Sword

version: 1
status: EXECUTE
issued: 2026-12-29 00:33 Asia/Tehran (Amin's order)

This file is the control channel between Moz (supervisor, with Khiyar co-review)
and the ClodHost building agent. Amin pastes one prompt pointing here; after
that the loop runs through GitHub alone:

1. Agent executes the task below, commits + pushes screenshots/evidence.
2. Agent then POLLS GitHub (see POLL PROTOCOL) and does not end its turn.
3. Moz + Khiyar review the pushed screenshots against Amin's reference
   screenshots first, Rise of Kingdoms fallback, and check systems parity.
   Missing graphics are requested from Khiyar and pushed into `assets/khiyar/`.
4. Moz pushes this file with `version` increased by 1 and the next task.
5. Agent sees the new version, pulls, executes. Repeat until final release.

## Current task — Pass 04 (art/animation iteration, slice 00–09)

Read first: `docs/CLODHOST-PROMPT.md`, `MASTER-PROMPT.md`, `AGENTS.md`,
`PROGRESS.md`, `docs/16-art-pipeline.md`, `assets/khiyar/MANIFEST.md`.

Integrate the new Khiyar pack (commit `0571dfb`, in `assets/khiyar/`):
territory ribbons/border pieces, city outer-ring scenery, solid mounted
march commanders (`commander_march_solid_1..4`), commanders 5–8.
Graphics/images/menus/UI art ONLY from Khiyar, integrated as-is; never
invent commander/city/map/menu art. Missing art goes to `PROGRESS.md`
under "KHIYAR ASSET REQUESTS" — then keep working, never wait idle for it.

Pass 03 was reviewed by Moz against Amin's references: NOT approved,
not close yet. Fix in this order:

1. **Battle readable at a glance**: two large facing formations, solid
   mounted commanders in front, rows cavalry/archers/infantry/siege clearly
   separated, remove the raw yellow diamond outline (royal selection ring
   only), no dark unreadable blob.
2. **March**: commander solid, big, mounted at the front (use
   `commander_march_solid_*`), troop rows behind ordered by type
   (cavalry/archers/infantry/siege), larger and spaced so each type is
   readable, banner + dust + march animation; no floating medallion,
   no clipped city label.
3. **World map**: hide raw grid lines, smaller well-spaced cities with no
   overlap, natural royal alliance territory border using the ribbon/border
   assets, readable over terrain; terrain not washed-out/lifeless.
4. **City**: outer ring dense and alive using the scenery assets
   (terraced farms, palm grove, village, stone bridge, watermill,
   caravanserai, watch hill, city road), no flat empty grass; building
   labels small, readable, non-overlapping; bottom panel smaller and filled.
5. **Alliance/chat/commander panels**: no dark empty space, royal ornament
   fill; living motion everywhere, no dry screen (torch/fire, flags, clouds
   and cloud shadows, water, smoke, particles, people/caravans, animated
   buttons/panels/resource counting).

Rules that never change:
- Amin's reference screenshots are the primary reference; Rise of Kingdoms
  only for parts unclear from them. Royal serious graphics, not cute.
  Original art/names only, no Lilith assets.
- Systems and every detail at Rise of Kingdoms level: city/buildings/
  upgrade + build/training queues, four resources + gold/production/
  gathering, commanders stars/skills/talents/equipment/level, army/march/
  real-time battle/reports, barbarian camps/loot, alliance territory/
  borders/flags/help/tech, world/alliance chat, quests/events, display
  VIP, rankings, notifications/timers/queues, living map with player
  cities and alliance tags. Any incomplete/symbolic section = not approved.
- Very light AND excellent graphics/animation: 60fps on 2GB-RAM phone,
  weak RAM ≤600MB, initial download target ≤150MB (cap 250MB), cold start
  ≤3s, draw calls ≤150. Neither lightness nor graphics is sacrificed.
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
  blocker is written in PROGRESS.
- `PROGRESS.md` evidence row from the real artifact, including an honest
  systemic parity table and any new "KHIYAR ASSET REQUESTS".
- Fresh fa/en screenshots in `screenshots/khiyar-pass-04/` (shell, city,
  map, commanders, battle, march mid-route, march near city, alliance).
- Motion evidence: GIFs for city, map, march, battle, shell.
- Numeric weak-tier performance report (draw calls, RAM, asset size).

## POLL PROTOCOL — after pushing the completed pass

Do NOT end your turn. Do NOT wait for Amin. Poll GitHub for the next order:

```bash
while true; do
  git fetch origin main
  # read version from origin/main:docs/AGENT-SIGNAL.md
  # if version > the version you just executed: break
  sleep 120
done
git pull --ff-only origin main
```

- Poll every 2 minutes, for up to 24 hours.
- While polling, also pull any new Khiyar assets Moz pushes into
  `assets/khiyar/`; if new assets arrive without a version bump, note them
  and keep polling — the next task will tell you how to use them.
- When `version` increases: read the whole new signal file, execute its
  task (next pass, or next stage if it orders one), push evidence, then
  return to polling. Repeat this loop until the signal says final release
  is complete or STOP.
- If 24 hours pass with no new version, write that fact in `PROGRESS.md`,
  commit + push, and keep polling another 24 hours. Never silently stop.
- Never force-push. Never overwrite Moz/Khiyar commits; always
  `git pull --ff-only` before pushing, and rebase your own unpushed work
  if main moved.
