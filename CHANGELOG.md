# Changelog

## 1.0.0 — 2026-12-04

First public release.

### Desktop
- Hyprland Lua config (0.55+) split into modules, with separate `pc` and `laptop` hosts.
- Glass look: slightly see-through windows over a frosted blur; browsers, video, games and creative apps stay solid.
- Game mode turns blur, shadows, animations, gaps and see-through off in one key.

### Shell (Quickshell)
- Floating glass bar: launcher, chooser, workspace dots, tray, Wi-Fi, Bluetooth, volume, brightness, battery,
  notifications, quick settings and power, each with its own drop-down panel.
- Dynamic island in the theme's colors: music, recording timer, volume / brightness / mic / charging / workspace
  activities, notification banners, toasts for system messages, a mini player on hover, and a dashboard with
  Home, Notifications and System tabs.
- Omarchy-style sliding chooser for wallpapers and themes, with per-monitor wallpapers.

### Theming
- 12 themes plus Auto (Material You from the wallpaper via matugen). Every theme is contrast-checked to WCAG AA.
- Two matching wallpapers per theme; each theme remembers its last wallpaper.
- Hyprland, the shell, kitty, Ghostty, rofi, GTK, Qt, hyprlock, SDDM, starship, fzf, btop and cava follow the theme live.

### Extras
- hyprlock + hypridle, SDDM theme, clipboard history, emoji picker, color picker, screenshots with annotate,
  hardware screen recording, night light, font switcher, keybind cheatsheet, power menu,
  session restore after a power cut or crash.
- zsh with starship, autosuggestions, syntax highlighting, fzf-tab, zoxide, eza and bat; fastfetch with your wallpaper as its logo.

### Project
- Test suite and CI: script syntax, Lua syntax, QML lint against three Quickshell versions, unit tests,
  icon check and an end-to-end test of the theme and wallpaper scripts.
