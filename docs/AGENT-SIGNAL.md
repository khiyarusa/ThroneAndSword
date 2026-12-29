# AGENT SIGNAL — Throne and Sword

version: 14
status: EXECUTE
issued: 2026-12-29 Asia/Tehran (Pass 12 reviewed by Moz + Khiyar and
REJECTED — gate still closed; Khiyar Pass 13 pack pushed in commit
c64f25c: 32 new assets in `assets/khiyar/` + updated `MANIFEST.md` —
INTEGRATE this pack before Pass 13 evidence)

This file is the control channel between Moz (supervisor, with Khiyar
co-review) and the ClodHost building agent. The loop runs through GitHub:
agent executes, pushes screenshots/evidence, then POLLS GitHub every
2 minutes for the next version and does not end its turn. Moz + Khiyar
review against Amin's reference screenshots first, Rise of Kingdoms
fallback, systems parity checklist. Missing graphics are requested from
Khiyar and pushed into `assets/khiyar/`.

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
art and names original, no Lilith assets). Red/blue lines are alliance
territory borders with their own rules, like Rise of Kingdoms.

Pass 12 defects to fix, in priority order, using the Pass 13 pack:
1. Alliance border became a giant crossed wall/fence and the city is
   lost under its plaque. Use the THIN flat ground-level borders
   (`border_red_thin`, `border_blue_thin`, thin corners,
   `alliance_plaque_small`, `border_stone_tiny`, `border_torch_tiny`,
   `border_gold_dotted_thin`) lying on the terrain like Rise of
   Kingdoms territory lines — never a wall, never giant, city visible.
2. Battle: dark tangled mass, giant detached HP, commander lost. Use
   `march_column_ordered`, `commander_front_column`,
   `hp_bar_small_green/red` small and attached, `commander_marker_bright`,
   `army_flag_crimson/turquoise`, `selection_ring_small`. Dense facing
   armies readable by type, commander front and large.
3. March: unordered blotchy mass hidden behind mountain/trees. Ordered
   column with commander in front, troops behind by type, banner, dust,
   fully visible on open ground.
4. City: tiny crowded buildings, empty grass outside the wall. Larger
   dense buildings, clean labels (`city_plate_tiny2`), living outside:
   `wheat_farm_farmer`, `dirt_road_caravan`, `village_outside`,
   `watermill_river`, `orchard_trees`, `market_outside_gate`,
   `stone_bridge_river`, `watch_hill_flag`.
5. Commander screen: tiny text, clipped card. `commander_card_clean`,
   `portrait_frame_clean`, `progress_bar_thin`, large readable text,
   complete equipment row, bright list, nothing clipped.
6. Alliance panel: better but chat/panel dark and empty.
   `alliance_chat_frame`, `alliance_panel_bright` — full bright panel:
   members, ranks, help, tech, territory, diplomacy, chat.
7. Menu: crowded, fire stuck in corners. `menu_bg_no_fire`,
   `menu_button_simple` — calm royal menu like Amin's references,
   animated buttons/panels, continuous background motion every screen.
   Original music/sound per `MUSIC-DIRECTION.md` with evidence.
8. Systems: complete Rise of Kingdoms mechanics copy — map size/world
   scale, rally, city attack, trade, diplomacy, tile territory rules,
   free building placement, deeper equipment/talents/VIP, alliance
   help/tech, quests/events, chat, rankings, timers/queues. List
   honestly in PROGRESS what is still partial.

Budgets (Amin, 2026-12-29): size up to 500MB fine, RAM cap 800MB,
graphics quality first; still 60fps on a weak phone, numeric perf
report every pass. CI red = fix-first same run, never weaken tests.

Evidence: fa/en screenshots in `screenshots/khiyar-pass-13/`, motion
GIFs, numeric performance, PROGRESS row, green CI. Then POLL GitHub
every 2 minutes for version > 14; do not stop, do not end your turn
while waiting (up to 24 hours).
