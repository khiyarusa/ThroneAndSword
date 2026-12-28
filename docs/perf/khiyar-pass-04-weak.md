# Khiyar Pass 04 — weak-tier performance (1280x720, quality=weak, fa, gl_compatibility llvmpipe)

Same honest caveat as prior passes: the measuring host has no GPU; Godot runs on Mesa llvmpipe (software CPU rasteriser), so FPS/p95 here is a CPU floor and NOT representative of a 2 GB Android GPU. Budgets measured: draw calls <= 150, static RAM <= 600 MB, texture memory <= 256 MB, raw client assets target <= 150 MB (cap 250 MB).

| Screen | Draw calls | Texture MB | Static RAM MB | p50 ms | p95 ms |
|---|---:|---:|---:|---:|---:|
| shell | 80 | 175.3 | 77.9 | 43.8 | 47.2 |
| chronicle | 72 | 175.7 | 78.2 | 16.7 | 18.2 |
| gate | 80 | 175.3 | 77.9 | 43.2 | 48.5 |
| map | 127 | 175.8 | 78.5 | 33.3 | 36.7 |
| city | 139 | 187.2 | 78.1 | 33.3 | 39.7 |
| city live | 139 | 187.2 | 78.1 | 31.8 | 36.7 |
| commanders | 133 | 175.9 | 78.4 | 26.7 | 27.8 |
| map march | 127 | 175.8 | 78.5 | 31.5 | 31.9 |
| battle | 107 | 175.9 | 78.7 | 34.2 | 37.7 |
| alliance | 75 | 175.6 | 77.9 | 23.6 | 25.9 |

Raw client art/audio/font asset footprint: **126.59 MB** (target <= 150 MB, hard cap 250 MB; includes the full Khiyar pass-01..pass-03 originals = 141 PNGs, weak 256px derivatives, the 12 ui9 sheets, the quilted city ground, both atlases and the regenerated 2253x1155 territory overlay).

- Every measured screen is inside the draw-call (<=150), static RAM (<=600 MB) and texture (<=256 MB) gates with the full Khiyar pass-03 pack (141 sprites) active.
- Pass-04 art iteration deltas vs pass-03:
  - Draw-call gate hit during the first pass-04 measurement: the 8 delivered outer-ring scenery vignettes were individual textures interleaved with the atlas-batched city (each with a contact shadow) → city jumped 129 → **154** draw calls (over the 150 gate). Fixed by (a) drawing the scenery as one contiguous backdrop run sorted by depth instead of interleaving it with the atlas sprites, (b) packing the 16 new static sprites (8 scenery vignettes + 8 border/ribbon markers) into the **weak atlas only** (`ATLAS_WEAK_ONLY` in `scripts/prepare_khiyar.py`; the full atlas stays 4096^2 so no 8192 page appears on strong devices). Result: city 139, city live 139, map 127 (border markers now batch in the atlas), battle 107. No gate was weakened.
  - Texture memory rose ~151 → ~175-187 MB: weak atlas 2048x2048 → 2048x4096 (new static sprites), the extra weak 256px derivatives of the 24 new pack PNGs and the larger world ground / overlay content. Still ~70 MB under the 256 MB gate.
  - Commanders 114 → 133 draw calls: roster is now a `ScrollContainer` with 8 cards (4 new commander portraits), the lion watermark stays behind it.
  - Map 121 → 127, battle 100 → 107: border/ribbon markers, echeloned battle rows with a second squad sprite per rank (count >= 60), cloud shadows and the richer terrain ground.
  - Raw asset footprint rose 109.70 → 126.59 MB (24 new pack PNGs = 13.9 MB originals + their weak derivatives) — still ~23 MB under the 150 MB initial-download target.
- Android 2 GB hardware 60 fps / cold-start <=3 s / APK size gates still require the Android export stage (outside this pre-approval slice) and are honestly reported as pending on device hardware.

Source JSON: `docs/perf/khiyar-04-*.json` (copies of `docs/perf/stage-00..08-weak.json` and `stage-07-battle-weak.json` from this pass); aggregate `docs/perf/stage-09-slice-weak.md`.
