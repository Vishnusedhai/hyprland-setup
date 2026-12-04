#!/usr/bin/env python3
"""Lock screen: render-lock.py output and the fallback hyprlock.conf only use options hyprlock knows
(list extracted from the hyprlock source, see tests/hyprlock-options.json), every widget is placed on a
real monitor, and the layout stays on screen for a 1440p + 768p PC and a 1080p laptop."""
import json, os, re, subprocess, sys, tempfile
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
known = json.load(open(os.path.join(root, "tests/hyprlock-options.json")))["blocks"]
fails = []

def parse(text):
    blocks, cur, top = [], None, []
    for ln, line in enumerate(text.splitlines(), 1):
        s = line.split("#", 1)[0] if "##" not in line else line   # '##' is an escaped '#'
        s = s.strip()
        if not s: continue
        m = re.match(r"^([a-z-]+)\s*\{$", s)
        if m:
            if cur: fails.append(f"line {ln}: nested block"); 
            cur = {"kind": m.group(1), "opts": {}, "line": ln}; continue
        if s == "}":
            if not cur: fails.append(f"line {ln}: stray }}")
            else: blocks.append(cur); cur = None
            continue
        if "=" not in s: fails.append(f"line {ln}: not key = value: {s}"); continue
        k, v = (x.strip() for x in s.split("=", 1))
        (cur["opts"] if cur else dict(top)).__setitem__(k, v) if cur else top.append((k, v))
    if cur: fails.append("unclosed block")
    return blocks, top

def check(name, text, monitors=None):
    blocks, top = parse(text)
    for k, v in top:
        if k != "source" and not k.startswith("$"): fails.append(f"{name}: unknown top-level key {k}")
    for b in blocks:
        allowed = set(known.get(b["kind"], []))
        if not allowed: fails.append(f"{name}:{b['line']}: unknown block {b['kind']}"); continue
        for k in b["opts"]:
            if k not in allowed: fails.append(f"{name}:{b['line']}: {b['kind']} has no option '{k}'")
        if monitors is not None and b["kind"] not in ("general", "animations"):
            if b["opts"].get("monitor") not in monitors: fails.append(f"{name}:{b['line']}: monitor {b['opts'].get('monitor')!r} not connected")
    return blocks

check("hyprlock.conf", open(os.path.join(root, "config/hypr/hyprlock.conf")).read())

render = os.path.join(root, "config/hypr/scripts/render-lock.py")
setups = {
    "pc": [{"name": "DP-1", "width": 2560, "height": 1440, "scale": 1, "transform": 0},
           {"name": "HDMI-A-1", "width": 1366, "height": 768, "scale": 1, "transform": 0}],
    "laptop": [{"name": "eDP-1", "width": 1920, "height": 1080, "scale": 1.25, "transform": 0}],
}
for host, mons in setups.items():
    with tempfile.TemporaryDirectory() as t:
        mj = os.path.join(t, "m.json"); json.dump(mons, open(mj, "w"))
        out = os.path.join(t, "lock.conf")
        for extra in (["--clock-style", "glass"], ["--clock-style", "plain"], ["--clock-style", "plain", "--h12"], ["--h12"]):
            res = subprocess.run([sys.executable, render, out, "--monitors", mj, "--main", mons[0]["name"],
                            "--avatar", "/tmp/a.png", "--name", "Ada #1 <Lovelace>", "--font", "Poppins",
                            "--ui-font", "Inter"] + [a for m in mons for a in ("--wall", f"{m['name']}=/tmp/{m['name']}.jpg")] + extra,
                           check=True, capture_output=True, text=True)
            glass = "plain" not in extra
            clocks = [l.split() for l in res.stdout.splitlines() if l.startswith("CLOCK ")]
            if glass and sorted(c[1] for c in clocks) != sorted(m["name"] for m in mons):
                fails.append(f"{host}: glass clock should report one CLOCK line per monitor, got {clocks}")
            text = open(out).read()
            blocks = check(f"{host} {' '.join(extra)}", text, {m["name"] for m in mons})
            for m in mons:
                mine = [b for b in blocks if b["opts"].get("monitor") == m["name"]]
                has_clock = any(b["kind"] == "image" and "lock-clock.sh" in b["opts"].get("reload_cmd", "") for b in mine) if glass \
                    else any(b["kind"] == "label" and ("$TIME" in b["opts"].get("text", "") or "%-I:%M" in b["opts"].get("text", "")) for b in mine)
                if not has_clock: fails.append(f"{host} {extra}: no {'glass' if glass else 'text'} clock on {m['name']}")
            main = [b for b in blocks if b["opts"].get("monitor") == mons[0]["name"]]
            kinds = [b["kind"] for b in main]
            for need in ("background", "input-field", "image"):
                if need not in kinds: fails.append(f"{host}: main monitor has no {need}")
            for m in mons[1:]:
                kinds2 = [b["kind"] for b in blocks if b["opts"].get("monitor") == m["name"]]
                if "background" not in kinds2 or "label" not in kinds2: fails.append(f"{host}: {m['name']} lacks wallpaper/date")
                if "input-field" in kinds2: fails.append(f"{host}: password field duplicated on {m['name']}")
            # everything stays inside the screen (logical px)
            for b in blocks:
                if "monitor" not in b["opts"]: continue
                mon = next(m for m in mons if m["name"] == b["opts"]["monitor"])
                H = mon["height"] / mon["scale"]
                if "position" in b["opts"]:
                    y = abs(int(b["opts"]["position"].split(",")[1]))
                    if y > H * 0.6: fails.append(f"{host}: {b['kind']} at y={y} is too far for a {int(H)}px screen")
            if "Ada ##1 &lt;Lovelace&gt;" not in text: fails.append(f"{host}: user name not escaped for hyprlang/pango")
            if "--h12" in extra and not glass and "%-I:%M" not in text: fails.append("12-hour clock not used with --h12")

if fails:
    print("\n".join("  ✗ " + f for f in fails)); sys.exit(1)
print(f"  ok   lock screen configs only use hyprlock {json.load(open(os.path.join(root, 'tests/hyprlock-options.json')))['hyprlock']} options and fit every screen")
