# Parity Pass 01 — weak-tier performance (1280x720, quality=weak, fa, gl_compatibility llvmpipe)

Same honest caveat as prior passes: Moz3/CI has no GPU; Godot runs on Mesa llvmpipe (software CPU rasteriser), so FPS/p95 here is a CPU floor and NOT representative of a 2 GB Android GPU. Budgets measured: draw calls <= 150, static RAM <= 600 MB, texture memory <= 256 MB, raw client assets target <= 150 MB (cap 250 MB).

| Screen | Draw calls | Texture MB | Static RAM MB | p50 ms | p95 ms | FPS avg (llvmpipe CPU) |
|---|---:|---:|---:|---:|---:|---:|
| shell | 127 | 107.2 | 81.9 | 133.3 | 148.0 | 7.5 |
| chronicle | 72 | 107.5 | 81.4 | 68.4 | 99.9 | 16.9 |
| map | 124 | 116.0 | 83.6 | 133.3 | 149.8 | 7.5 |
| city | 99 | 114.6 | 82.8 | 133.3 | 150.0 | 7.5 |
| commanders | 138 | 109.0 | 82.5 | 124.1 | 146.8 | 8.0 |
| alliance | 72 | 107.4 | 81.2 | 80.2 | 100.4 | 14.3 |
| battle | 100 | 116.5 | 84.2 | 130.2 | 142.9 | 7.5 |
| court | 84 | 107.2 | 81.8 | 83.3 | 106.8 | 12.9 |

Raw client assets footprint: 23.40 MB (target <= 150 MB, hard cap 250 MB).

- All measured screens are within the draw-call (<=150), RAM (<=600 MB) and texture (<=256 MB) gates.
- Real 3D artwork counts (city turntable): 28 meshes / 139,184 triangles / 14 materials in the live city scene (`TURNTABLE_STATS mode=city meshes=28 triangles=139184 materials=14`).
- Android 2 GB hardware 60 fps / cold-start <=3 s / APK size gates still require the Android export stage (outside this pre-approval slice) and are honestly reported as pending on device hardware.
- Cold-start / node counts: recorded in each JSON (`node_count`, `object_count`, `elapsed_ms`).
