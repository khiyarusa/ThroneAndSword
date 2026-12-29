#!/usr/bin/env bash
# Capture real fa/en parity screenshots against one live authoritative server:
# runs the full parity playtest once, then logs into the same persisted
# governor to capture Court tabs, city training/queue UI, map gather node,
# alliance management and commander equipment.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="${1:-$ROOT/screenshots/parity-01}"
GODOT_BIN="${GODOT_BIN:-/root/tools/godot/Godot_v4.8-stable_linux.x86_64}"
if [ ! -x "$GODOT_BIN" ]; then GODOT_BIN="$(command -v godot || true)"; fi
export GODOT_SILENCE_ROOT_WARNING=1
export LIBGL_ALWAYS_SOFTWARE=1
mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
(cd "$ROOT" && cargo build -q -p tns-server)
PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
DB_PATH="$(mktemp /tmp/tns_parity_shots_XXXXXX.sqlite)"
SERVER_PID=""
cleanup() {
  if [ -n "$SERVER_PID" ]; then kill "$SERVER_PID" 2>/dev/null || true; fi
  wait 2>/dev/null || true
  rm -f "$DB_PATH"
}
trap cleanup EXIT
"$ROOT/target/debug/tns-server" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" --tick-ms=8 > /tmp/tns_parity_shots_server.log 2>&1 &
SERVER_PID=$!
for _ in $(seq 1 50); do
  grep -q "TNS_SERVER_READY" /tmp/tns_parity_shots_server.log 2>/dev/null && break
  sleep 0.1
done
grep -q "TNS_SERVER_READY" /tmp/tns_parity_shots_server.log || { echo "server failed to start" >&2; exit 1; }

# One full parity run persists a rich governor state on the server.
pt_out="$(timeout 240 xvfb-run -a "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
  -- --lang=fa --server="127.0.0.1:$PORT" --screen=city --gate-user=parity_demo --gate-pass=sword-of-royal --gate-action=register --playtest-parity 2>&1)"
echo "$pt_out" | grep -E "PARITY_LIVE_PLAYTEST" || true
grep -q "PARITY_LIVE_PLAYTEST_PASS" <<<"$pt_out"

shoot() {
  local name="$1"; shift
  local args=("$@")
  for lang in fa en; do
    local target="$OUT_DIR/${lang}_${name}.png"
    set +e
    local out
    out="$(timeout 120 xvfb-run -a -s "-screen 0 1280x720x24" \
      "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
      -- --lang="$lang" --server="127.0.0.1:$PORT" --gate-user=parity_demo --gate-pass=sword-of-royal --gate-action=login \
      --shot="$target" "${args[@]}" 2>&1)"
    local st=$?
    set -e
    echo "$out" | grep -E "SCREENSHOT_SAVED|SCRIPT ERROR" || true
    if [ "$st" -ne 0 ] || ! grep -q "SCREENSHOT_SAVED" <<<"$out" || [ ! -s "$target" ]; then
      echo "parity capture failed: $name lang=$lang" >&2
      echo "$out" | tail -15 >&2
      exit 1
    fi
  done
}

for tab in quests events rankings reports notifications vip trade; do
  shoot "court_${tab}" --screen=court --court-tab="$tab"
done
shoot "city_barracks" --screen=city --city-select=barracks
shoot "map_node" --screen=map --map-node=1
shoot "alliance_mgmt" --screen=alliance --ally-wait=0.15
shoot "commanders_equip" --screen=commanders --cmd-commander=ardeshir --cmd-wait=0.25
echo "PARITY_SHOTS_DONE $(ls "$OUT_DIR"/*.png | wc -l) screenshots"
