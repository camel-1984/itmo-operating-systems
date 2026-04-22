#!/usr/bin/env bash

set -u

if [[ ! -r /proc/meminfo ]]; then
  echo "/proc/meminfo is not available" >&2
  exit 1
fi

page_size=$(getconf PAGE_SIZE)
mem_total_kb=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
mem_free_kb=$(awk '/^MemFree:/ {print $2}' /proc/meminfo)
swap_total_kb=$(awk '/^SwapTotal:/ {print $2}' /proc/meminfo)
swap_free_kb=$(awk '/^SwapFree:/ {print $2}' /proc/meminfo)

printf 'PAGE_SIZE_BYTES=%s\n' "$page_size"
printf 'MEM_TOTAL_KB=%s\n' "$mem_total_kb"
printf 'MEM_FREE_KB=%s\n' "$mem_free_kb"
printf 'SWAP_TOTAL_KB=%s\n' "$swap_total_kb"
printf 'SWAP_FREE_KB=%s\n' "$swap_free_kb"

if command -v free >/dev/null 2>&1; then
  printf '\nfree -h\n'
  free -h
fi

if [[ -r /proc/swaps ]]; then
  printf '\n/proc/swaps\n'
  cat /proc/swaps
fi
