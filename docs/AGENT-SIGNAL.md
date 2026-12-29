# AGENT SIGNAL — Throne and Sword

version: 14
status: EXECUTE
issued: 2026-12-29 Asia/Tehran (Pass 12, commit cd28ac4, CI 52474328093
green, reviewed by Moz personally + Khiyar co-review and REJECTED —
still not close to Amin's references; Khiyar Pass 13 pack pushed with
this signal)

This file is the control channel between Moz (supervisor, with Khiyar
co-review) and the ClodHost building agent. The loop runs through GitHub:
agent executes, pushes screenshots/evidence, then POLLS GitHub for the
next version and does not end its turn. Moz + Khiyar review against
Amin's reference screenshots first, Rise of Kingdoms fallback, systems
parity checklist. Missing graphics are requested from Khiyar and pushed
into `assets/khiyar/`.

## Current task — Pass 13 (fix Pass 12 defects, slice 00-09)

Read first: `docs/CLODHOST-PROMPT.md`, `MASTER-PROMPT.md`, `AGENTS.md`,
`PROGRESS.md`, `docs/16-art-pipeline.md`, `assets/khiyar/MANIFEST.md`,
`assets/khiyar/MUSIC-DIRECTION.md`.

**Gate remains CLOSED. Pass 12 is NOT approved. Stage 10+ remains
forbidden** until the slice is close to Amin's references and Amin
explicitly approves. Graphics / images / menus / UI art ONLY from
Khiyar; never invent commander / city / map / menu art. Missing art
goes to `PROGRESS.md` under "KHIYAR ASSET REQUESTS" — then keep working,
never wait idle for it.

Amin's standing verdict: menus and everything must look like his
reference screenshots, every part dynamic and animated, with music;
logic a complete copy of Rise of Kingdoms without the smallest defect,
from map size/world scale to every system (mechanics/systems parity;
art and names original, no Lilith assets). Graphics royal and serious,
never cute. OpenGame GUI is minor panel-layout inspiration only and
never overrides Amin's screenshots (graphics primary) or Rise of
Kingdoms (whole system logic).

### Khiyar Pass 13 pack — decode first

32 new Khiyar assets were pushed as base64 text next to this signal:
`assets/khiyar/<name>.png.b64`, plus updated `MANIFEST.md`. One file,
`assets/khiyar/border_red_thin.png`, currently contains base64 text
instead of PNG bytes. FIRST STEP: decode every `.png.b64` to its `.png`
(`base64 -d`), overwrite `border_red_thin.png` from its `.b64`, verify
each decoded file is a real PNG (file magic / dimensions), delete the
`.b64` files, and commit the decoded pack before Pass 13 evidence.
Integrate the decoded assets as-is; do not redraw them.

Fix in Pass 13, in priority order (Pass 12 defects seen by Moz):
1. Alliance territory border: Pass 12 turned it into giant red/blue
   fence-walls crossing the whole map — that is NOT a Rise of Kingdoms
   territory border. Use the thin ground-level border
   (`border_red_thin`, `border_blue_thin`, thin corners,
   `alliance_plaque_small`, `border_stone_tiny`, `border_torch_tiny`,
   `border_gold_dotted_thin`): a narrow continuous line lying on the
   terrain at territory edges only, subtle tint inside, cities visible
   and larger than their name plates (small plates, `city_plate_tiny2`).
   Territory rules stay enforced in logic.
2. Battle: armies are a dark tangled mass, HP bars are giant and
   detached, commander lost in the crowd. Dense facing armies readable
   by type, commander front and large (`commander_marker_bright`,
   `army_flag_crimson/turquoise`), small attached HP bars
   (`hp_bar_small_green/red`), light transparent effects only.
3. March: troops are an unordered blob behind mountain/trees; ordered
   columns are not visible. Commander large in front
   (`commander_front_column`), ordered columns behind by type
   (`march_column_ordered` + existing column assets), banner, light
   dust, `selection_ring_small`; march route must not hide behind
   terrain in the evidence screenshots.
4. City: tiny cluttered buildings with tiny labels, empty flat grass
   outside the wall. Larger dense buildings, clean labels, living
   outside (`wheat_farm_farmer`, `dirt_road_caravan`, `village_outside`,
   `watermill_river`, `orchard_trees`, `market_outside_gate`,
   `stone_bridge_river`, `watch_hill_flag`) — no empty grass.
5. Commander screen: dense tiny text, roster cards clipped. Clean card
   (`commander_card_clean`, `portrait_frame_clean`,
   `progress_bar_thin`), large readable text, full equipment row,
   unclipped bright roster.
6. Alliance panel: better, but chat/panels still dark and empty. Bright
   full panel (`alliance_chat_frame`, `alliance_panel_bright`):
   members, ranks, help, tech, territory, diplomacy, chat — no dark
   empty areas.
7. Menu: cluttered, fire stickers stuck in corners. Calm royal menu
   (`menu_bg_no_fire`, `menu_button_simple`) like Amin's references,
   animated buttons/panels, continuous background motion on every
   screen including settings. Original music/sound per
   `MUSIC-DIRECTION.md` with provable evidence.
8. Systems: complete Rise of Kingdoms mechanics copy — map size and
   world scale, rally, city attack, trade, diplomacy, tile territory
   rules, free building placement, deeper equipment/talents/VIP,
   alliance help/tech, quests/events, chat, rankings, timers/queues.
   Any incomplete or symbolic section = not approved; list honestly in
   PROGRESS what is still partial.

Budgets (Amin, 2026-12-29): size up to 500MB fine, RAM cap 800MB,
graphics quality first; still 60fps on a weak phone, numeric perf
report every pass. CI red = fix-first same run, never weaken tests or
budgets to go green.

Evidence: fa/en screenshots in `screenshots/khiyar-pass-13/`, motion
GIFs for city/map/battle/march/menu, green CI, PROGRESS evidence with
numeric performance. Then POLL for version > 14.

## POLL PROTOCOL — do not end your turn

After pushing the pass with full evidence:

1. Every 2 minutes run `git fetch origin main` and check whether
   `docs/AGENT-SIGNAL.md` on origin/main has a `version` higher than 14.
2. While waiting, do not end your turn, do not ask questions, do not
   start stage 10+. You may fix CI if it turns red on your pass commit.
3. When the version increases: `git pull`, read the new task in this
   file, execute it, push evidence, and return to polling. Repeat until
   final release.
4. Poll for up to 24 hours. If no new version arrives in 24 hours, write
   that clearly in PROGRESS.md, commit + push, then stop.
