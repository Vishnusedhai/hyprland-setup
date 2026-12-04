#!/usr/bin/env bash
# Rofi grid wallpaper picker (Super+Ctrl+W). The island roller is Super+W.
source "$(dirname "$0")/common.sh"
pkill -x rofi && exit 0

list="$("$SCRIPTS/wall-list.sh")"
[[ -z "$list" ]] && { notify "Wallpaper" "No images in $WALLPAPER_DIR" dialog-warning; exit 1; }

idx=$(while IFS=$'\t' read -r f t; do
        printf '%s\0icon\x1f%s\n' "$(basename "${f%.*}")" "$t"
      done <<< "$list" | rofi -dmenu -i -show-icons -format i -p $'' -theme "$HOME/.config/rofi/wallpaper.rasi")

[[ -z "$idx" ]] && exit 0
wall="$(sed -n "$((idx + 1))p" <<< "$list" | cut -f1)"
"$SCRIPTS/wallpaper.sh" set "$wall"
