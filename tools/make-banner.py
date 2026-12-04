#!/usr/bin/env python3
"""Draw docs/assets/banner.png: the project name over a strip of slanted wallpaper slices
(the same look as the Super+W chooser). Needs Pillow."""
import glob, os
from PIL import Image, ImageDraw, ImageFilter, ImageFont
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 1600, 624
walls = sorted(glob.glob(os.path.join(root, "wallpapers/themes/*/*.jpg")))
center = os.path.join(root, "wallpapers/themes/tokyo-night/tokyo-night-orbit.jpg")

def cover(img, w, h):
    s = max(w / img.width, h / img.height)
    img = img.resize((int(img.width * s) + 1, int(img.height * s) + 1), Image.LANCZOS)
    x, y = (img.width - w) // 2, (img.height - h) // 2
    return img.crop((x, y, x + w, y + h))

bg = cover(Image.open(center).convert("RGB"), W, H).filter(ImageFilter.GaussianBlur(40))
bg = Image.blend(bg, Image.new("RGB", (W, H), "#0b0c12"), 0.55)
canvas = bg.convert("RGBA")

SS = 3                                      # supersample for smooth slanted edges
cardW, cardH, sliceW, sliceH, gap, skew = 600, 340, 92, 306, -22, 22
step = sliceW + gap
cy = 108
def slice_img(path, w, h, dim, border, bw):
    img = cover(Image.open(path).convert("RGB"), w * SS, h * SS).convert("RGBA")
    mask = Image.new("L", (w * SS, h * SS), 0)
    md = ImageDraw.Draw(mask)
    poly = [(skew * SS, 0), (w * SS, 0), ((w - skew) * SS, h * SS), (0, h * SS)]
    md.polygon(poly, fill=255)
    if dim:
        img = Image.blend(img, Image.new("RGBA", img.size, (0, 0, 0, 255)), dim)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    d = ImageDraw.Draw(out)
    d.line(poly + [poly[0]], fill=border, width=bw * SS, joint="curve")
    return out.resize((w, h), Image.LANCZOS)

cx = W // 2
others = [w for w in walls if w != center][::3]
left, right = others[: len(others) // 2], others[len(others) // 2:]
layers = []
for i in range(1, 9):
    if i <= len(left):
        layers.append((50 - i, cx - cardW // 2 - i * step, cy + (cardH - sliceH) // 2, left[i - 1]))
    if i <= len(right):
        layers.append((50 - i, cx + cardW // 2 + gap + (i - 1) * step, cy + (cardH - sliceH) // 2, right[i - 1]))
for _, x, y, p in sorted(layers):
    canvas.alpha_composite(slice_img(p, sliceW, sliceH, 0.30, (255, 255, 255, 70), 1), (x, y))
# shadow + selected card
sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
ImageDraw.Draw(sh).rectangle([cx - cardW // 2 + 10, cy + 20, cx + cardW // 2 - 10, cy + cardH + 10], fill=(0, 0, 0, 150))
canvas.alpha_composite(sh.filter(ImageFilter.GaussianBlur(24)))
canvas.alpha_composite(slice_img(center, cardW, cardH, 0, (122, 162, 247, 255), 3), (cx - cardW // 2, cy))

d = ImageDraw.Draw(canvas)
bold = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf", 64)
reg = ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-Regular.otf", 24)
# dynamic island pill at the top
pw, ph = 230, 40
d.rounded_rectangle([cx - pw // 2, 32, cx + pw // 2, 32 + ph], radius=ph // 2, fill=(30, 33, 48, 215), outline=(255, 255, 255, 46))
d.text((cx, 52), "12:45", font=ImageFont.truetype("/usr/share/fonts/opentype/inter/Inter-SemiBold.otf", 19), fill="#e6e7f0", anchor="mm")
d.text((cx, cy + cardH + 92), "hyprisland", font=bold, fill="#ffffff", anchor="ms")
d.text((cx, cy + cardH + 136), "Arch Linux + Hyprland, built around a dynamic island  ·  12 themes + Material You  ·  glass everywhere",
       font=reg, fill=(225, 228, 240, 230), anchor="ms")
canvas.convert("RGB").save(os.path.join(root, "docs/assets/banner.png"), optimize=True)
print("wrote docs/assets/banner.png")
