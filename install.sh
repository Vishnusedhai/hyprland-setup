#!/usr/bin/env bash
# ╭──────────────────────────────────────────────────────────────╮
# │  hyprisland installer — Arch Linux + Hyprland                 │
# │                                                              │
# │  ./install.sh                 full install (asks questions)   │
# │  ./install.sh --host laptop   skip the PC/laptop question     │
# │  ./install.sh --update        update: installs any missing    │
# │                               packages, re-copies configs,    │
# │                               keeps host.lua/user.lua/settings│
# │  ./install.sh --no-packages   don't touch packages            │
# ╰──────────────────────────────────────────────────────────────╯
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
CACHE="$HOME/.cache/hyprisland"
BACKUP="$HOME/.config/hyprisland-backup-$(date +%Y%m%d-%H%M%S)"

HOST=""
UPDATE=0
PACKAGES=1
ASSUME_YES=0

while (( $# )); do
    case "$1" in
        --host=*) HOST="${1#*=}" ;;
        --host) HOST="${2:-}"; shift ;;
        --update) UPDATE=1 ;;
        --no-packages) PACKAGES=0 ;;
        -y|--yes) ASSUME_YES=1 ;;
        -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
        *) echo "unknown option: $1"; exit 1 ;;
    esac
    shift
done

# ── Pretty output ───────────────────────────────────────────
B=$'\e[1m'; R=$'\e[0m'; BL=$'\e[34m'; GR=$'\e[32m'; YE=$'\e[33m'; RD=$'\e[31m'; MA=$'\e[35m'
step() { echo -e "\n${BL}${B}::${R}${B} $*${R}"; }
ok()   { echo -e "   ${GR}✓${R} $*"; }
warn() { echo -e "   ${YE}!${R} $*"; }
die()  { echo -e "\n${RD}${B}✗ $*${R}"; exit 1; }
ask()  { # ask "Question" default(y/n)
    local q="$1" def="${2:-y}" a
    (( ASSUME_YES )) && { [[ "$def" == y ]]; return; }
    read -rp "   ${MA}?${R} $q [$( [[ $def == y ]] && echo Y/n || echo y/N )] " a
    a="${a:-$def}"; [[ "${a,,}" == y* ]]
}

cat <<'BANNER'

   ╭──────────────────────────────────────────╮
   │   h y p r i s l a n d                    │
   │   Hyprland · dynamic island · Material You│
   ╰──────────────────────────────────────────╯
BANNER

# ── Sanity checks ───────────────────────────────────────────
[[ -f /etc/arch-release ]] || die "This installer is for Arch Linux."
(( EUID == 0 )) && die "Run as your normal user (not root). It will ask for sudo when needed."
command -v sudo >/dev/null || die "sudo is required."

# ── Which machine? ──────────────────────────────────────────
if [[ -z "$HOST" ]]; then
    if [[ "$UPDATE" == 1 && -f "$CFG/hyprisland/host" ]]; then
        HOST="$(cat "$CFG/hyprisland/host")"
    else
        guess=pc; compgen -G "/sys/class/power_supply/BAT*" >/dev/null && guess=laptop
        step "Which machine is this?"
        echo "   1) Desktop PC  (AMD, two monitors: 1440p + small one)"
        echo "   2) Laptop      (Intel, 1080p screen, battery)"
        read -rp "   ${MA}?${R} Choose [$( [[ $guess == pc ]] && echo 1 || echo 2 )]: " c
        c="${c:-$( [[ $guess == pc ]] && echo 1 || echo 2 )}"
        [[ "$c" == 2 ]] && HOST=laptop || HOST=pc
    fi
fi
[[ "$HOST" == pc || "$HOST" == laptop ]] || die "Host must be 'pc' or 'laptop'."
ok "Installing for: ${B}$HOST${R}"

CPU_VENDOR="$(grep -m1 -o -E 'AuthenticAMD|GenuineIntel' /proc/cpuinfo || true)"

