#!/usr/bin/env bash
# Keyboard backlight (laptops). Works with any keyboard light the kernel exposes as a "kbd_backlight" LED
# (ThinkPad, Dell, ASUS, HP, Lenovo IdeaPad/Legion, MSI, Framework, Apple ...), through brightnessctl.
#   kbd-light.sh                 print "level max" (exit 1 if there is no keyboard light)
#   kbd-light.sh up|down         one step brighter / dimmer (the Fn keys)
#   kbd-light.sh toggle          off ↔ the last level you used
#   kbd-light.sh cycle           off → 1 → 2 → … → max → off (like most laptops' Fn key)
#   kbd-light.sh set <level|N%>  exact level
#   kbd-light.sh save-off        remember the level and turn off (idle)
#   kbd-light.sh restore         bring back the remembered level (activity)
#   kbd-light.sh device          print the device name
source "$(dirname "$0")/common.sh"
STATE="$CACHE/kbd-light"

dev=$(brightnessctl --list --class=leds -m 2>/dev/null | awk -F, '$1 ~ /kbd_backlight/ {print $1; exit}')
if [[ -z $dev ]]; then
    [[ ${1:-} =~ ^(up|down|toggle|cycle)$ ]] && notify "Keyboard light" "No keyboard backlight found (see: doctor.sh)" dialog-warning
    exit 1
fi

cur() { brightnessctl -d "$dev" get; }
max() { brightnessctl -d "$dev" max; }
apply() {
    local lvl=$1 m; m=$(max)
    (( lvl < 0 )) && lvl=0; (( lvl > m )) && lvl=$m
    brightnessctl -q -d "$dev" set "$lvl"
    (( lvl > 0 )) && echo "$lvl" > "$STATE"
    # show it in the island (falls back to a toast if the shell isn't running)
    island kbdLight "$lvl" "$m" || notify "Keyboard light" "$(( lvl * 100 / m ))%" kbdLight
}
# step size: real levels when there are few (most laptops have 2-3), 10% when there are many
step() { local m; m=$(max); (( m <= 10 )) && echo 1 || echo $(( (m + 9) / 10 )); }

case ${1:-} in
    "")       echo "$(cur) $(max)" ;;
    device)   echo "$dev" ;;
    up)       apply $(( $(cur) + $(step) )) ;;
    down)     apply $(( $(cur) - $(step) )) ;;
    toggle)   if (( $(cur) > 0 )); then apply 0; else apply "$(cat "$STATE" 2>/dev/null || max)"; fi ;;
    cycle)    c=$(cur); m=$(max); (( c >= m )) && apply 0 || apply $(( c + $(step) )) ;;
    set)
        v=${2:?level}
        if [[ $v == *% ]]; then v=$(( ${v%\%} * $(max) / 100 )); fi
        apply "$v" ;;
    save-off) c=$(cur); (( c > 0 )) && { echo "$c" > "$STATE.idle"; brightnessctl -q -d "$dev" set 0; } ;;
    restore)  [[ -s $STATE.idle ]] && { brightnessctl -q -d "$dev" set "$(cat "$STATE.idle")"; rm -f "$STATE.idle"; } ;;
    *)        sed -n '2,13p' "$0"; exit 2 ;;
esac
exit 0
