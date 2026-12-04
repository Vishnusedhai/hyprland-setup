#!/usr/bin/env bash
# Quick-settings state for the island shade, as JSON.
source "$(dirname "$0")/common.sh"

wifi=false; ssid=""
if command -v nmcli >/dev/null; then
    [[ "$(nmcli radio wifi 2>/dev/null)" == enabled ]] && wifi=true
    ssid="$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1=="yes"{print $2; exit}')"
    if [[ -z "$ssid" ]] && nmcli -t -f type,state dev 2>/dev/null | grep -q '^ethernet:connected'; then
        ssid="Ethernet"; wifi=true
    fi
fi

bt=false; btdev=""
if command -v bluetoothctl >/dev/null; then
    bluetoothctl show 2>/dev/null | grep -q "Powered: yes" && bt=true
    btdev="$(bluetoothctl devices Connected 2>/dev/null | head -n1 | cut -d' ' -f3-)"
fi

night=false; pgrep -x hyprsunset >/dev/null && night=true
game=false; [[ -f "$CACHE/gamemode" ]] && game=true
dark=true
mode="$(jq -r '.mode // empty' "$CACHE/theme-state.json" 2>/dev/null)"
[[ "${mode:-$THEME_MODE}" == light ]] && dark=false
caffeine=false; pgrep -x hypridle >/dev/null || caffeine=true

brightness=-1
if command -v brightnessctl >/dev/null && ls /sys/class/backlight/* >/dev/null 2>&1; then
    brightness="$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%')"
    [[ "$brightness" =~ ^[0-9]+$ ]] || brightness=-1
fi

jq -cn \
    --argjson wifi "$wifi" --arg ssid "$ssid" \
    --argjson bt "$bt" --arg btDevice "$btdev" \
    --argjson night "$night" --argjson game "$game" --argjson dark "$dark" \
    --argjson caffeine "$caffeine" --argjson brightness "$brightness" \
    '{wifi:$wifi, ssid:$ssid, bt:$bt, btDevice:$btDevice, night:$night, game:$game, dark:$dark, caffeine:$caffeine, brightness:$brightness}'
