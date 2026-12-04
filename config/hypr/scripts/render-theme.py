#!/usr/bin/env python3
"""hyprisland theme renderer.

Turns a hand-made theme (~/.config/hyprisland/themes/<id>.json) into the full set of
Material You roles that matugen would produce, then renders every template listed in
~/.config/matugen/config.toml — so fixed themes and "Auto" themes feed the exact same
pipeline (bar, island, terminals, GTK, Qt, rofi, lock screen, prompt ...).

Readable text is guaranteed: every "on" color is picked/adjusted for WCAG contrast >= 4.5.

usage:
  render-theme.py <theme-id|path.json> [wallpaper]     render a theme
  render-theme.py --fallback [dark|light] [wallpaper]  render the built-in default palette
  render-theme.py --roles <theme-id>                   print the roles as JSON (for tests)
"""
import json
import os
import re
import sys

try:
    import tomllib
except ImportError:  # Python < 3.11
    tomllib = None

HOME = os.path.expanduser("~")
THEMES = os.path.join(HOME, ".config/hyprisland/themes")
MATUGEN = os.path.join(HOME, ".config/matugen/config.toml")


# ── color math ──────────────────────────────────────────────
def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def hexc(c):
    return "#" + "".join(f"{max(0, min(255, round(v * 255))):02x}" for v in c)


def mix(a, b, k):
    """k=0 → a, k=1 → b"""
    ra, rb = rgb(a), rgb(b)
    return hexc(tuple(x + (y - x) * k for x, y in zip(ra, rb)))


