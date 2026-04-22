#!/usr/bin/env bash

set -u

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PROJECT_DIR=$(cd "$SCRIPT_DIR/.." && pwd)
CONFIG_FILE="${WATCHER_CONFIG:-$PROJECT_DIR/config/watcher.conf}"

[[ -f "$CONFIG_FILE" ]] || { echo "Config file not found: $CONFIG_FILE" >&2; exit 1; }
source "$CONFIG_FILE"

APP_NAME="${APP_NAME:-process-watcher}"
BASE_DIR="${BASE_DIR:-$PROJECT_DIR/state}"
WATCH_PATH="${WATCH_PATH:-$BASE_DIR/input/events.log}"
WATCH_MODE="${WATCH_MODE:-file}"
FIFO_PATH="${FIFO_PATH:-$BASE_DIR/input/watcher.fifo}"
LOG_DIR="${LOG_DIR:-$BASE_DIR/logs}"
LOG_FILE="${LOG_FILE:-$LOG_DIR/watcher.log}"
PID_FILE="${PID_FILE:-$BASE_DIR/process-watcher.pid}"
STATE_FILE="${STATE_FILE:-$BASE_DIR/watcher.state}"
REPORT_DIR="${REPORT_DIR:-$BASE_DIR/reports}"
POLL_INTERVAL="${POLL_INTERVAL:-2}"
MODE_NAME="${MODE_NAME:-NORMAL}"
ROTATE_ON_USR2="${ROTATE_ON_USR2:-1}"
CREATE_PATHS="${CREATE_PATHS:-1}"

RUNNING=1
RELOAD_REQUESTED=0
STATUS_REQUESTED=0
USR2_REQUESTED=0
EVENTS_PROCESSED=0
FIFO_EVENTS=0
FILE_EVENTS=0
LOOPS=0
START_TS=$(date +%s)
LAST_FILE_SIZE=0
WATCH_SNAPSHOT=""

ts() { date '+%Y-%m-%d %H:%M:%S'; }
log() { mkdir -p "$LOG_DIR"; printf '[%s] [%s] %s\n' "$(ts)" "$1" "$2" >> "$LOG_FILE"; }

save_state() {
    mkdir -p "$(dirname "$STATE_FILE")"
    cat > "$STATE_FILE" <<EOF
APP_NAME=$APP_NAME
PID=$$
RUNNING=$RUNNING
WATCH_MODE=$WATCH_MODE
WATCH_PATH=$WATCH_PATH
FIFO_PATH=$FIFO_PATH
LOG_FILE=$LOG_FILE
MODE_NAME=$MODE_NAME
EVENTS_PROCESSED=$EVENTS_PROCESSED
FIFO_EVENTS=$FIFO_EVENTS
FILE_EVENTS=$FILE_EVENTS
LOOPS=$LOOPS
UPDATED_AT=$(ts)
EOF
}

ensure_paths() {
    mkdir -p "$BASE_DIR" "$LOG_DIR" "$REPORT_DIR" "$(dirname "$WATCH_PATH")" "$(dirname "$FIFO_PATH")"
    [[ "$CREATE_PATHS" == "1" && "$WATCH_MODE" == "file" && ! -f "$WATCH_PATH" ]] && : > "$WATCH_PATH"
    [[ "$CREATE_PATHS" == "1" && "$WATCH_MODE" == "dir" && ! -d "$WATCH_PATH" ]] && mkdir -p "$WATCH_PATH"
    [[ -p "$FIFO_PATH" ]] || { rm -f "$FIFO_PATH"; mkfifo "$FIFO_PATH"; }
    touch "$LOG_FILE"
}

load_config() {
    source "$CONFIG_FILE"
    WATCH_MODE="${WATCH_MODE:-file}"
    WATCH_PATH="${WATCH_PATH:-$BASE_DIR/input/events.log}"
    FIFO_PATH="${FIFO_PATH:-$BASE_DIR/input/watcher.fifo}"
    LOG_DIR="${LOG_DIR:-$BASE_DIR/logs}"
    LOG_FILE="${LOG_FILE:-$LOG_DIR/watcher.log}"
    REPORT_DIR="${REPORT_DIR:-$BASE_DIR/reports}"
    POLL_INTERVAL="${POLL_INTERVAL:-2}"
    MODE_NAME="${MODE_NAME:-NORMAL}"
    ROTATE_ON_USR2="${ROTATE_ON_USR2:-1}"
    CREATE_PATHS="${CREATE_PATHS:-1}"
}

rotate_log() {
    if [[ -f "$LOG_FILE" ]]; then
        mv "$LOG_FILE" "$LOG_FILE.$(date '+%Y%m%d_%H%M%S')"
    fi
    : > "$LOG_FILE"
    log INFO "Log rotated"
}

status_snapshot() {
    local uptime=$(( $(date +%s) - START_TS ))
    log INFO "STATUS pid=$$ mode=$MODE_NAME watch_mode=$WATCH_MODE total=$EVENTS_PROCESSED file=$FILE_EVENTS fifo=$FIFO_EVENTS loops=$LOOPS uptime_sec=$uptime"
}

