#!/usr/bin/env bash

set -u

limit=$1
runs=$2
script_dir=$(cd "$(dirname "$0")" && pwd)
pids=()

for ((i = 1; i <= runs; i += 1)); do
  "$script_dir/newmem.bash" "$limit" &
  pid=$!
  pids+=("$pid")

  printf 'started run=%d/%d pid=%d N=%d\n' "$i" "$runs" "$pid" "$limit"

  if (( i < runs )); then
    sleep 1
  fi
done

failed=0

for ((i = 0; i < ${#pids[@]}; i += 1)); do
  pid=${pids[i]}

  if wait "$pid"; then
    printf 'finished run=%d pid=%d status=0\n' "$((i + 1))" "$pid"
  else
    status=$?
    ((failed += 1))
    printf 'finished run=%d pid=%d status=%d\n' "$((i + 1))" "$pid" "$status"
  fi
done

printf 'summary total=%d failed=%d\n' "$runs" "$failed"
