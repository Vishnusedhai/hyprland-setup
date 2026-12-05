#!/usr/bin/env bash
# notes.sh — the notes scratchpad (Super+O): one Markdown file in a drop-down terminal.
#   NOTES_FILE (default ~/Documents/Notes/scratch.md)   NOTES_EDITOR (default: micro, nvim, nano …)
# Hyprland opens it on the special workspace "notes" (rules.lua), so Super+O shows/hides it.
source "$(dirname "$0")/common.sh"
file="${NOTES_FILE:-$HOME/Documents/Notes/scratch.md}"
file="${file/#\~/$HOME}"
mkdir -p "$(dirname "$file")"
[[ -s "$file" ]] || printf '# Notes\n\n' > "$file"
ed="${NOTES_EDITOR:-}"
if [[ -z $ed ]]; then
    for c in micro nvim vim nano; do command -v "$c" >/dev/null && { ed=$c; break; }; done
fi
[[ -n $ed ]] || { notify "Notes" "No text editor found (install micro or nano)" dialog-error; exit 1; }
term="${TERMINAL:-kitty}"
case $term in
    kitty)   exec kitty --class hyprisland-notes --title Notes -e "$ed" "$file" ;;
    ghostty) exec ghostty --class=hyprisland-notes --title=Notes -e "$ed" "$file" ;;
    foot)    exec foot --app-id hyprisland-notes --title Notes "$ed" "$file" ;;
    *)       exec kitty --class hyprisland-notes --title Notes -e "$ed" "$file" ;;
esac
