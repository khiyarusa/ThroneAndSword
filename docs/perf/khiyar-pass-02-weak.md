# Khiyar Pass 02 — weak-tier performance (1280x720, quality=weak, fa, gl_compatibility llvmpipe)

Same honest caveat as prior passes: the measuring host has no GPU; Godot runs on Mesa llvmpipe (software CPU rasteriser), so FPS/p95 here is a CPU floor and NOT representative of a 2 GB Android GPU. Budgets measured: draw calls <= 150, static RAM <= 600 MB, texture memory <= 256 MB, raw client assets target <= 150 MB (cap 250 MB).

| Screen | Draw calls | Texture MB | Static RAM MB | p50 ms | p95 ms | FPS avg (llvmpipe CPU) |
|---|---:|---:|---:|---:|---:|---:|
| shell | 80 | 139.3 | 77.0 | 42.9 | 50.0 | 22.8 |
| chronicle | 72 | 139.8 | 77.3 | 16.7 | 18.1 | 58.0 |
| gate | 80 | 139.3 | 77.0 | 42.4 | 44.2 | 23.6 |
| map | 124 | 139.9 | 77.6 | 30.6 | 33.3 | 32.1 |
| city | 130 | 143.5 | 77.2 | 27.4 | 44.4 | 31.9 |
| city live | 130 | 143.5 | 77.2 | 26.6 | 30.0 | 36.3 |
| commanders | 110 | 139.9 | 77.3 | 24.9 | 25.7 | 40.4 |
| map march | 122 | 139.9 | 77.6 | 30.6 | 31.5 | 32.8 |
| battle | 102 | 140.0 | 77.8 | 31.6 | 33.3 | 31.7 |
| alliance | 72 | 139.7 | 77.1 | 21.4 | 21.7 | 47.3 |

Raw client art/audio/font asset footprint: **107.26 MB** (target <= 150 MB, hard cap 250 MB; includes the full Khiyar pass-01 + pass-02 originals, weak 256px derivatives, the 12 ui9 sheets, the composed city ground and both atlases).

- All measured screens are within the draw-call (<=150), RAM (<=600 MB) and texture (<=256 MB) gates with the full Khiyar graphics pack active.
- Pass-02 additions (composed city ground, 32 city-life props, 12 UI 9-slice sheets) raised the city to 130 draw calls (still 20 below the gate) and texture memory to ~143 MB (city) / ~139-140 MB (other screens, limit 256).
- The map/march/battle scenes stay batched through the shelf atlases (`khiyar_atlas_weak.png` 2048x2048 weak, 4096x4096 strong); battle dropped to 102 draw calls now that the delivered `barbarian_*` frames replace tinted royal frames.
- Android 2 GB hardware 60 fps / cold-start <=3 s / APK size gates still require the Android export stage (outside this pre-approval slice) and are honestly reported as pending on device hardware.

Source JSON: `docs/perf/khiyar-02-*.json` (copies of `docs/perf/stage-00..08-weak.json` and `stage-07-battle-weak.json` from this pass); aggregate `docs/perf/stage-09-slice-weak.md`.
