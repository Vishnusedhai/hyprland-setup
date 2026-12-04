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
for b in awww awww-daemon qs notify-send gsettings; do
  printf '#!/bin/sh\necho "%s $*" >> %s\nexit 0\n' "$b" "$LOG" > "$T/bin/$b"
done
cat > "$T/bin/hyprctl" <<H
#!/bin/sh
echo "hyprctl \$*" >> $LOG
case "\$1" in
  monitors) echo '[{"id":0,"name":"DP-1","focused":true},{"id":1,"name":"HDMI-A-1","focused":false}]' ;;
esac
exit 0
H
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
check "thumbnails are 960x600" 'bash $S/wall-list.sh all | head -1 | cut -f2 | grep -q -- "-960.jpg$"'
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

echo
echo "$pass passed, $fail failed"
rm -rf "$T"
exit $fail
