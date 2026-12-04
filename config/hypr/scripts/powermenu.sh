#!/usr/bin/env bash
# Power menu (Super+Esc)
source "$(dirname "$0")/common.sh"
pkill -x rofi && exit 0

lock=$''; suspend=$''; logout=$''; reboot=$''; shutdown=$''; bios=$''
up=$(uptime -p | sed 's/^up //')

choice=$(printf '%s\n' "$lock" "$suspend" "$logout" "$reboot" "$shutdown" "$bios" | \
    rofi -dmenu -p "" -mesg "Up for $up   ·   lock · sleep · log out · restart · power off · firmware" \
         -theme "$HOME/.config/rofi/powermenu.rasi")

confirm() {
    [[ "$(printf 'Yes\nNo\n' | rofi -dmenu -p "$1?" -mesg "Really $1?" -theme "$HOME/.config/rofi/menu.rasi")" == Yes ]]
}

# Tell the session saver this was a clean exit (no "restore apps?" next login)
clean() { "$SCRIPTS/session.py" clean >/dev/null 2>&1; }

case "$choice" in
    "$lock")     loginctl lock-session ;;
    "$suspend")  systemctl suspend ;;
    "$logout")   confirm "log out"  && { clean; hyprctl dispatch 'hl.dsp.exit()'; } ;;
    "$reboot")   confirm "restart"  && { clean; systemctl reboot; } ;;
    "$shutdown") confirm "power off" && { clean; systemctl poweroff; } ;;
    "$bios")     confirm "restart into firmware (BIOS/UEFI) setup" && { clean; systemctl reboot --firmware-setup; } ;;
esac
