#!/usr/bin/env bash
# Automated parity playtest: exercises every main RoK-parity system end-to-end
# against the real authoritative Rust server (placement, build queue, training
# queue, gathering march + return, commander equipment, real-time battle,
# quests/events/VIP, alliance tech/help/flags, chat, rankings, notifications).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-/root/tools/godot/Godot_v4.8-stable_linux.x86_64}"
if [ ! -x "$GODOT_BIN" ]; then GODOT_BIN="$(command -v godot || true)"; fi
export GODOT_SILENCE_ROOT_WARNING=1
export LIBGL_ALWAYS_SOFTWARE=1
(cd "$ROOT" && cargo build -q -p tns-server)
PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
DB_PATH="$(mktemp /tmp/tns_playtest_parity_XXXXXX.sqlite)"
SERVER_PID=""
cleanup() {
  if [ -n "$SERVER_PID" ]; then kill "$SERVER_PID" 2>/dev/null || true; fi
  wait 2>/dev/null || true
  rm -f "$DB_PATH"
}
trap cleanup EXIT
"$ROOT/target/debug/tns-server" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" --tick-ms=10 > /tmp/tns_playtest_parity_server.log 2>&1 &
SERVER_PID=$!
for _ in $(seq 1 50); do
  grep -q "TNS_SERVER_READY" /tmp/tns_playtest_parity_server.log 2>/dev/null && break
  sleep 0.1
done
grep -q "TNS_SERVER_READY" /tmp/tns_playtest_parity_server.log || { echo "server failed to start" >&2; exit 1; }

set +e
out="$(timeout 240 xvfb-run -a "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
  -- --lang=fa --server="127.0.0.1:$PORT" --screen=city --gate-user=playtest_parity --gate-pass=sword-of-royal --gate-action=register --playtest-parity 2>&1)"
client_status=$?
set -e
echo "$out" | grep -E "PARITY_LIVE_PLAYTEST|SCRIPT ERROR" || true
if [ "$client_status" -ne 0 ]; then
  echo "PARITY_LIVE_PLAYTEST_CLIENT_EXIT $client_status" >&2
  echo "$out" | tail -40 >&2
  exit 1
fi
grep -q "PARITY_LIVE_PLAYTEST_PASS" <<<"$out"
echo "PLAYTEST_PARITY_PASS"
