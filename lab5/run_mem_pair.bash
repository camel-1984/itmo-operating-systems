#!/usr/bin/env bash

set -u

script_dir=$(cd "$(dirname "$0")" && pwd)

"$script_dir/mem.bash" &
pid1=$!

"$script_dir/mem2.bash" &
pid2=$!

printf 'mem.bash pid=%d\n' "$pid1"
printf 'mem2.bash pid=%d\n' "$pid2"

wait "$pid1"
status1=$?

wait "$pid2"
status2=$?

printf 'mem.bash exit status=%d\n' "$status1"
printf 'mem2.bash exit status=%d\n' "$status2"
