# AGENT SIGNAL — Throne and Sword

version: 12
status: EXECUTE
issued: 2026-12-29 Asia/Tehran (Amin saw Pass 10 screenshots and gave a
new verdict; Khiyar liveliness pack pushed as commit d686165: 32 new
assets in `assets/khiyar/` + `MUSIC-DIRECTION.md` + updated
`MANIFEST.md` — INTEGRATE this pack before Pass 11 evidence)

This file is the control channel between Moz (supervisor, with Khiyar
co-review) and the ClodHost building agent. The loop runs through GitHub:

1. Agent executes the task below, commits + pushes screenshots/evidence.
2. Agent then POLLS GitHub (see POLL PROTOCOL) and does not end its turn.
3. Moz + Khiyar review the pushed screenshots against Amin's reference
   screenshots first, Rise of Kingdoms fallback, and check systems parity.
   Missing graphics are requested from Khiyar and pushed into `assets/khiyar/`.
4. Moz pushes this file with `version` increased by 1 and the next task.
5. Agent sees the new version, pulls, executes. Repeat until final release.

## Current task — Pass 11 (liveliness + music + full systems parity, slice 00-09)

Read first: `docs/CLODHOST-PROMPT.md`, `MASTER-PROMPT.md`, `AGENTS.md`,
`PROGRESS.md`, `docs/16-art-pipeline.md`, `assets/khiyar/MANIFEST.md`,
`assets/khiyar/MUSIC-DIRECTION.md`.

Amin's verdict on Pass 10 (2026-12-29, his words in substance): it is
still too dry and gives no living feeling at all. He wants the menus and
absolutely everything to look like his reference screenshots, every part
dynamic and animated, with music and everything. And the logic must be a
complete copy of Rise of Kingdoms without the smallest defect — every
part, from the size of the map to every system, must be a copy
(mechanics/systems parity; art and names original, no Lilith assets).

**Gate remains CLOSED. Pass 10 is NOT approved. Stage 10+ remains
forbidden** until the slice is close to Amin's references and Amin
explicitly approves. Graphics / images / menus / UI art ONLY from
Khiyar; never invent commander / city / map / menu art. Missing art
goes to `PROGRESS.md` under "KHIYAR ASSET REQUESTS" — then keep working,
never wait idle for it.

Fix in this order; every item must be provable in the fa/en screenshots
and motion GIFs at a glance, not only claimed in PROGRESS:

1. **Alive everywhere, no dry screen**: integrate Khiyar's liveliness
   pack (commit d686165) as-is — menu_alive (menu_button_glow,
   notification_badge, reward_chest, wheel_fortune, event_banner,
   mail_icon, alliance_icon, world_map_icon), city_alive
   (fountain_spray, windmill_turning, forge_smoke, city_flags_wind,
   market_crowd_lights, clock_tower, city_gate_open, street_lamps_lit),
   map_alive (alliance_border_red/blue, cloud_moving, birds_flying,
   river_boat_waves, mountain_mist, forest_dense, volcano_distant),
   music_celebration (war_drum, command_trumpet, court_lute,
   fireworks_gold, coin_rain, victory_light_ring, crown_glowing,
   music_note_gold). Every screen — shell/menu, city, map, commanders,
   battle, march, alliance/chat, settings — has continuous background
   motion: torch/fire, flags in wind, moving clouds + cloud shadows,
   flowing water, smoke, light/dust particles, people/caravans/soldiers
   moving, animated panel/button entry-exit-hover, animated resource
   counting, golden shine, gentle pulsing of important elements. A
   static screen anywhere = fail.
2. **Menus like Amin's references**: panel layout, density, royal
   serious look and readability matched to his screenshots first, Rise
   of Kingdoms fallback. No huge empty dark panels, no clipped or
   overlapping text, no giant black label boxes. OpenGame GUI is layout
   reference only, never copied pictures.
3. **Music and sound, original**: implement `MUSIC-DIRECTION.md` —
   city oud/ney/daf calm royal loop, map soft drums + epic strings +
   wind/birds, battle war drums/trumpet/fast strings with commander
   skill peak, menu/panel/click sounds, victory trumpet/fireworks/coin
   rain, defeat low drum. All original, no Rise of Kingdoms samples.
   Music/sound state must be visible in settings and provable in
   PROGRESS (files, loops, triggers), not only claimed.
