# Khiyar Pass 06 — weak-tier performance (1280x720, quality=weak, fa, gl_compatibility llvmpipe)

Same honest caveat as prior passes: the measuring host has no GPU; Godot runs on Mesa llvmpipe (software CPU rasteriser), so FPS/p95 here is a CPU floor and NOT representative of a 2 GB Android GPU. Budgets measured: draw calls <= 150, static RAM <= 600 MB, texture memory <= 256 MB, raw client art/audio/font assets target <= 150 MB (cap 250 MB).

| Screen | Draw calls | Texture MB | Static RAM MB | p50 ms | p95 ms | fps (llvmpipe floor) |
|---|---:|---:|---:|---:|---:|---:|
| shell | 80 | 177.9 | 76.7 | 43.3 | 45.8 | 23.0 |
| chronicle | 72 | 178.4 | 76.9 | 17.3 | 18.1 | 57.7 |
| gate | 80 | 177.9 | 76.7 | 42.4 | 43.3 | 23.6 |
| map | 130 | 178.5 | 77.3 | 37.5 | 38.9 | 26.8 |
| city | 139 | 210.3 | 76.9 | 31.8 | 33.3 | 31.3 |
| city live | 139 | 210.3 | 76.9 | 31.2 | 33.3 | 31.8 |
| commanders | 146 | 178.6 | 77.0 | 25.0 | 25.8 | 39.5 |
| map march | 130 | 178.5 | 77.3 | 36.4 | 40.1 | 26.7 |
| battle | 111 | 178.6 | 77.6 | 51.4 | 55.0 | 19.0 |
| alliance | 75 | 178.3 | 76.7 | 22.2 | 23.8 | 44.9 |

Raw client art/audio/font asset footprint: **161.38 MB** (169.22 MB decimal: 169,220,129 bytes; initial download target <= 150 MB, hard cap 250 MB; includes the Khiyar pack originals = 194 PNGs after pass-05 pack commit `876447d`, weak 256px derivatives, ui9 sheets, quilted city ground, both atlases and the regenerated 2253x1155 territory overlay).

- Every measured screen is inside the draw-call (<=150), static RAM (<=600 MB) and texture (<=256 MB) gates with the full Khiyar pass-05 pack (194 sprites) active.
- Pass-06 art iteration deltas vs pass-05:
  - **Commanders stays 146**: the 12 new skill/equipment icons add 12 textured items, offset by folding the 5 hero stars into one `StarRow` canvas item, dropping the 8 roster title labels and the left divider, and hiding the portrait glow in Khiyar mode. All icons/skills/talents/equipment stay visible and readable at 720p in fa RTL and en.
  - **Map 123 → 130, march 124 → 130**: the 8 delivered map extras (walled pass, great bridge, ford, road segment, alliance banner structure, lighthouse, abandoned mine, caravan camp) are placed on the explored world with contact shadows; the territory fill alpha was lowered so the terrain shows through and the painted frontier band carries the border.
  - **Battle 99 → 111**: larger two-army formations (bigger squads, up to 1.50 scale) with the warm trampled-earth field (dust/scorch blobs), royal commander + barbarian chief in front, and the new living battle FX (`fx_arrow_volley`, `fx_shield_wall`, `fx_smoke_fire`, `fx_banner_break`, `barbarian_cavalry`, `archers_release`, `spearmen_charge`, `infantry_column`). Still well inside the 150 draw-call gate.
  - **City stays 139** with the 12 new district buildings (academy, stable, forge, archer tower, treasury, alliance hall, bathhouse, library, mint, harbor, horse farm, moat wall) drawn over the same weak atlas/ground passes.
  - Texture memory ~178-210 MB (still ~45-78 MB under 256 MB); static RAM ~76.7-77.6 MB.
  - **Asset footprint over the 150 MB target (honest):** 139.27 → **161.38 MB** with the 40-sprite pass-05 pack (originals + weak derivatives + atlas growth). Under the 250 MB hard cap; CI does not gate asset size. Mitigation queued for a later pass: ship per-tier download packs (weak-only atlas/derivatives for weak devices, full originals fetched separately) and strip unused full-tier originals from the initial bundle; no gate was weakened or removed.
- Android 2 GB 60 fps / cold-start <=3 s / APK size gates still require the Android export stage (outside this pre-approval slice) and are honestly reported as pending on device hardware.

Source JSON: `docs/perf/khiyar-06-*.json` (copies of `docs/perf/stage-00..08-weak.json` and `stage-07-battle-weak.json` from this pass); aggregate `docs/perf/stage-09-slice-weak.md`.
