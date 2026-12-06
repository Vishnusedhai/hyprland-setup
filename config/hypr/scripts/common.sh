#!/usr/bin/env bash
# Shared helpers for hyprisland scripts. Source me.

CACHE="$HOME/.cache/hyprisland"
SCRIPTS="$HOME/.config/hypr/scripts"
SETTINGS="$HOME/.config/hyprisland/settings.env"
mkdir -p "$CACHE"

# Defaults, then user settings
UI_FONT="Google Sans Flex"; MONO_FONT="JetBrainsMono Nerd Font"; LOCK_FONT="Nunito"; UI_SIZE=11; MONO_SIZE=12
LOCK_WALLPAPER=""; CLOCK_24H=1; LOCK_CLOCK_STYLE="glass"; LOCK_CLOCK_WEIGHT=900
WALLPAPER_DIR="$HOME/Pictures/Wallpapers"
TRANSITION="grow"; TRANSITION_FPS=60; TRANSITION_DURATION=1.4
THEME_MODE="dark"; SCHEME="scheme-tonal-spot"; THEME="auto"
SEARCH_ENGINE="duckduckgo"; SOUNDS=1; SOUND_VOLUME=0.6; MOTION_SPEED=1.0; REDUCED_MOTION=0; LIVE_PREVIEWS=1
WEATHER_CITY=""; WEATHER_UNITS="metric"; AUTO_DARK=0; LIGHT_AT="07:00"; DARK_AT="19:00"; WALL_ROTATE=0
ICON_FOLDERS="auto"; CURSOR_FOLLOWS_MODE=1; POMODORO_MIN=25; POMODORO_BREAK=5; OCR_LANGS=""; TRANSLATE_TO="en"
# shellcheck disable=SC1090
[[ -r "$SETTINGS" ]] && source "$SETTINGS"

# Notification → a small toast pill in the island (crisp Material icon, no history clutter).
# notify "Title" "Body" [icon] [tone]
#   icon: freedesktop name (dialog-error, input-gaming ...) or an island icon key (wallpaper, palette ...)
#   tone: normal | ok | error   (dialog-error implies error)
notify() {
    local title="$1" body="$2" icon="${3:-dialog-information}" tone="${4:-normal}"
    [[ $icon == dialog-error ]] && tone=error
    notify-send -a "hyprisland" -i "$icon" -t 2600 -e \
        -h "string:x-hyprisland-icon:$icon" -h "string:x-hyprisland-tone:$tone" \
        -h "string:x-canonical-private-synchronous:hyprisland" \
        "$title" "$body" 2>/dev/null
    return 0
}

# Talk to the island
island() { qs -c island ipc call island "$@" >/dev/null 2>&1; }

# Call the shell; if it isn't running, start it and try again (up to ~4 s).
# If it still won't start, tell the user why (first error from ~/.cache/hyprisland/shell.log).
shell_call() {
    qs -c island ipc call island "$@" >/dev/null 2>&1 && return 0
    [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] || return 1
    pgrep -f "qs -c island" >/dev/null || "$SCRIPTS/restart-ui.sh"
    local i
    for i in $(seq 1 20); do
        sleep 0.2
        qs -c island ipc call island "$@" >/dev/null 2>&1 && return 0
    done
    local why
    why=$(grep -m1 -iE "error|cannot|failed|is not a type|not installed" "$CACHE/shell.log" 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g' | cut -c1-200)
    notify "The bar didn't start" "${why:-Unknown reason.} Run: qs -c island (in a terminal) to see the full error." dialog-error
    return 1
}

# Update one KEY="value" line in settings.env
set_setting() {
    local key="$1" value="$2"
    mkdir -p "$(dirname "$SETTINGS")"
    touch "$SETTINGS"
    if grep -q "^${key}=" "$SETTINGS"; then
        sed -i "s|^${key}=.*|${key}=\"${value//|/\\|}\"|" "$SETTINGS"
    else
        printf '%s="%s"\n' "$key" "$value" >> "$SETTINGS"
    fi
}

# Wallpaper daemon binary (awww, the successor of swww; swww as fallback)
WW="$(command -v awww || command -v swww || true)"

# ImageMagick 7 (magick) or 6 (convert)
MAGICK="$(command -v magick || command -v convert || true)"

THEMES_DIR="$HOME/.config/hyprisland/themes"
# Wallpapers that belong to a theme live in $WALLPAPER_DIR/themes/<theme-id>/
theme_wall_dir() { printf '%s/themes/%s' "$WALLPAPER_DIR" "$1"; }

list_images() { # list_images <dir> [maxdepth]
    find -L "$1" -maxdepth "${2:-1}" -type f \
        \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \) 2>/dev/null | sort
}

# Wallpapers for the active theme (its own folder), or every wallpaper in Auto mode
current_walls() {
    if [[ "$THEME" != auto ]] && [[ -n "$(list_images "$(theme_wall_dir "$THEME")")" ]]; then
        list_images "$(theme_wall_dir "$THEME")"
    else
        list_images "$WALLPAPER_DIR" 3
    fi
}

# Name of the "main" monitor (the one whose wallpaper drives Auto colors)
main_output() { hyprctl monitors -j 2>/dev/null | jq -r 'sort_by(.id) | .[0].name // empty'; }
