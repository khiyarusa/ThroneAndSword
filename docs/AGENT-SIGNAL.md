# AGENT SIGNAL — Throne and Sword

version: 3
status: EXECUTE
issued: 2026-12-29 Asia/Tehran (Moz + Khiyar review of Pass 05)

This file is the control channel between Moz (supervisor, with Khiyar
co-review) and the ClodHost building agent. The loop runs through GitHub:

1. Agent executes the task below, commits + pushes screenshots/evidence.
2. Agent then POLLS GitHub (see POLL PROTOCOL) and does not end its turn.
3. Moz + Khiyar review the pushed screenshots against Amin's reference
   screenshots first, Rise of Kingdoms fallback, and check systems parity.
   Missing graphics are requested from Khiyar and pushed into `assets/khiyar/`.
4. Moz pushes this file with `version` increased by 1 and the next task.
5. Agent sees the new version, pulls, executes. Repeat until final release.

## Current task — Pass 06 (art/animation iteration, slice 00-09)

Read first: `docs/CLODHOST-PROMPT.md`, `MASTER-PROMPT.md`, `AGENTS.md`,
`PROGRESS.md`, `docs/16-art-pipeline.md`, `assets/khiyar/MANIFEST.md`.

Integrate the new Khiyar Pass 05 pack just pushed into `assets/khiyar/`
(commit 876447d): 12 extra buildings (academy, stable, forge,
archer_tower, treasury, alliance_hall, bathhouse, library, mint, harbor,
horse_farm, moat_wall), 12 skill/equipment icons (skill_sword,
skill_shield, skill_bow, skill_spear, equip_helmet, equip_armor,
equip_boots, equip_gloves, equip_necklace, equip_ring, skill_book,
potion), battle assets (fx_arrow_volley, fx_shield_wall, fx_smoke_fire,
fx_banner_break, barbarian_cavalry, archers_release, spearmen_charge,
infantry_column), map extras (walled_pass, great_bridge, ford,
road_segment, alliance_banner_structure, lighthouse, abandoned_mine,
caravan_camp), updated `MANIFEST.md`. Graphics/images/menus/UI art ONLY
from Khiyar, integrated as-is; never invent commander/city/map/menu art.
Missing art goes to `PROGRESS.md` under "KHIYAR ASSET REQUESTS" — then
keep working, never wait idle for it.

Pass 05 was reviewed by Moz + Khiyar against Amin's references: NOT
approved, not close yet. Fix in this order:

1. **Battle large and readable**: two large facing formations readable at
   a glance — not tiny, not clipped by screen edges or panels. Solid
   mounted commanders in front, rows cavalry/archers/infantry/siege
   clearly separated and readable by type, visible gap between armies,
   no dark unreadable blob, no raw yellow diamond (royal selection ring
   only). Use the new battle assets (arrow volley, shield wall,
   smoke/fire, banner break, barbarian cavalry, archers release,
   spearmen charge, infantry column) as living battle FX.
2. **World map territory natural**: the map must NOT be buried under a
   flat red-brown polygon. Alliance territory is a natural royal border
   (tileable ribbon/stone border along the path, subtle fill inside)
   readable over living terrain. Cities well spaced, labels never
   overlapping at default zoom, no raw grid lines. Place the new map
   extras (walled pass, great bridge, ford, road segment, alliance
   banner structure, lighthouse, abandoned mine, caravan camp) so the
   map feels alive.
3. **City dense and grounded**: the city must NOT be an island vignette
   floating on empty grass. Continuous dense grounded city: buildings
   (including the 12 new extra buildings) on streets/plazas with contact
   shadows, outer ring scenery connected by paths, city-life sprites,
   small readable non-overlapping labels, bottom panel smaller and
   filled.
4. **Commander panel filled**: no dark empty space. Fill the panel with
   stars/skills/talents/equipment using the new skill/equipment icons,
   readable at a glance, no text clipping or overlap (fa RTL and en).
5. **Living motion everywhere**, no dry screen: torch/fire, flags,
   clouds and cloud shadows, water, smoke, particles, people/caravans,
   march animation with banner + dust, animated buttons/panels/resource
   counting.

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
- PROGRESS.md evidence row from the real artifact.
- Fresh fa/en screenshots of every screen (shell, city, map, commanders,
  battle, march, alliance/chat).
- Motion evidence (GIFs) and numeric weak-tier performance report
  (draw calls, RAM, asset size) inside the budgets above.

## POLL PROTOCOL — do not end your turn

After pushing the pass with full evidence:

1. Every 2 minutes run `git fetch origin main` and check whether
   `docs/AGENT-SIGNAL.md` on origin/main has a `version` higher than 3.
2. While waiting, do not end your turn, do not ask questions, do not
   start stage 10+. You may fix CI if it turns red on your pass commit.
3. When the version increases: `git pull`, read the new task in this
   file, execute it, push evidence, and return to polling. Repeat until
   final release.
4. Poll for up to 24 hours. If no new version arrives in 24 hours, write
   that clearly in PROGRESS.md, commit + push, then stop.
