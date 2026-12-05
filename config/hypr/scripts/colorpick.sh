#!/usr/bin/env bash
# colorpick.sh [pick|list|clear]   Pick a color from the screen (Super+C): copies the hex
# and keeps the last 24 in ~/.cache/hyprisland/colors.json (Super+Shift+C shows them).
source "$(dirname "$0")/common.sh"
HIST="$CACHE/colors.json"
MAX=24

case "${1:-pick}" in
    pick)
        command -v hyprpicker >/dev/null || { notify "Color picker" "hyprpicker isn't installed" dialog-error; exit 1; }
        hex=$(hyprpicker -n -f hex 2>/dev/null | tr -d '[:space:]')
        [[ $hex =~ ^#?[0-9A-Fa-f]{6}$ ]] || exit 0
        hex="#${hex#\#}"; hex=${hex^^}
        printf '%s' "$hex" | wl-copy
        prev=$(cat "$HIST" 2>/dev/null); [[ -n $prev ]] && jq -e 'type == "array"' <<<"$prev" >/dev/null 2>&1 || prev='[]'
        jq -c --arg h "$hex" --argjson max "$MAX" '[$h] + map(select(ascii_upcase != $h)) | .[:$max]' <<<"$prev" > "$HIST.tmp" && mv -f "$HIST.tmp" "$HIST"
        notify "Color copied" "$hex" eyedropper ok ;;
    list)  cat "$HIST" 2>/dev/null || echo '[]' ;;
    clear) echo '[]' > "$HIST" ;;
    *) echo "usage: colorpick.sh [pick|list|clear]"; exit 1 ;;
esac
