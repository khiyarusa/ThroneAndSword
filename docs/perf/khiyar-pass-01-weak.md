# Khiyar Pass 01 — weak-tier performance (1280x720, quality=weak, fa, gl_compatibility llvmpipe)

Same honest caveat as prior passes: the measuring host has no GPU; Godot runs on Mesa llvmpipe (software CPU rasteriser), so FPS/p95 here is a CPU floor and NOT representative of a 2 GB Android GPU. Budgets measured: draw calls <= 150, static RAM <= 600 MB, texture memory <= 256 MB, raw client assets target <= 150 MB (cap 250 MB).

| Screen | Draw calls | Texture MB | Static RAM MB | p50 ms | p95 ms | FPS avg (llvmpipe CPU) |
|---|---:|---:|---:|---:|---:|---:|
| shell | 80 | 124.9 | 76.8 | 43.9 | 49.9 | 22.6 |
| chronicle | 72 | 125.4 | 77.0 | 16.7 | 18.1 | 59.2 |
| map | 120 | 125.4 | 77.3 | 33.4 | 38.8 | 29.2 |
| city | 111 | 129.1 | 77.0 | 24.2 | 27.1 | 40.4 |
| commanders | 121 | 125.4 | 77.1 | 26.4 | 28.6 | 37.4 |
| alliance | 72 | 125.3 | 76.8 | 23.0 | 25.2 | 42.9 |
| battle | 104 | 125.6 | 77.6 | 35.4 | 36.1 | 28.3 |

Raw client art/audio/font asset footprint: 82.68 MB (Khiyar pack originals + weak 256px derivatives + atlases included; target <= 150 MB, hard cap 250 MB).

- All measured screens are within the draw-call (<=150), RAM (<=600 MB) and texture (<=256 MB) gates with the full Khiyar graphics pack active.
- Khiyar sprites are batched through two atlases (map/unit/march/fx atlas `khiyar_atlas_weak.png` 2048x2048 for weak tier, 4096x4096 strong), so the map and battle scenes stay near the previous draw-call counts while replacing all placeholder sprites.
- Android 2 GB hardware 60 fps / cold-start <=3 s / APK size gates still require the Android export stage (outside this pre-approval slice) and are honestly reported as pending on device hardware.
