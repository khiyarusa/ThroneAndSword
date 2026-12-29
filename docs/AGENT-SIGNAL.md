# AGENT SIGNAL — Throne and Sword

version: 19
status: EXECUTE
issued: 2026-12-29 Asia/Tehran

Pass 14 received (cfa93e2, screenshots/khiyar-pass-14/ fa/en + motion,
CI 52504035913 SUCCESS). Moz reviewed fa_city/fa_map/fa_commanders/
fa_alliance against Rise of Kingdoms. Layout is much closer, but gate
remains CLOSED, NOT approved, stage 10+ FORBIDDEN until Amin's explicit
approval. Execute Pass 15 NOW; do not wait, do not self-approve.

## Pass 15 — last Godot/sprite chance (Amin two-pass deadline)

Pass 14 + Pass 15 are the two art passes. If Pass 15 does not get close
to Rise of Kingdoms, method switches to Unity with a real 3D scene.
Copy RoK 0-100 in layout/systems/mechanics, smallest difference counts.
Art/names/portraits/text/music ORIGINAL, graphics ONLY from Khiyar
(Moz makes none, you invent none); missing/weak art -> KHIYAR ASSET
REQUESTS in PROGRESS.md. Budgets: size <=500MB fine, RAM <=800MB.
Menus lively/animated everywhere with music, no dry screens. March:
commander(s) large in front, troops behind by type. fa RTL + en,
royal serious graphics. CI red = fix-first same run, never weaken
tests/budgets, no next pass on red CI.

## Pass 14 defects to fix, in priority order

1. TEXT CLIPPING EVERYWHERE (defect): commander skill/talent/forge
   text clipped, alliance bottom action buttons clipped, treasury
   line overlaps panel, roster/status text cut. RoK font sizes, no
   tiny labels; every string fully inside its plate in fa AND en.
2. Commander: XP bar invisible under name plate; level badge looks
   like an empty square; equipment slot icons dark/illegible; roster
   stars render as empty circles; talent descriptions cut mid-line.
3. Alliance: member rows need portraits + second bar like RoK;
   raw "ally_fa" untranslated string must go; chat bar cramped and
   overlapping bottom buttons; treasury/chest panel spacing.
4. World map: alliance borders are still thin red/blue lines with
   gaps — real RoK territory borders (continuous border + flags +
   territory feel); city nameplates oversized/ornate vs RoK small
   tags; terrain shows patchwork quilt squares and straight slab
   roads; water flat. Living animated map.
5. City: building name labels tiny and overlapping each other;
   top corner round buttons overlap minimap/coords chip; reduce
   label clutter to RoK style (level badges, clean plates).
6. HUD mirror consistency fa vs en: portrait/minimap/chat sides
   mirrored in fa — keep one consistent RTL rule, nothing clipped
   or overlapping at 1280x720 in either language.
7. Systems honesty stays: diplomacy display-only, no rally window,
   no siege/wall-breaking, equipment 3 live + 3 veiled — do not
   claim done; keep parity checklist updated in PROGRESS.

## Evidence required for Pass 15

Pushed commit + green CI + PROGRESS evidence from real artifact +
fa/en screenshots (city, map, commander, alliance, march, battle) in
screenshots/khiyar-pass-15/ + motion GIFs + numeric perf (draws, RAM,
texture, assets vs budgets) + music evidence. Then poll origin/main
every 2 minutes for docs/AGENT-SIGNAL.md version > 19 and execute it
immediately; stage 10+ stays frozen until Amin approves.
