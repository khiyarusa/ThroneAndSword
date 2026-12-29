#!/usr/bin/env bash
# Capture real fa/en shell screenshots from the running Godot client.
# Usage: scripts/capture_screenshots.sh [out_dir] [shell|sim|gate|map|city|citylive|commanderslive|battle|alliancelive|march]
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

SERVER_PID=""
DB_PATH=""
cleanup() {
  if [ -n "$SERVER_PID" ]; then
    kill "$SERVER_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
  fi
  if [ -n "$DB_PATH" ]; then rm -f "$DB_PATH"; fi
}
trap cleanup EXIT

if [ "$SCREEN_MODE" = "alliancelive" ]; then
  SERVER_BIN="${TNS_SERVER_BIN:-$ROOT/target/debug/tns-server}"
  if [ ! -x "$SERVER_BIN" ]; then (cd "$ROOT" && cargo build -q -p tns-server); fi
  for lang in fa en; do
    # Fresh authoritative server per language so each alliance screenshot shows
    # only that run's roster (no cross-language player names in the member list).
    PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
    DB_PATH="$(mktemp /tmp/tns_ally_XXXXXX.sqlite)"
    "$SERVER_BIN" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" > /tmp/tns_ally_server.log 2>&1 &
    SERVER_PID=$!
    for _ in $(seq 1 50); do
      grep -q "TNS_SERVER_READY" /tmp/tns_ally_server.log 2>/dev/null && break
      sleep 0.1
    done
    grep -q "TNS_SERVER_READY" /tmp/tns_ally_server.log || { echo "server failed to start" >&2; exit 1; }
    gate_name="Darian"; if [ "$lang" = "fa" ]; then gate_name="Ardeshir"; fi
    target="$OUT_DIR/${lang}_alliance.png"
    set +e
    output="$(xvfb-run -a -s "-screen 0 1280x720x24" \
      "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
      -- --lang="$lang" --server="127.0.0.1:$PORT" --screen=alliance \
      --gate-user="$gate_name" --gate-pass="sword-of-royal" --gate-action=register \
      --ally-demo --ally-wait=0.35 --shot="$target" 2>&1)"
    status=$?
    set -e
    kill "$SERVER_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
    SERVER_PID=""
    rm -f "$DB_PATH"
    DB_PATH=""
    echo "$output" | grep -E "SCREENSHOT_SAVED|SCRIPT ERROR|Failed to load" || true
    if [ "$status" -ne 0 ] || ! grep -q "SCREENSHOT_SAVED" <<<"$output"; then
      echo "alliance screenshot failed lang=$lang" >&2
      echo "$output" | tail -20 >&2
      exit 1
    fi
    test -s "$target" || { echo "screenshot missing: $target" >&2; exit 1; }
  done
  exit 0
fi

if [ "$SCREEN_MODE" = "battle" ]; then
  SERVER_BIN="${TNS_SERVER_BIN:-$ROOT/target/debug/tns-server}"
  if [ ! -x "$SERVER_BIN" ]; then (cd "$ROOT" && cargo build -q -p tns-server); fi
  for lang in fa en; do
    # Fresh authoritative server per language so each screenshot attacks the
    # same open camp 1 and both capture an active first-round battle.
    PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
    DB_PATH="$(mktemp /tmp/tns_battle_XXXXXX.sqlite)"
    "$SERVER_BIN" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" --tick-ms=700 > /tmp/tns_battle_server.log 2>&1 &
    SERVER_PID=$!
    for _ in $(seq 1 50); do
      grep -q "TNS_SERVER_READY" /tmp/tns_battle_server.log 2>/dev/null && break
      sleep 0.1
    done
    grep -q "TNS_SERVER_READY" /tmp/tns_battle_server.log || { echo "server failed to start" >&2; exit 1; }
    gate_name="Darian"; if [ "$lang" = "fa" ]; then gate_name="Ardeshir"; fi
    target="$OUT_DIR/${lang}_battle_map.png"
    set +e
    output="$(xvfb-run -a -s "-screen 0 1280x720x24" \
      "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
      -- --lang="$lang" --server="127.0.0.1:$PORT" --screen=map \
      --gate-user="$gate_name" --gate-pass="sword-of-royal" --gate-action=register \
      --map-march=camp --map-siege=10 --map-active=mahin --map-wait-battle --map-focus=battle --map-wait=0.05 --shot="$target" 2>&1)"
    status=$?
    set -e
    kill "$SERVER_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
    SERVER_PID=""
    rm -f "$DB_PATH"
    DB_PATH=""
    echo "$output" | grep -E "SCREENSHOT_SAVED|SCRIPT ERROR|Failed to load" || true
    if [ "$status" -ne 0 ] || ! grep -q "SCREENSHOT_SAVED" <<<"$output"; then
      echo "battle screenshot failed lang=$lang" >&2
      echo "$output" | tail -20 >&2
      exit 1
    fi
    test -s "$target" || { echo "screenshot missing: $target" >&2; exit 1; }
  done
  exit 0
