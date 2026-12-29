#!/usr/bin/env bash
# One-session browser desktop for Unity Hub sign-in (AGENT-SIGNAL v24).
#
# Unity closed manual offline Personal activation (.alf is dead); the free
# Personal licence activates online through Unity Hub only. This script starts a
# throwaway Xvfb desktop with Unity Hub open plus noVNC, reachable in Amin's
# browser at the protected path configured in
# /etc/apache2/conf-available/unity-hub-session.conf (credentials in
# /root/.unity_hub_session_gate, root only). Stop it as soon as the licence is
# active; nothing here runs permanently.
#
#   bash scripts/unity_hub_session.sh start
#   bash scripts/unity_hub_session.sh status
#   bash scripts/unity_hub_session.sh stop
set -uo pipefail

RUN="${UNITY_HUB_SESSION_DIR:-/tmp/unity_hub_session}"
DISP="${UNITY_HUB_DISPLAY:-:99}"
GEOM="${UNITY_HUB_GEOMETRY:-1600x900x24}"
VNC_PORT=5900
WS_PORT=6080

pids() { [[ -f "$RUN/pids" ]] && cat "$RUN/pids" 2>/dev/null; }

stop_all() {
    if [[ -f "$RUN/pids" ]]; then
        while read -r pid; do [[ -n "$pid" ]] && kill "$pid" 2>/dev/null; done < "$RUN/pids"
        rm -f "$RUN/pids"
    fi
    pkill -f "Xvfb $DISP" 2>/dev/null
    pkill -f "websockify --web /usr/share/novnc" 2>/dev/null
    pkill -f "x11vnc -display $DISP" 2>/dev/null
    pkill -f "unityhub" 2>/dev/null
    pkill -f "openbox" 2>/dev/null
    echo "UNITY_HUB_SESSION stopped"
}

start_all() {
    stop_all > /dev/null 2>&1
    mkdir -p "$RUN"
    : > "$RUN/pids"
    export LIBGL_ALWAYS_SOFTWARE=1
    Xvfb "$DISP" -screen 0 "$GEOM" -ac +extension GLX +render -noreset > "$RUN/xvfb.log" 2>&1 &
    echo $! >> "$RUN/pids"
    sleep 1.5
    DISPLAY="$DISP" openbox > "$RUN/openbox.log" 2>&1 &
    echo $! >> "$RUN/pids"
    DISPLAY="$DISP" unityhub --no-sandbox --disable-gpu > "$RUN/hub.log" 2>&1 &
    echo $! >> "$RUN/pids"
    sleep 3
    x11vnc -display "$DISP" -forever -shared -nopw -rfbport "$VNC_PORT" -localhost -bg -o "$RUN/x11vnc.log"
    websockify --web /usr/share/novnc "127.0.0.1:$WS_PORT" "127.0.0.1:$VNC_PORT" > "$RUN/websockify.log" 2>&1 &
    echo $! >> "$RUN/pids"
    sleep 1
    echo "UNITY_HUB_SESSION running (display $DISP, vnc 127.0.0.1:$VNC_PORT, novnc 127.0.0.1:$WS_PORT)"
    local token="" user="" pass=""
    [[ -f /root/.unity_hub_session_gate ]] && source /root/.unity_hub_session_gate
    echo "session URL (basic auth user=$user): https://callofdutyz5664.clodhost.com/$token/vnc/vnc.html?path=/$token/ws&autoconnect=true&resize=scale"
    echo "(the password is in /root/.unity_hub_session_gate; path MUST start with / so noVNC does not double the prefix)"
}

status_all() {
    local ok=1
    pgrep -f "Xvfb $DISP" > /dev/null || { echo "Xvfb: down"; ok=0; }
    pgrep -f "unityhub" > /dev/null || { echo "unityhub: down"; ok=0; }
    pgrep -f "x11vnc -display $DISP" > /dev/null || { echo "x11vnc: down"; ok=0; }
    pgrep -f "websockify --web /usr/share/novnc" > /dev/null || { echo "websockify: down"; ok=0; }
    [[ "$ok" == "1" ]] && echo "UNITY_HUB_SESSION running"
    return $((1 - ok))
}

case "${1:-status}" in
    start) start_all ;;
    stop) stop_all ;;
    status) status_all ;;
    *) echo "usage: $0 start|stop|status"; exit 2 ;;
esac
