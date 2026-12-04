#!/usr/bin/env python3
"""Approximate preview of the lock screen (docs/assets/lockscreen.png), drawn with Pillow from the same
geometry render-lock.py uses at 1080p. hyprlock's real rendering differs slightly (font hinting, shadows)."""
import os, subprocess, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
wall = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "wallpapers/themes/catppuccin-mocha/catppuccin-mocha-aurora.jpg")
TINT = sys.argv[2] if len(sys.argv) > 2 else "#cba6f7"
def fc(q):
    return subprocess.run(["fc-match", "-f", "%{file}", q], capture_output=True, text=True).stdout
W, H = 1920, 1080
FD = "/usr/share/fonts/opentype/inter/"
def f(name, size): return ImageFont.truetype(FD + name, size)
NF = os.environ.get("NERD_SYMBOLS_FONT") or subprocess.run(["fc-match", "-f", "%{file}", "Symbols Nerd Font"], capture_output=True, text=True).stdout
def icon_text(x, y, cp, label, font, fill, anchor="md"):
    """draw '<icon>  label' centered at x"""
    ic = ImageFont.truetype(NF, font.size)
    wi, wl = d.textlength(chr(cp), font=ic), d.textlength("  " + label, font=font)
    x0 = x - (wi + wl) / 2
    d.text((x0, y), chr(cp), font=ic, fill=fill, anchor="l" + anchor[1])
    d.text((x0 + wi, y), "  " + label, font=font, fill=fill, anchor="l" + anchor[1])
img = Image.open(wall).convert("RGB")
s = max(W / img.width, H / img.height)
img = img.resize((round(img.width * s), round(img.height * s)), Image.LANCZOS)
img = img.crop(((img.width - W) // 2, (img.height - H) // 2, (img.width - W) // 2 + W, (img.height - H) // 2 + H))
img = ImageEnhance.Brightness(img).enhance(0.86).convert("RGBA")

text_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(text_layer)
def ctext(y_top, s, font, fill, tracking=0):
    if tracking:
        widths = [d.textlength(c, font=font) for c in s]
        total = sum(widths) + tracking * (len(s) - 1); x = (W - total) / 2
        for c, w in zip(s, widths):
            d.text((x, y_top), c, font=font, fill=fill); x += w + tracking
    else:
        d.text((W / 2, y_top), s, font=font, fill=fill, anchor="ma")
# date + clock (top), sizes from render-lock.py at k=1 (pt → px ≈ 1.33)
datef = ImageFont.truetype(fc("Nunito:weight=200"), 29)
try: datef.set_variation_by_axes([700])        # variable font: semibold-ish like hyprlock's font_weight=600 markup
except Exception: pass
ctext(96, "Friday 4 December", datef, (255, 255, 255, 220))
# the glass clock is the real lock-clock.py picture
clock_png = "/tmp/hyprisland-preview-clock.png"
subprocess.run([sys.executable, os.path.join(root, "config/hypr/scripts/lock-clock.py"), clock_png, "22:41",
                "--family", "Nunito", "--weight", "900", "--height", "158", "--tint", TINT], check=True)
clk = Image.open(clock_png); clk = clk.resize((clk.width // 2, clk.height // 2), Image.LANCZOS)
digits_top = 96 + round(22 * 2.0) + 12          # same as render-lock.py
img.alpha_composite(clk, ((W - clk.width) // 2, digits_top - round(158 * 0.22)))
icon_text(W / 2, digits_top + 158 + 14 + 14, 0xF0387, "Lofi beats to study to  \u00b7  ChilledCow", f("Inter-Regular.otf", 19), (255, 255, 255, 215), "mm")
# status top right
d.text((W - 26, 18), "100%", font=f("Inter-Medium.otf", 17), fill=(255, 255, 255, 215), anchor="ra")
d.text((W - 26 - d.textlength("100%  ", font=f("Inter-Medium.otf", 17)), 18), "\U000f0079", font=ImageFont.truetype(NF, 17), fill=(255, 255, 255, 215), anchor="ra")
# bottom: avatar, name, pill, actions (bottom-anchored like hyprlock)
input_y, input_h, input_w = 96, 36, 224
name_y = input_y + input_h + 12
avatar, avatar_y = 68, name_y + round(16 * 1.4) + 12
ax, ay = W // 2 - avatar // 2, H - avatar_y - avatar
d.ellipse([ax, ay, ax + avatar, ay + avatar], fill=(122, 162, 247, 255))
d.text((W / 2, ay + avatar / 2 + 2), "A", font=f("InterDisplay-SemiBold.otf", 34), fill="white", anchor="mm")
d.text((W / 2, H - name_y), "Aavash Sedhai", font=f("InterDisplay-SemiBold.otf", 21), fill="white", anchor="md")
py = H - input_y - input_h
d.rounded_rectangle([W / 2 - input_w / 2, py, W / 2 + input_w / 2, py + input_h], radius=input_h / 2,
                    fill=(255, 255, 255, 41), outline=(255, 255, 255, 56))
d.text((W / 2, py + input_h / 2), "Enter Password", font=f("Inter-Regular.otf", 15), fill=(255, 255, 255, 176), anchor="mm")
for i, (cp, lab) in enumerate([(0xF0904, "Sleep"), (0xF0709, "Restart"), (0xF0425, "Shut Down")]):
    icon_text(W / 2 + (i - 1) * 140, H - 30, cp, lab, f("Inter-Medium.otf", 15), (255, 255, 255, 184), "md")

shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
shadow.putalpha(text_layer.split()[3].point(lambda a: int(a * 0.38)))
img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(5)))
img.alpha_composite(text_layer)
out = os.path.join(root, "docs/assets/lockscreen.png")
img.convert("RGB").save(out, optimize=True)
print("wrote", out)
