# Art Pass 6 — weak-tier performance (1280x720, quality=weak, fa, gl_compatibility llvmpipe)

Same honest caveat as prior passes: Moz3/CI has no GPU; Godot runs on Mesa llvmpipe (software CPU rasteriser), so FPS/p95 here is a CPU floor and NOT representative of a 2 GB Android GPU. Budgets measured: draw calls <= 150, static RAM <= 600 MB, texture memory <= 256 MB, raw client assets target <= 150 MB (cap 250 MB).

| Screen | Draw calls | Texture MB | Static RAM MB | p50 ms | p95 ms | FPS avg (llvmpipe CPU) |
|---|---:|---:|---:|---:|---:|---:|
| shell | 127 | 116.3 | 82.0 | 132.8 | 150.0 | 7.5 |
| chronicle | 72 | 109.6 | 81.5 | 32.3 | 77.7 | 25.3 |
| map | 124 | 125.9 | 83.7 | 133.3 | 144.5 | 7.5 |
| city | 99 | 123.8 | 83.1 | 133.3 | 145.2 | 7.5 |
| commanders | 137 | 115.0 | 82.6 | 125.9 | 146.4 | 7.9 |
| alliance | 72 | 109.5 | 81.4 | 42.8 | 85.2 | 20.7 |
| battle | 100 | 126.4 | 84.4 | 131.8 | 143.4 | 7.5 |

Raw client assets footprint: 15.82 MB (target <= 150 MB, hard cap 250 MB).

- All measured screens are within the draw-call (<=150), RAM (<=600 MB) and texture (<=256 MB) gates.
- Real 3D artwork counts: city turntable 28 meshes / 117,920 triangles / 14 materials; commander portrait scene 8 meshes / 29,024 triangles / 14 materials.
- Android 2 GB hardware 60 fps / cold-start <=3 s / APK size gates still require the Android export stage (outside this pre-approval slice) and are honestly reported as pending on device hardware.
