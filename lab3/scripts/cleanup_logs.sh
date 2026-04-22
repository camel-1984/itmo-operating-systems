#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PROJECT_DIR=$(cd "$SCRIPT_DIR/.." && pwd)
DEFAULT_CONFIG="$PROJECT_DIR/config/watcher.conf"
CONFIG_FILE="${WATCHER_CONFIG:-$DEFAULT_CONFIG}"

source "$CONFIG_FILE"

mkdir -p "$LOG_DIR"

find "$LOG_DIR" -type f -name 'watcher.log.*' -mtime +7 -print -delete
