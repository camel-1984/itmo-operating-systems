#!/usr/bin/env bash

set -u

script_dir=$(cd "$(dirname "$0")" && pwd)
report_file="$script_dir/report2.log"
arr=(1 2 3 4 5 6 7 8 9 10)
step=0
data=()

: > "$report_file"

while true; do
  data+=("${arr[@]}")
  ((step += 1))

  if (( step % 100000 == 0 )); then
    printf '%d\n' "${#data[@]}" >> "$report_file"
  fi
done