fi

if [ "$SCREEN_MODE" = "march" ]; then
  SERVER_BIN="${TNS_SERVER_BIN:-$ROOT/target/debug/tns-server}"
  if [ ! -x "$SERVER_BIN" ]; then (cd "$ROOT" && cargo build -q -p tns-server); fi
  # Fresh server/db per shot: both focuses must see the same first march to camp 1
  # (a shared db left camp 1 defeated for the second focus, so no column was sent).
  for lang in fa en; do
    gate_name="Darian"; if [ "$lang" = "fa" ]; then gate_name="Ardeshir"; fi
    for focus in city mid; do
      wait_s="0.7"
      if [ "$focus" = "mid" ]; then wait_s="1.6"; fi
      PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
      DB_PATH="$(mktemp /tmp/tns_march_XXXXXX.sqlite)"
      "$SERVER_BIN" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" --tick-ms=350 > /tmp/tns_march_server.log 2>&1 &
      SERVER_PID=$!
      for _ in $(seq 1 50); do
        grep -q "TNS_SERVER_READY" /tmp/tns_march_server.log 2>/dev/null && break
        sleep 0.1
      done
      grep -q "TNS_SERVER_READY" /tmp/tns_march_server.log || { echo "server failed to start" >&2; exit 1; }
      target="$OUT_DIR/${lang}_march_${focus}.png"
      set +e
      output="$(xvfb-run -a -s "-screen 0 1280x720x24" \
        "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
        -- --lang="$lang" --server="127.0.0.1:$PORT" --screen=map \
        --gate-user="$gate_name" --gate-pass="sword-of-royal" --gate-action=register \
        --map-march=camp --map-active=mahin --map-focus="$focus" --map-wait="$wait_s" --shot="$target" 2>&1)"
      status=$?
      set -e
      kill "$SERVER_PID" 2>/dev/null || true
      wait "$SERVER_PID" 2>/dev/null || true
      SERVER_PID=""
      rm -f "$DB_PATH"
      DB_PATH=""
      echo "$output" | grep -E "SCREENSHOT_SAVED|SCRIPT ERROR|Failed to load" || true
      if [ "$status" -ne 0 ] || ! grep -q "SCREENSHOT_SAVED" <<<"$output"; then
        echo "march screenshot failed lang=$lang focus=$focus" >&2
        echo "$output" | tail -20 >&2
        exit 1
      fi
      test -s "$target" || { echo "screenshot missing: $target" >&2; exit 1; }
    done
  done
  exit 0
fi

