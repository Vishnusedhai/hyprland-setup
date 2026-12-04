#!/usr/bin/env python3
"""Font catalog sanity: unique ids/families, valid kinds and sources, the default fonts in settings are in the
catalog, and every default font that comes from an Arch package is already in packages/ (so installing needs no
extra password prompt)."""
import glob, json, os, re, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
cat = json.load(open(os.path.join(root, "config/hyprisland/font-catalog.json")))["fonts"]
pkgs = {l.strip() for f in glob.glob(os.path.join(root, "packages/*.txt")) for l in open(f) if l.strip() and not l.startswith("#")}
fails = []
for key in ("id", "family", "name"):
    vals = [f[key] for f in cat]
    dup = {v for v in vals if vals.count(v) > 1}
    if dup: fails.append(f"duplicate {key}: {sorted(dup)}")
for f in cat:
    if f["kind"] not in ("sans", "display", "mono"): fails.append(f"{f['id']}: bad kind {f['kind']}")
    if not re.match(r"^(gf:(ofl|ufl|apache)/[a-z0-9]+|pkg:[a-z0-9.+-]+)$", f["src"]): fails.append(f"{f['id']}: bad src {f['src']}")
    if f["kind"] == "mono" and not f["family"].endswith("Nerd Font"): fails.append(f"{f['id']}: terminal fonts should be Nerd Fonts (icons)")
    if f.get("default") and f["src"].startswith("pkg:") and f["src"][4:] not in pkgs:
        fails.append(f"{f['id']}: default font package {f['src'][4:]} is missing from packages/*.txt")
counts = {k: sum(1 for f in cat if f["kind"] == k) for k in ("sans", "display", "mono")}
if counts["sans"] < 15 or counts["mono"] < 10: fails.append(f"catalog too small: {counts}")
common = open(os.path.join(root, "config/hypr/scripts/common.sh")).read()
for var in ("UI_FONT", "MONO_FONT", "LOCK_FONT"):
    m = re.search(var + r'="([^"]+)"', common)
    if not m: fails.append(f"common.sh has no default {var}"); continue
    if m.group(1) not in {f["family"] for f in cat}: fails.append(f"default {var}={m.group(1)} is not in the catalog")
if fails:
    print("\n".join("  ✗ " + x for x in fails)); sys.exit(1)
print(f"  ok   font catalog: {counts['sans']} interface, {counts['display']} display, {counts['mono']} terminal fonts")
