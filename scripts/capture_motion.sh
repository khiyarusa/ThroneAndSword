#!/usr/bin/env bash
# Capture real motion evidence (animated GIF) from the running Godot client.
# Usage: scripts/capture_motion.sh <out.gif> [shell|sim|gate|map|city|march] [frames=14]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT_GIF="${1:?out gif path required}"
MODE="${2:-shell}"
FRAMES="${3:-14}"
GODOT_BIN="${GODOT_BIN:-/root/tools/godot/Godot_v4.8-stable_linux.x86_64}"
if [ ! -x "$GODOT_BIN" ]; then
  GODOT_BIN="$(command -v godot || true)"
fi
if [ -z "$GODOT_BIN" ] || [ ! -x "$GODOT_BIN" ]; then
  echo "Godot 4.8 binary not found; set GODOT_BIN" >&2
  exit 1
fi
mkdir -p "$(dirname "$OUT_GIF")"
OUT_GIF="$(cd "$(dirname "$OUT_GIF")" && pwd)/$(basename "$OUT_GIF")"
FRAME_DIR="$(mktemp -d /tmp/tns_motion_XXXXXX)"
SERVER_PID=""
DB_PATH=""
cleanup() {
  if [ -n "$SERVER_PID" ]; then
    kill "$SERVER_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
  fi
  if [ -n "$DB_PATH" ]; then rm -f "$DB_PATH"; fi
  rm -rf "$FRAME_DIR"
}
trap cleanup EXIT
export GODOT_SILENCE_ROOT_WARNING=1
export LIBGL_ALWAYS_SOFTWARE=1