if [ "$SCREEN_MODE" = "commanderslive" ]; then
  SERVER_BIN="${TNS_SERVER_BIN:-$ROOT/target/debug/tns-server}"
  if [ ! -x "$SERVER_BIN" ]; then
    (cd "$ROOT" && cargo build -q -p tns-server)
  fi
  PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
  DB_PATH="$(mktemp /tmp/tns_cmd_XXXXXX.sqlite)"
  "$SERVER_BIN" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" > /tmp/tns_cmd_server.log 2>&1 &
  SERVER_PID=$!
  for _ in $(seq 1 50); do
    grep -q "TNS_SERVER_READY" /tmp/tns_cmd_server.log 2>/dev/null && break
    sleep 0.1
  done
  grep -q "TNS_SERVER_READY" /tmp/tns_cmd_server.log || { echo "server failed to start" >&2; exit 1; }
  for lang in fa en; do
    gate_name="Darian"; if [ "$lang" = "fa" ]; then gate_name="Ardeshir"; fi
    target="$OUT_DIR/${lang}_commanders.png"
    set +e
    output="$(xvfb-run -a -s "-screen 0 1280x720x24" \
      "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
      -- --lang="$lang" --server="127.0.0.1:$PORT" --screen=commanders \
      --gate-user="$gate_name" --gate-pass="sword-of-royal" --gate-action=register \
      --cmd-commander=ardeshir --cmd-action=skill:1 --cmd-wait=0.35 --shot="$target" 2>&1)"
    status=$?
    set -e
    echo "$output" | grep -E "SCREENSHOT_SAVED|SCRIPT ERROR|Failed to load" || true
    if [ "$status" -ne 0 ] || ! grep -q "SCREENSHOT_SAVED" <<<"$output"; then
      echo "commanders live screenshot failed lang=$lang" >&2
      echo "$output" | tail -20 >&2
      exit 1
    fi
    test -s "$target" || { echo "screenshot missing: $target" >&2; exit 1; }
  done
  exit 0
fi

if [ "$SCREEN_MODE" = "citylive" ]; then
  SERVER_BIN="${TNS_SERVER_BIN:-$ROOT/target/debug/tns-server}"
  if [ ! -x "$SERVER_BIN" ]; then
    (cd "$ROOT" && cargo build -q -p tns-server)
  fi
  PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
  DB_PATH="$(mktemp /tmp/tns_citylive_XXXXXX.sqlite)"
  "$SERVER_BIN" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" > /tmp/tns_citylive_server.log 2>&1 &
  SERVER_PID=$!
  for _ in $(seq 1 50); do
    grep -q "TNS_SERVER_READY" /tmp/tns_citylive_server.log 2>/dev/null && break
    sleep 0.1
  done
  grep -q "TNS_SERVER_READY" /tmp/tns_citylive_server.log || { echo "server failed to start" >&2; exit 1; }
  for lang in fa en; do
    gate_name="Darian"; if [ "$lang" = "fa" ]; then gate_name="Ardeshir"; fi
    target="$OUT_DIR/${lang}_city_live.png"
    set +e
    output="$(xvfb-run -a -s "-screen 0 1280x720x24" \
      "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
      -- --lang="$lang" --server="127.0.0.1:$PORT" --screen=city \
      --gate-user="$gate_name" --gate-pass="sword-of-royal" --gate-action=register \
      --city-upgrade=farm --city-wait=1.0 --shot="$target" 2>&1)"
    status=$?
    set -e
    echo "$output" | grep -E "SCREENSHOT_SAVED|SCRIPT ERROR|Failed to load" || true
    if [ "$status" -ne 0 ] || ! grep -q "SCREENSHOT_SAVED" <<<"$output"; then
      echo "city live screenshot failed lang=$lang" >&2
      echo "$output" | tail -20 >&2
      exit 1
    fi
    test -s "$target" || { echo "screenshot missing: $target" >&2; exit 1; }
  done
  exit 0
fi

