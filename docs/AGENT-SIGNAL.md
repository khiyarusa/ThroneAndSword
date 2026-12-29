# AGENT SIGNAL — Throne and Sword

version: 16
status: EXECUTE
issued: 2026-12-29 Asia/Tehran

Amin saw Khiyar's exact-layout target screens and said: not bad, just
make it complete, all-sided, with care to every section. Khiyar's
target screens + layout spec are now in the repo:
- `assets/khiyar/screen_city_hud_exact.webp`
- `assets/khiyar/screen_world_map_exact.webp`
- `assets/khiyar/screen_commander_exact.webp`
- `assets/khiyar/screen_alliance_exact.webp`
- `assets/khiyar/LAYOUT-SPEC.md` (element positions/sizes, 1920x1080)

## Current task — Pass 14 (exact Rise of Kingdoms rebuild)

Standing order: copy Rise of Kingdoms zero to hundred, without the
smallest difference in layout, structure, element positions/sizes,
systems and mechanics. Art/names/portraits/text/music ORIGINAL
(Khiyar art only), no Lilith assets. Amin's screenshots are no longer
the reference; Rise of Kingdoms + Khiyar's exact target screens are.

Implement the four target screens EXACTLY as composed in the Khiyar
target images and LAYOUT-SPEC.md — same HUD, same button columns,
same panels, same proportions at 1280x720 (scale the 1920x1080 spec).
Complete and all-sided, care to every section:
1. City HUD screen exactly like screen_city_hud_exact.
2. World map screen exactly like screen_world_map_exact: living
   isometric terrain, cities + alliance tags, thin red/blue territory
   borders flat on ground with rules, marches commander-front.
3. Commander screen exactly like screen_commander_exact.
4. Alliance screen exactly like screen_alliance_exact.
5. Every screen animated (buttons, panels, background life, resource
   counting, shine) + original music with evidence.
6. Systems complete RoK mechanics: city/buildings/queues, resources/
   gathering, commanders, army/march/real-time battle/reports,
   barbarians, alliance territory/help/tech, rally, city attack,
   trade, diplomacy, chat, quests/events, VIP, rankings, timers.
   List honestly in PROGRESS what is still partial.

Graphics ONLY from Khiyar. Missing art -> PROGRESS "KHIYAR ASSET
REQUESTS", keep working, never invent art.
Gate CLOSED, stage 10+ forbidden until Amin approves.
Budgets: size up to 500MB, RAM cap 800MB, 60fps weak phone, numeric
perf report. CI red = fix-first.

Evidence: fa/en screenshots in `screenshots/khiyar-pass-14/`, motion
GIFs, numeric performance, PROGRESS row, green CI. Then POLL GitHub
every 2 minutes for version > 16; do not stop while waiting.
