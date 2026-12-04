#!/usr/bin/env bash
# "Now playing" line for the lock screen
[[ "$(playerctl status 2>/dev/null)" == Playing ]] || exit 0
playerctl metadata --format $'''  {{ title }}  ·  {{ artist }}' 2>/dev/null | cut -c1-80
