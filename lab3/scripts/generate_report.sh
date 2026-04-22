#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PROJECT_DIR=$(cd "$SCRIPT_DIR/.." && pwd)
DEFAULT_CONFIG="$PROJECT_DIR/config/watcher.conf"
CONFIG_FILE="${WATCHER_CONFIG:-$DEFAULT_CONFIG}"

source "$CONFIG_FILE"

mkdir -p "$REPORT_DIR" "$LOG_DIR"

report_file="$REPORT_DIR/report_$(date '+%Y%m%d_%H%M%S').txt"
log_source="${LOG_FILE:-$LOG_DIR/watcher.log}"

{
    echo "Process Watcher Report"
    echo "Generated at: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "Log source: $log_source"
    echo
    if [[ -f "$log_source" ]]; then
        echo "Total log lines: $(wc -l < "$log_source")"
        echo "Processed file events: $(grep -c 'File event processed\|Directory event processed' "$log_source" || true)"
        echo "Processed FIFO events: $(grep -c 'FIFO event processed' "$log_source" || true)"
        echo "Signal reactions: $(grep -c 'Configuration reloaded\|STATUS pid=\|Mode switched\|Log rotated' "$log_source" || true)"
        echo
        echo "Last 20 log lines:"
        tail -n 20 "$log_source"
    else
        echo "Log file does not exist yet."
    fi
} > "$report_file"

echo "$report_file"
