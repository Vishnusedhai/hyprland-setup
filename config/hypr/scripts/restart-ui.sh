#!/usr/bin/env bash
# Restart the shell (bar + island + panels). Super+Shift+B
pkill -x waybar 2>/dev/null          # old bar from earlier versions
pkill -f "qs -c island"; pkill -x qs; pkill -x quickshell
sleep 0.4
setsid -f qs -c island >/dev/null 2>&1
