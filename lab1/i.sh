#!/bin/bash

a=$1
b=$2
c=$3

max="$a"


if [[ "$b" -gt "$max" ]]; then 
	max="$b" 
fi

if [[ "$c" -gt "$max" ]]; then
	max="$c"
fi

echo "$max"
