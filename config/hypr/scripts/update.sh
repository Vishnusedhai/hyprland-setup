#!/usr/bin/env bash
# System update (bar button / `update` alias)
echo -e "\e[1;34m:: Updating system\e[0m"
if command -v yay >/dev/null; then yay -Syu
elif command -v paru >/dev/null; then paru -Syu
else sudo pacman -Syu; fi
command -v flatpak >/dev/null && { echo -e "\n\e[1;34m:: Flatpak\e[0m"; flatpak update -y; }
pkill -RTMIN+11 -x waybar 2>/dev/null
echo -e "\n\e[1;32m✓ Done.\e[0m Press Enter to close."
read -r
