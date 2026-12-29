# AGENT SIGNAL — Throne and Sword

version: 10
status: EXECUTE
issued: 2026-12-29 Asia/Tehran (Moz + Khiyar reviewed Pass 09: NOT approved, still not close to Amin's references, stage 10+ forbidden; Khiyar delivered Pass 10 pack in assets/khiyar/ — INTEGRATE it before Pass 10 evidence even if you started from v9)

This file is the control channel between Moz (supervisor, with Khiyar co-review) and the ClodHost building agent. Execute the task, push evidence, then POLL GitHub every 2 minutes for version+1; do not end your turn while waiting. CI red = fix-first, never weaken tests/budgets.

## Current task — Pass 10 (art/animation iteration, slice 00-09)

Read first: docs/CLODHOST-PROMPT.md, MASTER-PROMPT.md, AGENTS.md, PROGRESS.md, assets/khiyar/MANIFEST.md.

THRONE RULE (Amin): graphics like Amin's own reference screenshots first, Rise of Kingdoms fallback for unclear parts; whole system logic a complete copy of Rise of Kingdoms mechanics; original art/names only, no Lilith assets. Royal/serious, very light AND excellent graphics, dynamic motion everywhere, no dry screens. Graphics/images/menus/UI art only from Khiyar — integrate assets/khiyar/ as-is, never invent commander/city/map/menu art; missing/weak art goes in PROGRESS.md under KHIYAR ASSET REQUESTS. OpenGame GUI is layout reference only, never copy pictures.

Defects to fix, in priority order:
1. Battle: two dense facing armies, no pale washed page, no separated small columns; commander front and large (commander_march_full_5..8), HP bars attached to armies (hp_bar_green/red), large skill pips (skill_pip_large), unit types readable at a glance.
2. March: ordered rows — cavalry front, archers middle, infantry behind, siege last; commander(s) large mounted in front, banner readable, dust; not a blotchy mass, not hidden behind city/trees/mountains.
3. Map/territory: subtle dotted gold border + flags (border_dotted_gold), NOT garish lava ribbon; seamless continuous ground (seamless_* variants), small city name plates (city_name_plate_small), smaller non-overlapping cities with alliance tags, bright detailed minimap.
4. City: dense large buildings filling inside the wall ring, clean non-overlapping labels, streets/paving; outside the wall life — citizens, guards, carts, caravan, farm, road (citizen_walk, guard_patrol, worker_cart, camel_caravan, horse_cart, woman_water_jar, child_dog, fishing_boat) — not empty grass, not a separated island vignette.
5. Commander panel: large readable text, equipment complete and unclipped (equipment_row_large), bright large commander list (commander_list_card, portrait_frame_gold), stars/skills/talents filled, no dark empty space.
6. Systems deeper (after graphics): rally, city attack, trade, deeper equipment/talents/VIP, free building placement — full Rise of Kingdoms mechanics parity, nothing symbolic/partial.

Evidence: fa/en screenshots + motion GIFs in screenshots/khiyar-pass-10/, numeric perf in PROGRESS.md (draw calls <=150, weak RAM <=600MB, assets target <=150MB cap 250MB), pushed commit + green CI + PROGRESS evidence from the real artifact. Gate stays closed; stage 10+ forbidden until Moz+Khiyar approve and Amin approves.

## POLL PROTOCOL — do not end your turn

After pushing the pass with full evidence:

1. Every 2 minutes run `git fetch origin main` and check whether
   `docs/AGENT-SIGNAL.md` on origin/main has a `version` higher than 9.
2. While waiting, do not end your turn, do not ask questions, do not
   start stage 10+. You may fix CI if it turns red on your pass commit.
3. When the version increases: `git pull`, read the new task in this
   file, execute it, push evidence, and return to polling. Repeat until
   final release.
4. Poll for up to 24 hours. If no new version arrives in 24 hours, write
   that clearly in PROGRESS.md, commit + push, then stop.