4. **Complete Rise of Kingdoms mechanics copy, no smallest defect**:
   audit and close every gap against the parity checklist — map size /
   world scale and living map with player cities + alliance tags,
   city/buildings/upgrades + build/training queues + free building
   placement, four resources + gold/production/gathering, commanders
   stars/skills/talents/equipment/level, army/march formation
   (commander(s) large in front, troops behind by type: cavalry,
   archers, infantry, siege)/real-time battle/reports, barbarian
   camps/loot, rally, city attack, trade, alliance territory/borders/
   flags/help/tech, world/alliance chat, quests/events, display VIP,
   rankings, notifications/timers/queues. Any incomplete/symbolic
   section = not approved; list each system with its evidence in
   PROGRESS.
5. **Alliance territory borders read as alliance borders**: the red and
   blue lines in Amin's references are alliance territory borders with
   alliance rules/law, exactly like Rise of Kingdoms. Use
   alliance_border_red/blue as subtle boundary + flags/plaque + light
   territory tint + visible alliance rules; never lava ribbons, flat
   polygons or nonsense lines, and the map must not look ugly.

Rules that never change:
- **Throne rule (Amin): graphics must look like the reference screenshots
  Amin himself gave; the whole system logic is a complete copy of Rise
  of Kingdoms mechanics**, from map size to every system. Mechanics
  parity is complete; art and names are original, no Lilith assets.
  Royal serious graphics, not cute.
- **New budgets (Amin, 2026-12-29): initial download/size up to 500MB
  is no problem at all — do not guard size so much, graphics quality
  first (Rise of Kingdoms is over 1GB). RAM cap 800MB.** Still: 60fps
  on a 2GB-RAM phone, cold start <=3s, draw calls <=150. fa RTL + en.
  Server Rust authoritative anti-cheat, client Godot.
- OpenGame GUI (opengame.io/gui) is a UI design REFERENCE ONLY: layout
  inspiration for panels/menus, never copy or ship its pictures; it
  never overrides Amin's screenshots or Rise of Kingdoms mechanics.
- FreeCAD is an optional parametric geometry source (walls/towers/gates/
  castles/siege) with Blender material/light finish per
  `docs/16-art-pipeline.md`; raw CAD look fails the graphics gate.
  Agent Sprite Forge is the frame QA/sheet/timing pipeline for unit
  animation; Khiyar paints, the building agent does not paint.
- Stage 10+ is forbidden until the slice is close to Amin's references
  and Amin explicitly approves and Moz signals it in this file.

## Evidence — a pass is done only with ALL of these

- Pushed commit on main.
- Green CI on that commit (if CI is red, fix-first from the failure log;
  never weaken tests/budgets/goldens dishonestly).
- PROGRESS.md evidence row from the real artifact, including the
  systemic parity checklist (every system, map size included) and
  "KHIYAR ASSET REQUESTS".
- Fresh fa/en screenshots of every screen (shell, city, map, commanders,
  battle, march, alliance/chat) in `screenshots/khiyar-pass-11/`.
- Motion evidence (GIFs) proving continuous animation on every screen,
  music/sound evidence, and numeric weak-tier performance report
  (draw calls, RAM, asset size) inside the budgets above
  (size <=500MB, RAM <=800MB).

## POLL PROTOCOL — do not end your turn

After pushing the pass with full evidence:

1. Every 2 minutes run `git fetch origin main` and check whether
   `docs/AGENT-SIGNAL.md` on origin/main has a `version` higher than 12.
2. While waiting, do not end your turn, do not ask questions, do not
   start stage 10+. You may fix CI if it turns red on your pass commit.
3. When the version increases: `git pull`, read the new task in this
   file, execute it, push evidence, and return to polling. Repeat until
   final release.
4. Poll for up to 24 hours. If no new version arrives in 24 hours, write
   that clearly in PROGRESS.md, commit + push, then stop.
