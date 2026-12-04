#!/usr/bin/env bash
# Keybind cheatsheet (Super+/) — read straight from modules/binds.lua
pkill -x rofi && exit 0
python3 - "$HOME/.config/hypr/modules/binds.lua" <<'PY' | rofi -dmenu -i -p $'' -mesg "Search any shortcut — SUPER is the Windows key" -theme "$HOME/.config/rofi/menu.rasi" >/dev/null
import re, sys
rows = []
section = ""
for line in open(sys.argv[1], encoding="utf-8"):
    s = line.strip()
    m = re.match(r'--\s*──\s*(.+?)\s*─', s)
    if m:
        section = m.group(1)
        continue
    m = re.match(r'--\s*@cheat\s*(.+?)\s*\|\s*(.+)$', s)
    if m:
        rows.append((section, m.group(1), m.group(2)))
        continue
    m = re.match(r'bind\("([^"]+)",.*,\s*"([^"]+)"\s*(?:,\s*\{[^}]*\})?\s*\)\s*$', s)
    if m:
        rows.append((section, m.group(1), m.group(2)))
w = max((len(k) for _, k, _ in rows), default=10)
for sec, keys, desc in rows:
    keys = keys.replace("mouse:272", "LMB").replace("mouse:273", "RMB").replace("mouse_down", "Scroll↓").replace("mouse_up", "Scroll↑")
    print(f"{keys:<{w}}   {desc}   [{sec}]")
PY
