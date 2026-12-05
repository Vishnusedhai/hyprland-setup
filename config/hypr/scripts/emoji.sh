#!/usr/bin/env bash
# Emoji picker (Super+.) — copies the emoji
# The island's search does this (with image previews); rofi is the fallback
[[ -z ${HYPRISLAND_NO_ISLAND:-} ]] && qs -c island ipc call island launcher ":" >/dev/null 2>&1 && exit 0
pkill -x rofi && exit 0
if compgen -G "/usr/lib/rofi/*emoji*" >/dev/null; then
    rofi -modi emoji -show emoji -emoji-mode copy -theme "$HOME/.config/rofi/menu.rasi"
elif command -v rofimoji >/dev/null; then
    rofimoji --action copy --selector-args="-theme $HOME/.config/rofi/menu.rasi"
else
    notify-send -a hyprisland -i dialog-warning -h string:x-hyprisland-icon:alert "Emoji picker" "Install rofi-emoji: sudo pacman -S rofi-emoji"
fi
