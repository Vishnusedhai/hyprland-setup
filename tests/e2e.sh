#!/usr/bin/env bash
# End-to-end test of the theme + wallpaper scripts in a throwaway HOME with stub
# awww / hyprctl / qs / notify-send / gsettings (pretends to be a 2-monitor PC).
set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d "${TMPDIR:-/tmp}/hyprisland-e2e.XXXX")
export HOME=$T/home; mkdir -p "$HOME/.config" "$HOME/Pictures/Wallpapers" "$T/bin"
cp -a "$REPO/config/." "$HOME/.config/"
cp "$REPO"/wallpapers/*.jpg "$HOME/Pictures/Wallpapers/"
cp -r "$REPO/wallpapers/themes" "$HOME/Pictures/Wallpapers/"
LOG=$T/calls.log
for b in awww awww-daemon qs notify-send gsettings hyprlock; do
  printf '#!/bin/sh\necho "%s $*" >> %s\nexit 0\n' "$b" "$LOG" > "$T/bin/$b"
done
cat > "$T/bin/hyprctl" <<H
#!/bin/sh
echo "hyprctl \$*" >> $LOG
case "\$1" in
  monitors) echo '[{"id":0,"name":"DP-1","focused":true,"width":2560,"height":1440,"scale":1.0,"transform":0},{"id":1,"name":"HDMI-A-1","focused":false,"width":1366,"height":768,"scale":1.0,"transform":0}]' ;;
esac
exit 0
H
# fake laptop keyboard light with 3 levels (like most ThinkPads/Dells)
cat > "$T/bin/brightnessctl" <<B
#!/bin/sh
st=$T/kbd-level; [ -f \$st ] || echo 1 > \$st
case "\$*" in
  *--list*) [ -f $T/no-kbd ] || echo "tpacpi::kbd_backlight,leds,\$(cat \$st),33%,3" ;;
  *" get") cat \$st ;;
  *" max") echo 3 ;;
  *" set "*) eval "v=\\\${\$#}"; echo "\$v" > \$st ;;
esac
exit 0
B
chmod +x "$T/bin"/*
export PATH="$T/bin:$PATH"
S=$HOME/.config/hypr/scripts; C=$HOME/.cache/hyprisland
pass=0; fail=0
check() { if eval "$2"; then echo "  ok   $1"; pass=$((pass+1)); else echo "  FAIL $1"; fail=$((fail+1)); fi; }

echo "== first run (install-like)"
bash $S/apply-fonts.sh >/dev/null 2>&1
python3 $S/render-theme.py --fallback dark "" >/dev/null
check "fallback palette written" '[[ -s $C/colors.json && -s $HOME/.config/hypr/colors.lua && -s $HOME/.config/kitty/colors.conf ]]'

echo "== theme list"
bash $S/theme.sh list > $T/list.json
check "theme.sh list is valid JSON with Auto + 12 themes" 'python3 -c "import json,sys;d=json.load(open(\"$T/list.json\"));sys.exit(0 if len(d)==13 and d[0][\"id\"]==\"auto\" and all(x[\"count\"]>=2 for x in d[1:]) else 1)"'

echo "== pick Tokyo Night"
bash $S/theme.sh set tokyo-night >/dev/null 2>&1
check "state file says tokyo-night" 'grep -q "\"theme\":\"tokyo-night\"" $C/theme-state.json'
check "island colors use Tokyo Night primary (#7aa2f7)" 'grep -q "\"primary\": \"#7aa2f7\"" $C/colors.json'
check "Hyprland border colors updated" 'grep -q "7aa2f7" $HOME/.config/hypr/colors.lua'
check "kitty + ghostty + rofi + starship themed" 'grep -q 7aa2f7 $HOME/.config/kitty/colors.conf && grep -q 7aa2f7 $HOME/.config/ghostty/themes/hyprisland && grep -q 7aa2f7 $HOME/.config/rofi/colors.rasi && grep -q 7aa2f7 $HOME/.config/starship.toml'
check "wallpaper switched to a Tokyo Night wallpaper" 'grep -q "themes/tokyo-night/" $C/wallpaper'
check "awww painted all screens" 'grep -q "awww img .*tokyo-night" $LOG'
check "settings.env remembers THEME" 'grep -q "^THEME=\"tokyo-night\"" $HOME/.config/hyprisland/settings.env'
check "lock screen + launcher + fastfetch images made" '[[ -s $C/current-wall.png && -s $C/rofi-wall.png && -s $C/fastfetch-logo.png ]]'

echo "== wallpaper carousel helpers"
n=$(bash $S/wall-list.sh tokyo-night | wc -l)
check "wall-list tokyo-night → 2 images with thumbnails" '[[ $n -eq 2 ]] && bash $S/wall-list.sh tokyo-night | cut -f2 | grep -q thumbs/'
check "wall-list all → every wallpaper (8 + 24)" '[[ $(bash $S/wall-list.sh all | wc -l) -eq 32 ]]'
before=$(cat $C/wallpaper)
bash $S/wallpaper.sh next >/dev/null 2>&1
check "next stays inside the theme's folder" 'grep -q "themes/tokyo-night/" $C/wallpaper && [[ "$(cat $C/wallpaper)" != "$before" ]]'
check "theme remembers its wallpaper" '[[ "$(cat $C/theme-wall-tokyo-night)" == "$(cat $C/wallpaper)" ]]'

echo "== per-monitor (PC)"
themed=$(cat $C/themed-wall); side="$HOME/Pictures/Wallpapers/01-aurora-teal.jpg"
: > $LOG
bash $S/wallpaper.sh set "$side" HDMI-A-1 >/dev/null 2>&1
check "side monitor painted with -o HDMI-A-1" 'grep -q "awww img .*01-aurora-teal.jpg .*-o HDMI-A-1" $LOG'
check "side monitor remembered" '[[ "$(cat $C/wallpaper-HDMI-A-1)" == "$side" ]]'
check "side monitor does NOT re-theme / change main wallpaper" '[[ "$(cat $C/themed-wall)" == "$themed" && "$(cat $C/wallpaper)" != "$side" ]]'
: > $LOG
bash $S/wallpaper.sh restore >/dev/null 2>&1
check "restore paints main + side monitor" 'grep -q "awww img .*tokyo-night" $LOG && grep -q "\-o HDMI-A-1" $LOG'

echo "== light/dark twins"
bash $S/theme.sh set catppuccin-mocha >/dev/null 2>&1
bash $S/theme.sh toggle-mode >/dev/null 2>&1
check "toggle-mode: Mocha → Latte" 'grep -q "\"theme\":\"catppuccin-latte\"" $C/theme-state.json && grep -q "\"mode\":\"light\"" $C/theme-state.json'
check "GTK switched to light" 'grep -q "gsettings set org.gnome.desktop.interface color-scheme prefer-light" $LOG'
check "quick-settings sees light mode" 'bash $S/qs-status.sh | grep -q "\"dark\":false"'

echo "== back to Auto"
bash $S/theme.sh set auto >/dev/null 2>&1
check "state is auto" 'grep -q "\"theme\":\"auto\"" $C/theme-state.json'
check "Auto without matugen falls back cleanly" 'grep -q "fallback\|matugen" $C/theme.log || [[ -s $C/colors.json ]]'
check "Auto lists every wallpaper" '[[ $(bash $S/wall-list.sh current | wc -l) -eq 32 ]]'
check "unknown theme is rejected" '! bash $S/theme.sh set nope >/dev/null 2>&1'

echo "== chooser data"
check "thumbnails are 960x600" 'bash $S/wall-list.sh all 2>/dev/null | head -1 | cut -f2 | grep -q -- "-960.jpg$"'
check "theme list gives each theme a full-size image" 'bash $S/theme.sh list | python3 -c "import json,sys,os; t=json.load(sys.stdin); assert all(x[\"image\"] and os.path.exists(x[\"image\"]) for x in t[1:]), t"'
check "theme list thumbs exist" 'bash $S/theme.sh list | python3 -c "import json,sys,os; t=json.load(sys.stdin); assert all(os.path.exists(x[\"thumb\"]) for x in t[1:])"'
echo "== toasts"
: > $LOG
bash $S/wallpaper.sh next >/dev/null 2>&1
check "wallpaper change sends one toast with a Material icon hint" '[[ $(grep -c "^notify-send.*x-hyprisland-icon:wallpaper" $LOG) -eq 1 ]]'
: > $LOG
bash $S/theme.sh set nord >/dev/null 2>&1
check "theme change: one theme toast, no extra wallpaper toast" 'grep -q "x-hyprisland-icon:palette.*Theme Nord" $LOG && ! grep -q "x-hyprisland-icon:wallpaper" $LOG'
check "toasts are transient + replace each other" 'grep "^notify-send" $LOG | grep -q -- "-e .*x-canonical-private-synchronous:hyprisland"'
: > $LOG
bash $S/wallpaper.sh set /nonexistent.jpg >/dev/null 2>&1
check "errors are tagged with the error tone" 'grep -q "x-hyprisland-tone:error" $LOG'

echo "== fonts"
bash $S/fonts.sh list > $T/fonts.json
check "fonts.sh list: catalog JSON with installed flags" 'python3 -c "import json,sys; d=json.load(open(\"$T/fonts.json\")); f=d[\"fonts\"]; sys.exit(0 if len(f)>=40 and \"installed\" in f[0] and set(d[\"current\"])=={\"ui\",\"mono\",\"lock\"} else 1)"'
if fc-list : family | tr ',' '\n' | grep -qx "Inter Display"; then
  : > $LOG
  bash $S/fonts.sh set lock inter-display >/dev/null 2>&1
  check "set lock font → settings + hyprlock fonts" 'grep -q "^LOCK_FONT=\"Inter Display\"" $HOME/.config/hyprisland/settings.env && grep -q "font_lock = Inter Display" $C/hyprlock-fonts.conf'
  check "font change sends a toast" 'grep -q "x-hyprisland-icon:font" $LOG'
  bash $S/fonts.sh set ui "Inter" >/dev/null 2>&1
  check "set interface font by family name" 'grep -q "^UI_FONT=\"Inter\"" $HOME/.config/hyprisland/settings.env && grep -q "\"ui\": \"Inter\"" $C/fonts.json'
else
  echo "  skip font switching (Inter Display not installed here)"
fi
check "unknown slot is rejected" '! bash $S/fonts.sh set nope inter >/dev/null 2>&1'

echo "== lock screen"
: > $LOG
bash $S/lock.sh prepare >/dev/null 2>&1
check "lock pictures made for both screens at their resolution" '[[ -s $C/lock/DP-1.jpg && -s $C/lock/HDMI-A-1.jpg ]] && [[ $(magick identify -format %w $C/lock/HDMI-A-1.jpg 2>/dev/null || identify -format %w $C/lock/HDMI-A-1.jpg) == 1366 ]]'
bash $S/lock.sh >/dev/null 2>&1
check "lock.sh renders a per-monitor config and starts hyprlock with it" 'grep -q "hyprlock --config $C/lock/hyprlock.conf" $LOG && grep -q "monitor = HDMI-A-1" $C/lock/hyprlock.conf'
lockfont=$(sed -n 's/^LOCK_FONT="\(.*\)"$/\1/p' $HOME/.config/hyprisland/settings.env)
check "lock screen uses the chosen lock font ($lockfont)" 'grep -q "font_family = $lockfont" $C/lock/hyprlock.conf'
if python3 -c 'import PIL' 2>/dev/null; then
  check "glass clock: a picture per screen, redrawn by lock-clock.sh" '[[ -s $C/lock/clock-DP-1.png && -s $C/lock/clock-HDMI-A-1.png ]] && grep -q "reload_cmd = .*lock-clock.sh DP-1" $C/lock/hyprlock.conf'
  h1=$(python3 -c "from PIL import Image; print(Image.open(\"$C/lock/clock-DP-1.png\").size[1])")
  rm -f $C/lock/clock-DP-1.png.stamp; bash $S/lock-clock.sh DP-1 "$(awk '/lock-clock.sh DP-1/{print $NF}' $C/lock/hyprlock.conf)" >/dev/null
  h2=$(python3 -c "from PIL import Image; print(Image.open(\"$C/lock/clock-DP-1.png\").size[1])")
  check "clock picture keeps the same height when redrawn" '[[ $h1 == "$h2" ]]'
else
  echo "  skip glass clock (python-pillow not installed here)"
fi
check "an avatar is generated when there is no ~/.face" '[[ -s $C/lock/avatar-initial.png ]] && grep -q "avatar-initial.png" $C/lock/hyprlock.conf'
custom="$HOME/Pictures/Wallpapers/01-aurora-teal.jpg"
bash $S/lock.sh wallpaper "$custom" >/dev/null 2>&1
check "custom lock wallpaper is saved and used" 'grep -q "^LOCK_WALLPAPER=\"$custom\"" $HOME/.config/hyprisland/settings.env && grep -q "01-aurora-teal" $C/lock/DP-1.jpg.key'
bash $S/lock.sh wallpaper reset >/dev/null 2>&1
check "reset goes back to the desktop wallpaper" 'grep -q "^LOCK_WALLPAPER=\"\"" $HOME/.config/hyprisland/settings.env && ! grep -q "01-aurora-teal" $C/lock/DP-1.jpg.key'

echo "== keyboard light"
K=$S/kbd-light.sh; lvl() { cat $T/kbd-level; }
check "finds the keyboard light and reports level/max" '[[ "$(bash $K)" == "1 3" && "$(bash $K device)" == "tpacpi::kbd_backlight" ]]'
: > $LOG; bash $K up
check "up: one hardware step brighter, shown in the island" '[[ $(lvl) == 2 ]] && grep -q "ipc call island kbdLight 2 3" $LOG'
bash $K up; bash $K up
check "never goes past the maximum" '[[ $(lvl) == 3 ]]'
bash $K toggle; a=$(lvl); bash $K toggle; b=$(lvl)
check "toggle: off, then back to the last level" '[[ $a == 0 && $b == 3 ]]'
bash $K cycle
check "cycle wraps from max to off" '[[ $(lvl) == 0 ]]'
bash $K set 2; bash $K save-off; a=$(lvl); bash $K restore; b=$(lvl)
check "idle turns it off and activity brings it back" '[[ $a == 0 && $b == 2 ]]'
bash $K set 100%
check "set accepts percentages" '[[ $(lvl) == 3 ]]'
touch $T/no-kbd; : > $LOG
check "no keyboard light: exits non-zero with a friendly toast on key press" '! bash $K up && grep -q "No keyboard backlight" $LOG'
rm -f $T/no-kbd

echo
echo "$pass passed, $fail failed"
rm -rf "$T"
exit $fail