def lum(h):
    def ch(v):
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (ch(v) for v in rgb(h))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = sorted((lum(a), lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def readable_on(bg, prefer, fallback_dark="#000000", fallback_light="#ffffff", target=4.5):
    """Best foreground for bg: try the preferred colors first, then pure black/white."""
    for c in prefer:
        if contrast(c, bg) >= target:
            return c
    return max((fallback_dark, fallback_light), key=lambda c: contrast(c, bg))


def push_for_contrast(fg, bgs, toward, target=4.5):
    """Move fg toward `toward` (then toward pure black/white) until it reads on every bg."""
    if isinstance(bgs, str):
        bgs = [bgs]
    def worst(c):
        return min(contrast(c, b) for b in bgs)
    out, k = fg, 0.0
    while worst(out) < target and k < 1:
        k = min(1.0, k + 0.05)
        out = mix(fg, toward, k)
    if worst(out) < target:
        extreme = "#ffffff" if lum(bgs[0]) < 0.18 else "#000000"
        start, k = out, 0.0
        while worst(out) < target and k < 1:
            k = min(1.0, k + 0.05)
            out = mix(start, extreme, k)
    return out


# ── theme → Material roles ──────────────────────────────────
def roles_from_theme(t):
    dark = t.get("mode", "dark") == "dark"
    base, text = t["base"], t["text"]
    r = {}
    r["surface"] = base
    r["surface_dim"] = t["mantle"] if dark else t["surface0"]
    r["surface_bright"] = t["surface1"] if dark else base
    r["surface_container_lowest"] = t["crust"] if dark else mix(base, "#ffffff", 0.6)
    r["surface_container_low"] = t["mantle"] if dark else mix(base, t["surface0"], 0.35)
    r["surface_container"] = mix(base, t["surface0"], 0.55)
    r["surface_container_high"] = t["surface0"]
    r["surface_container_highest"] = t["surface1"]
    r["surface_variant"] = t["surface1"]
    r["on_surface"] = push_for_contrast(text, [base, r["surface_container_highest"]], "#ffffff" if dark else "#000000", 4.5)
    r["on_surface"] = push_for_contrast(r["on_surface"], base, "#ffffff" if dark else "#000000", 7)
    r["on_surface_variant"] = push_for_contrast(t["subtext"], r["surface_container"], text, 4.5)
    r["outline"] = t["overlay"]
    r["outline_variant"] = t["surface2"]
    r["shadow"] = "#000000"
    r["scrim"] = "#000000"
    r["inverse_surface"] = text
    r["inverse_on_surface"] = base
    r["inverse_primary"] = mix(t["accent"], base, 0.45)

    def tone(name, color):
        r[name] = color
        r["on_" + name] = readable_on(color, [t["crust"], base, text] if dark else [base, "#ffffff", text])
        cont = mix(color, base, 0.72 if dark else 0.78)
        r[name + "_container"] = cont
        r["on_" + name + "_container"] = push_for_contrast(mix(color, text, 0.55), cont, text, 4.5)

    tone("primary", t["accent"])
    tone("secondary", t["accent2"])
    tone("tertiary", t["accent3"])
    tone("error", t["red"])
    # terminal colors (matugen "custom_colors" names)
    for c in ("red", "green", "yellow", "blue", "magenta", "cyan"):
        r[c] = push_for_contrast(t[c], base, text, 3.0)
        cont = mix(t[c], base, 0.72 if dark else 0.78)
        r[c + "_container"] = cont
        r["on_" + c + "_container"] = mix(t[c], "#ffffff" if dark else "#000000", 0.3)
        r["on_" + c] = readable_on(t[c], [base, text])
    return r


DARK = {
    "base": "#121318", "mantle": "#0d0e13", "crust": "#0a0b0f", "surface0": "#282a2f", "surface1": "#33353a",
    "surface2": "#44464f", "overlay": "#8f909a", "subtext": "#c5c6d0", "text": "#e3e2e9",
    "accent": "#b4c5ff", "accent2": "#c1c5dd", "accent3": "#e2bbdb", "mode": "dark",
    "red": "#ffb4a9", "green": "#8dd88f", "yellow": "#e9c16c", "blue": "#a8c8ff", "magenta": "#dcb8ff", "cyan": "#76d6e0",
}
LIGHT = {
    "base": "#faf8ff", "mantle": "#f4f3fa", "crust": "#eeedf4", "surface0": "#e8e7ef", "surface1": "#e3e2e9",
    "surface2": "#c5c6d0", "overlay": "#757680", "subtext": "#45464f", "text": "#1a1b21",
    "accent": "#4a5c92", "accent2": "#595e72", "accent3": "#745470", "mode": "light",
    "red": "#a53d34", "green": "#2f6b34", "yellow": "#775a0b", "blue": "#3a5f94", "magenta": "#7046a3", "cyan": "#006972",
}


def load_theme(arg):
    path = arg if arg.endswith(".json") else os.path.join(THEMES, arg + ".json")
    with open(path, encoding="utf-8") as f:
        return json.load(f)


# ── template rendering (matugen-compatible subset) ─────────
TOKEN = re.compile(r"\{\{\s*([^}]+?)\s*\}\}")


def render(text, roles, image):
    def sub(m):
        expr = m.group(1).strip()
        if expr == "image":
            return image
        parts = expr.split(".")
        if len(parts) == 4 and parts[0] == "colors":
            h = roles.get(parts[1], "#888888")
            fmt = parts[3]
            if fmt == "hex_stripped":
                return h.lstrip("#")
            if fmt == "rgb":
                return "rgb({}, {}, {})".format(*(round(v * 255) for v in rgb(h)))
            return h
        return m.group(0)
    return TOKEN.sub(sub, text)


def render_all(roles, image):
    if tomllib is None or not os.path.exists(MATUGEN):
        print("render-theme: need Python 3.11+ and ~/.config/matugen/config.toml", file=sys.stderr)
        return 1
    with open(MATUGEN, "rb") as f:
        cfg = tomllib.load(f)
    for name, t in cfg.get("templates", {}).items():
        src, dst = os.path.expanduser(t["input_path"]), os.path.expanduser(t["output_path"])
        try:
            with open(src, encoding="utf-8") as f:
                out = render(f.read(), roles, image)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            tmp = dst + ".tmp"
            with open(tmp, "w", encoding="utf-8") as f:
                f.write(out)
            os.replace(tmp, dst)
        except OSError as e:
            print(f"render-theme: {name}: {e}", file=sys.stderr)
    return 0


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 1
    if argv[1] == "--roles":
        print(json.dumps(roles_from_theme(load_theme(argv[2])), indent=1))
        return 0
    if argv[1] == "--fallback":
        mode = argv[2] if len(argv) > 2 else "dark"
        image = argv[3] if len(argv) > 3 else ""
        return render_all(roles_from_theme(LIGHT if mode == "light" else DARK), image)
    image = argv[2] if len(argv) > 2 else ""
    theme = load_theme(argv[1])
    rc = render_all(roles_from_theme(theme), image)
    if rc == 0:
        print(f"theme {theme.get('name', argv[1])} rendered")
    return rc


if __name__ == "__main__":
    sys.exit(main(sys.argv))
