#!/usr/bin/env bash
# Toggles behind the island's quick-settings tiles.
source "$(dirname "$0")/common.sh"
case "$1" in
    wifi)
        if [[ "$(nmcli radio wifi)" == enabled ]]; then nmcli radio wifi off; else nmcli radio wifi on; fi ;;
    bt)
        if bluetoothctl show | grep -q "Powered: yes"; then bluetoothctl power off; else
            rfkill unblock bluetooth 2>/dev/null; bluetoothctl power on; fi ;;
    night)    "$SCRIPTS/nightlight.sh" >/dev/null ;;
    dark)     "$SCRIPTS/theme.sh" toggle-mode >/dev/null ;;
    game)     "$SCRIPTS/gamemode.sh" >/dev/null ;;
    caffeine)
        # Caffeine = stop hypridle so the screen never locks/sleeps
        if pgrep -x hypridle >/dev/null; then
            pkill -x hypridle; notify "Caffeine on" "Screen will stay awake" caffeine
        else
            setsid -f hypridle >/dev/null 2>&1; notify "Caffeine off" "Normal screen timeout" caffeine
        fi ;;
    *) echo "usage: qs-toggle.sh wifi|bt|night|dark|game|caffeine"; exit 1 ;;
esac
