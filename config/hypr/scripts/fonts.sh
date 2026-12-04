#!/usr/bin/env bash
# Fonts: a curated catalog of popular fonts, installed on demand, for three slots:
#   ui    bar, island, launcher, GTK/Qt apps
#   mono  kitty + Ghostty
#   lock  the big clock and text on the lock screen
#
#   fonts.sh                      open the font chooser (Super+Shift+F)
#   fonts.sh list                 catalog as JSON (installed flags + current fonts)
#   fonts.sh install <id>...      download/install fonts (--defaults: the recommended set)
#   fonts.sh set <slot> <id>      use a font (installs it first if needed)
#   fonts.sh size <ui|mono> <pt>  change a size
#   fonts.sh reset                back to the defaults
source "$(dirname "$0")/common.sh"
CATALOG="$HOME/.config/hyprisland/font-catalog.json"
[[ -r $CATALOG ]] || CATALOG="$(dirname "$0")/../../hyprisland/font-catalog.json"   # running from the repo
FONT_DIR="$HOME/.local/share/fonts/hyprisland"
GF_REPO="$CACHE/google-fonts"

# catalog lookups: field <id> <key>
field() {
    python3 - "$CATALOG" "$1" "$2" <<'PY'
import json, sys
cat, fid, key = sys.argv[1:]
for f in json.load(open(cat))["fonts"]:
    if f["id"] == fid or f["family"] == fid or f["name"] == fid:
        print(f.get(key, "")); break
PY
}

is_installed() { fc-list : family 2>/dev/null | tr ',' '\n' | grep -qxF "$1"; }

list_json() {
    fc-list : family 2>/dev/null | tr ',' '\n' | sort -u > "$CACHE/.families"
    python3 - "$CATALOG" "$CACHE/.families" "$UI_FONT" "$MONO_FONT" "$LOCK_FONT" <<'PY'
import json, sys
cat, fams, ui, mono, lock = sys.argv[1:]
have = set(l.strip() for l in open(fams) if l.strip())
out = []
for f in json.load(open(cat))["fonts"]:
    f = dict(f); f["installed"] = f["family"] in have
    out.append(f)
# fonts in use that are not in the catalog still show up
known = {f["family"] for f in out}
for slot, fam in (("ui", ui), ("mono", mono), ("lock", lock)):
    if fam and fam not in known:
        out.append({"id": fam, "name": fam, "family": fam, "kind": "mono" if slot == "mono" else "sans",
                    "src": "", "note": "Your own font", "installed": fam in have, "default": False})
        known.add(fam)
print(json.dumps({"current": {"ui": ui, "mono": mono, "lock": lock}, "fonts": out}))
PY
}

# Install Google Fonts directories per-user (no root): one shallow sparse clone, reused
install_gf() {
    local dirs=("$@")
    mkdir -p "$FONT_DIR"
    if [[ ! -d $GF_REPO/.git ]]; then
        rm -rf "$GF_REPO"
        git clone -q --depth 1 --filter=blob:none --sparse https://github.com/google/fonts.git "$GF_REPO" || return 1
        git -C "$GF_REPO" sparse-checkout set "${dirs[@]}" || return 1
    else
        git -C "$GF_REPO" sparse-checkout add "${dirs[@]}" || return 1
    fi
    local d
    for d in "${dirs[@]}"; do
        compgen -G "$GF_REPO/$d/*.ttf" >/dev/null || { echo "no fonts in $d" >&2; return 1; }
        mkdir -p "$FONT_DIR/${d##*/}"
        cp -f "$GF_REPO/$d/"*.ttf "$FONT_DIR/${d##*/}/"
    done
}

