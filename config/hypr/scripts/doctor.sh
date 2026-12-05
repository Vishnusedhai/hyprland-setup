#!/usr/bin/env bash
# hyprisland doctor: checks that everything the desktop needs is installed and working.
#   doctor.sh          check and report
#   doctor.sh --fix    also install whatever is missing (pacman, then yay/paru for AUR)
set -uo pipefail
FIX=0; [[ ${1:-} == --fix ]] && FIX=1

B=$'\e[1m'; R=$'\e[0m'; GR=$'\e[32m'; YE=$'\e[33m'; RD=$'\e[31m'; BL=$'\e[34m'
sec()  { printf '\n%s%s:: %s%s\n' "$BL" "$B" "$1" "$R"; }
good() { printf '   %s✓%s %s\n' "$GR" "$R" "$1"; }
bad()  { printf '   %s✗%s %s\n' "$RD" "$R" "$1"; problems=$((problems + 1)); }
meh()  { printf '   %s!%s %s\n' "$YE" "$R" "$1"; }
problems=0
missing_pkgs=()

# command → package that provides it ("a|b" = either command is fine)
need=(
  "hyprctl:hyprland" "hyprlock:hyprlock" "hypridle:hypridle" "hyprpicker:hyprpicker" "hyprsunset:hyprsunset"
  "qs|quickshell:quickshell" "awww|swww:awww" "matugen:matugen" "magick|convert:imagemagick"
  "rofi:rofi" "kitty:kitty" "ghostty:ghostty" "zsh:zsh" "starship:starship" "fastfetch:fastfetch"
  "fzf:fzf" "zoxide:zoxide" "eza:eza" "bat:bat" "btop:btop" "cava:cava"
  "grim:grim" "slurp:slurp" "satty:satty" "wl-copy:wl-clipboard" "cliphist:cliphist"
  "gpu-screen-recorder|wf-recorder:gpu-screen-recorder"
  "wpctl:wireplumber" "pavucontrol:pavucontrol" "playerctl:playerctl" "brightnessctl:brightnessctl"
  "nmcli:networkmanager" "nm-connection-editor:network-manager-applet"
  "bluetoothctl:bluez-utils" "blueman-manager:blueman"
  "upower:upower" "powerprofilesctl:power-profiles-daemon"
  "thunar:thunar" "jq:jq" "python3:python" "notify-send:libnotify" "xdg-open:xdg-utils"
  "checkupdates:pacman-contrib" "git:git" "fc-list:fontconfig"
  "qalc:libqalculate" "fd:fd" "wtype:wtype" "inotifywait:inotify-tools" "rsync:rsync" "curl:curl"
  "tesseract:tesseract" "trans:translate-shell" "khal:khal" "kdeconnect-cli:kdeconnect" "zenity:zenity"
  "micro|nvim|vim|nano:micro"
)

