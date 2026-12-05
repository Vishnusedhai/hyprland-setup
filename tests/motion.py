#!/usr/bin/env python3
"""One motion system: motion.json, the shell's Motion.qml and Hyprland's look.lua must agree, and every
Hyprland damping must equal 2·ζ·√k. Also: every hl.animation names a curve that exists (the wiki's
`curve =` form is rejected by Hyprland), and no looping borderangle animation is enabled (iGPU cost)."""
import json, math, os, re, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
fails = []
tok = json.load(open(os.path.join(root, "config/hyprisland/motion.json")))["tokens"]
for name, t in tok.items():
    c = 2 * t["z"] * math.sqrt(t["k"])
    if abs(c - t["c"]) > 0.2: fails.append(f"{name}: c={t['c']} but 2ζ√k={c:.1f}")
qml = open(os.path.join(root, "config/quickshell/island/services/Motion.qml")).read()
for name, t in tok.items():
    m = re.search(name + r":\s*\{\s*bezier:\s*\[([^\]]+)\],\s*ms:\s*(\d+)(?:,\s*spring:\s*([\d.]+),\s*damping:\s*([\d.]+))?", qml)
    if not m: fails.append(f"Motion.qml lacks {name}"); continue
    if [float(x) for x in m.group(1).split(",")] != t["bezier"]: fails.append(f"Motion.qml {name} bezier differs")
    if int(m.group(2)) != t["ms"]: fails.append(f"Motion.qml {name} duration differs")
    if "qtSpring" in t and (not m.group(3) or float(m.group(3)) != t["qtSpring"] or float(m.group(4)) != t["qtDamping"]):
        fails.append(f"Motion.qml {name} spring/damping differ")
lua = open(os.path.join(root, "config/hypr/modules/look.lua")).read()
for name, t in tok.items():
    lname = "m3" + name[0].upper() + name[1:]
    m = re.search(lname + r"\s*=\s*\{\s*([\d.]+),\s*([\d.]+)\s*\}", lua)
    if not m: fails.append(f"look.lua lacks {lname}"); continue
    if float(m.group(1)) != t["k"] or float(m.group(2)) != t["c"]: fails.append(f"look.lua {lname} differs from motion.json")
curves = set(re.findall(r'hl\.curve\("(\w+)"', lua)) | {"m3" + n[0].upper() + n[1:] for n in tok}
for leaf, body in re.findall(r'hl\.animation\(\{\s*leaf\s*=\s*"(\w+)"(.*?)\}\)', lua):
    if re.search(r"\bcurve\s*=", body): fails.append(f"animation {leaf} uses curve= (Hyprland needs bezier= or spring=)")
    m = re.search(r'(?:bezier|spring)\s*=\s*"(\w+)"', body)
    if not m: fails.append(f"animation {leaf} has no bezier/spring")
    elif m.group(1) not in curves: fails.append(f"animation {leaf} uses unknown curve {m.group(1)}")
    if leaf == "borderangle" and "loop" in body and "enabled = false" not in body: fails.append("looping borderangle is on")
# QML: nothing hand-tuned slipped back in
import glob
for f in glob.glob(os.path.join(root, "config/quickshell/island/**/*.qml"), recursive=True):
    if os.path.basename(f) in ("Spring.qml", "Motion.qml"): continue
    if re.search(r"SpringAnimation\s*\{", open(f).read()): fails.append(f"{os.path.relpath(f, root)}: raw SpringAnimation (use Spring {{ token }})")
if fails:
    print("\n".join("  ✗ " + x for x in fails)); sys.exit(1)
print(f"  ok   motion: {len(tok)} tokens agree across motion.json, Motion.qml and look.lua")
