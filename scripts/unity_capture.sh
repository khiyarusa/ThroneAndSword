#!/usr/bin/env bash
# Unity Pass 1 evidence pipeline: build the Unity client player and capture the
# fa/en screenshots, motion GIFs and numeric performance report into
# screenshots/unity-pass-01/ (and docs/perf/unity-pass-01-perf.json).
#
# Needs an activated Unity 6000.0.64f1 licence on this host. The build stops
# with UNITY_CAPTURE_BLOCKED and the activation steps when the licence is missing.
# Env: UNITY_EDITOR_DIR (default /opt/unity/Editor), START_SERVER (1/0),
#      UNITY_CAPTURE_WORK (default /tmp/unity_capture).
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UNITY_EDITOR="${UNITY_EDITOR_DIR:-/opt/unity/Editor}"
PROJECT="$ROOT/unity/ThroneAndSword"
OUT="${1:-$ROOT/screenshots/unity-pass-01}"
WORK="${UNITY_CAPTURE_WORK:-/tmp/unity_capture}"
START_SERVER="${START_SERVER:-1}"
PERF_OUT="$ROOT/docs/perf/unity-pass-01-perf.json"

# the editor install on this server needs its bundled libxml2/libicu on the path
if [[ -d /opt/unity/extra-libs ]]; then
    export LD_LIBRARY_PATH="/opt/unity/extra-libs${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi

python3 "$ROOT/scripts/prepare_unity_project.py" || exit 1
mkdir -p "$WORK"

if [[ ! -x "$UNITY_EDITOR/Unity" ]]; then
    echo "UNITY_CAPTURE_FAIL: Unity editor not installed at $UNITY_EDITOR"
    exit 2
fi

echo "== building Unity player (KhiyarBuild.BuildLinuxBatch)"
LOG="$WORK/build.log"
"$UNITY_EDITOR/Unity" -batchmode -nographics -quit -projectPath "$PROJECT" \
    -executeMethod Khiyar.EditorTools.KhiyarBuild.BuildLinuxBatch -logFile "$LOG"
BUILD_RC=$?
if [[ $BUILD_RC -ne 0 ]] || ! grep -q "KHIYAR_BUILD_OK" "$LOG"; then
    if grep -q "No valid Unity Editor license found" "$LOG"; then
        echo "UNITY_CAPTURE_BLOCKED: Unity licence not activated on this host."
        echo "  1) cd /root/unity/activation && $UNITY_EDITOR/Unity -batchmode -nographics -createManualActivationFile"
        echo "  2) upload Unity_v6000.0.64f1.alf at https://license.unity3d.com/manual (Unity Personal is free)"
        echo "  3) $UNITY_EDITOR/Unity -batchmode -nographics -manualLicenseFile /path/to/Unity_v6000.0.64f1.ulf"
        echo "  4) re-run scripts/unity_capture.sh"
        exit 3
    fi
    echo "UNITY_CAPTURE_FAIL: Unity build failed (rc=$BUILD_RC, see $LOG)"
    tail -30 "$LOG"
    exit 1
fi
grep "KHIYAR_BUILD result" "$LOG" || true
BIN="$PROJECT/Build/Linux/ThroneAndSword.x86_64"
[[ -x "$BIN" ]] || { echo "UNITY_CAPTURE_FAIL: player binary missing at $BIN"; exit 1; }

# ---- optional live link to the authoritative Rust server --------------------
SERVER_PID=""
if [[ "$START_SERVER" == "1" && -x "$ROOT/target/debug/tns-server" ]]; then
    "$ROOT/target/debug/tns-server" serve --bind=127.0.0.1:7777 --db="$WORK/tns.sqlite" > "$WORK/server.log" 2>&1 &
    SERVER_PID=$!
    sleep 1
    echo "== Rust server started (pid $SERVER_PID) for the live HUD link"
fi

