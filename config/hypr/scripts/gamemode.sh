#!/usr/bin/env bash
# Game mode: turns off blur, shadows, animations, gaps and rounding for max FPS.
source "$(dirname "$0")/common.sh"
FLAG="$CACHE/gamemode"

if [[ -f "$FLAG" ]]; then
    rm -f "$FLAG"
    hyprctl reload >/dev/null        # look.lua sees no flag → normal look
    island setGamemode false
    notify "Game mode off" "Effects are back" input-gaming
else
    touch "$FLAG"
    hyprctl reload >/dev/null        # look.lua sees the flag → lightweight look
    island setGamemode true
    notify "Game mode on" "Blur, shadows, animations and gaps disabled" input-gaming
fi
pkill -RTMIN+9 -x waybar 2>/dev/null
exit 0
