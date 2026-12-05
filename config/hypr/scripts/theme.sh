#!/usr/bin/env bash
# theme.sh set <theme-id|auto>   switch theme (fixed themes also switch to one of their wallpapers)
# theme.sh apply <wallpaper>     re-color for a wallpaper (called by wallpaper.sh)
# theme.sh reload                re-apply the current theme
# theme.sh toggle-mode           light ↔ dark (Auto), or jump to the paired theme (Latte ↔ Mocha ...)
# theme.sh set-mode light|dark [--auto]   used by the day/night schedule (no-op when already there)
# theme.sh list                  JSON list of themes for the Style panel
# theme.sh current               print the active theme id
source "$(dirname "$0")/common.sh"
LOG="$CACHE/theme.log"

theme_file() { printf '%s/%s.json' "$THEMES_DIR" "$1"; }
theme_field() { jq -r ".$2 // empty" "$(theme_file "$1")" 2>/dev/null; }

write_state() { # id name mode
    printf '{"theme":"%s","name":"%s","mode":"%s"}\n' "$1" "$2" "$3" > "$CACHE/theme-state.json.tmp" &&
        mv "$CACHE/theme-state.json.tmp" "$CACHE/theme-state.json"
}

generate_colors() {
    local wall="$1"
    : > "$LOG"
    if [[ "$THEME" != auto && -f "$(theme_file "$THEME")" ]]; then
        THEME_MODE="$(theme_field "$THEME" mode)"; THEME_MODE="${THEME_MODE:-dark}"
        python3 "$SCRIPTS/render-theme.py" "$THEME" "$wall" >>"$LOG" 2>&1
        write_state "$THEME" "$(theme_field "$THEME" name)" "$THEME_MODE"
        return
    fi
    THEME=auto
    write_state auto "Auto" "$THEME_MODE"
    if command -v matugen >/dev/null && [[ -f "$wall" ]]; then
        # --source-color-index 0 = don't ask which color to use (matugen 3+); older versions don't know it
        matugen image "$wall" -m "$THEME_MODE" -t "$SCHEME" --source-color-index 0 </dev/null >>"$LOG" 2>&1 && return 0
        matugen image "$wall" -m "$THEME_MODE" -t "$SCHEME" </dev/null >>"$LOG" 2>&1 && return 0
        echo "matugen failed, using fallback palette" >>"$LOG"
    fi
    python3 "$SCRIPTS/render-theme.py" --fallback "$THEME_MODE" "$wall" >>"$LOG" 2>&1
}

derive_images() {
    local wall="$1"
    [[ -z "$MAGICK" || ! -f "$wall" ]] && return
    local src="${wall}[0]"
    "$MAGICK" "$src" -resize '2560x2560>' "$CACHE/current-wall.png" 2>/dev/null &
    "$MAGICK" "$src" -resize 540x940^ -gravity center -extent 540x940 "$CACHE/rofi-wall.png" 2>/dev/null &
    "$MAGICK" "$src" -resize 600x600^ -gravity center -extent 600x600 \
        \( +clone -alpha extract \
           -draw 'fill black polygon 0,0 0,90 90,0 fill white circle 90,90 90,0' \
           \( +clone -flip \) -compose Multiply -composite \
           \( +clone -flop \) -compose Multiply -composite \) \
        -alpha off -compose CopyOpacity -composite "$CACHE/fastfetch-logo.png" 2>/dev/null &
    wait
}

