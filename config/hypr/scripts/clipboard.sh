#!/usr/bin/env bash
# Clipboard history (Super+V). Alt+Delete removes an entry.
# The island's search does this (with image previews); rofi is the fallback
[[ -z ${HYPRISLAND_NO_ISLAND:-} ]] && qs -c island ipc call island launcher ";" >/dev/null 2>&1 && exit 0
pkill -x rofi && exit 0
sel=$(cliphist list | rofi -dmenu -i -display-columns 2 -p $'' \
      -mesg "Enter: copy · Alt+Del: delete entry · Ctrl+Shift+Del: wipe all" \
      -kb-custom-1 "Alt+Delete" -kb-custom-2 "Control+Shift+Delete" \
      -theme "$HOME/.config/rofi/menu.rasi")
code=$?
case $code in
    0)  [[ -n "$sel" ]] && cliphist decode <<< "$sel" | wl-copy ;;
    10) [[ -n "$sel" ]] && cliphist delete <<< "$sel" && exec "$0" ;;
    11) cliphist wipe && notify-send -a hyprisland -i user-trash -h string:x-hyprisland-icon:trash "Clipboard" "History cleared" ;;
esac
