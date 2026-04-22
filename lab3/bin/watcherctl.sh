#!/usr/bin/env bash

set -u

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PROJECT_DIR=$(cd "$SCRIPT_DIR/.." && pwd)
CONFIG_FILE="${WATCHER_CONFIG:-$PROJECT_DIR/config/watcher.conf}"

[[ -f "$CONFIG_FILE" ]] || { echo "Config file not found: $CONFIG_FILE" >&2; exit 1; }
source "$CONFIG_FILE"

PID_FILE="${PID_FILE:-$PROJECT_DIR/state/process-watcher.pid}"
STATE_FILE="${STATE_FILE:-$PROJECT_DIR/state/watcher.state}"
LOG_FILE="${LOG_FILE:-$PROJECT_DIR/state/logs/watcher.log}"
WATCHER_BIN="$PROJECT_DIR/bin/watcher.sh"

pid() { [[ -f "$PID_FILE" ]] && cat "$PID_FILE"; }
is_running() { local p; p=$(pid); [[ -n "${p:-}" ]] && kill -0 "$p" 2>/dev/null; }

start() {
    if is_running; then
        echo "Watcher already running with PID $(pid)"
        return
    fi
    mkdir -p "$(dirname "$PID_FILE")"
    nohup "$WATCHER_BIN" >/dev/null 2>&1 &
    sleep 1
    is_running && echo "Watcher started with PID $(pid)" || { echo "Watcher failed to start"; exit 1; }
}

stop() {
    local p
    if ! is_running; then
        echo "Watcher is not running"
        rm -f "$PID_FILE"
        return
    fi
    p=$(pid)
    kill -TERM "$p"
    for _ in $(seq 1 10); do
        kill -0 "$p" 2>/dev/null || { echo "Watcher stopped"; rm -f "$PID_FILE"; return; }
        sleep 1
    done
    echo "Graceful stop timed out, sending SIGKILL"
    kill -KILL "$p" 2>/dev/null || true
    rm -f "$PID_FILE"
}

status() {
    if is_running; then
        echo "Watcher is running with PID $(pid)"
        [[ -f "$STATE_FILE" ]] && cat "$STATE_FILE"
    else
        echo "Watcher is not running"
        [[ -f "$STATE_FILE" ]] && cat "$STATE_FILE"
        exit 1
    fi
}

signal_cmd() {
    local sig="$1" name="$2"
    is_running || { echo "Watcher is not running"; exit 1; }
    kill "-$sig" "$(pid)"
    echo "$name signal sent"
}

logs() {
    mkdir -p "$(dirname "$LOG_FILE")"
    touch "$LOG_FILE"
    tail -F "$LOG_FILE"
}

case "${1:-}" in
    start) start ;;
    stop) stop ;;
    restart) stop; start ;;
    status) status ;;
    run) exec "$WATCHER_BIN" ;;
    reload) signal_cmd HUP Reload ;;
    snapshot) signal_cmd USR1 Status ;;
    rotate) signal_cmd USR2 Rotate ;;
    logs) logs ;;
    *) echo "Usage: $0 {start|stop|restart|status|run|reload|snapshot|rotate|logs}"; exit 1 ;;
esac
