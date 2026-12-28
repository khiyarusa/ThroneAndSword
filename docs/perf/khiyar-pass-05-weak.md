# Khiyar Pass 05 — weak-tier performance (1280x720, quality=weak, fa, gl_compatibility llvmpipe)

Same honest caveat as prior passes: the measuring host has no GPU; Godot runs on Mesa llvmpipe (software CPU rasteriser), so FPS/p95 here is a CPU floor and NOT representative of a 2 GB Android GPU. Budgets measured: draw calls <= 150, static RAM <= 600 MB, texture memory <= 256 MB, raw client assets target <= 150 MB (cap 250 MB).

| Screen | Draw calls | Texture MB | Static RAM MB | p50 ms | p95 ms | fps (llvmpipe floor) |
|---|---:|---:|---:|---:|---:|---:|
| shell | 80 | 174.1 | 76.9 | 45.8 | 50.1 | 21.8 |
| chronicle | 72 | 174.5 | 77.1 | 18.5 | 20.9 | 53.4 |
| gate | 80 | 174.1 | 76.9 | 44.4 | 48.6 | 22.2 |
| map | 123 | 174.6 | 77.5 | 38.9 | 46.7 | 25.5 |
| city | 139 | 194.9 | 77.1 | 33.3 | 41.7 | 29.3 |
| city live | 139 | 194.9 | 77.1 | 33.8 | 39.7 | 29.0 |
| commanders | 146 | 174.7 | 76.9 | 27.5 | 29.2 | 36.2 |
| map march | 124 | 174.6 | 77.5 | 37.0 | 40.1 | 26.7 |
| battle | 99 | 174.7 | 77.8 | 48.5 | 50.0 | 20.0 |
| alliance | 75 | 174.4 | 77.0 | 26.4 | 28.3 | 37.7 |

Raw client art/audio/font asset footprint: **139.27 MB** (143.9 MB decimal: 146,486,711 bytes; target <= 150 MB, hard cap 250 MB; includes the Khiyar pack originals = 154 PNGs after pass-04 pack commit `8416b4a`, weak 256px derivatives, ui9 sheets, quilted city ground, both atlases and the regenerated 2253x1155 territory overlay).

- Every measured screen is inside the draw-call (<=150), static RAM (<=600 MB) and texture (<=256 MB) gates with the full Khiyar pass-04 pack (154 sprites) active.
- Pass-05 art iteration deltas vs pass-04:
  - **Commanders gate hit, fixed honestly:** the pass-05 two-column detail panel makes all 4 skill cards + 4 talent cards + 3 equipment rows + 5 stat rows newly visible (previously the lower cards were clipped/culled below the scroll fold), so the first measurement hit **168** draw calls (> 150 gate). No gate was weakened; the layout was tightened on the render side: (a) skill-level text merged into the skill title label, (b) stars + level + rarity share one roster line, (c) the 5 attribute rows share one royal card with two label columns (names batch together, values batch together), (d) the 3 equipment rows share one royal card, (e) skill pips draw as one canvas item (`PipsBar`), (f) slim `btn_crimson` 9-slice for card buttons so all cards fit 720p without a scrollbar. Result: commanders **146** (inside the gate, everything on screen and readable).
  - Map 127 → **123** and battle 107 → **99**: the tileable border strips / fill / new scenery sprites moved into the weak atlas and the battle formation now draws fewer, better-separated sprites (two facing rows-groups + chief/commander + clash FX).
  - City stays 139 (12-piece outer-ring backdrop pass + weak atlas kept), shell/chronicle/gate/alliance unchanged.
  - Texture memory ~174-195 MB (still ~60-80 MB under 256 MB); static RAM ~76.9-77.8 MB.
  - Raw asset footprint rose 126.59 → 139.27 MB (pass-04 pack: 13 new PNGs incl. `commander_march_5..8`, `title_lockup`, border strips/fills, map scenery) — still under the 150 MB target.
- Android 2 GB 60 fps / cold-start <=3 s / APK size gates still require the Android export stage (outside this pre-approval slice) and are honestly reported as pending on device hardware.

Source JSON: `docs/perf/khiyar-05-*.json` (copies of `docs/perf/stage-00..08-weak.json` and `stage-07-battle-weak.json` from this pass); aggregate `docs/perf/stage-09-slice-weak.md`.
