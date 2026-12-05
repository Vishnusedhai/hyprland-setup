#!/usr/bin/env bash
# screenshot.sh area|screen|window|edit
# Saves to ~/Pictures/Screenshots and copies to the clipboard.
source "$(dirname "$0")/common.sh"
DIR="$HOME/Pictures/Screenshots"
mkdir -p "$DIR"
FILE="$DIR/Screenshot_$(date +%Y-%m-%d_%H-%M-%S).png"

# Material-ish selection colors from the theme
sel_colors() {
    local p; p=$(grep -o '"primary": "#[0-9a-fA-F]*"' "$CACHE/colors.json" 2>/dev/null | grep -o '#[0-9a-fA-F]*')
    p="${p:-#b4c5ff}"
    printf -- '-b 00000066 -c %sff -s %s22 -w 2' "${p#\#}" "${p#\#}"
}

select_area() {
    # Freeze the screen while selecting so menus/tooltips stay put
    hyprpicker -r -z >/dev/null 2>&1 & local freeze=$!
    sleep 0.15
    # shellcheck disable=SC2046
    local g; g=$(slurp -d $(sel_colors) 2>/dev/null)
    kill "$freeze" 2>/dev/null
    echo "$g"
}

case "${1:-area}" in
    area)
        g=$(select_area); [[ -z "$g" ]] && exit 0
        grim -g "$g" "$FILE" ;;
    screen)
        mon=$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')
        grim -o "$mon" "$FILE" ;;
    window)
        g=$(hyprctl activewindow -j | jq -r '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')
        grim -g "$g" "$FILE" ;;
    edit)
        g=$(select_area); [[ -z "$g" ]] && exit 0
        grim -g "$g" - | satty --filename - --output-filename "$FILE" --copy-command wl-copy --early-exit --init-tool brush
        exit 0 ;;
    *) echo "usage: screenshot.sh area|screen|window|edit"; exit 1 ;;
esac

[[ -f "$FILE" ]] || exit 1
wl-copy --type image/png < "$FILE"
island sound screenshot &

# Notification with actions (answered in the island)
(
    action=$(notify-send -a "Screenshot" -i "$FILE" -h "string:image-path:$FILE" \
        -A "edit=Edit" -A "open=Open folder" -A "delete=Delete" \
        "Screenshot saved" "Copied to clipboard · $(basename "$FILE")" 2>/dev/null)
    case "$action" in
        edit)   satty --filename "$FILE" --output-filename "$FILE" --copy-command wl-copy ;;
        open)   xdg-open "$DIR" ;;
        delete) rm -f "$FILE" ;;
    esac
) &
disown