reload_apps() {
    hyprctl reload >/dev/null 2>&1
    pkill -SIGUSR1 -x kitty 2>/dev/null
    pkill -SIGUSR2 -x ghostty 2>/dev/null
    pkill -SIGUSR2 -x cava 2>/dev/null
    if [[ "$THEME_MODE" == light ]]; then
        gsettings set org.gnome.desktop.interface color-scheme prefer-light 2>/dev/null
        gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3 2>/dev/null
    else
        gsettings set org.gnome.desktop.interface color-scheme prefer-dark 2>/dev/null
        gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark 2>/dev/null
    fi
    if [[ -x /usr/local/bin/hyprisland-sddm-sync ]] && sudo -n -l /usr/local/bin/hyprisland-sddm-sync >/dev/null 2>&1; then
        # the login screen matches the lock screen: same picture, fonts and clock
        lockimg="$CACHE/current-wall.png"; [[ -n ${LOCK_WALLPAPER:-} && -f ${LOCK_WALLPAPER/#\~/$HOME} ]] && lockimg=${LOCK_WALLPAPER/#\~/$HOME}
        sudo -n /usr/local/bin/hyprisland-sddm-sync "$lockimg" "$CACHE/sddm-colors.conf" "$UI_FONT" "${LOCK_FONT:-Nunito}" \
            "${LOCK_CLOCK_WEIGHT:-900}" "$(( ${CLOCK_24H:-1} ? 0 : 1 ))" \
            "$(fc-match -f '%{file}' "${LOCK_FONT:-Nunito}")" "$(fc-match -f '%{file}' "$UI_FONT")" >/dev/null 2>&1 &
    fi
    # folder colors + cursor follow the theme (background: never slows the color change)
    "$SCRIPTS/icons.sh" apply >/dev/null 2>&1 &
    # The shell (bar + island) watches colors.json and fades by itself
}

apply() {
    local wall="$1"
    generate_colors "$wall"
    derive_images "$wall"
    echo "$wall" > "$CACHE/themed-wall"
    reload_apps
}

set_theme() {
    local id="$1"
    if [[ "$id" != auto && ! -f "$(theme_file "$id")" ]]; then
        echo "theme.sh: unknown theme '$id'" >&2; exit 1
    fi
    set_setting THEME "$id"
    THEME="$id"
    local wall
    if [[ "$id" != auto ]]; then
        # Last wallpaper used with this theme, else its first wallpaper, else keep the current one
        wall="$(cat "$CACHE/theme-wall-$id" 2>/dev/null)"
        [[ -f "$wall" ]] || wall="$(list_images "$(theme_wall_dir "$id")" | head -n1)"
    fi
    [[ -f "$wall" ]] || wall="$(cat "$CACHE/wallpaper" 2>/dev/null)"
    if [[ -f "$wall" && "$wall" != "$(cat "$CACHE/wallpaper" 2>/dev/null)" ]]; then
        QUIET=1 "$SCRIPTS/wallpaper.sh" set "$wall"  # sets the wallpaper and calls apply
    else
        apply "$wall"
    fi
    local name; name="$( [[ $id == auto ]] && echo "Auto · from wallpaper" || theme_field "$id" name )"
    [[ -n ${QUIET:-} ]] || notify "Theme" "$name" palette
}

list_json() {
    python3 - "$THEMES_DIR" "$WALLPAPER_DIR" "$CACHE" "$THEME" <<'PY'
import hashlib, json, os, sys
themes_dir, wall_dir, cache, active = sys.argv[1:5]
exts = (".jpg", ".jpeg", ".png", ".webp", ".gif")
def images(d):
    try: return sorted(os.path.join(d, f) for f in os.listdir(d) if f.lower().endswith(exts))
    except OSError: return []
def thumb(p):
    if not p: return ""
    t = os.path.join(cache, "thumbs", hashlib.md5(p.encode()).hexdigest()[:16] + "-960.jpg")
    return t if os.path.exists(t) else p
out = []
try: auto = json.load(open(os.path.join(cache, "colors.json")))
except Exception: auto = {}
try: cur = open(os.path.join(cache, "wallpaper")).read().strip()
except Exception: cur = ""
allimgs = [os.path.join(r, f) for r, _, fs in os.walk(wall_dir) for f in fs if f.lower().endswith(exts)]
out.append({"id": "auto", "name": "Auto", "desc": "Colors from your wallpaper", "mode": "auto",
            "swatches": [auto.get(k, "#888888") for k in ("surface", "surface_container_high", "primary", "secondary", "tertiary")] if active == "auto" else [],
            "thumb": thumb(cur), "image": cur, "count": len(allimgs), "active": active == "auto"})
for f in sorted(os.listdir(themes_dir)):
    if not f.endswith(".json"): continue
    try: t = json.load(open(os.path.join(themes_dir, f)))
    except Exception: continue
    tid = f[:-5]
    imgs = images(os.path.join(wall_dir, "themes", tid))
    try: remembered = open(os.path.join(cache, "theme-wall-" + tid)).read().strip()
    except Exception: remembered = ""
    image = remembered if remembered and os.path.exists(remembered) else (imgs[0] if imgs else "")
    out.append({"id": tid, "name": t.get("name", tid), "mode": t.get("mode", "dark"),
                "desc": ("Light" if t.get("mode") == "light" else "Dark") + f" · {len(imgs)} wallpaper" + ("" if len(imgs) == 1 else "s"),
                "swatches": [t["base"], t["surface1"], t["accent"], t["accent2"], t["accent3"]],
                "thumb": thumb(image), "image": image, "count": len(imgs), "active": active == tid})
print(json.dumps(out))
PY
}

toggle_mode() {
    if [[ "$THEME" == auto ]]; then
        if [[ "$THEME_MODE" == dark ]]; then THEME_MODE=light; else THEME_MODE=dark; fi
        set_setting THEME_MODE "$THEME_MODE"
        apply "$(cat "$CACHE/wallpaper" 2>/dev/null)"
        notify "Theme" "Auto · $THEME_MODE" sunMoon
    else
        local pair; pair="$(theme_field "$THEME" pair)"
        if [[ -n "$pair" ]]; then set_theme "$pair"
        else notify "Theme" "$(theme_field "$THEME" name) has no light/dark twin — pick another theme with Super+W" preferences-desktop-theme; fi
    fi
}

current_mode() {
    if [[ "$THEME" == auto ]]; then echo "$THEME_MODE"; else theme_field "$THEME" mode; fi
}

set_mode() { # set_mode light|dark [--auto]
    local want="$1" quiet="${2:-}"
    [[ $want == light || $want == dark ]] || { echo "theme.sh: set-mode light|dark" >&2; exit 1; }
    [[ "$(current_mode)" == "$want" ]] && return 0
    if [[ "$THEME" == auto ]]; then
        THEME_MODE="$want"
        set_setting THEME_MODE "$want"
        apply "$(cat "$CACHE/wallpaper" 2>/dev/null)"
    else
        local pair; pair="$(theme_field "$THEME" pair)"
        [[ -n "$pair" && "$(theme_field "$pair" mode)" == "$want" ]] || return 0   # no twin: keep the theme
        QUIET=1 set_theme "$pair" >/dev/null
    fi
    if [[ $quiet == --auto ]]; then
        notify "$([[ $want == light ]] && echo "Good morning" || echo "Good evening")" "Switched to $want mode" "$([[ $want == light ]] && echo sun || echo night)"
    else
        notify "Theme" "$want mode" sunMoon
    fi
}

case "${1:-reload}" in
    set)         set_theme "${2:-auto}" ;;
    apply)       apply "$2" ;;
    reload)      apply "$(cat "$CACHE/wallpaper" 2>/dev/null)" ;;
    toggle-mode) toggle_mode ;;
    set-mode)    set_mode "${2:-}" "${3:-}" ;;
    list)        list_json ;;
    current)     echo "$THEME" ;;
    *) echo "usage: theme.sh set <id|auto> | apply <file> | reload | toggle-mode | set-mode light|dark [--auto] | list | current"; exit 1 ;;
esac