# ── Packages ────────────────────────────────────────────────
FAILED_PKGS=()
install_packages() {
    step "Updating system"
    sudo pacman -Syu --noconfirm || die "pacman -Syu failed (fix this first, then run the installer again)"

    if ! command -v yay >/dev/null && ! command -v paru >/dev/null; then
        step "Installing yay (AUR helper)"
        sudo pacman -S --needed --noconfirm git base-devel || die "could not install base-devel"
        tmp="$(mktemp -d)"
        git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin" && \
            (cd "$tmp/yay-bin" && makepkg -si --noconfirm) || die "could not build yay"
        rm -rf "$tmp"
    fi
    AUR="$(command -v yay || command -v paru)"

    mapfile -t pkgs < <(grep -vE '^\s*(#|$)' "$REPO/packages/common.txt")
    case "$CPU_VENDOR" in
        AuthenticAMD) mapfile -t -O "${#pkgs[@]}" pkgs < <(grep -vE '^\s*(#|$)' "$REPO/packages/amd.txt") ;;
        GenuineIntel) mapfile -t -O "${#pkgs[@]}" pkgs < <(grep -vE '^\s*(#|$)' "$REPO/packages/intel.txt") ;;
    esac

    # rofi-wayland (old name) conflicts with rofi
    if pacman -Qq rofi-wayland >/dev/null 2>&1; then
        for i in "${!pkgs[@]}"; do [[ "${pkgs[$i]}" == rofi ]] && unset 'pkgs[i]'; done
        pkgs=("${pkgs[@]}")
    fi

    step "Sorting ${#pkgs[@]} packages into official repos / AUR"
    repo=(); aur=()
    for p in "${pkgs[@]}"; do
        [[ -z "$p" ]] && continue
        pacman -Qq "$p" >/dev/null 2>&1 && continue
        if pacman -Si "$p" >/dev/null 2>&1; then repo+=("$p"); else aur+=("$p"); fi
    done
    ok "${#repo[@]} from repos, ${#aur[@]} from AUR still needed"

    if (( ${#repo[@]} )); then
        step "Installing from official repos"
        sudo pacman -S --needed --noconfirm "${repo[@]}" || {
            warn "Batch install failed, retrying one by one"
            for p in "${repo[@]}"; do sudo pacman -S --needed --noconfirm "$p" || { warn "could not install $p"; FAILED_PKGS+=("$p"); }; done
        }
    fi
    if (( ${#aur[@]} )); then
        step "Installing from AUR: ${aur[*]}"
        for p in "${aur[@]}"; do
            "$AUR" -S --needed --noconfirm "$p" || { warn "could not install $p"; FAILED_PKGS+=("$p"); }
        done
    fi
    fc-cache -f >/dev/null 2>&1

    # Special case: swww → awww rename. If awww is unavailable, fall back to swww
    command -v awww >/dev/null || command -v swww >/dev/null || \
        sudo pacman -S --needed --noconfirm swww 2>/dev/null || "$AUR" -S --needed --noconfirm awww-bin swww 2>/dev/null || true
}

(( PACKAGES )) && install_packages

# ── zsh plugin not in the repos ─────────────────────────────
step "zsh plugins"
if [[ ! -d "$HOME/.local/share/zsh/plugins/fzf-tab" ]] && ! compgen -G "/usr/share/zsh/plugins/fzf-tab*" >/dev/null; then
    git clone --depth 1 https://github.com/Aloxaf/fzf-tab "$HOME/.local/share/zsh/plugins/fzf-tab" >/dev/null 2>&1 \
        && ok "fzf-tab" || warn "could not clone fzf-tab (tab completion still works, just without fzf)"
else
    ok "fzf-tab already present"
fi

# ── Backup ──────────────────────────────────────────────────
step "Backing up your current configs → ${BACKUP/#$HOME/~}"
mkdir -p "$BACKUP"
for d in hypr waybar quickshell/island rofi kitty ghostty matugen fastfetch cava btop gtk-3.0 gtk-4.0 qt5ct qt6ct starship.toml; do
    [[ -e "$CFG/$d" ]] && { mkdir -p "$BACKUP/$(dirname "$d")"; cp -a "$CFG/$d" "$BACKUP/$d"; }
done
[[ -f "$HOME/.zshrc" ]] && cp -a "$HOME/.zshrc" "$BACKUP/.zshrc"
ok "done"

# ── Copy configs ────────────────────────────────────────────
step "Installing configs"
keep_files=("$CFG/hypr/host.lua" "$CFG/hypr/user.lua" "$CFG/hyprisland/settings.env")
tmpkeep="$(mktemp -d)"
if (( UPDATE )); then
    for f in "${keep_files[@]}"; do [[ -f "$f" ]] && cp -a "$f" "$tmpkeep/$(basename "$f")"; done
fi

mkdir -p "$CFG"
# The island is replaced as a whole so old QML files don't linger
rm -rf "$CFG/quickshell/island"
cp -a "$REPO/config/." "$CFG/"

# Host-specific files
if (( UPDATE )) && [[ -f "$tmpkeep/host.lua" ]]; then
    cp -a "$tmpkeep/host.lua" "$CFG/hypr/host.lua"
else
    cp -a "$CFG/hypr/hosts/$HOST.lua" "$CFG/hypr/host.lua"
fi
[[ -f "$tmpkeep/user.lua" ]] && cp -a "$tmpkeep/user.lua" "$CFG/hypr/user.lua"
[[ -f "$tmpkeep/settings.env" ]] && cp -a "$tmpkeep/settings.env" "$CFG/hyprisland/settings.env"
# Pixel look: switch the old default (Inter) to Google Sans Flex when it's available
if fc-list 2>/dev/null | grep -qi "Google Sans Flex" && grep -q '^UI_FONT="Inter"' "$CFG/hyprisland/settings.env"; then
    sed -i 's/^UI_FONT="Inter"/UI_FONT="Google Sans Flex"/' "$CFG/hyprisland/settings.env"
    ok "UI font → Google Sans Flex"
fi
# New settings from newer versions
# Old small thumbnails (before the sliding chooser) are no longer used
find "$HOME/.cache/hyprisland/thumbs" -maxdepth 1 -name '*.jpg' ! -name '*-960.jpg' -delete 2>/dev/null || true
grep -q '^THEME=' "$CFG/hyprisland/settings.env" || printf '\n# Theme: "auto" (from wallpaper) or a theme id from ~/.config/hyprisland/themes\nTHEME="auto"\n' >> "$CFG/hyprisland/settings.env"
grep -q '^LOCK_FONT=' "$CFG/hyprisland/settings.env" || printf '\n# Lock screen clock font (Super+Shift+F → Lock screen)\nLOCK_FONT="Nunito"\n' >> "$CFG/hyprisland/settings.env"
# earlier versions defaulted to Inter Display, then Poppins 700; the glass clock is now rounded Nunito Black
if grep -qE '^LOCK_FONT="(Inter Display|Poppins)"$' "$CFG/hyprisland/settings.env" && ! grep -qE '^LOCK_CLOCK_WEIGHT=(800|900)$' "$CFG/hyprisland/settings.env"; then
    sed -i -E 's/^LOCK_FONT="(Inter Display|Poppins)"$/LOCK_FONT="Nunito"/; s/^LOCK_CLOCK_WEIGHT=.*/LOCK_CLOCK_WEIGHT=900/' "$CFG/hyprisland/settings.env"
fi
grep -q '^LOCK_CLOCK_STYLE=' "$CFG/hyprisland/settings.env" || printf '\n# Lock clock: "glass" (bold gradient digits with a glow) or "plain"; weight 600-900\nLOCK_CLOCK_STYLE="glass"\nLOCK_CLOCK_WEIGHT=900\n' >> "$CFG/hyprisland/settings.env"
grep -q '^LOCK_WALLPAPER=' "$CFG/hyprisland/settings.env" || printf '\n# Lock screen picture: "" = same as the desktop (or press L in the wallpaper chooser)\nLOCK_WALLPAPER=""\nCLOCK_24H=1\n' >> "$CFG/hyprisland/settings.env"
# search, sounds, weather, day/night, icons, timers, OCR (v2): add the keys an older settings.env lacks,
# with the comments from the repo's settings.env, without touching anything you changed
add_missing_settings() {
    local f="$CFG/hyprisland/settings.env" src="$REPO/config/hyprisland/settings.env" key added=0 comment=""
    while IFS= read -r line; do
        if [[ $line =~ ^#\  ]] || [[ $line =~ ^#$ ]]; then comment+="$line"$'\n'; continue; fi
        if [[ $line =~ ^([A-Z_][A-Z0-9_]*)= ]]; then
            key=${BASH_REMATCH[1]}
            if ! grep -q "^${key}=" "$f"; then
                (( added )) || printf '\n# ── Added by the v2 update ──\n' >> "$f"
                printf '%s%s\n' "$comment" "$line" >> "$f"; added=$((added + 1))
            fi
        fi
        comment=""
    done < "$src"
    (( added )) && ok "settings.env: $added new setting(s) added"
    return 0
}
add_missing_settings

# ── Fonts: the recommended set from the font catalog (Google Fonts go to ~/.local/share/fonts) ──
step "Fonts"
if bash "$CFG/hypr/scripts/fonts.sh" install --defaults >/dev/null 2>&1; then
    ok "$(python3 -c 'import json,sys; print(sum(1 for f in json.load(open(sys.argv[1]))["fonts"] if f.get("default")))' "$CFG/hyprisland/font-catalog.json") fonts ready (more in Super+Shift+F)"
else
    warn "some fonts couldn't be downloaded; get them later from the font chooser (Super+Shift+F)"
fi
# If Google Sans Flex isn't installed, fall back to Inter
if ! fc-list 2>/dev/null | grep -qi "Google Sans Flex"; then
    sed -i 's/^UI_FONT="Google Sans Flex"/UI_FONT="Inter"/' "$CFG/hyprisland/settings.env"
fi
rm -rf "$tmpkeep"

[[ -f "$CFG/hypr/user.lua" ]] || cat > "$CFG/hypr/user.lua" <<'EOF'
-- Your own Hyprland tweaks. This file is never overwritten by updates.
-- Example:
-- hl.bind("SUPER + O", hl.dsp.exec_cmd("obsidian"))
-- hl.config({ general = { gaps_out = 8 } })
EOF
cp -a "$CFG/hypr/hypridle-$HOST.conf" "$CFG/hypr/hypridle.conf"
cp -a "$CFG/waybar/config-$HOST.jsonc" "$CFG/waybar/config.jsonc"
echo "$HOST" > "$CFG/hyprisland/host"

# Old hyprland.conf would be ignored anyway (hyprland.lua wins) — move it out of the way
[[ -f "$CFG/hypr/hyprland.conf" ]] && mv "$CFG/hypr/hyprland.conf" "$BACKUP/hyprland.conf.old"

chmod +x "$CFG"/hypr/scripts/* "$CFG"/waybar/scripts/*
cp -a "$REPO/home/.zshrc" "$HOME/.zshrc"
ok "configs in place"

# ── Wallpapers ──────────────────────────────────────────────
step "Wallpapers"
source "$CFG/hyprisland/settings.env" 2>/dev/null || true
WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Pictures/Wallpapers}"
mkdir -p "$WALLPAPER_DIR" "$HOME/Pictures/Screenshots" "$HOME/Videos/Recordings"
cp -n "$REPO"/wallpapers/*.jpg "$WALLPAPER_DIR/" 2>/dev/null
# One folder per theme, pre-filled with matching wallpapers (add your own to any of them)
mkdir -p "$WALLPAPER_DIR/themes"
for t in "$CFG"/hyprisland/themes/*.json; do
    id="$(basename "$t" .json)"
    mkdir -p "$WALLPAPER_DIR/themes/$id"
    cp -n "$REPO/wallpapers/themes/$id/"* "$WALLPAPER_DIR/themes/$id/" 2>/dev/null
done
ok "$(find "$WALLPAPER_DIR" -maxdepth 3 -type f | wc -l) wallpapers in ${WALLPAPER_DIR/#$HOME/~}"
ok "$(ls "$CFG"/hyprisland/themes/*.json | wc -l) themes + Auto · theme wallpapers live in ${WALLPAPER_DIR/#$HOME/~}/themes/<theme>/"

# ── First theme + fonts ─────────────────────────────────────
step "Generating fonts + colors"
mkdir -p "$CACHE"
echo 0 > "$CACHE/recording"
fc-cache -f >/dev/null 2>&1
"$CFG/hypr/scripts/apply-fonts.sh" && ok "fonts applied"
python3 "$CFG/hypr/scripts/render-theme.py" --fallback dark "" >/dev/null && ok "fallback palette written"
first_wall="$(cat "$CACHE/wallpaper" 2>/dev/null)"
[[ -f "$first_wall" ]] || first_wall="$(find "$WALLPAPER_DIR" -maxdepth 2 -type f \( -iname '*.jpg' -o -iname '*.png' -o -iname '*.webp' \) | sort | head -n1)"
if [[ -f "$first_wall" ]]; then
    echo "$first_wall" > "$CACHE/wallpaper"
    ln -sf "$first_wall" "$CACHE/current-wall"
    "$CFG/hypr/scripts/theme.sh" apply "$first_wall" && ok "theme generated from $(basename "$first_wall")"
fi

# ── Shell ───────────────────────────────────────────────────
step "Shell"
if [[ "$(getent passwd "$USER" | cut -d: -f7)" != */zsh ]] && command -v zsh >/dev/null; then
    if ask "Make zsh your default shell?" y; then
        chsh -s "$(command -v zsh)" && ok "zsh is now your shell (takes effect next login)"
    fi
else
    ok "zsh already default"
fi

# ── Services ────────────────────────────────────────────────
step "Services"
sudo systemctl enable --now NetworkManager >/dev/null 2>&1 && ok "NetworkManager"
# battery / power profiles in the bar and island (conflicts with tlp; skip if tlp is used)
if pacman -Qq power-profiles-daemon >/dev/null 2>&1 && ! systemctl is-enabled --quiet tlp 2>/dev/null; then
    sudo systemctl enable --now power-profiles-daemon >/dev/null 2>&1 && ok "power-profiles-daemon"
fi
if (( ! UPDATE )); then
    if ask "Enable Bluetooth?" y; then sudo systemctl enable --now bluetooth >/dev/null 2>&1 && ok "bluetooth"; fi
fi
xdg-user-dirs-update >/dev/null 2>&1 || true
systemctl --user daemon-reload 2>/dev/null
systemctl --user enable hyprisland-session-mark.service >/dev/null 2>&1 && ok "session restore helper"
systemctl --user enable --now hyprisland-updates.timer >/dev/null 2>&1 && ok "update checker (every 3 hours)"

# ── GTK defaults ────────────────────────────────────────────
gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' 2>/dev/null
gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Ice' 2>/dev/null
gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null
gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark' 2>/dev/null

# ── Login screen ────────────────────────────────────────────
if (( ! UPDATE )) && ask "Install the matching SDDM login screen?" y; then
    step "SDDM theme"
    sudo mkdir -p /usr/share/sddm/themes/hyprisland /etc/sddm.conf.d
    sudo cp -a "$REPO/system/sddm/hyprisland/." /usr/share/sddm/themes/hyprisland/
    sudo install -m 755 "$REPO/system/bin/hyprisland-sddm-sync" /usr/local/bin/hyprisland-sddm-sync
    printf '[Theme]\nCurrent=hyprisland\n' | sudo tee /etc/sddm.conf.d/10-hyprisland.conf >/dev/null
    UI_FONT="Inter"; source "$CFG/hyprisland/settings.env" 2>/dev/null || true
    [[ -f "$CACHE/current-wall.png" ]] && sudo /usr/local/bin/hyprisland-sddm-sync "$CACHE/current-wall.png" "$CACHE/sddm-colors.conf" "$UI_FONT" "${LOCK_FONT:-Nunito}" "${LOCK_CLOCK_WEIGHT:-900}" 0 "$(fc-match -f '%{file}' "${LOCK_FONT:-Nunito}")" "$(fc-match -f '%{file}' "$UI_FONT")"
    ok "theme installed"
    if ask "Let the login screen follow your wallpaper automatically? (adds a sudo rule for ONE script)" y; then
        echo "$USER ALL=(root) NOPASSWD: /usr/local/bin/hyprisland-sddm-sync" | sudo tee /etc/sudoers.d/hyprisland-sddm >/dev/null
        sudo chmod 440 /etc/sudoers.d/hyprisland-sddm
        sudo visudo -cf /etc/sudoers.d/hyprisland-sddm >/dev/null || { sudo rm -f /etc/sudoers.d/hyprisland-sddm; warn "sudoers rule invalid, removed"; }
        ok "login screen will update with your wallpaper"
    fi
    current_dm="$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null | xargs -r basename)"
    if [[ "$current_dm" != *sddm* ]] && ask "Use SDDM as your login manager now?" y; then
        sudo systemctl disable display-manager.service >/dev/null 2>&1
        sudo systemctl enable sddm.service >/dev/null 2>&1 && ok "SDDM enabled (active after reboot)"
    fi
fi

# ── System snapshots + quiet boot (optional, first install only) ──
if (( ! UPDATE )); then
    step "Safety net"
    if [[ "$(findmnt -no FSTYPE / 2>/dev/null)" == btrfs ]]; then
        if ask "Take automatic system snapshots before every update (undo a bad update from the boot menu)?" y; then
            bash "$CFG/hypr/scripts/snapshots.sh" setup -y && ok "snapshots on (snapshots.sh status)" || warn "snapshot setup didn't finish: run ~/.config/hypr/scripts/snapshots.sh setup"
        fi
    else
        ok "your disk is $(findmnt -no FSTYPE / 2>/dev/null || echo "not btrfs"): snapshots need btrfs. Save a recovery kit any time with: snapshots.sh backup"
    fi
    if ask "Smooth, quiet boot (logo + spinner instead of scrolling text)?" y; then
        bash "$CFG/hypr/scripts/boot.sh" enable -y && ok "quiet boot on (undo: boot.sh disable)" || warn "boot splash not set up: run ~/.config/hypr/scripts/boot.sh enable"
    fi
fi

# ── Phone link: let KDE Connect through the firewall (only if one is running) ──
if command -v kdeconnect-cli >/dev/null; then
    if command -v ufw >/dev/null && sudo -n true 2>/dev/null && sudo ufw status 2>/dev/null | grep -q "Status: active"; then
        sudo ufw allow 1714:1764/udp >/dev/null && sudo ufw allow 1714:1764/tcp >/dev/null && ok "firewall: KDE Connect ports open"
    elif command -v firewall-cmd >/dev/null && systemctl is-active --quiet firewalld; then
        sudo firewall-cmd --permanent --add-service=kdeconnect >/dev/null 2>&1 && sudo firewall-cmd --reload >/dev/null 2>&1 && ok "firewall: KDE Connect allowed"
    fi
fi

# icon folders + cursor follow the theme
"$CFG/hypr/scripts/icons.sh" apply >/dev/null 2>&1 && ok "icons and cursor follow your theme"

# ── Live reload if we are inside Hyprland ───────────────────
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    step "Reloading your running desktop"
    hyprctl reload >/dev/null 2>&1
    "$CFG/hypr/scripts/restart-ui.sh" >/dev/null 2>&1
    [[ -f "$first_wall" ]] && "$CFG/hypr/scripts/wallpaper.sh" set "$first_wall" >/dev/null 2>&1 &
    ok "reloaded"
fi

# ── Final check ─────────────────────────────────────────────
step "Checking everything (doctor)"
if (( ${#FAILED_PKGS[@]} )); then
    warn "These packages could not be installed: ${B}${FAILED_PKGS[*]}${R}"
fi
doc_out=$("$CFG/hypr/scripts/doctor.sh" 2>&1); doc_rc=$?
printf '%s\n' "$doc_out" | grep -E '✗|!' || true
if (( doc_rc == 0 )); then ok "all dependencies present"
else warn "something is still missing (listed above). Run ${B}~/.config/hypr/scripts/doctor.sh --fix${R} to install it."; fi

cat <<EOF

${GR}${B}  ✓ hyprisland is installed.${R}

  ${B}Next:${R}
   • Log out and pick ${B}Hyprland${R} at the login screen (or reboot).
   • ${B}PC:${R} run ${B}hyprctl monitors${R} and put your two monitor names in
     ${B}~/.config/hypr/host.lua${R} (MAIN / SIDE), then ${B}hyprctl reload${R}.
   • Press ${B}Super + /${R} for every shortcut. Start with:
       Super+Space search · Super+Tab overview · Alt+Tab switch windows
       Super+W wallpapers · Super+Ctrl+W themes · Super+Shift+F fonts
       Super+\` drop-down terminal · Super+Shift+X copy text from screen
   • Phone: install ${B}KDE Connect${R} on Android, then type ${B}>pair${R} in Super+Space.
   • Weather: open the island (Super+A) and type your city.

  Backup of your old configs: ${BACKUP/#$HOME/~}
  Something broken? ${B}~/.config/hypr/scripts/doctor.sh${R} checks everything (${B}--fix${R} installs what's missing)

EOF
