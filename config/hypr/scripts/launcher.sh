#!/usr/bin/env bash
# Spotlight search (press again to close)
#   launcher.sh            apps, commands, calculator, web
#   launcher.sh files|clipboard|emoji|calc|commands|colors|web
#   launcher.sh run|window  rofi's run / window modes
# Opens the island's own search; falls back to rofi when the shell isn't running.
source "$(dirname "$0")/common.sh"

mode=${1:-apps}
case $mode in
    apps|drun) prefix="" ;;
    files)     prefix="/" ;;
    clipboard) prefix=";" ;;
    emoji)     prefix=":" ;;
    calc)      prefix="=" ;;
    commands)  prefix=">" ;;
    colors)    prefix="#" ;;
    web)       prefix="?" ;;
    run|window) prefix="" ;;
    *) prefix="" ;;
esac

if [[ $mode != run && $mode != window ]] && qs -c island ipc call island launcher "$prefix" >/dev/null 2>&1; then
    exit 0
fi

# ── fallback: rofi ──
pkill -x rofi && exit 0
if ! command -v rofi >/dev/null; then
    notify "Launcher" "The shell isn't running and rofi isn't installed. Run: doctor.sh --fix" dialog-error
    exit 1
fi
case $mode in
    clipboard) HYPRISLAND_NO_ISLAND=1 exec "$SCRIPTS/clipboard.sh" ;;
    emoji)     HYPRISLAND_NO_ISLAND=1 exec "$SCRIPTS/emoji.sh" ;;
    run|window) rmode=$mode ;;
    *) rmode=drun ;;
esac

log="$CACHE/rofi.log"
rofi -show "$rmode" 2>"$log"
rc=$?
# 0 = picked something, 1 = closed with Esc; anything else (or an error message) = rofi failed
if (( rc > 1 )) || grep -qiE 'error|failed|cannot' "$log"; then
    msg=$(grep -iE 'error|failed|cannot' "$log" | head -1 | cut -c1-140)
    notify "Launcher failed" "${msg:-rofi exited with code $rc} (details: ~/.cache/hyprisland/rofi.log)" dialog-error
    rofi -show "$rmode" -no-config -theme-str 'window { width: 640px; }' 2>/dev/null
fi
