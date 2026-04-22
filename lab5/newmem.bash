#!/usr/bin/env bash

set -u

limit=$1
arr=(1 2 3 4 5 6 7 8 9 10)
data=()

while true; do
  data+=("${arr[@]}")

  if (( ${#data[@]} > limit )); then
    exit 0
  fi
done
