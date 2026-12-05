<p align="center">
  <img src="docs/assets/banner.png" alt="hyprisland" width="100%">
</p>

<p align="center">
  <a href="https://github.com/Vishnusedhai/hyprland-setup/actions/workflows/ci.yml"><img src="https://github.com/Vishnusedhai/hyprland-setup/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/Arch_Linux-1793D1?logo=archlinux&logoColor=white" alt="Arch Linux">
  <img src="https://img.shields.io/badge/Hyprland-0.55%2B-58E1FF" alt="Hyprland 0.55+">
  <img src="https://img.shields.io/badge/Quickshell-0.3-8a7cf8" alt="Quickshell 0.3">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="MIT"></a>
</p>

# hyprisland

An Arch Linux + Hyprland desktop built around a **dynamic island**, with a frosted-glass look and a whole desktop
that recolors itself from your wallpaper or from one of 12 hand-tuned themes. Everything (bar, island, panels,
chooser) is written from scratch in [Quickshell](https://quickshell.org).

## Highlights

- **Dynamic island** (Quickshell): a frosted-glass pill in the middle of the bar, tinted with your theme colors (only the background is see-through, the text stays solid). It shows live activities: music (cover + equalizer), a recording timer, and volume/brightness/mic/charging/workspace changes. Notifications drop out of it as banners with crisp app icons (pictures and screenshots fill the tile with a small app badge). hyprisland's own messages (wallpaper, theme, fonts, game mode ...) show as short **toasts** with a Material icon, and they don't fill up your notification list. Hovering while music plays shows a mini player. **Click it** to expand into a dashboard with three tabs:
  - **Home**: clock, the full music player with a wavy progress bar, 8 quick toggles (Wi-Fi, Bluetooth, Focus, Night Light, Caffeine, Game mode, Dark theme, Record), volume and brightness sliders, and a **keyboard light** slider on laptops with a backlit keyboard (click its icon to switch it off/on).
  - **Notifications**: the full list, swipe to dismiss, actions, clear all.
  - **System**: CPU / RAM / temperature / disk rings, uptime and a calendar.
- **Glass look**: windows are slightly see-through over a frosted blur, and the bar, the island, panels and the chooser are frosted glass too. Browsers, video players, games and creative apps stay solid. Terminals keep their own transparent background so text stays sharp.
- **Bar** (built in Quickshell): a floating glass pill with launcher and chooser buttons (palette: left click wallpapers, right click themes), workspace dots (the active one stretches into a pill), system tray, notification bell, **Wi-Fi**, **Bluetooth**, **volume**, **brightness** and **battery** (laptop), control center and power. Click Wi-Fi, Bluetooth, volume, battery or power to open a drop-down panel: pick and join Wi-Fi networks (with password), connect Bluetooth devices, change output device and mic, power profiles, and lock/sleep/restart.
- **Sliding chooser** (`Super + W` wallpapers, `Super + Ctrl + W` themes, `Tab` switches): Omarchy-style. A row of slanted slices floats over your blurred desktop, the selected one opens into a big preview, and the rest slide past as you browse with the arrows or the mouse wheel. Themes: 12 hand-tuned ones (Catppuccin Mocha & Latte, Tokyo Night, Gruvbox, Nord, Rosé Pine & Dawn, Dracula, Everforest, Kanagawa, One Dark, Monochrome) plus **Auto**, which builds a Material You palette from your wallpaper. Every theme has its own wallpaper folder (two matching wallpapers are included for each), and each theme remembers which wallpaper you last used with it. On the PC you can set a different wallpaper per monitor.
- **Live theming**: Hyprland borders, the bar, the island, rofi, kitty, Ghostty, the lock screen, the SDDM login, GTK and Qt apps, starship, fzf, btop and cava all follow the wallpaper. Light and dark modes are supported.
- **Apple-style lock screen**: your wallpaper sharp and full-screen, the date and a big **glass clock** at the top (rounded Nunito Black digits with a white-to-accent gradient and a soft glow, tinted by your wallpaper's colors), now playing under the clock, and your picture, name and a frosted password pill at the bottom. Sleep / Restart / Shut Down are one click away. It is generated for each screen at lock time, so the 1440p and 768p monitors both get a properly sized clock. Use your desktop wallpaper or pick a separate one (`L` in the wallpaper chooser).
- **48 popular fonts, one chooser**: the Fonts tab of the sliding chooser (`Super + Shift + F`) shows each font as a live specimen. Pick separate fonts for the **interface** (Inter, Inter Display, Google Sans, Geist, Manrope, Plus Jakarta Sans, Poppins, Outfit, Figtree…), the **terminal** (JetBrains Mono, Fira Code, Cascadia Code, Geist Mono, Commit Mono, Iosevka, Victor Mono… all Nerd Fonts with icons) and the **lock-screen clock** (plus display fonts like Bricolage Grotesque, Unbounded and Bebas Neue). Fonts you don't have yet download when you pick them.
- **zsh**: starship prompt in wallpaper colors, autosuggestions, syntax highlighting, fzf-tab, zoxide, eza and bat. fastfetch shows **your wallpaper** as its logo.
- **Spotlight search** (`Super + Space`): one glass box for apps (learns what you open most), a calculator (`=`, offline, units and percentages), files (`/`), clipboard history with **image previews** (`;`), emoji (`:`), web search (`?`), commands (`>`: lock, timers, OCR, phone, updates …) and your picked colors (`#`). Type `t 10m` to start a timer.
- **Overview + Alt-Tab** (`Super + Tab`, `Alt + Tab`): every workspace of the monitor with its windows, live for the current workspace and still snapshots for the rest (easy on integrated GPUs). Click to go, drag a window onto another workspace to move it, middle-click to close, start typing to search. Alt-Tab shows previews in most-recently-used order.
- **Phone link** (KDE Connect): Android notifications appear in the island with the real app name, incoming **calls** get their own island pill with mute, your phone's **battery** sits in the bar, and you can send files or the clipboard, or ring the phone, from search.
- **More live activities**: timers, a stopwatch and **Pomodoro** (they survive a shell restart and power cuts), browser **downloads** and file copies with progress (`cpv` / `mvv` in the terminal), plus weather and your next calendar events on the dashboard.
- **Polish**: one Material 3 Expressive **motion system** shared by Hyprland and the shell (`MOTION_SPEED`, `REDUCED_MOTION`), soft original **UI sounds** (off with `SOUNDS=0`), a per-app **volume mixer**, folder icons and the cursor that follow your theme, automatic **light by day / dark by night** from your city's sunrise and sunset, optional wallpaper rotation, a **login screen that matches the lock screen**, and a quiet boot splash.
- **Safety net**: an update notifier in the bar that warns you about Arch news needing manual steps *before* you update, and (on btrfs) **automatic snapshots** before every update that you can boot from the boot menu.
- **Tools**: drop-down terminal (`` Super + ` ``) and notes (`Super + O`), copy text from the screen with **OCR** (English + Nepali) and optional translation (`Super + Shift + X`), a color picker with history (`Super + C` / `Super + Shift + C`).
- **Extras**: hyprlock and hypridle, the SDDM theme, clipboard history, emoji picker, color picker, screenshots with freeze and annotate, a hardware screen recorder (iGPU), game mode, night light, a keybind cheatsheet, a power menu, and **session restore after a power cut or crash**.

<p align="center">
  <img src="docs/assets/lockscreen.png" alt="Lock screen" width="90%">
  <br><sub>The lock screen (a preview drawn from the same layout; the real one is rendered by hyprlock).</sub>
</p>

<p align="center">
  <img src="docs/assets/themes.png" alt="The 12 themes with their wallpapers and palettes" width="90%">
  <br><sub>The 12 built-in themes, each with its own wallpapers and palette. Auto builds a palette from any wallpaper.</sub>
</p>

## Hardware

Works on any Arch machine with Hyprland. Two host profiles are included and the installer picks one:

| Host | Tuned for | Screens |
|---|---|---|
| `pc` | AMD CPU, integrated graphics | 2560×1440 main + small side monitor (per-monitor wallpapers, workspaces split across screens) |
| `laptop` | Intel CPU, integrated graphics | 1920×1080 built-in (touchpad gestures, battery, backlight) |

Blur and effects are tuned for integrated graphics. Requires **Hyprland 0.55 or newer** (Lua config).

---

## Install

```bash
# On a working Arch install (a TTY is fine; a GUI is not required)
git clone https://github.com/Vishnusedhai/hyprland-setup.git
cd hyprland-setup
./install.sh
```

The installer:
1. Asks whether this is the **PC** or the **laptop** (it guesses from the battery).
2. Installs **every dependency** (~95 packages from [`packages/`](packages)) from the official repos and the AUR. It installs `yay` if needed, plus AMD or Intel video drivers, and turns on NetworkManager, power profiles and (if you want) Bluetooth.
3. Backs up your current configs to `~/.config/hyprisland-backup-<date>/`.
4. Copies the configs, the 8 bundled wallpapers, and `.zshrc`.
5. Generates fonts and colors, and offers to make zsh your shell and to install the SDDM login theme.
6. Runs the **doctor** to confirm nothing is missing.

Then **reboot** and choose **Hyprland** at the login screen.

**Update an existing install:** `git pull && bash install.sh --update`. This also installs any packages added since your last install.

**Options:** `--host pc|laptop`, `--no-packages`, `--update` (installs missing packages, re-copies configs, keeps your `host.lua`, `user.lua` and settings), `-y` (accept the defaults).

### Doctor

```bash
~/.config/hypr/scripts/doctor.sh          # checks programs, Qt modules, fonts, services, config errors, rofi theme
~/.config/hypr/scripts/doctor.sh --fix    # installs whatever is missing
```

### PC: set your monitor names (1 minute)
```bash
hyprctl monitors          # note the names, e.g. DP-1 and HDMI-A-1
nano ~/.config/hypr/host.lua
```
Set `MAIN` (1440p) and `SIDE` (small screen), then run `hyprctl reload`. If the small screen is on your **left**, change `auto-right` to `auto-left`. Workspaces 1–6 open on the big screen and 7–10 on the small one.

---

## Keys (the important ones)

`Super + /` opens a searchable list of **every** shortcut. The full list is in [docs/KEYBINDS.md](docs/KEYBINDS.md).

| Keys | Action |
|---|---|
| `Super + Space` | **Search**: apps · `=` math · `/` files · `;` clipboard · `:` emoji · `>` commands · `#` colors · `?` web |
| `Super + Tab` / `Alt + Tab` | **Overview** / switch windows |
| `` Super + ` `` / `Super + O` | Drop-down terminal / notes |
| `Super + Shift + X` | Copy text from the screen (OCR; `Super + Alt + X` also translates) |
| `Super + Alt + T` / `Super + Ctrl + T` | Timer / Pomodoro |
| `Super + Return` / `Super + Shift + Return` | kitty / Ghostty |
| `Super + Q` | Close window |
| `Super + W` | **Wallpaper chooser** (←→ or wheel browse, Enter apply, Space try, Tab themes, R random, A this theme/all, S screen) |
| `Super + Ctrl + W` | **Theme chooser** (same keys) |
| `Super + Shift + W` / `Super + Alt + W` | Random / next wallpaper |
| `Super + Shift + T` | Light ↔ dark theme |
| `Super + Shift + F` | **Font chooser** (`1` interface, `2` terminal, `3` lock screen; ←→ browse, Enter apply) |
| `Super + A` | Island control center |
| `Super + N` | Island notifications (`Shift` = do not disturb) |
| `Super + I` | Island system monitor + calendar |
| `Super + V` / `Super + .` | Clipboard history / emoji |
| `Print` / `Super + Shift + A` | Screenshot area / screenshot + annotate |
| `Super + Shift + R` / `Super + Alt + R` | Record region / screen (press again to stop) |
| `Super + G` | Game mode |
| `Super + Alt + N` | Night light |
| `Super + L` / `Super + Esc` | Lock / power menu |
| `Super + T` / `F` / `M` | Float / fullscreen / maximize |
| `Super + 1…0`, `Super + Shift + 1…0` | Go to / move to workspace |
| `Super + S` | Scratchpad |
| `Super + [` / `Super + ]` / `Super + Shift + Tab` | Previous / next / last workspace |

**Island mouse controls:** click to open the dashboard, right-click to open notifications, middle-click to play/pause, scroll to change volume, and hover while music plays for the mini player. Click anywhere outside or press Esc to close.

**Bar mouse controls:** scroll on volume/brightness to change them, middle-click volume to mute, right-click Wi-Fi/Bluetooth/volume to open their full settings apps, and right-click the bell to toggle do not disturb.

---

## Customize

| What | Where |
|---|---|
| Fonts, theme, lock wallpaper, 12/24-hour clock, wallpaper folder, transition, light/dark, Auto color style | `~/.config/hyprisland/settings.env` |
| Themes | `~/.config/hyprisland/themes/*.json` |
| Your own Hyprland binds and options (never overwritten) | `~/.config/hypr/user.lua` |
| Monitors, GPU settings, gestures | `~/.config/hypr/host.lua` |
| Keybinds | `~/.config/hypr/modules/binds.lua` |
| Gaps, blur, animations, window see-through (`GLASS`) | `~/.config/hypr/modules/look.lua` |
| Apps that should stay solid (not see-through) | the `opaque` list in `~/.config/hypr/modules/rules.lua`, or `hl.window_rule({ match = { class = "^(myapp)$" }, opaque = true })` in `user.lua` |
| Bar, island, panels | `~/.config/quickshell/island/` (`bar/`, `island/`, `popouts/`, `services/Theme.qml` for sizes/colors) |
| What gets themed from the wallpaper | `~/.config/matugen/config.toml` + `templates/` |
| zsh extras (never overwritten) | `~/.zshrc.local` |

**More wallpapers:** drop images (jpg/png/webp/gif) into `~/Pictures/Wallpapers` (shown in Auto), or into a theme's folder `~/Pictures/Wallpapers/themes/<theme-id>/` (for example `themes/tokyo-night/`) so they appear when that theme is active. Thumbnails are made automatically.

**Themes:** pick one with `Super + Ctrl + W` (or `Tab` in the wallpaper chooser). Fixed themes keep their colors whatever the wallpaper, and Auto re-colors from the wallpaper. `Super + Shift + T` flips light/dark: in Auto it switches mode, and for themes with a twin it jumps to it (Mocha ↔ Latte, Rosé Pine ↔ Dawn). Every theme is checked so text always passes WCAG AA contrast.

**Fonts:** `Super + Shift + F` opens the Fonts tab. From a terminal: `fonts.sh set ui manrope`, `fonts.sh set mono geist-mono`, `fonts.sh set lock bricolage`, `fonts.sh size ui 12`. Any font you install yourself works too: `fonts.sh set ui "Font Family Name"`. The list lives in `~/.config/hyprisland/font-catalog.json`.

**Lock screen:** `Super + L`. In the wallpaper chooser, `L` puts the selected picture on the lock screen (`lock.sh wallpaper reset` goes back to the desktop wallpaper). Put a square photo at `~/.face` to replace the letter avatar. `CLOCK_24H=0` in `settings.env` gives a 12-hour clock. The clock font is the Lock screen font (`3` in the font chooser); `LOCK_CLOCK_WEIGHT` (600–900) sets how bold it is and `LOCK_CLOCK_STYLE="plain"` switches to a simple text clock. The layout is in `~/.config/hypr/scripts/render-lock.py`.

**Make your own theme:** copy any file in `~/.config/hyprisland/themes/`, change the colors (`base`, `surface0-2`, `text`, `accent` ...), save it as `my-theme.json`, and create `~/Pictures/Wallpapers/themes/my-theme/`. It shows up in the theme chooser.

**Color style:** set `SCHEME=` in `settings.env` to `scheme-vibrant`, `scheme-expressive`, `scheme-fidelity`, `scheme-content`, `scheme-rainbow`, `scheme-fruit-salad` or `scheme-monochrome`, then run `theme.sh reload`.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| Keyboard light slider missing / Fn keys do nothing | Run `doctor.sh`: it shows whether a keyboard light was found and which driver your laptop brand needs. `kbd-light.sh up` tests it from a terminal |
| Anything doesn't open or work | Run `~/.config/hypr/scripts/doctor.sh`. It lists what's missing; `--fix` installs it |
| App launcher (`Super + Space`) doesn't open | The island shows the reason as a toast. Full error: `~/.cache/hyprisland/rofi.log` |
| Anything in Hyprland | `hyprctl configerrors`. Every module is isolated, so one mistake shows a notification and the rest still loads |
| Bar or island missing / broken | Run `pkill qs; qs -c island` in a terminal. It prints the exact QML error. `Super + Shift + B` restarts the shell |
| Wi-Fi panel empty | It uses NetworkManager. Check `systemctl status NetworkManager` |
| Colors didn't change | `cat ~/.cache/hyprisland/theme.log`. If matugen is missing, a fallback palette is used |
| No sound in recordings / recorder fails | `cat ~/.cache/hyprisland/record.log`. It falls back to `wf-recorder` if `gpu-screen-recorder` is missing |
| Restore-session popup after a normal shutdown | Shut down from the power menu (`Super + Esc`), or check `systemctl --user status hyprisland-session-mark` |
| Too much / too little see-through | Change `GLASS = { active = 0.92, inactive = 0.84 }` in `look.lua` (1.0 = solid). Terminal glass: `background_opacity` in `kitty.conf`, `background-opacity` in Ghostty's `config` |
| Laggy on the integrated GPU | In `look.lua` set blur `passes = 2`, or press `Super + G` (game mode turns blur and see-through off) |
| Undo everything | Copy back your files from `~/.config/hyprisland-backup-<date>/` |

---

## Project structure

```
install.sh                 installer (pc / laptop hosts, --update keeps your per-machine files)
packages/                  package lists (common, amd, intel)
config/hypr/               hyprland.lua, modules/, hosts/, hyprlock, hypridle, scripts/
config/quickshell/island/  the shell: bar/, island/, popouts/, roller/ (chooser), launcher/ (search),
                           overview/ (overview + Alt-Tab), services/, components/
config/hyprisland/         settings.env, themes/*.json, motion.json (animation springs), sounds/ (UI sounds)
config/matugen/            color templates for every app
config/rofi, kitty, ghostty, fastfetch, btop, gtk, qt …
home/.zshrc                zsh
system/sddm/               login screen theme + sync helper
wallpapers/                8 starter wallpapers + themes/<id>/ (2 per theme), all original
docs/                      keybinds, architecture, calendar + phone setup, images
tests/                     test suite (see below)
tools/                     doc + banner generators
```

How the pieces talk to each other is explained in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

---

## Development

```bash
bash tests/run.sh            # everything (needs node, python3, jq, ImageMagick; luac optional)
bash tests/run.sh --quick    # skip the end-to-end script test
python3 tools/gen-keybinds.py   # regenerate docs/KEYBINDS.md after editing binds.lua
```

The suite runs without a Hyprland session: script and Lua syntax, a QML linter that checks the shell against the
Quickshell 0.3.0, 0.3.1 and master APIs, unit tests for the QML logic, an icon check against Symbols Nerd Font, an
end-to-end test of the theme and wallpaper scripts on a fake two-monitor PC, and end-to-end tests for weather, calendar,
phone, OCR, copy progress, icons, updates, the boot splash, snapshots and sounds with stubbed system tools. GitHub Actions runs it (plus ShellCheck)
on every push. Visual changes still need a look on a real Hyprland desktop, so please describe how you tested in PRs.

---

## Credits

- [Hyprland](https://hypr.land), [Quickshell](https://quickshell.org), [matugen](https://github.com/InioX/matugen) and [awww](https://codeberg.org/LGFae/awww) do the heavy lifting.
- The sliding chooser follows the design of the image picker in [Omarchy](https://github.com/basecamp/omarchy) (MIT).
- The bar and island took ideas from [Noctalia](https://github.com/noctalia-dev/noctalia-shell) and [Caelestia](https://github.com/caelestia-dots/shell).
- The emoji list in search comes from Noctalia's (MIT, see `launcher/EMOJI-CREDITS.md`); the overview layout follows ideas from [end-4's dots](https://github.com/end-4/dots-hyprland).
- Motion uses the Material 3 Expressive spring tokens. UI sounds are synthesized by `tools/make-sounds.py` (MIT, ours).
- Theme palettes come from their projects: Catppuccin, Tokyo Night, Gruvbox, Nord, Rosé Pine, Dracula, Everforest, Kanagawa and One Dark.
- Icons: Material Design Icons via [Nerd Fonts](https://www.nerdfonts.com). UI font: Google Sans Flex.

## License

[MIT](LICENSE). The bundled wallpapers were made for this project and are under the same license.
