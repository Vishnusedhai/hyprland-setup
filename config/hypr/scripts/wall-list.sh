#!/usr/bin/env bash
# wall-list.sh [theme-id|all|current]
# Prints "<wallpaper>\t<thumbnail>" per line, making cached thumbnails as needed.
#   all      every wallpaper (including theme folders)
#   current  the active theme's wallpapers (or all in Auto)      (default)
#   <id>     one theme's folder
source "$(dirname "$0")/common.sh"
THUMBS="$CACHE/thumbs"
mkdir -p "$THUMBS"

# 960x600 thumbnails (sharp enough for the chooser's slices on a 1440p screen)
thumb_of() { printf '%s/%s-960.jpg' "$THUMBS" "$(printf '%s' "$1" | md5sum | cut -c1-16)"; }
export -f thumb_of
export THUMBS MAGICK

case "${1:-current}" in
    all)     mapfile -t walls < <(list_images "$WALLPAPER_DIR" 3) ;;
    current) mapfile -t walls < <(current_walls) ;;
    auto)    mapfile -t walls < <(list_images "$WALLPAPER_DIR" 3) ;;
    *)       mapfile -t walls < <(list_images "$(theme_wall_dir "$1")") ;;
esac

if [[ -n "$MAGICK" ]] && (( ${#walls[@]} )); then
    for w in "${walls[@]}"; do
        t="$(thumb_of "$w")"
        [[ -f "$t" && "$t" -nt "$w" ]] || printf '%s\0' "$w"
    done | xargs -0 -r -P "$(nproc)" -I{} bash -c \
        '"$MAGICK" "$1[0]" -resize 960x600^ -gravity center -extent 960x600 -quality 88 "$(thumb_of "$1")" 2>/dev/null' _ {}
fi

for w in "${walls[@]}"; do
    t="$(thumb_of "$w")"
    [[ -f "$t" ]] || t="$w"
    printf '%s\t%s\n' "$w" "$t"
done
