# Changelog

## 2.0.0 — 2026-12-05

### Search, overview and windows
- **Spotlight search** in the shell (`Super + Space`): apps ranked by how often you use them, offline calculator (`=`),
  files (`/`), clipboard history with image previews (`;`, Delete removes an entry), emoji (`:`), web (`?`, `SEARCH_ENGINE`),
  commands (`>`), picked colors (`#`), and `t 10m` timers. rofi stays as the fallback when the shell isn't running.
- **Overview** (`Super + Tab`): all workspaces with their windows; click to go, drag to move, middle-click to close,
  type to search. Only the current workspace is live (`LIVE_PREVIEWS=0` for stills only).
- **Alt + Tab** with previews, most recently used first; `Q` closes the selected window.
- Drop-down **terminal** (`` Super + ` ``) and **notes** (`Super + O`) scratchpads.
- Next / previous workspace moved to `Super + ]` / `Super + [`; `Super + Shift + Tab` goes back to the last one.

### Island
- **Phone link** (KDE Connect): phone notifications with the real app name, an incoming-call pill with mute,
  phone battery in the bar and the dashboard, send files / clipboard, ring.
- **Timers, stopwatch, Pomodoro** as live activities (hover for controls); they survive restarts and power cuts.
- **Downloads and file copies** with progress (browsers' partial files; `cpv` / `mvv` for real percentages).
- **Weather** (Open-Meteo, cached offline; type your city in the dashboard) and your **next events** (khal).
- Per-app **volume mixer** in the sound panel.

### Look and feel
- One **motion system** (Material 3 Expressive springs) for Hyprland and the shell; `MOTION_SPEED`, `REDUCED_MOTION`.
- Soft, original **UI sounds** (notifications, toggles, timers, screenshots, plug/unplug, volume); `SOUNDS=0` turns them off.
- **Light by day, dark by night** (`AUTO_DARK=1`) from your city's sunrise/sunset, computed offline; a manual switch
  holds until the next change. Optional wallpaper rotation (`WALL_ROTATE`).
- Folder icons follow your theme color and the cursor follows light/dark (`ICON_FOLDERS`, `CURSOR_FOLLOWS_MODE`).
- SDDM login screen redesigned to match the lock screen (same picture, glass clock, avatar, password pill).
- Quiet boot with a Plymouth splash (`boot.sh enable`, fully undoable with `boot.sh disable`).

### Safety
- Update notifier in the bar: repo + AUR updates every 3 hours, and Arch news that needs manual steps shown in
  orange *before* you update.
- **Snapshots** on btrfs: snapper + snap-pac before every update, bootable from GRUB / Limine (`snapshots.sh setup`);
  on ext4, `snapshots.sh backup` saves a recovery kit.

### Tools
- Copy text from the screen with **OCR** (English + Nepali), optionally translated (`Super + Shift + X`, `Super + Alt + X`).
- Color picker keeps a history of 24 colors (`Super + Shift + C`).

### Tests
- `tests/features.sh`: end-to-end tests for every new script with stubbed system tools; more unit tests (search,
  timers, sun times, overview layout, weather codes, phone notifications); `tests/motion.py`.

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
