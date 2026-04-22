#!/bin/bash

str=""

while true
do
    read cin

    if [[ "$cin" == "q" ]]; then
       	 break
    fi

    if [[ -z "$str" ]]; then
    	str="$cin"
	else str="$str $cin" 
    fi
done

echo "$str"
