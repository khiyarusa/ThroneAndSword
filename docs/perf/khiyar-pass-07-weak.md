# Khiyar Pass 07 — weak-tier performance (1280x720, quality=weak, fa, gl_compatibility llvmpipe)

Same honest caveat as prior passes: the measuring host has no GPU; Godot runs on Mesa llvmpipe (software CPU rasteriser), so FPS/p95 here is a CPU floor and NOT representative of a 2 GB Android GPU. Budgets measured: draw calls <= 150, static RAM <= 600 MB, texture memory <= 256 MB, raw client art/audio/font assets target <= 150 MB (cap 250 MB).

| Screen | Draw calls | Texture MB | Static RAM MB | p50 ms | p95 ms | fps (llvmpipe floor) |
|---|---:|---:|---:|---:|---:|---:|
| shell | 80 | 216.2 | 77.0 | 47.2 | 52.2 | 21.0 |
| chronicle | 72 | 216.6 | 77.3 | 18.1 | 22.2 | 53.7 |
| gate | 80 | 216.2 | 77.0 | 45.8 | 50.0 | 21.9 |
| map | 134 | 216.7 | 77.6 | 42.4 | 45.0 | 23.5 |
| city | 128 | 216.8 | 77.4 | 31.8 | 36.4 | 30.7 |
| city live | 128 | 216.8 | 77.4 | 34.7 | 40.0 | 28.5 |
| commanders | 149 | 216.8 | 77.5 | 30.0 | 33.3 | 33.4 |
| map march | 138 | 216.7 | 77.6 | 46.8 | 55.6 | 21.0 |
| battle | 126 | 216.8 | 77.8 | 51.9 | 55.8 | 19.1 |
| alliance | 75 | 216.5 | 77.1 | 24.2 | 26.2 | 40.5 |

Raw client art/audio/font asset footprint: **70.66 MB** (MiB: 70.66 MiB = 74,095,132 bytes = 74.10 MB decimal; initial download target <= 150 MB, hard cap 250 MB). Breakdown: Khiyar derivatives 46.7 MiB (weak 256px derivatives 25.85 MiB, weak atlas 2048x8192 17.25 MiB, ui9 sheets 2.20 MiB, plus terrain/city ground/territory overlay), other client art ~23.9 MiB. The 226 Khiyar pack originals (after pass-07 pack commit `ad7dc67`) stay in the repo `assets/khiyar/` (tracked, not duplicated into `client/assets`).

- Every measured screen is inside the draw-call (<=150), static RAM (<=600 MB) and texture (<=256 MB) gates with the weak/tier split active and the full 226-sprite pack (pass 05 + pass 07) loaded.
- Pass-07 deltas vs pass-06 (which was 161.38 MB assets, map 130, battle 111, city 139, commanders 146):
  - **Asset footprint 161.38 → 70.66 MB (back inside the 150 MB target):** `scripts/prepare_khiyar.py` gained a per-tier split (`--tier weak|full|all`, default weak via `TNS_KHIYAR_TIER`). The weak/initial bundle ships only weak 256px derivatives + the weak atlas (2048x8192) + ui9 crops + the quilted city ground; earlier passes also copied every full-size original into `client/assets/khiyar/`. `--tier all` still builds the full 4096 atlas. The 32 new pass-07 sprites ride the weak atlas without growing it (2048x8192 → 2048x8192; 164 packed sprites, 192 atlas sprites total). Honest note: balanced/ultra currently fall back to the weak derivatives until a full-tier download pack ships; no test or budget was weakened.
  - **Commanders 146 → 149:** hero column rebuilt on the delivered panel set — `panel_bg_pattern` backdrop, `star_row` (single painted star row + one dark veil rect for unearned slots), `xp_bar` (groove + clipped gold fill + ornaments), `skill_card_frame` / `talent_tree_frame` / `equipment_grid` tiles with Khiyar icons and 4 single-pass captions, `honor_medal`, `rank_insignia` — all from the weak atlas (one textured batch) plus four text draws; the old summary labels/icon HBoxes, visible ProgressBar and drawn star icons were removed. Still inside the 150 gate.
  - **Map 130 → 134 (march HUD 138):** the baked border line was removed from the overlay; the curved natural border pack (121 pieces: flags, torches, crimson/gold curves, fences, 10 stone markers, 5 alliance plaques, plus road gates) is drawn live from the Khiyar weak atlas with atlas-only glow halos (no battle-atlas texture switch, no transform reset) so it batches. Territory fill 0.30 + 0.06*grain.
  - **Battle 111 → 126:** new `unit_*` battle sprites (larger, taller), shared `_khiyar_battle_frame` battle camera (zoom 1.7, bu up to 2.15, top HUD clear at y=150 so bars/pill never touch the HUD), warm glow pool, back/front FX from the atlas, health bars with numbers, pips/skill pill, dimmed surroundings.
  - **City 139 → 128:** district ground/streets/canal + grouped labels replaced per-district sprites; the 8 `ground_*` decals batch into the same atlas pass (city draw count unchanged at 128 after adding them).
  - **Alliance 75, shell 80, chronicle 72, gate 80:** unchanged.
  - Texture memory ~216.2-216.8 MB (~39 MB under 256 MB); static RAM ~77.0-77.8 MB.
- Android 2 GB 60 fps / cold-start <=3 s / APK size gates still require the Android export stage (outside this pre-approval slice) and are honestly reported as pending on device hardware.

Source JSON: `docs/perf/khiyar-07-*.json` (copies of `docs/perf/stage-00..08-weak.json` and `stage-07-battle-weak.json` from this pass); aggregate `docs/perf/stage-09-slice-weak.md`.
