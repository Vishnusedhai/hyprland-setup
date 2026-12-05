#!/usr/bin/env bash
# icons.sh apply            icon + cursor theme that follow the current colors and light/dark mode
# icons.sh color <hex>      print the Papirus folder color closest to <hex>
#
# Folders: a tiny icon theme in ~/.local/share/icons/Hyprisland-{Dark,Light} that inherits
# Papirus and only re-points the folder icons to the color nearest your accent (the same
# trick papirus-folders uses, without sudo and without touching /usr).
# Cursor: Bibata Modern Ice (white) in dark mode, Bibata Modern Classic (black) in light mode.
# Settings: ICON_FOLDERS=auto|off|<papirus color>   CURSOR_FOLLOWS_MODE=1|0
source "$(dirname "$0")/common.sh"
ICONS_SYS="${PAPIRUS_DIR:-/usr/share/icons/Papirus}"
USER_ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons"

nearest() { # nearest <hex> → papirus color name
    python3 - "$1" <<'PY'
import colorsys, sys
h = sys.argv[1].lstrip("#")
try: r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
except Exception: print("blue"); sys.exit()
# Papirus folder colors (their main folder fill)
C = {"black": "4f4f4f", "blue": "5294e2", "bluegrey": "607d8b", "brown": "ae8e6c", "cyan": "00bcd4",
     "green": "87b158", "grey": "8e8e8e", "indigo": "5c6bc0", "magenta": "ca71df", "orange": "ee923a",
     "pink": "f06292", "red": "e25252", "teal": "16a085", "violet": "7e57c2", "white": "e4e4e4",
     "yellow": "f9bd30", "deeporange": "eb6637", "palebrown": "d1bfae", "paleorange": "eeca8f",
     "darkcyan": "45abb7", "carmine": "a30002", "nordic": "81a1c1"}
H, L, S = colorsys.rgb_to_hls(r, g, b)
if S < 0.12:                       # grey-ish accents
    print("white" if L > 0.8 else "black" if L < 0.25 else "grey"); sys.exit()
def dist(hexc):
    cr, cg, cb = (int(hexc[i:i + 2], 16) / 255 for i in (0, 2, 4))
    h2, l2, s2 = colorsys.rgb_to_hls(cr, cg, cb)
    dh = min(abs(H - h2), 1 - abs(H - h2))
    return dh * 4 + abs(L - l2) * 0.8 + abs(S - s2) * 0.6 + (5 if s2 < 0.12 else 0)
print(min((k for k in C if k not in ("black", "white", "grey")), key=lambda k: dist(C[k])))
PY
}

build_theme() { # build_theme <name> <inherits> <color>
    local name="$1" inherits="$2" color="$3" dir="$USER_ICONS/$1"
    [[ -d "$ICONS_SYS" ]] || return 1
    rm -rf "$dir.tmp"; mkdir -p "$dir.tmp"
    local dirs=() sub base f link
    for sub in "$ICONS_SYS"/*/places; do
        [[ -d "$sub" ]] || continue
        base="${sub#"$ICONS_SYS"/}"
        [[ -e "$sub/folder-$color.svg" ]] || continue
        mkdir -p "$dir.tmp/$base"
        for f in "$sub/folder-$color.svg" "$sub"/folder-"$color"-*.svg "$sub"/user-"$color"-*.svg; do
            [[ -e "$f" ]] || continue
            link="${f##*/}"; link="${link/-$color/}"           # folder-teal-music.svg → folder-music.svg (not bluegrey for blue)
            ln -sf "$f" "$dir.tmp/$base/$link"
        done
        dirs+=("$base")
    done
    (( ${#dirs[@]} )) || { rm -rf "$dir.tmp"; return 1; }
    {
        printf '[Icon Theme]\nName=%s\nComment=Papirus with %s folders (hyprisland)\nInherits=%s,Papirus,hicolor\nDirectories=%s\n\n' \
            "$name" "$color" "$inherits" "$(IFS=,; echo "${dirs[*]}")"
        for base in "${dirs[@]}"; do
            # copy the size/context entries from Papirus' own index.theme
            awk -v d="[$base]" '$0 == d {p=1; print; next} /^\[/ {p=0} p && NF' "$ICONS_SYS/index.theme"
            echo
        done
    } > "$dir.tmp/index.theme"
    rm -rf "$dir"; mv "$dir.tmp" "$dir"
}

set_gtk() { # key value  (gsettings + the settings.ini files)
    gsettings set org.gnome.desktop.interface "$1" "$2" 2>/dev/null
    local ini key
    case $1 in icon-theme) key=gtk-icon-theme-name ;; cursor-theme) key=gtk-cursor-theme-name ;; *) return ;; esac
    for ini in "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"; do
        [[ -f $ini ]] && sed -i "s|^$key=.*|$key=$2|" "$ini"
    done
}

apply() {
    local mode="${THEME_MODE:-dark}"
    [[ -f "$CACHE/theme-state.json" ]] && mode=$(jq -r '.mode // empty' "$CACHE/theme-state.json" 2>/dev/null || echo "$mode")
    [[ $mode == light ]] || mode=dark
    local base; base=$([[ $mode == light ]] && echo Papirus-Light || echo Papirus-Dark)
    local theme="$base"

    if [[ "${ICON_FOLDERS:-auto}" != off && -d "$ICONS_SYS" ]]; then
        local color="${ICON_FOLDERS:-auto}"
        if [[ $color == auto ]]; then
            local p; p=$(jq -r '.primary // empty' "$CACHE/colors.json" 2>/dev/null)
            color=$(nearest "${p:-#5294e2}")
        fi
        local name; name="Hyprisland-$([[ $mode == light ]] && echo Light || echo Dark)"
        if [[ "$(cat "$USER_ICONS/$name/.color" 2>/dev/null)" == "$color" ]] || build_theme "$name" "$base" "$color"; then
            echo "$color" > "$USER_ICONS/$name/.color"
            theme="$name"
        fi
    fi
    # GTK only reloads icons when the theme name changes: bounce through the base theme
    if [[ "$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null)" == "'$theme'" ]]; then
        set_gtk icon-theme "$base"; sleep 0.2
    fi
    set_gtk icon-theme "$theme"
    for qt in qt5ct qt6ct; do
        f="$HOME/.config/$qt/$qt.conf"; [[ -f $f ]] && sed -i "s|^icon_theme=.*|icon_theme=$theme|" "$f"
    done

    if [[ "${CURSOR_FOLLOWS_MODE:-1}" == 1 ]]; then
        local cursor; cursor=$([[ $mode == light ]] && echo Bibata-Modern-Classic || echo Bibata-Modern-Ice)
        if [[ -d /usr/share/icons/$cursor || -d "$USER_ICONS/$cursor" ]]; then
            set_gtk cursor-theme "$cursor"
            hyprctl setcursor "$cursor" "${XCURSOR_SIZE:-24}" >/dev/null 2>&1
            mkdir -p "$USER_ICONS/default"
            printf '[Icon Theme]\nInherits=%s\n' "$cursor" > "$USER_ICONS/default/index.theme"
        fi
    fi
}

case "${1:-apply}" in
    apply) apply ;;
    color) nearest "${2:-#5294e2}" ;;
    *) echo "usage: icons.sh apply | color <hex>"; exit 1 ;;
esac
