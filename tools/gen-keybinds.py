#!/usr/bin/env python3
"""Generate docs/KEYBINDS.md from config/hypr/modules/binds.lua (same source as the Super+/ cheatsheet).
   tools/gen-keybinds.py          write the file
   tools/gen-keybinds.py --check  exit 1 if the file is out of date (used by CI)"""
import os, re, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = open(os.path.join(root, "config/hypr/modules/binds.lua"), encoding="utf-8").read()

def pretty(keys):
    names = {"SUPER": "Super", "SHIFT": "Shift", "CTRL": "Ctrl", "ALT": "Alt", "Return": "Enter",
             "period": ".", "slash": "/", "comma": ",", "escape": "Esc", "Escape": "Esc", "Print": "Print",
             "space": "Space", "Space": "Space", "mouse:272": "Left drag", "mouse:273": "Right drag",
             "left": "←", "right": "→", "up": "↑", "down": "↓", "mouse_down": "Scroll down", "mouse_up": "Scroll up", "grave": "`", "Tab": "Tab",
             "bracketleft": "[", "bracketright": "]"}
    parts = [p.strip() for p in keys.split("+")]
    out = []
    for p in parts:
        p = names.get(p, p)
        if p.startswith("XF86"): p = re.sub(r"(?<!^)([A-Z])", r" \1", p[4:])
        out.append(p)
    return " + ".join("`` ` ``" if p == "`" else f"`{p}`" for p in out)

sections, cur = [], None
for line in src.splitlines():
    m = re.match(r"--\s*──\s*(.+?)\s*─", line)
    if m:
        cur = (m.group(1), []); sections.append(cur); continue
    m = re.match(r"--\s*@cheat\s+(.+?)\s*\|\s*(.+)$", line)
    if m and cur: cur[1].append((m.group(1), m.group(2))); continue
    # the description is the last string argument (before an optional { opts } table)
    m = re.match(r'\s*bind\("([^"]+)",.*,\s*"([^"]*)"\s*(?:,\s*\{[^}]*\})?\s*\)\s*$', line)
    if m and cur and m.group(2): cur[1].append((m.group(1), m.group(2)))

lines = ["# Keybinds", "",
         "Generated from [`config/hypr/modules/binds.lua`](../config/hypr/modules/binds.lua) by `tools/gen-keybinds.py`.",
         "Press `Super + /` on the desktop for a searchable version.", ""]
for title, rows in sections:
    if not rows: continue
    lines += [f"## {title}", "", "| Keys | Action |", "|---|---|"]
    lines += [f"| {pretty(k)} | {d} |" for k, d in rows]
    lines.append("")
text = "\n".join(lines)
path = os.path.join(root, "docs/KEYBINDS.md")
if "--check" in sys.argv:
    same = os.path.exists(path) and open(path, encoding="utf-8").read() == text
    print("docs/KEYBINDS.md is up to date" if same else "docs/KEYBINDS.md is out of date: run tools/gen-keybinds.py")
    sys.exit(0 if same else 1)
open(path, "w", encoding="utf-8").write(text)
print(f"wrote docs/KEYBINDS.md ({sum(len(r) for _, r in sections)} binds)")
