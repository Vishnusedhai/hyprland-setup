#!/usr/bin/env bash
# Pushes UI_FONT / MONO_FONT / sizes from settings.env into every app.
source "$(dirname "$0")/common.sh"

ui="$UI_FONT"; mono="$MONO_FONT"; us="$UI_SIZE"; ms="$MONO_SIZE"

# Waybar (px)
mkdir -p "$HOME/.config/waybar"
cat > "$HOME/.config/waybar/fonts.css" <<CSS
/* written by apply-fonts.sh */
* {
    font-family: "$ui", "Symbols Nerd Font", sans-serif;
    font-size: $((us + 2))px;
    font-weight: 600;
}
CSS

# Rofi
mkdir -p "$HOME/.config/rofi"
printf '* { font: "%s %s"; }\n' "$ui" "$us" > "$HOME/.config/rofi/fonts.rasi"

# kitty
mkdir -p "$HOME/.config/kitty"
cat > "$HOME/.config/kitty/fonts.conf" <<CONF
# written by apply-fonts.sh
font_family      $mono
bold_font        auto
italic_font      auto
bold_italic_font auto
font_size        $ms
CONF

# Ghostty
mkdir -p "$HOME/.config/ghostty"
cat > "$HOME/.config/ghostty/fonts" <<CONF
# written by apply-fonts.sh
font-family = "$mono"
font-size = $ms
CONF

# Lock screen
cat > "$CACHE/hyprlock-fonts.conf" <<CONF
\$font_ui = $ui
\$font_ui_bold = $ui Bold
\$font_mono = $mono
CONF

# Island
printf '{ "ui": "%s", "mono": "%s", "size": %s }\n' "$ui" "$mono" "$us" > "$CACHE/fonts.json"

# GTK + Qt
gsettings set org.gnome.desktop.interface font-name "$ui $us" 2>/dev/null
gsettings set org.gnome.desktop.interface monospace-font-name "$mono $ms" 2>/dev/null
for f in "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"; do
    [[ -f "$f" ]] && sed -i "s|^gtk-font-name=.*|gtk-font-name=$ui $us|" "$f"
done
for f in "$HOME/.config/qt6ct/qt6ct.conf" "$HOME/.config/qt5ct/qt5ct.conf"; do
    [[ -f "$f" ]] || continue
    sed -i "s|^general=.*|general=\"$ui,$us,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\"|" "$f"
    sed -i "s|^fixed=.*|fixed=\"$mono,$ms,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\"|" "$f"
done

# Reload what can reload live
pkill -SIGUSR2 -x waybar 2>/dev/null
pkill -SIGUSR1 -x kitty 2>/dev/null
pkill -SIGUSR2 -x ghostty 2>/dev/null
exit 0
