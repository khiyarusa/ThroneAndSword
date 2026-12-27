#!/usr/bin/env bash
# Measure weak-tier perf while a real-time battle is active on the live map.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT_JSON="${1:-$ROOT/docs/perf/stage-07-battle-weak.json}"
GODOT_BIN="${GODOT_BIN:-/root/tools/godot/Godot_v4.8-stable_linux.x86_64}"
if [ ! -x "$GODOT_BIN" ]; then GODOT_BIN="$(command -v godot || true)"; fi
export GODOT_SILENCE_ROOT_WARNING=1
export LIBGL_ALWAYS_SOFTWARE=1
(cd "$ROOT" && cargo build -q -p tns-server)
PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
DB_PATH="$(mktemp /tmp/tns_battleperf_XXXXXX.sqlite)"
SERVER_PID=""
cleanup() {
  if [ -n "$SERVER_PID" ]; then kill "$SERVER_PID" 2>/dev/null || true; fi
  wait 2>/dev/null || true
  rm -f "$DB_PATH"
}
trap cleanup EXIT
"$ROOT/target/debug/tns-server" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" --tick-ms=350 > /tmp/tns_battleperf_server.log 2>&1 &
SERVER_PID=$!
for _ in $(seq 1 50); do
  grep -q "TNS_SERVER_READY" /tmp/tns_battleperf_server.log 2>/dev/null && break
  sleep 0.1
done
grep -q "TNS_SERVER_READY" /tmp/tns_battleperf_server.log || { echo "server failed to start" >&2; exit 1; }
mkdir -p "$(dirname "$OUT_JSON")"
OUT_JSON="$(cd "$(dirname "$OUT_JSON")" && pwd)/$(basename "$OUT_JSON")"
xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
  -- --lang=fa --quality=weak --stage-label=stage-07-battle --perf="$OUT_JSON" --perf-samples=10 \
  --server="127.0.0.1:$PORT" --screen=map --gate-user=perf_battle --gate-pass=sword-of-royal --gate-action=register \
  --map-march=camp --map-wait-battle --map-wait=0.05 2>&1 | grep -E "PERF_REPORT|SCRIPT ERROR" || true
test -s "$OUT_JSON"
