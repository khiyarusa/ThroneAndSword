# AGENT SIGNAL — Throne and Sword

version: 13
status: EXECUTE
issued: 2026-12-29 Asia/Tehran (Pass 11 reviewed by Moz + Khiyar and
REJECTED — still dry; Khiyar Pass 12 pack pushed in the previous commit:
32 new assets in `assets/khiyar/` + updated `MANIFEST.md` — INTEGRATE
this pack before Pass 12 evidence)

This file is the control channel between Moz (supervisor, with Khiyar
co-review) and the ClodHost building agent. The loop runs through GitHub:
agent executes, pushes screenshots/evidence, then POLLS GitHub for the
next version and does not end its turn. Moz + Khiyar review against
Amin's reference screenshots first, Rise of Kingdoms fallback, systems
parity checklist. Missing graphics are requested from Khiyar and pushed
into `assets/khiyar/`.

## Current task — Pass 12 (fix dryness, slice 00-09)

Read first: `docs/CLODHOST-PROMPT.md`, `MASTER-PROMPT.md`, `AGENTS.md`,
`PROGRESS.md`, `docs/16-art-pipeline.md`, `assets/khiyar/MANIFEST.md`,
`assets/khiyar/MUSIC-DIRECTION.md`.

**Gate remains CLOSED. Pass 11 is NOT approved. Stage 10+ remains
forbidden** until the slice is close to Amin's references and Amin
explicitly approves. Graphics / images / menus / UI art ONLY from
Khiyar; never invent commander / city / map / menu art. Missing art
goes to `PROGRESS.md` under "KHIYAR ASSET REQUESTS" — then keep working,
never wait idle for it.

Amin's standing verdict: menus and everything must look like his
reference screenshots, every part dynamic and animated, with music;
logic a complete copy of Rise of Kingdoms without the smallest defect,
from map size/world scale to every system (mechanics/systems parity;
art and names original, no Lilith assets). Red/blue lines are alliance
territory borders with their own rules, like Rise of Kingdoms — not
decoration, not lava ribbons.

Fix in Pass 12, in priority order:
1. Battle: light transparent smoke/dust only (`fx_smoke_light`,
   `fx_march_dust_light`, `fx_sword_clash`) — armies dense, facing,
   readable by type, commander front and large, HP attached. No dark
   tangled mass, no pale empty plane.
2. March: solid opaque mounted commander (`commander_solid_crimson/
   turquoise`) large in front, ordered columns behind by type
   (`column_cavalry_ordered`, `column_archers_ordered`,
   `column_infantry_ordered`), banner and light dust, never a blotchy
   mass or ghost.
3. Alliance territory: continuous red/blue borders
   (`border_red_continuous`, `border_blue_continuous`, corners,
   `border_gate_flag`, `border_watchtower`, `border_stone_emblem`,
   `border_torches`) with flags, plaque and territory rules enforced
   in logic; subtle ground tint, small nameplates, bright minimap.
4. City: clean non-overlapping labels (`city_name_plate_tiny`), large
   dense buildings inside the wall, living streets/gardens
   (`city_street_crowd`, `city_garden_trees`) and life outside the
   wall (`farm_outside_wall`, `road_caravan_outside`) — no empty
   grass, no separate islands.
5. Commander screen: full unclipped card (`commander_card_full`),
   large readable text, complete equipment row, bright list.
6. Alliance panel full (`alliance_hall_large`, `alliance_flag_emblem`,
   `alliance_member_frame`, `alliance_rank_badge`, `alliance_chest`,
   `alliance_territory_map`, `diplomacy_shield`,
   `alliance_festival_banner`): members, ranks, help, tech, territory,
   diplomacy — no dark empty bottom.
7. Calm royal menu (`menu_bg_calm`, `menu_corner_gold`) like Amin's
   references, animated buttons/panels, continuous background motion
   on every screen including settings. Original music/sound per
   `MUSIC-DIRECTION.md` with provable evidence (files + playback code
   + settings toggle), city/map/battle/menu/victory.
8. Systems: complete Rise of Kingdoms mechanics copy — map size and
   world scale, rally, city attack, trade, diplomacy, territory rules,
   free building placement, deeper equipment/talents/VIP, alliance
   help/tech, quests/events, chat, rankings, timers/queues. Any
   incomplete or symbolic section = not approved; list honestly in
   PROGRESS what is still partial.

Budgets (Amin, 2026-12-29): size up to 500MB fine, RAM cap 800MB,
graphics quality first; still 60fps on a weak phone, numeric perf
report every pass. CI red = fix-first same run, never weaken tests or
budgets to go green.

Evidence: fa/en screenshots in `screenshots/khiyar-pass-12/`, motion
GIFs for city/map/battle/march/menu, green CI, PROGRESS evidence with
numeric performance. Then POLL for version > 13.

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
