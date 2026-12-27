#!/usr/bin/env bash
# Automated playtest stage 06: commander progression (train, skill, star, talent, errors) on real server.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-/root/tools/godot/Godot_v4.8-stable_linux.x86_64}"
if [ ! -x "$GODOT_BIN" ]; then GODOT_BIN="$(command -v godot || true)"; fi
export GODOT_SILENCE_ROOT_WARNING=1
export LIBGL_ALWAYS_SOFTWARE=1
(cd "$ROOT" && cargo build -q -p tns-server)
PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
DB_PATH="$(mktemp /tmp/tns_playtest06_XXXXXX.sqlite)"
SERVER_PID=""
cleanup() {
  if [ -n "$SERVER_PID" ]; then kill "$SERVER_PID" 2>/dev/null || true; fi
  wait 2>/dev/null || true
  rm -f "$DB_PATH"
}
trap cleanup EXIT
"$ROOT/target/debug/tns-server" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" --tick-ms=50 > /tmp/tns_playtest06_server.log 2>&1 &
SERVER_PID=$!
for _ in $(seq 1 50); do
  grep -q "TNS_SERVER_READY" /tmp/tns_playtest06_server.log 2>/dev/null && break
  sleep 0.1
done
grep -q "TNS_SERVER_READY" /tmp/tns_playtest06_server.log || { echo "server failed to start" >&2; exit 1; }
out="$(xvfb-run -a "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
  -- --lang=en --server="127.0.0.1:$PORT" --screen=commanders --gate-user=playtest_cmd06 --gate-pass=sword-of-royal --gate-action=register --playtest-commanders 2>&1)"
echo "$out" | grep -E "COMMANDER_LIVE_PLAYTEST|CMD_" || true
grep -q "COMMANDER_LIVE_PLAYTEST_PASS" <<<"$out"
grep -q "typed_locked_error=true" <<<"$out"
echo "PLAYTEST_STAGE06_PASS"
