#!/usr/bin/env bash
# wallpaper.sh                          open the Style panel (themes + wallpapers)
# wallpaper.sh set <file> [output|all]  set a wallpaper (one monitor, or all of them)
# wallpaper.sh next|prev|random [output]
# wallpaper.sh restore                  used at login
#
# In Auto theme the colors follow the main monitor's wallpaper. With a fixed theme the
# colors stay, and the wallpaper is remembered for that theme.
source "$(dirname "$0")/common.sh"

ensure_daemon() {
    [[ -z "$WW" ]] && { notify "Wallpaper" "awww is not installed" dialog-error; exit 1; }
    if ! "$WW" query >/dev/null 2>&1; then
        setsid -f "${WW}-daemon" >/dev/null 2>&1
        for _ in $(seq 1 50); do "$WW" query >/dev/null 2>&1 && break; sleep 0.1; done
    fi
}

paint() { # paint <file> [output]
    local args=(img "$1" --transition-type "$TRANSITION" --transition-fps "$TRANSITION_FPS" --transition-duration "$TRANSITION_DURATION")
    [[ -n "$2" ]] && args+=(-o "$2")
    "$WW" "${args[@]}" >/dev/null 2>&1
}

set_wall() { # set_wall <file> [output] [retheme yes|no]
    local wall="$1" out="${2:-}" retheme="${3:-yes}"
    [[ "$out" == all ]] && out=""
    [[ -f "$wall" ]] || { notify "Wallpaper" "File not found: $wall" dialog-error; exit 1; }
    wall="$(realpath "$wall")"
    ensure_daemon
    paint "$wall" "$out"

    local main; main="$(main_output)"
    if [[ -z "$out" ]]; then
        echo "$wall" > "$CACHE/wallpaper"
        rm -f "$CACHE"/wallpaper-*          # every screen shows the same image now
    else
        echo "$wall" > "$CACHE/wallpaper-$out"
        [[ "$out" == "$main" || -z "$main" ]] && echo "$wall" > "$CACHE/wallpaper"
    fi
    ln -sf "$(cat "$CACHE/wallpaper")" "$CACHE/current-wall"
    [[ "$THEME" != auto ]] && echo "$wall" > "$CACHE/theme-wall-$THEME"

    # Re-color only when the main monitor's wallpaper changed
    if [[ "$retheme" == yes && ( -z "$out" || "$out" == "$main" || -z "$main" ) ]]; then
        "$SCRIPTS/theme.sh" apply "$wall"
    fi
    "$SCRIPTS/lock.sh" prepare >/dev/null 2>&1 &          # get the lock screen picture ready
    local pretty="${wall##*/}"; pretty="${pretty%.*}"; pretty="${pretty//[-_]/ }"
    [[ -n "${QUIET:-}" ]] || notify "Wallpaper" "$pretty${out:+  ·  $out}" wallpaper
}

step() { # step <+1|-1|random> [output]
    mapfile -t walls < <(current_walls)
    (( ${#walls[@]} == 0 )) && { notify "Wallpaper" "No images in $WALLPAPER_DIR" dialog-warning; exit 1; }
    local cur idx=0 i
    cur="$(cat "$CACHE/wallpaper${2:+-$2}" 2>/dev/null || cat "$CACHE/wallpaper" 2>/dev/null)"
    if [[ "$1" == random ]]; then
        idx=$(( RANDOM % ${#walls[@]} ))
        (( ${#walls[@]} > 1 )) && while [[ "${walls[$idx]}" == "$cur" ]]; do idx=$(( RANDOM % ${#walls[@]} )); done
    else
        for i in "${!walls[@]}"; do [[ "${walls[$i]}" == "$cur" ]] && idx=$i && break; done
        idx=$(( (idx + $1 + ${#walls[@]}) % ${#walls[@]} ))
    fi
    set_wall "${walls[$idx]}" "${2:-}"
}

restore() {
    ensure_daemon
    local wall; wall="$(cat "$CACHE/wallpaper" 2>/dev/null)"
    [[ -f "$wall" ]] || wall="$(current_walls | head -n1)"
    [[ -f "$wall" ]] || exit 0
    paint "$wall"
    echo "$wall" > "$CACHE/wallpaper"
    ln -sf "$wall" "$CACHE/current-wall"
    # Per-monitor wallpapers
    local f out
    for f in "$CACHE"/wallpaper-*; do
        [[ -f "$f" ]] || continue
        out="${f##*/wallpaper-}"
        [[ -f "$(cat "$f")" ]] && paint "$(cat "$f")" "$out"
    done
    # Re-theme only if needed (fast login)
    if [[ ! -f "$CACHE/colors.json" || "$(cat "$CACHE/themed-wall" 2>/dev/null)" != "$wall" ]]; then
        "$SCRIPTS/theme.sh" apply "$wall"
    fi
}

case "${1:-}" in
    "")
        # Style panel in the shell; if it isn't running, the rofi grid instead
        qs -c island ipc call island wallpapers >/dev/null 2>&1 || exec "$SCRIPTS/wallpaper-picker.sh" ;;
    themes)
        qs -c island ipc call island themes >/dev/null 2>&1 || notify "Themes" "The shell isn't running. Press Super+Shift+B" dialog-warning ;;
    set)     set_wall "$2" "${3:-}" ;;
    next)    step 1 "${2:-}" ;;
    prev)    step -1 "${2:-}" ;;
    random)  step random "${2:-}" ;;
    restore) restore ;;
    *)
        if [[ -f "$1" ]]; then set_wall "$1" "${2:-}"; else
            echo "usage: wallpaper.sh [set <file> [output]|next|prev|random [output]|restore]"; exit 1; fi ;;
esac
