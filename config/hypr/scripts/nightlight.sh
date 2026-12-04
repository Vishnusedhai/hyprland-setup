#!/usr/bin/env bash
# Night light (warm screen) on/off using hyprsunset.
source "$(dirname "$0")/common.sh"
TEMP="${1:-4300}"
if pgrep -x hyprsunset >/dev/null; then
    pkill -x hyprsunset
    notify "Night light off" "" weather-clear
else
    setsid -f hyprsunset -t "$TEMP" >/dev/null 2>&1
    notify "Night light on" "${TEMP}K" weather-clear-night
fi
sleep 0.2
pkill -RTMIN+10 -x waybar 2>/dev/null
exit 0
