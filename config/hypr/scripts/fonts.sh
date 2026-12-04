#!/usr/bin/env bash
# Font picker (Super+Shift+F): UI font, terminal font, sizes.
source "$(dirname "$0")/common.sh"
pkill -x rofi && exit 0
MENU="$HOME/.config/rofi/menu.rasi"

pick() { rofi -dmenu -i -p "$1" -mesg "$2" -theme "$MENU"; }

families() { # all font families, one per line (first name only)
    fc-list "$@" family | cut -d, -f1 | sed 's/\\//g' | sort -u
}

choice=$(printf '%s\n' \
    $'  Interface font  ·  '"$UI_FONT" \
    $'  Terminal font  ·  '"$MONO_FONT" \
    $'  Interface size  ·  '"$UI_SIZE" \
    $'  Terminal size  ·  '"$MONO_SIZE" \
    $'  Reset to defaults' | pick $'' "Fonts update the bar, island, launcher, lock screen, terminals and apps")

case "$choice" in
    *"Interface font"*)
        f=$(families | pick "UI font" "Bar, island, launcher, lock screen, GTK/Qt apps")
        [[ -n "$f" ]] && set_setting UI_FONT "$f" ;;
    *"Terminal font"*)
        f=$(families :spacing=mono | pick "Mono font" "kitty + Ghostty (Nerd Fonts recommended)")
        [[ -n "$f" ]] && set_setting MONO_FONT "$f" ;;
    *"Interface size"*)
        s=$(seq 9 16 | pick "Size" "Interface font size (pt)")
        [[ -n "$s" ]] && set_setting UI_SIZE "$s" ;;
    *"Terminal size"*)
        s=$(seq 9 20 | pick "Size" "Terminal font size (pt)")
        [[ -n "$s" ]] && set_setting MONO_SIZE "$s" ;;
    *"Reset"*)
        set_setting UI_FONT "Google Sans Flex"; set_setting MONO_FONT "JetBrainsMono Nerd Font"
        set_setting UI_SIZE 11; set_setting MONO_SIZE 12 ;;
    *) exit 0 ;;
esac

"$SCRIPTS/apply-fonts.sh"
source "$SETTINGS"
notify "Fonts updated" "$UI_FONT $UI_SIZE  ·  $MONO_FONT $MONO_SIZE" preferences-desktop-font
