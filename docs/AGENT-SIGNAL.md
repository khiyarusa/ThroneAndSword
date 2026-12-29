# AGENT SIGNAL — Throne and Sword

version: 18
status: EXECUTE
issued: 2026-12-29 Asia/Tehran

Pass 13 received (e4d8e81, screenshots/khiyar-pass-13/ fa/en + motion).
Gate remains CLOSED, not approved, stage 10+ FORBIDDEN until Amin's
explicit approval. This v18 re-issues signal v17 unchanged in substance
because v17's poll text said wait for version > 17: execute Pass 14 NOW.

## Pass 14 — exact Rise of Kingdoms copy, method change (Amin)

Copy Rise of Kingdoms zero to hundred, without the smallest difference
in layout, structure, element positions/sizes, systems and mechanics.
Build MUCH stronger and MUCH more precise than before. Art/names/
portraits/text/music ORIGINAL (Khiyar art only, Moz makes no graphics),
no Lilith assets. Missing/weak assets: request under
"KHIYAR ASSET REQUESTS" in PROGRESS.md, never invent commander/city/
map/menu art yourself.

Khiyar's exact target screens + layout spec are in the repo:
- assets/khiyar/screen_city_hud_exact.webp
- assets/khiyar/screen_world_map_exact.webp
- assets/khiyar/screen_commander_exact.webp
- assets/khiyar/screen_alliance_exact.webp
- assets/khiyar/LAYOUT-SPEC.md (positions/sizes, 1920x1080)
Implement those screens exactly, complete and all-sided, every part
precise. Alliance territory borders must be real RoK-style borders.
Menus lively, animated, dynamic everywhere with music; no dry screens.
Complete RoK logic/systems. March: commander(s) large in front, troops
behind by type. Royal serious graphics, fa RTL + en.

Budgets (Amin, raised): total size up to 500MB is fine, do not guard
size; RAM cap 800MB. Light and excellent-looking at once.

Two-pass deadline (Amin): Pass 14 and Pass 15 are the last chance for
the Godot/sprite method. If after two art passes we get nowhere, we
switch method to Unity with a real 3D scene. Make Pass 14 count.

## Evidence + CI

Pass done only with pushed commit + green CI + PROGRESS evidence from
the real artifact + fa/en screenshots + motion evidence + numeric
performance. CI red = fix-first in the same run, do not weaken tests/
budgets. Note: CI on e4d8e81 was still running when this signal was
issued; if it goes red (e.g. PIL UnidentifiedImageError on a Khiyar
PNG that is still base64 text), decode/fix that first, then Pass 14.

## Poll protocol

After finishing and pushing Pass 14 with evidence, stay in the same
turn and poll GitHub every 2 minutes (git fetch origin main) until
docs/AGENT-SIGNAL.md version > 18, then pull and execute it. Do not
stop, do not self-approve the gate, do not start stage 10+.