EXTRA_ARGS=(--lang=fa --quality=weak --motion-dir="$FRAME_DIR" --motion-frames="$FRAMES")
case "$MODE" in
  sim) EXTRA_ARGS+=(--screen=sim) ;;
  map) EXTRA_ARGS+=(--screen=map) ;;
  city) EXTRA_ARGS+=(--screen=city) ;;
  gate)
    SERVER_BIN="${TNS_SERVER_BIN:-$ROOT/target/debug/tns-server}"
    if [ ! -x "$SERVER_BIN" ]; then
      (cd "$ROOT" && cargo build -q -p tns-server)
    fi
    PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
    DB_PATH="$(mktemp /tmp/tns_motion_XXXXXX.sqlite)"
    "$SERVER_BIN" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" > /tmp/tns_motion_server.log 2>&1 &
    SERVER_PID=$!
    for _ in $(seq 1 50); do
      grep -q "TNS_SERVER_READY" /tmp/tns_motion_server.log 2>/dev/null && break
      sleep 0.1
    done
    grep -q "TNS_SERVER_READY" /tmp/tns_motion_server.log || { echo "server failed to start" >&2; exit 1; }
    EXTRA_ARGS+=(--server="127.0.0.1:$PORT" --screen=gate --gate-user=royal_motion --gate-pass=sword-of-royal --gate-order)
    ;;
  alliancelive)
    SERVER_BIN="${TNS_SERVER_BIN:-$ROOT/target/debug/tns-server}"
    if [ ! -x "$SERVER_BIN" ]; then (cd "$ROOT" && cargo build -q -p tns-server); fi
    PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
    DB_PATH="$(mktemp /tmp/tns_motion_XXXXXX.sqlite)"
    "$SERVER_BIN" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" > /tmp/tns_motion_server.log 2>&1 &
    SERVER_PID=$!
    for _ in $(seq 1 50); do
      grep -q "TNS_SERVER_READY" /tmp/tns_motion_server.log 2>/dev/null && break
      sleep 0.1
    done
    grep -q "TNS_SERVER_READY" /tmp/tns_motion_server.log || { echo "server failed to start" >&2; exit 1; }
    EXTRA_ARGS+=(--server="127.0.0.1:$PORT" --screen=alliance --gate-user=royal_ally --gate-pass=sword-of-royal --gate-action=register --ally-demo --ally-cycle)
    ;;
  battle)
    SERVER_BIN="${TNS_SERVER_BIN:-$ROOT/target/debug/tns-server}"
    if [ ! -x "$SERVER_BIN" ]; then (cd "$ROOT" && cargo build -q -p tns-server); fi
    PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
    DB_PATH="$(mktemp /tmp/tns_motion_XXXXXX.sqlite)"
    "$SERVER_BIN" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" --tick-ms=260 > /tmp/tns_motion_server.log 2>&1 &
    SERVER_PID=$!
    for _ in $(seq 1 50); do
      grep -q "TNS_SERVER_READY" /tmp/tns_motion_server.log 2>/dev/null && break
      sleep 0.1
    done
    grep -q "TNS_SERVER_READY" /tmp/tns_motion_server.log || { echo "server failed to start" >&2; exit 1; }
    EXTRA_ARGS+=(--server="127.0.0.1:$PORT" --screen=map --gate-user=royal_battle --gate-pass=sword-of-royal --gate-action=register --map-march=camp --map-wait-battle --motion-warmup=1)
    ;;
  march)
    SERVER_BIN="${TNS_SERVER_BIN:-$ROOT/target/debug/tns-server}"
    if [ ! -x "$SERVER_BIN" ]; then (cd "$ROOT" && cargo build -q -p tns-server); fi
    PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
    DB_PATH="$(mktemp /tmp/tns_motion_XXXXXX.sqlite)"
    "$SERVER_BIN" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" --tick-ms=350 > /tmp/tns_motion_server.log 2>&1 &
    SERVER_PID=$!
    for _ in $(seq 1 50); do
      grep -q "TNS_SERVER_READY" /tmp/tns_motion_server.log 2>/dev/null && break
      sleep 0.1
    done
    grep -q "TNS_SERVER_READY" /tmp/tns_motion_server.log || { echo "server failed to start" >&2; exit 1; }
    EXTRA_ARGS+=(--server="127.0.0.1:$PORT" --screen=map --gate-user=royal_march --gate-pass=sword-of-royal --gate-action=register --map-march=camp --map-active=mahin --map-focus=mid --map-wait=0.8 --motion-warmup=1)
    ;;
  commanderslive)
    SERVER_BIN="${TNS_SERVER_BIN:-$ROOT/target/debug/tns-server}"
    if [ ! -x "$SERVER_BIN" ]; then
      (cd "$ROOT" && cargo build -q -p tns-server)
    fi
    PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
    DB_PATH="$(mktemp /tmp/tns_motion_XXXXXX.sqlite)"
    "$SERVER_BIN" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" > /tmp/tns_motion_server.log 2>&1 &
    SERVER_PID=$!
    for _ in $(seq 1 50); do
      grep -q "TNS_SERVER_READY" /tmp/tns_motion_server.log 2>/dev/null && break
      sleep 0.1
    done
    grep -q "TNS_SERVER_READY" /tmp/tns_motion_server.log || { echo "server failed to start" >&2; exit 1; }
    EXTRA_ARGS+=(--server="127.0.0.1:$PORT" --screen=commanders --gate-user=royal_cmd --gate-pass=sword-of-royal --gate-action=register --cmd-commander=ardeshir --cmd-cycle)
    ;;
  citylive)
    SERVER_BIN="${TNS_SERVER_BIN:-$ROOT/target/debug/tns-server}"
    if [ ! -x "$SERVER_BIN" ]; then
      (cd "$ROOT" && cargo build -q -p tns-server)
    fi
    PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
    DB_PATH="$(mktemp /tmp/tns_motion_XXXXXX.sqlite)"
    "$SERVER_BIN" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" --tick-ms=110 > /tmp/tns_motion_server.log 2>&1 &
    SERVER_PID=$!
    for _ in $(seq 1 50); do
      grep -q "TNS_SERVER_READY" /tmp/tns_motion_server.log 2>/dev/null && break
      sleep 0.1
    done
    grep -q "TNS_SERVER_READY" /tmp/tns_motion_server.log || { echo "server failed to start" >&2; exit 1; }
    EXTRA_ARGS+=(--server="127.0.0.1:$PORT" --screen=city --gate-user=royal_econ --gate-pass=sword-of-royal --gate-action=register --city-upgrade=farm)
    ;;
  shell|"") ;;
  *) echo "unknown mode: $MODE" >&2; exit 2 ;;
esac

output="$(xvfb-run -a -s "-screen 0 1280x720x24" \
  "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
  -- "${EXTRA_ARGS[@]}" 2>&1)"
echo "$output" | grep -E "MOTION_FRAMES_SAVED|SCREENSHOT_SAVED|SCRIPT ERROR" || true
grep -q "MOTION_FRAMES_SAVED" <<<"$output" || { echo "$output" | tail -20 >&2; exit 1; }
python3 "$ROOT/scripts/gif_from_pngs.py" "$FRAME_DIR" "$OUT_GIF" 480 9
