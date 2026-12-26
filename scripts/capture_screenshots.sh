#!/usr/bin/env bash
# Capture real fa/en shell screenshots from the running Godot client.
# Usage: scripts/capture_screenshots.sh [out_dir] [sim]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="${1:-$ROOT/screenshots/stage-00}"
SCREEN_MODE="${2:-}"
GODOT_BIN="${GODOT_BIN:-/root/tools/godot/Godot_v4.8-stable_linux.x86_64}"
if [ ! -x "$GODOT_BIN" ]; then
  GODOT_BIN="$(command -v godot || true)"
fi
if [ -z "$GODOT_BIN" ] || [ ! -x "$GODOT_BIN" ]; then
  echo "Godot 4.8 binary not found; set GODOT_BIN" >&2
  exit 1
fi
mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
export GODOT_SILENCE_ROOT_WARNING=1
export LIBGL_ALWAYS_SOFTWARE=1

for lang in fa en; do
  modes=("" "--settings")
  if [ "$SCREEN_MODE" = "sim" ]; then
    modes=("--screen=sim")
  fi
  for mode in "${modes[@]}"; do
    suffix=""
    [ -n "$mode" ] && suffix="_settings"
    [ "$mode" = "--screen=sim" ] && suffix="_chronicle"
    target="$OUT_DIR/${lang}${suffix}.png"
    set +e
    output="$(xvfb-run -a -s "-screen 0 1280x720x24" \
      "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
      -- --lang="$lang" --shot="$target" $mode 2>&1)"
    status=$?
    set -e
    echo "$output" | grep -E "SCREENSHOT_SAVED|SCRIPT ERROR|Failed to load" || true
    if [ "$status" -ne 0 ] || ! grep -q "SCREENSHOT_SAVED" <<<"$output"; then
      echo "screenshot capture failed for lang=$lang mode=${mode:-default} (exit $status)" >&2
      echo "$output" | tail -20 >&2
      exit 1
    fi
    if [ ! -s "$target" ]; then
      echo "screenshot file missing or empty: $target" >&2
      exit 1
    fi
  done
done
