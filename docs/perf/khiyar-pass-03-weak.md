# Khiyar Pass 03 — weak-tier performance (1280x720, quality=weak, fa, gl_compatibility llvmpipe)

Same honest caveat as prior passes: the measuring host has no GPU; Godot runs on Mesa llvmpipe (software CPU rasteriser), so FPS/p95 here is a CPU floor and NOT representative of a 2 GB Android GPU. Budgets measured: draw calls <= 150, static RAM <= 600 MB, texture memory <= 256 MB, raw client assets target <= 150 MB (cap 250 MB).

| Screen | Draw calls | Texture MB | Static RAM MB | p50 ms | p95 ms | FPS avg (llvmpipe CPU) |
|---|---:|---:|---:|---:|---:|---:|
| shell | 80 | 147.0 | 77.1 | 47.2 | 51.8 | — |
| chronicle | 72 | 147.4 | 77.4 | 18.1 | 20.0 | — |
| gate | 80 | 147.0 | 77.1 | 45.8 | 50.0 | — |
| map | 121 | 147.5 | 77.7 | 33.3 | 38.9 | — |
| city | 129 | 151.2 | 77.3 | 30.6 | 33.3 | — |
| city live | 129 | 151.2 | 77.3 | 26.3 | 30.0 | — |
| commanders | 114 | 147.6 | 77.4 | 25.8 | 27.3 | — |
| map march | 123 | 147.5 | 77.7 | 33.3 | 34.5 | — |
| battle | 100 | 147.6 | 77.9 | 33.3 | 35.2 | — |
| alliance | 74 | 147.3 | 77.2 | 23.6 | 25.3 | — |

Raw client art/audio/font asset footprint: **109.70 MB** (target <= 150 MB, hard cap 250 MB; includes the full Khiyar pass-01 + pass-02 originals, weak 256px derivatives, the 12 ui9 sheets, the quilted city ground, both atlases and the regenerated 2253x1155 territory overlay).

- All measured screens stay within the draw-call (<=150), static RAM (<=600 MB) and texture (<=256 MB) gates with the full Khiyar graphics pack and the pass-03 art iteration active.
- Pass-03 art iteration deltas vs pass-02:
  - City: the continuous quilted ground is a single textured quad (1 ground draw) drawn from `city_ground_khiyar.png` (2304x1152) instead of pasted diamond tiles → city 130 → 129 draw calls; texture memory ~143.5 → ~151.2 MB because the continuous ground is larger than the previous 1536x768 sheet.
  - Map: the regenerated alliance territory overlay is 2253x1155 (was 1536x787) → map texture memory ~139.9 → ~147.5 MB; draw calls 124 → 121.
  - March/battle: the floating commander portrait medallion is removed; troop rows are spaced wider with larger unit sprites → march 122 → 123, battle 102 → 100 draw calls.
  - Commanders: the roster lion watermark and hero divider ornament are drawn from Khiyar's atlas/PNG textures → 110 → 114 draw calls.
  - Alliance: the faded banner watermark is a static TextureRect behind the chat scroll → 72 → 74 draw calls.
- Raw asset footprint rose 107.26 → 109.70 MB (the larger territory overlay PNG adds ~2.4 MB) — still ~40 MB below the 150 MB initial-download target.
- Android 2 GB hardware 60 fps / cold-start <=3 s / APK size gates still require the Android export stage (outside this pre-approval slice) and are honestly reported as pending on device hardware.

Source JSON: `docs/perf/khiyar-03-*.json` (copies of `docs/perf/stage-00..08-weak.json` and `stage-07-battle-weak.json` from this pass); aggregate `docs/perf/stage-09-slice-weak.md`.
