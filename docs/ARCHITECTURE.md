# How hyprisland fits together

```
                 ┌──────────────────────────── Hyprland (Lua config) ───────────────────────────┐
  keys ───────▶  │ binds.lua ──▶ scripts/*.sh ──▶ qs ipc ──▶ Quickshell shell (bar, island, chooser) │
                 └──────────────────────────────────────────────────────────────────────────────┘
                                        │
                                        ▼
  wallpaper.sh set ──▶ awww (paint) ──▶ theme.sh apply ──┬──▶ matugen (Auto: Material You from the image)
                                                         └──▶ render-theme.py (fixed themes, contrast-checked)
                                                                   │  same templates either way
                                                                   ▼
            colors.lua (Hyprland) · colors.json (shell) · kitty · Ghostty · rofi · GTK/Qt · hyprlock
            SDDM · starship · fzf · btop · cava  ──▶  every app reloads live
```

## Pieces

| Part | Where | What it does |
|---|---|---|
| Hyprland config | `config/hypr/hyprland.lua`, `modules/*.lua`, `hosts/*.lua` | Lua config (Hyprland ≥ 0.55). Each module loads inside `pcall`, so one mistake shows a notification instead of breaking the session. `host.lua` holds the per-machine monitors and GPU settings. |
| Scripts | `config/hypr/scripts/` | Wallpapers, themes, fonts, screenshots, recording, game mode, session restore. `common.sh` holds the shared helpers and settings. |
| Theme engine | `scripts/theme.sh`, `render-theme.py` | A theme is a small JSON palette (`config/hyprisland/themes/`). `render-theme.py` maps it onto ~58 Material roles, pushes any role that fails WCAG AA contrast until it passes, and renders the same templates matugen uses. So fixed themes and Auto go through one pipeline. |
| Shell | `config/quickshell/island/` | Quickshell (QML). `services/` are singletons (theme, audio, network, Bluetooth, notifications, media, power). `bar/`, `island/`, `popouts/` and `roller/` (the sliding chooser) are the visible parts. `shell.qml` exposes an IPC target `island` that the scripts call. |
| Lock screen | `scripts/lock.sh`, `scripts/render-lock.py`, `hyprlock.conf` | Every lock goes through `lock.sh` (Super+L, hypridle, before sleep). It scales each screen's wallpaper (or the lock wallpaper) to that screen once and caches it, finds the avatar, and has `render-lock.py` write a hyprlock config sized for each monitor. `hyprlock.conf` is only a fallback. `tests/lockscreen.py` checks the output against the option list taken from the hyprlock source. |
| Fonts | `config/hyprisland/font-catalog.json`, `scripts/fonts.sh`, `apply-fonts.sh` | The catalog lists each font's family, kind (sans, display, mono) and source (a Google Fonts folder, installed per-user with a sparse clone, or an Arch package). `fonts.sh set <slot> <font>` installs if needed, saves `UI_FONT` / `MONO_FONT` / `LOCK_FONT`, and `apply-fonts.sh` pushes them to rofi, kitty, Ghostty, GTK, Qt, the island and hyprlock. |
| Templates | `config/matugen/` | One template per app; output paths are in `config.toml`. |
| Installer | `install.sh`, `packages/*.txt`, `scripts/doctor.sh` | Installs every package for the chosen host (repos + AUR), backs up existing configs, copies everything, keeps per-machine files on `--update`, then runs the doctor, which checks programs, Qt modules, fonts and services and can install anything missing. |

## Shell IPC

```bash
qs -c island ipc call island <function> [args]
```

`toggleCenter`, `openCenter`, `closeCenter`, `notifications`, `system`, `toggleDnd`, `clearAll`, `wallpapers`, `themes`, `fonts`,
`closeWallpapers`, `popout <name>`, `brightness <0-100>`, `mic <bool>`, `setRecording <bool>`, `setGamemode <bool>`, `ping`, `status`.

## Notifications

App notifications go to the island (banner, then the list). Notifications sent by hyprisland's own scripts
(`notify-send -a hyprisland`) become short toasts in the island instead. They carry two hints:
`x-hyprisland-icon` (a Material icon name or a freedesktop icon name) and `x-hyprisland-tone` (`normal`, `ok`, `error`).

## Tests

`tests/run.sh` runs everything that works without a live Hyprland session:

- `bash -n` on every script and `luac -p` on the Lua config (a small fallback checker is used when `luac` is missing)
- a QML linter (`tests/qml/qmllint.js`) that checks every type, property, signal handler and singleton member against
  an API database extracted from the Quickshell source, for 0.3.0, 0.3.1 and master. It also catches Qt 6.12 pitfalls
  such as properties named `on<Capital>` and ids that shadow `Item` properties.
- unit tests for the JavaScript logic inside the QML files (`tests/unit.js`)
- a check that every icon code point exists in Symbols Nerd Font (`tests/glyphs.py`)
- an end-to-end run of the theme and wallpaper scripts in a throw-away `$HOME` with fake `awww`, `hyprctl` and `qs`
  pretending to be a two-monitor PC (`tests/e2e.sh`)

CI runs the same suite plus ShellCheck on every push.
