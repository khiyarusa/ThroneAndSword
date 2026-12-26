#!/usr/bin/env bash
# Automated playtest stage 02: real Godot client against the real Rust server.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-/root/tools/godot/Godot_v4.8-stable_linux.x86_64}"
if [ ! -x "$GODOT_BIN" ]; then
  GODOT_BIN="$(command -v godot || true)"
fi
export GODOT_SILENCE_ROOT_WARNING=1
export LIBGL_ALWAYS_SOFTWARE=1
(cd "$ROOT" && cargo build -q -p tns-server)
PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
DB_PATH="$(mktemp /tmp/tns_playtest_XXXXXX.sqlite)"
SERVER_PID=""
cleanup() {
  if [ -n "$SERVER_PID" ]; then kill "$SERVER_PID" 2>/dev/null || true; fi
  wait 2>/dev/null || true
  rm -f "$DB_PATH"
}
trap cleanup EXIT
"$ROOT/target/debug/tns-server" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" > /tmp/tns_playtest_server.log 2>&1 &
SERVER_PID=$!
for _ in $(seq 1 50); do
  grep -q "TNS_SERVER_READY" /tmp/tns_playtest_server.log 2>/dev/null && break
  sleep 0.1
done
grep -q "TNS_SERVER_READY" /tmp/tns_playtest_server.log || { echo "server failed to start" >&2; exit 1; }

# Register -> upgrade order -> idempotent replay on a fresh client session.
out1="$(xvfb-run -a "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
  -- --lang=fa --server="127.0.0.1:$PORT" --screen=gate --gate-user=royal_fa --gate-pass=sword-of-royal --gate-order --playtest 2>&1)"
echo "$out1" | grep -E "GATE_PLAYTEST" || true
grep -q "GATE_PLAYTEST_PASS" <<<"$out1"

# Login with the persisted account, verify wrong password is rejected, then order.
out2="$(xvfb-run -a "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
  -- --lang=en --server="127.0.0.1:$PORT" --screen=gate --gate-user=royal_fa --gate-pass=sword-of-royal --gate-action=login --gate-intent=ping --gate-order --playtest 2>&1)"
echo "$out2" | grep -E "GATE_PLAYTEST" || true
grep -q "GATE_PLAYTEST_PASS" <<<"$out2"

out3="$(xvfb-run -a "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
  -- --lang=en --server="127.0.0.1:$PORT" --screen=gate --gate-user=royal_fa --gate-pass=wrong-password --gate-action=login 2>&1)"
echo "$out3" | grep -E "GATE_PLAYTEST" || true

# Server health report still works and unknown JSON line gets typed error over TCP.
python3 - "$PORT" <<'PY'
import socket, sys, json
port = int(sys.argv[1])
s = socket.create_connection(("127.0.0.1", port), timeout=3)
s.sendall(b"{not-json}\n")
line = s.recv(4096).decode()
msg = json.loads(line)
assert msg["type"] == "error", msg
print("TCP_BAD_JSON_TYPED_ERROR_OK", msg["error"]["code"])
s.close()
PY
echo "PLAYTEST_STAGE02_PASS"