sec "Programs"
for entry in "${need[@]}"; do
    cmds=${entry%%:*}; pkg=${entry##*:}; found=""
    IFS='|' read -ra alts <<<"$cmds"
    for c in "${alts[@]}"; do command -v "$c" >/dev/null 2>&1 && { found=$c; break; }; done
    if [[ -n $found ]]; then good "$found"; else bad "${alts[0]} is missing  → package: $pkg"; missing_pkgs+=("$pkg"); fi
done

tesseract --list-langs 2>/dev/null | grep -qx eng && good "OCR: English" || { bad "OCR English data missing → package: tesseract-data-eng"; missing_pkgs+=(tesseract-data-eng); }
tesseract --list-langs 2>/dev/null | grep -qx nep && good "OCR: Nepali" || meh "OCR Nepali data not installed (optional: sudo pacman -S tesseract-data-nep)"
python3 -c 'import PIL' 2>/dev/null && good "python-pillow (lock clock)" || { bad "python-pillow missing (glass lock clock) → package: python-pillow"; missing_pkgs+=(python-pillow); }

sec "Qt modules the shell needs"
qml=/usr/lib/qt6/qml
for m in QtQuick/Shapes QtQuick/Effects; do
    [[ -d $qml/$m ]] && good "$m" || { bad "$m missing → package: qt6-declarative"; missing_pkgs+=(qt6-declarative); }
done
compgen -G "/usr/lib/qt6/plugins/imageformats/libqsvg*.so" >/dev/null && good "SVG images" || { bad "SVG image support → package: qt6-svg"; missing_pkgs+=(qt6-svg); }
compgen -G "/usr/lib/qt6/plugins/imageformats/libqwebp*.so" >/dev/null && good "WebP images (wallpapers)" || { bad "WebP image support → package: qt6-imageformats"; missing_pkgs+=(qt6-imageformats); }

sec "Fonts"
fonts=("Symbols Nerd Font:ttf-nerd-fonts-symbols" "JetBrainsMono Nerd Font:ttf-jetbrains-mono-nerd" "Inter:inter-font" "Noto Color Emoji:noto-fonts-emoji")
for f in "${fonts[@]}"; do
    name=${f%%:*}; pkg=${f##*:}
    fc-list 2>/dev/null | grep -qi "$name" && good "$name" || { bad "$name missing → package: $pkg"; missing_pkgs+=("$pkg"); }
done
# the fonts you picked (Super+Shift+F)
UI_FONT="Google Sans Flex"; MONO_FONT="JetBrainsMono Nerd Font"; LOCK_FONT="Nunito"
[[ -r $HOME/.config/hyprisland/settings.env ]] && source "$HOME/.config/hyprisland/settings.env"
for pair in "Interface:$UI_FONT" "Terminal:$MONO_FONT" "Lock screen:$LOCK_FONT"; do
    slot=${pair%%:*}; fam=${pair#*:}
    if fc-list : family 2>/dev/null | tr ',' '\n' | grep -qxF "$fam"; then good "$slot font: $fam"
    else bad "$slot font \"$fam\" is not installed  → ~/.config/hypr/scripts/fonts.sh install --defaults"; fi
done

sec "Services"
for s in NetworkManager power-profiles-daemon; do
    systemctl is-active --quiet "$s" 2>/dev/null && good "$s running" || {
        if (( FIX )) && systemctl list-unit-files "$s.service" >/dev/null 2>&1; then
            sudo systemctl enable --now "$s" >/dev/null 2>&1 && good "$s started" || bad "$s is not running"
        else bad "$s is not running  → sudo systemctl enable --now $s"; fi
    }
done
systemctl is-active --quiet bluetooth 2>/dev/null && good "bluetooth running" || meh "bluetooth not running (sudo systemctl enable --now bluetooth if you use it)"

sec "Extras"
[[ -n ${WEATHER_CITY:-} ]] && good "weather city: $WEATHER_CITY" || meh "no weather city yet (type it in the island, or WEATHER_CITY=\"Kathmandu\" in settings.env)"
if command -v khal >/dev/null && khal printcalendars >/dev/null 2>&1; then good "calendar (khal) set up"
else meh "calendar not set up (optional): see docs/CALENDAR.md"; fi
if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] && command -v kdeconnect-cli >/dev/null; then
    pgrep -x kdeconnectd >/dev/null && good "KDE Connect running" || meh "KDE Connect daemon not running (starts with Hyprland; or run kdeconnectd)"
fi
[[ -d "$HOME/.config/hyprisland/sounds" ]] && good "UI sounds installed (SOUNDS=0 in settings.env turns them off)" || meh "UI sounds missing → re-run install.sh --update"

sec "Desktop"
if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
    errs=$(hyprctl configerrors 2>/dev/null | grep -v '^\s*$')
    [[ -z $errs ]] && good "Hyprland config has no errors" || { bad "Hyprland config errors:"; printf '%s\n' "$errs" | sed 's/^/       /'; }
    pgrep -x qs >/dev/null || pgrep -x quickshell >/dev/null && good "island shell running" || bad "island shell not running  → Super+Shift+B"
    pgrep -x awww-daemon >/dev/null || pgrep -x swww-daemon >/dev/null && good "wallpaper daemon running" || meh "wallpaper daemon not running (starts with the next wallpaper change)"
else
    meh "not inside Hyprland, skipping live checks"
fi
if compgen -G "/sys/class/power_supply/BAT*" >/dev/null; then
    if kd=$("$(dirname "$0")/kbd-light.sh" device 2>/dev/null); then good "keyboard light: $kd"
    else
        meh "no keyboard light found. If your keyboard lights up, its driver may be missing:"
        meh "  ThinkPad thinkpad_acpi · Dell dell_laptop · ASUS asus_nb_wmi (or asusctl) · Lenovo ideapad_laptop · HP hp_wmi"
        meh "  check with: ls /sys/class/leds   (some laptops only control it in firmware with the Fn key)"
    fi
fi
if command -v rofi >/dev/null; then
    if out=$(rofi -dump-theme 2>&1 >/dev/null) && [[ -z $out ]]; then good "rofi theme loads"
    else bad "rofi can't load its theme:"; printf '%s\n' "$out" | head -5 | sed 's/^/       /'; fi
fi

# ── fix ──
if (( ${#missing_pkgs[@]} )); then
    mapfile -t missing_pkgs < <(printf '%s\n' "${missing_pkgs[@]}" | sort -u)
    if (( FIX )); then
        sec "Installing: ${missing_pkgs[*]}"
        repo=(); aur=()
        for p in "${missing_pkgs[@]}"; do pacman -Si "$p" >/dev/null 2>&1 && repo+=("$p") || aur+=("$p"); done
        (( ${#repo[@]} )) && sudo pacman -Syu --needed --noconfirm "${repo[@]}"
        if (( ${#aur[@]} )); then
            helper=$(command -v yay || command -v paru || true)
            if [[ -n $helper ]]; then "$helper" -S --needed --noconfirm "${aur[@]}"
            else meh "need an AUR helper for: ${aur[*]} (install.sh sets up yay)"; fi
        fi
        bash "$(dirname "$0")/fonts.sh" install --defaults
        fc-cache -f >/dev/null 2>&1
        echo; echo "Run doctor.sh again to confirm."
        exit 0
    fi
fi

if (( FIX )) && (( problems )); then
    sec "Fonts"; bash "$(dirname "$0")/fonts.sh" install --defaults && echo "   done"
fi

echo
if (( problems )); then
    printf '%s%s%d problem(s) found.%s' "$RD" "$B" "$problems" "$R"
    (( ${#missing_pkgs[@]} )) && printf ' Fix the missing packages with: %s~/.config/hypr/scripts/doctor.sh --fix%s' "$B" "$R"
    echo; exit 1
fi
printf '%s%sEverything looks good.%s\n' "$GR" "$B" "$R"
