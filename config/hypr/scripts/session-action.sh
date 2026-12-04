#!/usr/bin/env bash
# session-action.sh lock|suspend|logout|reboot|poweroff
# Used by the shell's power panel. Marks the session as cleanly ended first,
# so you don't get the "restore apps?" prompt next login.
SCRIPTS="$(dirname "$0")"
clean() { "$SCRIPTS/session.py" clean >/dev/null 2>&1; }
case "$1" in
    lock)     "$(dirname "$0")/lock.sh" & disown ;;
    suspend)  systemctl suspend ;;
    logout)   clean; hyprctl dispatch 'hl.dsp.exit()' ;;
    reboot)   clean; systemctl reboot ;;
    poweroff) clean; systemctl poweroff ;;
    *) echo "usage: session-action.sh lock|suspend|logout|reboot|poweroff"; exit 1 ;;
esac
