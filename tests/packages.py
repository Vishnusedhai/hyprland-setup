#!/usr/bin/env python3
"""Every package doctor.sh can ask for must be in packages/*.txt, and the lists have no duplicates."""
import glob, os, re, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
lists = {}
for f in glob.glob(os.path.join(root, "packages", "*.txt")):
    names = [l.strip() for l in open(f) if l.strip() and not l.startswith("#")]
    dup = {n for n in names if names.count(n) > 1}
    if dup: print(f"✗ duplicates in {os.path.basename(f)}: {sorted(dup)}"); sys.exit(1)
    lists[os.path.basename(f)] = set(names)
allpk = set().union(*lists.values())
doc = open(os.path.join(root, "config/hypr/scripts/doctor.sh")).read()
wanted = set(re.findall(r'"[\w|.-]+:([\w.-]+)"', doc)) | set(re.findall(r'package: ([\w.-]+)', doc)) | set(re.findall(r'missing_pkgs\+=\(([\w.-]+)\)', doc))
wanted -= {"fontconfig"}  # part of every Arch install
missing = sorted(p for p in wanted if p not in allpk)
if missing: print("✗ doctor.sh needs packages that install.sh never installs:", missing); sys.exit(1)
print(f"  ok   {len(wanted)} packages doctor.sh checks are all in packages/*.txt ({len(allpk)} listed)")
