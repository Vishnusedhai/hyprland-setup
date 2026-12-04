#!/usr/bin/env bash
# JSON status for small waybar modules. Usage: status.sh record|gamemode|nightlight|updates|notifications
CACHE="$HOME/.cache/hyprisland"

json() { # text class tooltip [alt]
    local alt="${4:-$2}"
    printf '{"text":"%s","class":"%s","alt":"%s","tooltip":"%s"}\n' "$1" "$2" "$alt" "$3"
}

case "$1" in
record)
    if [[ "$(cat "$CACHE/recording" 2>/dev/null)" == 1 ]]; then
        json $'  REC' on "Recording… click to stop"
    else
        json $'' off "Record region (left click) · screen (right click)"
    fi ;;
gamemode)
    if [[ -f "$CACHE/gamemode" ]]; then
        json $'' on "Game mode ON: no blur, no animations, no gaps"
    else
        json $'' off "Game mode off"
    fi ;;
nightlight)
    if pgrep -x hyprsunset >/dev/null; then
        json $'' on "Night light ON"
    else
        json $'' off "Night light off"
    fi ;;
updates)
    repo=$(checkupdates 2>/dev/null | wc -l)
    aur=0
    if command -v yay >/dev/null; then aur=$(yay -Qua 2>/dev/null | wc -l)
    elif command -v paru >/dev/null; then aur=$(paru -Qua 2>/dev/null | wc -l); fi
    total=$((repo + aur))
    if (( total > 0 )); then
        json $''"  $total" has "$repo from repos, $aur from AUR — click to update"
    else
        json "" none "System is up to date"
    fi ;;
notifications)
    out=$(qs -c island ipc call island status 2>/dev/null)
    if [[ "$out" == \{* ]]; then echo "$out"; else json "" none "Island not running" none; fi ;;
*)
    echo "usage: $0 record|gamemode|nightlight|updates|notifications" >&2; exit 1 ;;
esac