# Install Arch packages: sudo in a terminal, a polkit password dialog otherwise
install_pkgs() {
    local need=() p
    for p in "$@"; do pacman -Qq "$p" >/dev/null 2>&1 || need+=("$p"); done
    (( ${#need[@]} )) || return 0
    if [[ -t 0 ]]; then sudo pacman -S --needed --noconfirm "${need[@]}"
    elif command -v pkexec >/dev/null; then pkexec pacman -S --needed --noconfirm "${need[@]}"
    else return 1; fi
}

install_fonts() {
    local ids=("$@") gf=() pk=() names=() id src
    if [[ ${ids[0]:-} == --defaults ]]; then
        mapfile -t ids < <(python3 -c 'import json,sys; [print(f["id"]) for f in json.load(open(sys.argv[1]))["fonts"] if f.get("default")]' "$CATALOG")
    fi
    for id in "${ids[@]}"; do
        src=$(field "$id" src)
        [[ -z $src ]] && { echo "unknown font: $id" >&2; continue; }
        is_installed "$(field "$id" family)" && continue
        names+=("$(field "$id" name)")
        case $src in gf:*) gf+=("${src#gf:}") ;; pkg:*) pk+=("${src#pkg:}") ;; esac
    done
    (( ${#names[@]} )) || return 0
    local label="${names[0]}"; (( ${#names[@]} > 1 )) && label="${#names[@]} fonts"
    notify "Downloading $label" "This takes a few seconds" download
    local ok=1
    (( ${#gf[@]} )) && { install_gf "${gf[@]}" || ok=0; }
    if (( ${#pk[@]} )); then
        mapfile -t pk < <(printf '%s\n' "${pk[@]}" | sort -u)
        install_pkgs "${pk[@]}" || ok=0
    fi
    fc-cache -f >/dev/null 2>&1
    if (( ok )); then notify "Installed $label" "Ready to use" checkCircle ok
    else notify "Couldn't install $label" "Check your internet connection, then try again" dialog-error; return 1; fi
}

set_font() {
    local slot=$1 want=$2 family key label
    family=$(field "$want" family); [[ -z $family ]] && family=$want
    if ! is_installed "$family"; then
        [[ -n $(field "$want" src) ]] || { notify "Font not found" "$family isn't installed" dialog-error; return 1; }
        install_fonts "$want" || return 1
    fi
    case $slot in
        ui)   key=UI_FONT;   label="Interface" ;;
        mono) key=MONO_FONT; label="Terminal" ;;
        lock) key=LOCK_FONT; label="Lock screen" ;;
        *) echo "slot must be ui, mono or lock" >&2; return 1 ;;
    esac
    set_setting "$key" "$family"
    "$SCRIPTS/apply-fonts.sh"
    notify "$label font" "$family" font ok
}

rofi_menu() {
    pkill -x rofi && exit 0
    local MENU="$HOME/.config/rofi/menu.rasi" choice slot fam
    choice=$(printf '%s\n' "Interface font  ·  $UI_FONT" "Terminal font  ·  $MONO_FONT" "Lock screen font  ·  $LOCK_FONT" \
        "Interface size  ·  $UI_SIZE" "Terminal size  ·  $MONO_SIZE" "Reset to defaults" | rofi -dmenu -i -p Fonts -theme "$MENU")
    case $choice in
        Interface\ font*) slot=ui ;; Terminal\ font*) slot=mono ;; Lock*) slot=lock ;;
        Interface\ size*) s=$(seq 9 16 | rofi -dmenu -p Size -theme "$MENU"); [[ -n $s ]] && { set_setting UI_SIZE "$s"; "$SCRIPTS/apply-fonts.sh"; }; exit 0 ;;
        Terminal\ size*)  s=$(seq 9 20 | rofi -dmenu -p Size -theme "$MENU"); [[ -n $s ]] && { set_setting MONO_SIZE "$s"; "$SCRIPTS/apply-fonts.sh"; }; exit 0 ;;
        Reset*) "$0" reset; exit 0 ;;
        *) exit 0 ;;
    esac
    fam=$(python3 -c '
import json,sys
kinds={"ui":["sans"],"mono":["mono"],"lock":["sans","display","mono"]}[sys.argv[2]]
for f in json.load(open(sys.argv[1]))["fonts"]:
    if f["kind"] in kinds: print(f["name"])' "$CATALOG" "$slot" | rofi -dmenu -i -p Font -theme "$MENU")
    [[ -n $fam ]] && set_font "$slot" "$fam"
}

case ${1:-} in
    "")      qs -c island ipc call island fonts >/dev/null 2>&1 || rofi_menu ;;
    menu)    rofi_menu ;;
    list)    list_json ;;
    install) shift; install_fonts "$@" ;;
    set)     set_font "${2:?slot}" "${3:?font}" ;;
    size)
        [[ ${3:-} =~ ^[0-9]+$ ]] || { echo "usage: fonts.sh size ui|mono <pt>" >&2; exit 1; }
        case $2 in ui) set_setting UI_SIZE "$3" ;; mono) set_setting MONO_SIZE "$3" ;; *) exit 1 ;; esac
        "$SCRIPTS/apply-fonts.sh"; notify "Font size" "${2/ui/Interface}: ${3}pt" font ;;
    reset)
        set_setting UI_FONT "Google Sans Flex"; set_setting MONO_FONT "JetBrainsMono Nerd Font"
        set_setting LOCK_FONT "Nunito"; set_setting LOCK_CLOCK_WEIGHT 900; set_setting UI_SIZE 11; set_setting MONO_SIZE 12
        "$SCRIPTS/apply-fonts.sh"; notify "Fonts reset" "Google Sans Flex · JetBrains Mono · Nunito" font ;;
    *) sed -n '2,13p' "$0"; exit 1 ;;
esac
