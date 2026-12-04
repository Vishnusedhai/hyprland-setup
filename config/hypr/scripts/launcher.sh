#!/usr/bin/env bash
# App launcher (press again to close)
#   launcher.sh [drun|run|window]
source "$(dirname "$0")/common.sh"
pkill -x rofi && exit 0

if ! command -v rofi >/dev/null; then
    notify "Launcher" "rofi isn't installed. Run: doctor.sh --fix" dialog-error
    exit 1
fi

mode=${1:-drun}
case $mode in drun|run|window) ;; *) mode=drun ;; esac

log="$CACHE/rofi.log"
mkdir -p "$CACHE"
rofi -show "$mode" 2>"$log"
rc=$?
# 0 = picked something, 1 = closed with Esc; anything else (or an error message) = rofi failed
if (( rc > 1 )) || grep -qiE 'error|failed|cannot' "$log"; then
    msg=$(grep -iE 'error|failed|cannot' "$log" | head -1 | cut -c1-140)
    notify "Launcher failed" "${msg:-rofi exited with code $rc} (details: ~/.cache/hyprisland/rofi.log)" dialog-error
    # fall back to rofi's built-in look so you can still launch apps
    rofi -show "$mode" -no-config -theme-str 'window { width: 640px; }' 2>/dev/null
fi
