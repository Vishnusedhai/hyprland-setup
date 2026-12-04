#!/usr/bin/env bash
# brightness.sh up|down — laptop screen brightness + island OSD
source "$(dirname "$0")/common.sh"
case "$1" in
    up)   brightnessctl -e4 -n2 set 5%+ >/dev/null ;;
    down) brightnessctl -e4 -n2 set 5%- >/dev/null ;;
    *) echo "usage: brightness.sh up|down"; exit 1 ;;
esac
pct=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%')
[[ -n "$pct" ]] && island brightness "$pct"
exit 0
