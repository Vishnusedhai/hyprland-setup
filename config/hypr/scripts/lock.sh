#!/usr/bin/env bash
# Apple-style lock screen.
#   lock.sh            lock now (Super+L, idle, lid, before sleep all end up here)
#   lock.sh prepare    pre-render the lock wallpapers (runs after every wallpaper change)
#   lock.sh wallpaper <file|reset>   use a different picture on the lock screen ("reset" = same as desktop)
source "$(dirname "$0")/common.sh"
LOCKDIR="$CACHE/lock"
mkdir -p "$LOCKDIR"

monitors_json() { hyprctl monitors -j 2>/dev/null || echo '[]'; }

# Source image for one output: lock wallpaper setting > that screen's wallpaper > main wallpaper
source_for() {
    local out=$1 f
    if [[ -n ${LOCK_WALLPAPER:-} ]]; then
        f=${LOCK_WALLPAPER/#\~/$HOME}
        [[ -f $f ]] && { echo "$f"; return; }
    fi
    for f in "$CACHE/wallpaper-$out" "$CACHE/wallpaper"; do
        [[ -r $f ]] && { cat "$f"; return; }
    done
}

# Scale/crop the source to the screen once; reused until the wallpaper or resolution changes
prepare_one() { # <output> <width> <height>
    local out=$1 w=$2 h=$3 src dst key
    src=$(source_for "$out"); [[ -f $src ]] || return 0
    dst="$LOCKDIR/$out.jpg"; key="$src|${w}x$h|$(stat -c %Y "$src" 2>/dev/null)"
    [[ -f $dst && "$(cat "$dst.key" 2>/dev/null)" == "$key" ]] && return 0
    "$MAGICK" "${src}[0]" -resize "${w}x${h}^" -gravity center -extent "${w}x${h}" -quality 92 "$dst.tmp.jpg" 2>/dev/null \
        && mv -f "$dst.tmp.jpg" "$dst" && echo "$key" > "$dst.key"
}

prepare() {
    local line
    while IFS=$'\t' read -r -a line; do
        prepare_one "${line[0]}" "${line[1]}" "${line[2]}" &
    done < <(monitors_json | jq -r '.[] | [.name, .width, .height] | @tsv')
    wait
}

# Round picture for the user: ~/.face, AccountsService, or a colored initial
avatar() {
    local f
    for f in "$HOME/.face" "$HOME/.face.icon" "/var/lib/AccountsService/icons/$USER"; do
        if [[ -r $f ]]; then
            local dst="$LOCKDIR/avatar.png" key; key="$f|$(stat -c %Y "$f")"
            if [[ ! -f $dst || "$(cat "$dst.key" 2>/dev/null)" != "$key" ]]; then
                "$MAGICK" "$f" -resize 256x256^ -gravity center -extent 256x256 "$dst" 2>/dev/null && echo "$key" > "$dst.key"
            fi
            [[ -f $dst ]] && { echo "$dst"; return; }
        fi
    done
    local primary initial dst="$LOCKDIR/avatar-initial.png"
    primary=$(jq -r '.primary // "#7aa2f7"' "$CACHE/colors.json" 2>/dev/null || echo "#7aa2f7")
    initial=$(full_name | cut -c1 | tr '[:lower:]' '[:upper:]')
    local key="$primary|$initial"
    if [[ ! -f $dst || "$(cat "$dst.key" 2>/dev/null)" != "$key" ]]; then
        "$MAGICK" -size 256x256 "xc:$primary" -fill white -font "$(fc-match -f '%{file}' "$UI_FONT:bold")" \
            -pointsize 118 -gravity center -annotate +0+4 "$initial" "$dst" 2>/dev/null && echo "$key" > "$dst.key"
    fi
    [[ -f $dst ]] && echo "$dst"
}

full_name() {
    local n; n=$(getent passwd "$USER" | cut -d: -f5 | cut -d, -f1)
    echo "${n:-$USER}"
}

lock() {
    pidof hyprlock >/dev/null && exit 0
    local mons="$LOCKDIR/monitors.json" conf="$LOCKDIR/hyprlock.conf" main args=()
    monitors_json > "$mons"
    prepare
    main=$(jq -r 'sort_by(.id) | .[0].name // ""' "$mons")
    while read -r out; do
        [[ -f $LOCKDIR/$out.jpg ]] && args+=(--wall "$out=$LOCKDIR/$out.jpg")
    done < <(jq -r '.[].name' "$mons")
    (( CLOCK_24H )) || args+=(--h12)

    # Clock style: "glass" (big bold gradient digits, drawn as a picture; needs python-pillow) or "plain" text
    local style=${LOCK_CLOCK_STYLE:-glass} tint
    [[ $style == glass ]] && ! python3 -c 'import PIL' 2>/dev/null && style=plain
    tint=$(jq -r '.primary // "#c6a0f6"' "$CACHE/colors.json" 2>/dev/null || echo "#c6a0f6")
    printf 'FAMILY=%q\nWEIGHT=%q\nTINT=%q\nH12=%q\n' "${LOCK_FONT:-Poppins}" "${LOCK_CLOCK_WEIGHT:-700}" "$tint" \
        "$(( CLOCK_24H ? 0 : 1 ))" > "$LOCKDIR/clock.env"

    local clocks
    if clocks=$(python3 "$SCRIPTS/render-lock.py" "$conf" --monitors "$mons" --main "$main" "${args[@]}" \
            --avatar "$(avatar)" --name "$(full_name)" --font "${LOCK_FONT:-Poppins}" --ui-font "$UI_FONT" \
            --colors "$CACHE/colors.json" --scripts "$SCRIPTS" --lockdir "$LOCKDIR" --clock-style "$style" 2>"$LOCKDIR/render.log"); then
        # draw the first frame of each clock before hyprlock shows up
        while read -r _ out h; do "$SCRIPTS/lock-clock.sh" "$out" "$h" >/dev/null & done < <(grep '^CLOCK ' <<<"$clocks")
        wait
        exec hyprlock --config "$conf"
    fi
    exec hyprlock          # fall back to ~/.config/hypr/hyprlock.conf
}

case ${1:-} in
    "")        lock ;;
    prepare)   prepare ;;
    wallpaper)
        case ${2:-} in
            ""|reset) set_setting LOCK_WALLPAPER ""; notify "Lock screen" "Uses your desktop wallpaper" lock ;;
            *) [[ -f $2 ]] || { notify "Lock screen" "File not found" dialog-error; exit 1; }
               set_setting LOCK_WALLPAPER "$(realpath "$2")"
               p=${2##*/}; notify "Lock screen wallpaper" "${p%.*}" lock ok ;;
        esac
        source "$SETTINGS"; prepare ;;
    *) sed -n '2,5p' "$0"; exit 1 ;;
esac
