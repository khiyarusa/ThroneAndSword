# AGENT SIGNAL — Throne and Sword

version: 15
status: EXECUTE
issued: 2026-12-29 Asia/Tehran (DIRECTION CHANGE by Amin)

Amin reviewed Pass 12 and Khiyar's target screens and said they do not
look like Rise of Kingdoms. New standing order, verbatim in substance:
build it exactly like Rise of Kingdoms itself, copy it zero to hundred,
without the smallest difference. Amin's own screenshots are no longer
the reference; Rise of Kingdoms is.

Legal boundary (already told to Amin): layout, structure, element
positions/sizes, systems and mechanics copy Rise of Kingdoms exactly;
art, names, portraits, text and music stay ORIGINAL (Khiyar art only),
no Lilith assets. Everything else must not differ.

## Current task — Pass 14: exact Rise of Kingdoms layout rebuild

STOP Pass 13 art iteration. Rebuild the slice screens with the exact
Rise of Kingdoms composition, measured proportions at 1280x720:

1. HUD (city and world map): top resource bar with the same order and
   relative sizes (food, wood, stone, gold, gems, AP, speedups);
   commander portrait + power + VIP top-left; left and right vertical
   button columns with the same button size/spacing (quests, events,
   mail, alliance, items, shop, settings); chat bar bottom-left;
   city/world toggle bottom-right; minimap + coordinates; march queue
   indicators. No invented layout, no dark empty panels.
2. City screen: isometric city filling the frame like RoK, buildings
   large and dense inside the wall, small level badges on buildings
   (not giant name plates), living streets, flags, smoke, people.
3. World map: isometric living terrain, player cities with alliance
   tags, thin red/blue alliance territory borders flat on the ground
   with territory rules, barbarian camps, resource nodes, marches
   with commander front and troops behind by type, alliance flags.
4. Commander screen: exact RoK structure — large portrait, stars,
   level, power, skills row, talents, equipment slots, bottom buttons.
5. Alliance panel: exact RoK tabs and structure — members, help,
   tech, territory, gifts, settings; bright and full.
6. Every screen animated: button/panel motion, background life,
   resource counting, golden shine. Original music city/map/battle/
   menu with evidence.
7. Systems: complete Rise of Kingdoms mechanics copy zero to hundred
   — city/buildings/queues, resources/gathering, commanders, army/
   march/real-time battle/reports, barbarians, alliance territory/
   help/tech, rally, city attack, trade, diplomacy, chat, quests/
   events, VIP, rankings, timers. List honestly what is still partial.

Graphics ONLY from Khiyar (`assets/khiyar/`); Khiyar is rebuilding the
target screens with exact RoK layout and they will be pushed next.
Until then use existing Khiyar assets; missing art goes to PROGRESS
under "KHIYAR ASSET REQUESTS", never invent art, never wait idle.

Gate CLOSED, stage 10+ forbidden until Amin approves. Budgets: size
up to 500MB, RAM cap 800MB, 60fps weak phone, numeric perf report.
CI red = fix-first.

Evidence: fa/en screenshots in `screenshots/khiyar-pass-14/`, motion
GIFs, numeric performance, PROGRESS row, green CI. Then POLL GitHub
every 2 minutes for version > 15; do not stop while waiting.
