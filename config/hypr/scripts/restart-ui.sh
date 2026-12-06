#!/usr/bin/env bash
# Restart the shell (bar + island + panels). Super+Shift+B
pkill -x waybar 2>/dev/null          # old bar from earlier versions
pkill -f "qs -c island"; pkill -x qs; pkill -x quickshell
sleep 0.4
# errors go to a log so "the bar didn't start" can say why
mkdir -p "$HOME/.cache/hyprisland"
setsid -f qs -c island >"$HOME/.cache/hyprisland/shell.log" 2>&1
