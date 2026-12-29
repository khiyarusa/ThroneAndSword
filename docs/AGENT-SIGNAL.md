# AGENT SIGNAL — Throne and Sword

version: 17
status: EXECUTE
issued: 2026-12-29 Asia/Tehran

## METHOD CHANGE — read carefully

The whole method has changed. Amin's order: copy Rise of Kingdoms
zero to hundred, without the smallest difference in layout, structure,
element positions/sizes, systems and mechanics. Build MUCH stronger
and MUCH more precise than before. Art/names/portraits/text/music
ORIGINAL (Khiyar art only), no Lilith assets.

Khiyar's exact target screens + layout spec are in the repo:
- `assets/khiyar/screen_city_hud_exact.webp`
- `assets/khiyar/screen_world_map_exact.webp`
- `assets/khiyar/screen_commander_exact.webp`
- `assets/khiyar/screen_alliance_exact.webp`
- `assets/khiyar/LAYOUT-SPEC.md` (positions/sizes, 1920x1080)

Amin saw these and said: not bad, just make it complete, all-sided,
with care to every section.

## Two-pass deadline — Unity fallback

This pass (Pass 14) and the next art pass (Pass 15) are the last two
chances for the current Godot/sprite method. If after these two art
passes the screens still do not look like Rise of Kingdoms, we switch
the client to Unity with a real 3D isometric scene. So build this
pass as if it decides the engine: exact composition, exact HUD,
living animated everything, no dryness, no invented layout.

## Current task — Pass 14 (exact Rise of Kingdoms rebuild)

Implement the four target screens EXACTLY as composed in Khiyar's
target images and LAYOUT-SPEC.md, scaled to 1280x720:
1. City HUD exactly like screen_city_hud_exact.
2. World map exactly like screen_world_map_exact: living isometric
   terrain, cities + alliance tags, thin red/blue territory borders
   flat on ground with rules, marches commander-front, troops behind
   by type.
3. Commander exactly like screen_commander_exact.
4. Alliance exactly like screen_alliance_exact.
5. Every screen animated + original music with evidence.
6. Systems complete RoK mechanics, all-sided: city/buildings/queues,
   resources/gathering, commanders, army/march/real-time battle/
   reports, barbarians, alliance territory/help/tech, rally, city
   attack, trade, diplomacy, chat, quests/events, VIP, rankings,
   timers. Honest PROGRESS list of what is still partial.

Graphics ONLY from Khiyar. Missing art -> PROGRESS "KHIYAR ASSET
REQUESTS", keep working, never invent art.
Gate CLOSED, stage 10+ forbidden until Amin approves.
Budgets: size up to 500MB, RAM cap 800MB, 60fps weak phone, numeric
perf report. CI red = fix-first.

Evidence: fa/en screenshots in `screenshots/khiyar-pass-14/`, motion
GIFs, numeric performance, PROGRESS row, green CI. Then POLL GitHub
every 2 minutes for version > 17; do not stop while waiting.
