#!/usr/bin/env python3
"""Session saver — reopen your apps after a crash or a power cut.

  session.py start    run at login: offer to restore if the last session did
                      not end cleanly, then save open apps every minute
  session.py save     save once
  session.py restore  reopen the saved apps on their workspaces
  session.py clean    mark this session as cleanly ended (power menu calls it)
"""
import json
import os
import shlex
import subprocess
import sys
import time

CACHE = os.path.expanduser("~/.cache/hyprisland")
SESSION = os.path.join(CACHE, "session.json")
CLEAN = os.path.join(CACHE, "session-clean")
INTERVAL = 60
MAX_AGE = 7 * 24 * 3600

# Windows we never restore (helpers, popups, the bar terminals)
IGNORE_CLASSES = {
    "", "hyprisland-float", "xdg-desktop-portal-gtk", "polkit-gnome-authentication-agent-1",
    "hyprpolkitagent", "org.kde.polkit-kde-authentication-agent-1", "com.gabm.satty",
    "pavucontrol", "org.pulseaudio.pavucontrol", "nm-connection-editor", "blueman-manager",
}
IGNORE_EXE = {"hyprland", "Hyprland", "bwrap", "qs", "quickshell", "waybar", "rofi"}


def hyprctl_json(what):
    try:
        out = subprocess.run(["hyprctl", what, "-j"], capture_output=True, text=True, timeout=5).stdout
        return json.loads(out)
    except Exception:
        return []


def cmdline(pid):
    try:
        with open(f"/proc/{pid}/cmdline", "rb") as f:
            parts = [p.decode(errors="replace") for p in f.read().split(b"\0") if p]
        return parts
    except OSError:
        return []


def save():
    clients = hyprctl_json("clients")
    seen, apps = set(), []
    for c in clients:
        if not c.get("mapped", True) or c.get("pid", 0) <= 0:
            continue
        cls = c.get("class", "") or c.get("initialClass", "")
        if cls in IGNORE_CLASSES:
            continue
        argv = cmdline(c["pid"])
        if not argv or os.path.basename(argv[0]) in IGNORE_EXE:
            continue
        ws = c.get("workspace", {}) or {}
        ws_name = str(ws.get("name") or ws.get("id") or "1")
        key = (tuple(argv), ws_name)
        if key in seen:
            continue
        seen.add(key)
        apps.append({"argv": argv, "workspace": ws_name, "class": cls, "floating": bool(c.get("floating"))})
    if not apps:
        return  # don't overwrite a good session with an empty desktop
    os.makedirs(CACHE, exist_ok=True)
    tmp = SESSION + ".tmp"
    with open(tmp, "w") as f:
        json.dump({"time": time.time(), "apps": apps}, f, indent=1)
    os.replace(tmp, SESSION)


def load():
    try:
        with open(SESSION) as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def lua_str(s):
    # Lua long string; pick a level that does not appear in the text
    level = 0
    while ("]" + "=" * level + "]") in s:
        level += 1
    eq = "=" * level
    return f"[{eq}[{s}]{eq}]"


def restore():
    data = load()
    if not data:
        return
    for app in data.get("apps", []):
        cmd = shlex.join(app["argv"])
        ws = app.get("workspace", "1")
        rule = f'{{ workspace = {lua_str(ws + " silent")} }}'
        subprocess.run(["hyprctl", "dispatch", f"hl.dsp.exec_cmd({lua_str(cmd)}, {rule})"],
                       capture_output=True, timeout=5)
        time.sleep(0.25)


def ask_restore(n):
    try:
        out = subprocess.run(
            ["notify-send", "-a", "Session", "-i", "system-reboot", "-u", "critical",
             "-A", "restore=Reopen apps", "-A", "skip=No thanks",
             "Restore last session?",
             f"Your PC didn't shut down cleanly (power cut or crash). Reopen {n} app{'s' if n != 1 else ''}?"],
            capture_output=True, text=True, timeout=120).stdout.strip()
        return out == "restore"
    except Exception:
        return False


def start():
    time.sleep(6)  # let the island (notification daemon) come up
    was_clean = os.path.exists(CLEAN)
    try:
        os.remove(CLEAN)
    except OSError:
        pass
    data = load()
    if not was_clean and data and time.time() - data.get("time", 0) < MAX_AGE:
        n = len(data.get("apps", []))
        if n and ask_restore(n):
            restore()
    while True:
        time.sleep(INTERVAL)
        try:
            save()
        except Exception as e:  # keep running no matter what
            print("session save failed:", e, file=sys.stderr)


def clean():
    try:
        save()
    except Exception:
        pass
    os.makedirs(CACHE, exist_ok=True)
    open(CLEAN, "w").close()


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "save"
    {"start": start, "save": save, "restore": restore, "clean": clean}.get(cmd, save)()
