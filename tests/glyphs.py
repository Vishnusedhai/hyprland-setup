#!/usr/bin/env python3
"""Check every icon code point used by the shell exists in Symbols Nerd Font, and render them."""
import re, struct, sys
font_path, theme = sys.argv[1], sys.argv[2]
sheet = sys.argv[3] if len(sys.argv) > 3 else None

def cmap(path):
    d = open(path, "rb").read()
    n = struct.unpack(">H", d[4:6])[0]
    tables = {d[12+i*16:16+i*16].decode(): struct.unpack(">II", d[20+i*16:28+i*16]) for i in range(n)}
    off = tables["cmap"][0]
    cps = set()
    for i in range(struct.unpack(">H", d[off+2:off+4])[0]):
        pid, eid, so = struct.unpack(">HHI", d[off+4+i*8:off+12+i*8])
        t = off + so
        fmt = struct.unpack(">H", d[t:t+2])[0]
        if fmt == 12:
            ng = struct.unpack(">I", d[t+12:t+16])[0]
            for g in range(ng):
                s, e, _ = struct.unpack(">III", d[t+16+g*12:t+28+g*12]); cps.update(range(s, e+1))
        elif fmt == 4:
            segx2 = struct.unpack(">H", d[t+6:t+8])[0]; seg = segx2 // 2
            ends = struct.unpack(">%dH" % seg, d[t+14:t+14+segx2])
            starts = struct.unpack(">%dH" % seg, d[t+16+segx2:t+16+2*segx2])
            for s, e in zip(starts, ends): cps.update(range(s, e+1))
    return cps

have = cmap(font_path)
src = open(theme).read()
m = re.search(r"readonly property var ic: \(\{(.*?)\}\)", src, re.S).group(1)
icons = dict((k, int(v, 16)) for k, v in re.findall(r"(\w+): 0x([0-9A-Fa-f]+)", m))
missing = [k for k, v in icons.items() if v not in have]
print(f"{len(icons)} icons, {len(icons)-len(missing)} found in font, missing: {missing or 'none'}")
if not sheet: sys.exit(1 if missing else 0)
# contact sheet so a human can eyeball them
from PIL import Image, ImageDraw, ImageFont
f = ImageFont.truetype(font_path, 34); lf = ImageFont.load_default()
cols = 10; W, H = 118, 78
img = Image.new("RGB", (cols*W, ((len(icons)+cols-1)//cols)*H), "#111")
dr = ImageDraw.Draw(img)
for i, (k, v) in enumerate(icons.items()):
    x, y = (i % cols)*W, (i//cols)*H
    dr.text((x+W//2, y+28), chr(v), font=f, fill="#fff" if v in have else "#f44", anchor="mm")
    dr.text((x+W//2, y+62), k, font=lf, fill="#aaa", anchor="mm")
img.save(sheet)
sys.exit(1 if missing else 0)
