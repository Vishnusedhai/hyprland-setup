#!/usr/bin/env bash
h=$(date +%H)
name="${USER^}"
if   (( 10#$h < 5 ));  then echo "Up late, $name?"
elif (( 10#$h < 12 )); then echo "Good morning, $name"
elif (( 10#$h < 17 )); then echo "Good afternoon, $name"
elif (( 10#$h < 21 )); then echo "Good evening, $name"
else echo "Good night, $name"; fi