# ---- capture both languages (software GL, Xvfb) -----------------------------
export LIBGL_ALWAYS_SOFTWARE=1
for lang in en fa; do
    dir="$WORK/$lang"
    rm -rf "$dir"; mkdir -p "$dir"
    args=(-screen-fullscreen 0 -screen-width 1920 -screen-height 1080 -khiyarLang "$lang" -khiyarUser "khiyar_${lang}")
    args+=(-khiyarCapture "$dir")
    if [[ -n "$SERVER_PID" ]]; then args+=(-khiyarServer 127.0.0.1:7777); fi
    echo "== capturing $lang"
    xvfb-run -a -s "-screen 0 1920x1080x24" "$BIN" "${args[@]}" > "$WORK/player_$lang.log" 2>&1
    if ! grep -q "KHIYAR_CAPTURE_DONE $lang" "$WORK/player_$lang.log"; then
        echo "UNITY_CAPTURE_FAIL: capture for $lang did not complete (see $WORK/player_$lang.log)"
        tail -20 "$WORK/player_$lang.log"
        [[ -n "$SERVER_PID" ]] && kill "$SERVER_PID" 2>/dev/null
        exit 1
    fi
    grep "KHIYAR_CAPTURE_DONE" "$WORK/player_$lang.log"
done
# weak-phone profile run (English) for the numeric performance report
weakdir="$WORK/en_weak"
rm -rf "$weakdir"; mkdir -p "$weakdir"
wargs=(-screen-fullscreen 0 -screen-width 1280 -screen-height 720 -khiyarLang en -khiyarQuality weak -khiyarUser "khiyar_weak")
if [[ -n "$SERVER_PID" ]]; then wargs+=(-khiyarServer 127.0.0.1:7777); fi
echo "== capturing weak-phone perf profile"
xvfb-run -a -s "-screen 0 1280x720x24" "$BIN" "${wargs[@]}" -khiyarCapture "$weakdir" > "$WORK/player_weak.log" 2>&1
grep "KHIYAR_CAPTURE_DONE" "$WORK/player_weak.log" || echo "weak profile capture incomplete (see $WORK/player_weak.log)"
[[ -n "$SERVER_PID" ]] && kill "$SERVER_PID" 2>/dev/null

# ---- assemble the evidence pack ---------------------------------------------
mkdir -p "$OUT/motion" "$(dirname "$PERF_OUT")"
cp "$WORK"/en/*.png "$OUT/" 2>/dev/null || true
cp "$WORK"/fa/*.png "$OUT/" 2>/dev/null || true
python3 "$ROOT/scripts/unity_frames_to_gif.py" "$WORK/en/frames_menu" "$OUT/motion/en_menu_orbit.gif"
python3 "$ROOT/scripts/unity_frames_to_gif.py" "$WORK/fa/frames_menu" "$OUT/motion/fa_menu_orbit.gif"
python3 "$ROOT/scripts/unity_frames_to_gif.py" "$WORK/en/frames_city" "$OUT/motion/en_city_life.gif"
python3 "$ROOT/scripts/unity_frames_to_gif.py" "$WORK/fa/frames_city" "$OUT/motion/fa_city_life.gif"
python3 "$ROOT/scripts/unity_frames_to_gif.py" "$WORK/en/frames_map" "$OUT/motion/en_map_march.gif"
python3 "$ROOT/scripts/unity_frames_to_gif.py" "$WORK/fa/frames_map" "$OUT/motion/fa_map_march.gif"

python3 - "$WORK" "$PERF_OUT" "$OUT" <<'PY'
import json, sys
from pathlib import Path
work, perf_out, out = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
merged = {}
for lang in ("en", "fa"):
    p = work / lang / f"perf_{lang}.json"
    if p.exists():
        merged[lang] = json.loads(p.read_text())
        (out / f"perf_{lang}.json").write_text(json.dumps(merged[lang], indent=1))
weak = work / "en_weak" / "perf_en.json"
if weak.exists():
    merged["weak"] = json.loads(weak.read_text())
    (out / "perf_weak.json").write_text(json.dumps(merged["weak"], indent=1))
perf_out.write_text(json.dumps(merged, indent=1))
print("perf ->", perf_out)
PY

echo "UNITY_CAPTURE_OK -> $OUT"
