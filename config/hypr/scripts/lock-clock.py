#!/usr/bin/env python3
"""Draws the lock-screen clock as a transparent PNG: bold digits filled with a white-to-tint gradient
that fades a little toward the bottom (so the wallpaper glows through) and a soft light halo.
hyprlock shows it with an image widget and reloads it when the minute changes (see lock-clock.sh).

  lock-clock.py OUT.png TEXT --family Poppins --weight 700 --height 180 [--tint '#c6a0f6'] [--scale 2]
"""
import argparse, os, subprocess, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ap = argparse.ArgumentParser()
ap.add_argument("out")
ap.add_argument("text")
ap.add_argument("--family", default="Poppins")
ap.add_argument("--weight", type=int, default=700)
ap.add_argument("--height", type=int, default=180, help="digit height in logical px")
ap.add_argument("--tint", default="#c6a0f6")
ap.add_argument("--scale", type=float, default=2.0, help="render this many times larger for sharpness")
a = ap.parse_args()

def font_file(family, weight):
    # fontconfig weights: 80 regular, 100 semibold, 200 bold, 205 extrabold, 210 black
    fc = {400: 80, 500: 100, 600: 180, 700: 200, 800: 205, 900: 210}.get(weight, 200)
    try:
        path = subprocess.run(["fc-match", "-f", "%{file}", f"{family}:weight={fc}"],
                              capture_output=True, text=True, timeout=5).stdout.strip()
        return path or None
    except Exception:
        return None

def load_font(size):
    path = font_file(a.family, a.weight)
    font = ImageFont.truetype(path, size) if path else ImageFont.load_default(size)
    try:  # variable fonts: dial in the weight
        axes = font.get_variation_axes()
        vals = []
        for ax in axes:
            name = ax.get("name", b"")
            name = name.decode() if isinstance(name, bytes) else str(name)
            vals.append(max(ax["minimum"], min(ax["maximum"], a.weight)) if name.lower() == "weight" else ax["default"])
        font.set_variation_by_axes(vals)
    except Exception:
        pass
    return font

def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) if len(h) == 6 else (198, 160, 246)

S = a.scale
target = a.height * S                          # wanted cap height in px
font = load_font(int(target))
# measure the digits, then size the font so the digits are exactly `target` tall
box = font.getbbox("0123456789")
font = load_font(max(8, int(target * target / max(1, box[3] - box[1]))))

# width from the text, height from all digits, so the image is always the same height
# (hyprlock's image `size` is the height): logical height = height * 1.44
l, _, r, _ = font.getbbox(a.text)
_, t, _, b = font.getbbox("0123456789")
pad = int(round(target * 0.22))
W, H = (r - l) + pad * 2, int(round(target)) + pad * 2
mask = Image.new("L", (W, H), 0)
ImageDraw.Draw(mask).text((pad - l, pad - t), a.text, font=font, fill=255)

tint = hex_rgb(a.tint)
# dark accents (light themes) would muddy the glass: lift them first
if (0.2126 * tint[0] + 0.7152 * tint[1] + 0.0722 * tint[2]) / 255 < 0.55:
    tint = tuple(round(c + (255 - c) * 0.5) for c in tint)
mix = lambda c, k: tuple(round(255 * (1 - k) + ch * k) for ch in c)

# 1. soft halo: a light, slightly tinted glow around the digits
halo_col = mix(tint, 0.35)
halo = Image.new("RGBA", (W, H), halo_col + (0,))
halo.putalpha(mask.filter(ImageFilter.GaussianBlur(target * 0.05)).point(lambda v: int(v * 0.32)))
wide = Image.new("RGBA", (W, H), halo_col + (0,))
wide.putalpha(mask.filter(ImageFilter.GaussianBlur(target * 0.14)).point(lambda v: int(v * 0.14)))

# 2. fill: white at the top, a pale tint toward the bottom, a little see-through at the bottom (glassy)
grad = Image.new("RGBA", (W, H))
gd = ImageDraw.Draw(grad)
top, bottom = pad, H - pad
for y in range(H):
    k = min(1.0, max(0.0, (y - top) / max(1, bottom - top)))
    c = mix(tint, 0.62 * k ** 1.15)
    alpha = int(255 * (0.96 - 0.30 * k))
    gd.line([(0, y), (W, y)], fill=c + (alpha,))
fill = Image.new("RGBA", (W, H), (0, 0, 0, 0))
fill.paste(grad, (0, 0), mask)

# 3. a faint bright edge along the top of each glyph
edge = Image.new("RGBA", (W, H), (255, 255, 255, 0))
shifted = Image.new("L", (W, H), 0)
shifted.paste(mask, (0, int(target * 0.02)))
from PIL import ImageChops
edge.putalpha(ImageChops.subtract(mask, shifted).point(lambda v: int(v * 0.5)))

out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
for layer in (wide, halo, fill, edge):
    out.alpha_composite(layer)
tmp = a.out + ".tmp.png"
out.save(tmp, optimize=False, compress_level=1)
os.replace(tmp, a.out)
