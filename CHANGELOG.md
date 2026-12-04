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

### Lock screen
- Apple-style hyprlock: sharp wallpaper, date and a big glass clock at the top (rounded Nunito Black digits with a white-to-accent
  gradient and soft glow, drawn by `lock-clock.py` and redrawn each minute), now playing, avatar, name and a frosted
  password pill at the bottom, clickable Sleep / Restart / Shut Down, battery status.
- Generated per monitor at lock time (`lock.sh` + `render-lock.py`) so every screen gets a properly sized clock.
- Separate lock wallpaper (`L` in the chooser), `~/.face` avatar or a letter avatar in the theme color, 12/24-hour clock.

### Keyboard light
- Laptop keyboard backlight in the island: a slider on the Home page (snaps to the keyboard's real levels,
  icon click toggles), an OSD when you use the Fn keys, and `XF86KbdBrightnessUp/Down/LightOnOff` binds.
- Turns off after 2 idle minutes and comes back when you touch the laptop. `kbd-light.sh` works with any
  `*::kbd_backlight` LED through brightnessctl; the doctor explains missing drivers.

### Fonts
- Catalog of 48 popular fonts: 23 interface, 6 display, 19 Nerd Font terminal fonts.
- Fonts tab in the sliding chooser with live specimens for three slots: interface, terminal and lock-screen clock.
  Missing fonts download when picked (Google Fonts per-user, Nerd Fonts through pacman).
- `fonts.sh list | install | set | size | reset` for scripts and the terminal.

### Extras
- hyprlock + hypridle, SDDM theme, clipboard history, emoji picker, color picker, screenshots with annotate,
  hardware screen recording, night light, font switcher, keybind cheatsheet, power menu,
  session restore after a power cut or crash.
- zsh with starship, autosuggestions, syntax highlighting, fzf-tab, zoxide, eza and bat; fastfetch with your wallpaper as its logo.

### Install
- One installer for everything: ~95 packages (repos + AUR), drivers, fonts, services. `--update` also installs
  anything added since the last install.
- `doctor.sh` checks programs, Qt modules, fonts, services, Hyprland config errors and the rofi theme; `--fix`
  installs what's missing. The installer runs it at the end.
- The app launcher reports its error as a toast and falls back to a plain rofi instead of failing silently.

### Project
- Test suite and CI: script syntax, Lua syntax, QML lint against three Quickshell versions, unit tests,
  icon check, package-list check and an end-to-end test of the theme and wallpaper scripts.