handle_fifo() {
    local line
    while IFS= read -r -t 1 -u 3 line; do
        [[ -z "${line// }" ]] && continue
        case "$line" in
            STATUS) STATUS_REQUESTED=1; log INFO "FIFO command received: STATUS" ;;
            STOP) log INFO "FIFO command received: STOP"; RUNNING=0 ;;
            MODE:*) MODE_NAME="${line#MODE:}"; log INFO "FIFO mode changed to $MODE_NAME" ;;
            *) EVENTS_PROCESSED=$((EVENTS_PROCESSED + 1)); FIFO_EVENTS=$((FIFO_EVENTS + 1)); log INFO "FIFO event processed: $line" ;;
        esac
    done
}

handle_file() {
    local size chunk line
    size=$(wc -c < "$WATCH_PATH" 2>/dev/null | tr -d '[:space:]')
    size="${size:-0}"
    (( size < LAST_FILE_SIZE )) && LAST_FILE_SIZE=0
    (( size <= LAST_FILE_SIZE )) && return
    chunk=$(tail -c +"$((LAST_FILE_SIZE + 1))" "$WATCH_PATH" 2>/dev/null || true)
    while IFS= read -r line; do
        [[ -z "${line// }" ]] && continue
        EVENTS_PROCESSED=$((EVENTS_PROCESSED + 1))
        FILE_EVENTS=$((FILE_EVENTS + 1))
        log INFO "File event processed: $line"
    done <<< "$chunk"
    LAST_FILE_SIZE=$size
}

handle_dir() {
    local snapshot added line
    snapshot=$(find "$WATCH_PATH" -maxdepth 1 -mindepth 1 -printf '%P|%TY-%Tm-%Td %TH:%TM:%TS|%s\n' 2>/dev/null | LC_ALL=C sort || true)
    [[ -z "$WATCH_SNAPSHOT" ]] && { WATCH_SNAPSHOT="$snapshot"; return; }
    [[ "$snapshot" == "$WATCH_SNAPSHOT" ]] && return
    added=$(comm -13 <(printf '%s\n' "$WATCH_SNAPSHOT") <(printf '%s\n' "$snapshot") 2>/dev/null || true)
    while IFS= read -r line; do
        [[ -z "$line" ]] && continue
        EVENTS_PROCESSED=$((EVENTS_PROCESSED + 1))
        FILE_EVENTS=$((FILE_EVENTS + 1))
        log INFO "Directory event processed: $line"
    done <<< "$added"
    WATCH_SNAPSHOT="$snapshot"
}

process_pending() {
    if (( RELOAD_REQUESTED )); then
        RELOAD_REQUESTED=0
        load_config
        ensure_paths
        log INFO "Configuration reloaded from $CONFIG_FILE"
    fi
    if (( STATUS_REQUESTED )); then
        STATUS_REQUESTED=0
        status_snapshot
    fi
    if (( USR2_REQUESTED )); then
        USR2_REQUESTED=0
        if [[ "$ROTATE_ON_USR2" == "1" ]]; then
            rotate_log
        else
            [[ "$MODE_NAME" == "NORMAL" ]] && MODE_NAME="MAINTENANCE" || MODE_NAME="NORMAL"
            log INFO "Mode switched to $MODE_NAME after SIGUSR2"
        fi
    fi
}

cleanup() {
    exec 3>&- 2>/dev/null || true
    exec 3<&- 2>/dev/null || true
    rm -f "$PID_FILE"
    save_state
}

trap 'RUNNING=0' TERM INT
trap 'RELOAD_REQUESTED=1' HUP
trap 'STATUS_REQUESTED=1' USR1
trap 'USR2_REQUESTED=1' USR2

ensure_paths
exec 3<>"$FIFO_PATH"
echo "$$" > "$PID_FILE"
save_state
log INFO "Watcher started pid=$$ watch_mode=$WATCH_MODE watch_path=$WATCH_PATH"

if [[ "$WATCH_MODE" == "file" ]]; then
    LAST_FILE_SIZE=$(wc -c < "$WATCH_PATH" 2>/dev/null | tr -d '[:space:]')
    LAST_FILE_SIZE="${LAST_FILE_SIZE:-0}"
elif [[ "$WATCH_MODE" == "dir" ]]; then
    WATCH_SNAPSHOT=$(find "$WATCH_PATH" -maxdepth 1 -mindepth 1 -printf '%P|%TY-%Tm-%Td %TH:%TM:%TS|%s\n' 2>/dev/null | LC_ALL=C sort || true)
fi

while (( RUNNING )); do
    LOOPS=$((LOOPS + 1))
    handle_fifo
    case "$WATCH_MODE" in
        file) handle_file ;;
        dir) handle_dir ;;
        fifo) : ;;
        *) log ERROR "Unsupported WATCH_MODE=$WATCH_MODE"; RUNNING=0 ;;
    esac
    process_pending
    save_state
    sleep "$POLL_INTERVAL"
done

log INFO "Watcher stopping gracefully pid=$$ total_events=$EVENTS_PROCESSED"
cleanup
