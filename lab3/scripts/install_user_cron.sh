#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PROJECT_DIR=$(cd "$SCRIPT_DIR/.." && pwd)
DEFAULT_CONFIG="$PROJECT_DIR/config/watcher.conf"
CONFIG_FILE="${WATCHER_CONFIG:-$DEFAULT_CONFIG}"
CRON_LOG_DIR="$PROJECT_DIR/state/logs"

existing=$(mktemp)
newcron=$(mktemp)

mkdir -p "$CRON_LOG_DIR"

crontab -l 2>/dev/null > "$existing" || true

grep -v 'process-watcher' "$existing" > "$newcron" || true
cat >> "$newcron" <<EOF
0 0 * * * WATCHER_CONFIG=$CONFIG_FILE $PROJECT_DIR/scripts/generate_report.sh >> $CRON_LOG_DIR/cron.log 2>&1 # process-watcher daily report
30 0 * * * WATCHER_CONFIG=$CONFIG_FILE $PROJECT_DIR/scripts/cleanup_logs.sh >> $CRON_LOG_DIR/cron.log 2>&1 # process-watcher cleanup
EOF

crontab "$newcron"
rm -f "$existing" "$newcron"
echo "Crontab updated"
