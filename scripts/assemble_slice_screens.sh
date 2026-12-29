#!/usr/bin/env bash
# Assemble the stage-09 slice screenshot pack from real captures of stages 00-08.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/screenshots/stage-09"
mkdir -p "$OUT/motion"
for f in fa.png en.png fa_settings.png en_settings.png; do cp "$ROOT/screenshots/stage-00/$f" "$OUT/$f"; done
for f in fa_chronicle.png en_chronicle.png; do cp "$ROOT/screenshots/stage-01/$f" "$OUT/$f"; done
for f in fa_gate.png en_gate.png; do cp "$ROOT/screenshots/stage-02/$f" "$OUT/$f"; done
for f in fa_map.png en_map.png fa_map_overview.png en_map_overview.png; do cp "$ROOT/screenshots/stage-03/$f" "$OUT/$f"; done
for f in fa_city.png en_city.png; do cp "$ROOT/screenshots/stage-04/$f" "$OUT/$f"; done
for f in fa_city_live.png en_city_live.png; do cp "$ROOT/screenshots/stage-05/$f" "$OUT/$f"; done
for f in fa_commanders.png en_commanders.png; do cp "$ROOT/screenshots/stage-06/$f" "$OUT/$f"; done
for f in fa_battle_map.png en_battle_map.png; do cp "$ROOT/screenshots/stage-07/$f" "$OUT/$f"; done
for f in fa_alliance.png en_alliance.png; do cp "$ROOT/screenshots/stage-08/$f" "$OUT/$f"; done
cp "$ROOT/screenshots/stage-02/motion/living_shell.gif" "$OUT/motion/living_shell.gif"
cp "$ROOT/screenshots/stage-02/motion/living_chronicle.gif" "$OUT/motion/living_chronicle.gif"
cp "$ROOT/screenshots/stage-02/motion/live_gate.gif" "$OUT/motion/live_gate.gif"
cp "$ROOT/screenshots/stage-03/motion/living_map.gif" "$OUT/motion/living_map.gif"
cp "$ROOT/screenshots/stage-03/motion/living_march.gif" "$OUT/motion/living_march.gif"
cp "$ROOT/screenshots/stage-04/motion/living_city.gif" "$OUT/motion/living_city.gif"
cp "$ROOT/screenshots/stage-05/motion/living_economy.gif" "$OUT/motion/living_economy.gif"
cp "$ROOT/screenshots/stage-06/motion/living_commanders.gif" "$OUT/motion/living_commanders.gif"
cp "$ROOT/screenshots/stage-07/motion/living_battle.gif" "$OUT/motion/living_battle.gif"
cp "$ROOT/screenshots/stage-08/motion/living_alliance.gif" "$OUT/motion/living_alliance.gif"
echo "assembled slice pack: $(ls "$OUT"/*.png | wc -l) screenshots, $(ls "$OUT/motion"/*.gif | wc -l) motion gifs"