if [ "$SCREEN_MODE" = "city" ]; then
  for lang in fa en; do
    target="$OUT_DIR/${lang}_city.png"
    set +e
    output="$(xvfb-run -a -s "-screen 0 1280x720x24" \
      "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
      -- --lang="$lang" --screen=city --shot="$target" 2>&1)"
    status=$?
    set -e
    echo "$output" | grep -E "SCREENSHOT_SAVED|SCRIPT ERROR|Failed to load" || true
    if [ "$status" -ne 0 ] || ! grep -q "SCREENSHOT_SAVED" <<<"$output"; then
      echo "city screenshot capture failed lang=$lang" >&2
      echo "$output" | tail -20 >&2
      exit 1
    fi
    test -s "$target" || { echo "screenshot missing: $target" >&2; exit 1; }
  done
  exit 0
fi

if [ "$SCREEN_MODE" = "map" ]; then
  for lang in fa en; do
    for zoom in 1.0 0.55; do
      suffix="_map"
      extra=""
      if [ "$zoom" != "1.0" ]; then
        suffix="_map_overview"
        extra="--map-zoom=$zoom"
      fi
      target="$OUT_DIR/${lang}${suffix}.png"
      set +e
      output="$(xvfb-run -a -s "-screen 0 1280x720x24" \
        "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
        -- --lang="$lang" --screen=map $extra --shot="$target" 2>&1)"
      status=$?
      set -e
      echo "$output" | grep -E "SCREENSHOT_SAVED|SCRIPT ERROR|Failed to load" || true
      if [ "$status" -ne 0 ] || ! grep -q "SCREENSHOT_SAVED" <<<"$output"; then
        echo "map screenshot capture failed lang=$lang zoom=$zoom" >&2
        echo "$output" | tail -20 >&2
        exit 1
      fi
      test -s "$target" || { echo "screenshot missing: $target" >&2; exit 1; }
    done
  done
  exit 0
fi

if [ "$SCREEN_MODE" = "gate" ]; then
  SERVER_BIN="${TNS_SERVER_BIN:-$ROOT/target/debug/tns-server}"
  if [ ! -x "$SERVER_BIN" ]; then
    (cd "$ROOT" && cargo build -q -p tns-server)
  fi
  PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
  DB_PATH="$(mktemp /tmp/tns_gate_XXXXXX.sqlite)"
  "$SERVER_BIN" serve --bind="127.0.0.1:$PORT" --db="$DB_PATH" > /tmp/tns_gate_server.log 2>&1 &
  SERVER_PID=$!
  for _ in $(seq 1 50); do
    grep -q "TNS_SERVER_READY" /tmp/tns_gate_server.log 2>/dev/null && break
    sleep 0.1
  done
  grep -q "TNS_SERVER_READY" /tmp/tns_gate_server.log || { echo "server failed to start" >&2; cat /tmp/tns_gate_server.log >&2; exit 1; }
  for lang in fa en; do
    target="$OUT_DIR/${lang}_gate.png"
    set +e
    output="$(xvfb-run -a -s "-screen 0 1280x720x24" \
      "$GODOT_BIN" --path "$ROOT/client" --rendering-driver opengl3 --resolution 1280x720 \
      -- --lang="$lang" --server="127.0.0.1:$PORT" --screen=gate \
      --gate-user="royal_${lang}" --gate-pass="sword-of-royal" --gate-order \
      --shot="$target" 2>&1)"
    status=$?
    set -e
    echo "$output" | grep -E "SCREENSHOT_SAVED|SCRIPT ERROR|Failed to load" || true
    if [ "$status" -ne 0 ] || ! grep -q "SCREENSHOT_SAVED" <<<"$output"; then
      echo "gate screenshot capture failed for lang=$lang (exit $status)" >&2
      echo "$output" | tail -20 >&2
      exit 1
    fi
    test -s "$target" || { echo "screenshot missing: $target" >&2; exit 1; }
  done
  exit 0
fi

for lang in fa en; do
  modes=("" "--settings")
  if [ "$SCREEN_MODE" = "sim" ]; then
    modes=("--screen=sim")
  fi
  for mode in "${modes[@]}"; do
    suffix=""
    if [ -n "$mode" ]; then suffix="_settings"; fi
    if [ "$mode" = "--screen=sim" ]; then suffix="_chronicle"; fi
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
