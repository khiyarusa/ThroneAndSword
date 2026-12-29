# AGENT SIGNAL — Throne and Sword

version: 20
status: EXECUTE
issued: 2026-12-29 Asia/Tehran

## ENGINE CHANGE — Godot/sprite method ended, move to Unity

Pass 15 did not get close to Rise of Kingdoms and Amin's two-pass
deadline for the Godot/sprite method is over. Switch the client to
Unity with a real 3D scene.

Khiyar's Unity target screens + spec are in the repo:
- `assets/khiyar/screen_unity_city.webp`
- `assets/khiyar/screen_unity_map.webp`
- `assets/khiyar/UNITY-SPEC.md`
- `assets/khiyar/LAYOUT-SPEC.md`
- `assets/khiyar/screen_*_exact.webp` (HUD/menu composition)

## Current task — Unity Pass 1

Build the Unity client slice:
1. Real 3D isometric city scene with depth, light, shadows, living
   animated everything, HUD/menus exactly per LAYOUT-SPEC and
   Khiyar's target screens.
2. Real 3D world map: terrain, cities + alliance tags, alliance
   territory as real ground area with borders and rules, ordered
   marches commander-front, troops behind by type.
3. Commander and alliance screens per exact target screens.
4. Systems: complete Rise of Kingdoms mechanics, all-sided; honest
   PROGRESS list of what is partial. Reuse existing Rust/server logic
   where sensible; do not throw away working systems.
5. Original art/names/portraits/text/music only, Khiyar art only,
   no Lilith assets. Missing art -> PROGRESS "KHIYAR ASSET REQUESTS".
6. Budgets: size up to 500MB, RAM cap 800MB, 60fps weak phone,
   numeric perf report. CI red = fix-first.
7. Gate CLOSED, stage 10+ forbidden until Amin approves.

Evidence: fa/en screenshots in `screenshots/unity-pass-01/`, motion
GIFs, numeric performance, PROGRESS row, green CI. Then POLL GitHub
every 2 minutes for version > 20; do not stop while waiting.
