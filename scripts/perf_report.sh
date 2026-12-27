#!/usr/bin/env bash
# Measure weak-tier frame time, memory and draw calls from the real client.
# Usage: scripts/perf_report.sh <out_json> [sim]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT_JSON="${1:-$ROOT/docs/perf/stage-00-weak.json}"
SCREEN_ARG=""
STAGE_LABEL="stage-02"
if [ "${2:-}" = "sim" ]; then SCREEN_ARG="--screen=sim"; fi
if [ "${2:-}" = "map" ]; then SCREEN_ARG="--screen=map"; STAGE_LABEL="stage-03"; fi
if [ "${2:-}" = "city" ]; then SCREEN_ARG="--screen=city"; STAGE_LABEL="stage-04"; fi
if [ "${2:-}" = "city05" ]; then SCREEN_ARG="--screen=city"; STAGE_LABEL="stage-05"; fi
if [ "${2:-}" = "commanders" ]; then SCREEN_ARG="--screen=commanders"; STAGE_LABEL="stage-06"; fi
if [ "${2:-}" = "map07" ]; then SCREEN_ARG="--screen=map"; STAGE_LABEL="stage-07"; fi
if [ "${2:-}" = "alliance" ]; then SCREEN_ARG="--screen=alliance"; STAGE_LABEL="stage-08"; fi
mkdir -p "$(dirname "$OUT_JSON")"
OUT_JSON="$(cd "$(dirname "$OUT_JSON")" && pwd)/$(basename "$OUT_JSON")"
GODOT_BIN="${GODOT_BIN:-/root/tools/godot/Godot_v4.8-stable_linux.x86_64}"
if [ ! -x "$GODOT_BIN" ]; then
  GODOT_BIN="$(command -v godot || true)"
fi
export GODOT_SILENCE_ROOT_WARNING=1
export LIBGL_ALWAYS_SOFTWARE=1
xvfb-run -a -s "-screen 0 1280x720x24" \
  "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
  -- --lang=fa --quality=weak --perf="$OUT_JSON" --stage-label="$STAGE_LABEL" $SCREEN_ARG 2>&1 | grep -E "PERF_REPORT|SCRIPT ERROR" || true
test -s "$OUT_JSON"
