#!/usr/bin/env bash
# record.sh region|screen  → start recording (desktop audio included)
# Running it again stops the recording. Videos go to ~/Videos/Recordings
source "$(dirname "$0")/common.sh"
DIR="$HOME/Videos/Recordings"
mkdir -p "$DIR"
STATE="$CACHE/recording"
LAST="$CACHE/last-recording"

set_state() {
    echo "$1" > "$STATE"
    island setRecording "$([[ $1 == 1 ]] && echo true || echo false)"
    pkill -RTMIN+8 -x waybar 2>/dev/null
}

# ── Stop if already recording ───────────────────────────────
if pgrep -f "^gpu-screen-recorder" >/dev/null || pgrep -x wf-recorder >/dev/null; then
    pkill -SIGINT -f "^gpu-screen-recorder" 2>/dev/null
    pkill -SIGINT -x wf-recorder 2>/dev/null
    for _ in $(seq 1 50); do
        pgrep -f "^gpu-screen-recorder" >/dev/null || pgrep -x wf-recorder >/dev/null || break
        sleep 0.1
    done
    set_state 0
    file="$(cat "$LAST" 2>/dev/null)"
    (
        action=$(notify-send -a "Recorder" -i video-x-generic \
            -A "play=Play" -A "open=Open folder" \
            "Recording saved" "$(basename "$file")" 2>/dev/null)
        case "$action" in
            play) xdg-open "$file" ;;
            open) xdg-open "$DIR" ;;
        esac
    ) & disown
    exit 0
fi

# ── Start ───────────────────────────────────────────────────
FILE="$DIR/Recording_$(date +%Y-%m-%d_%H-%M-%S).mp4"
mode="${1:-region}"

if [[ "$mode" == region ]]; then
    geom=$(slurp -d -f '%wx%h+%x+%y' 2>/dev/null) || exit 0
    [[ -z "$geom" ]] && exit 0
fi
mon=$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')

echo "$FILE" > "$LAST"

if command -v gpu-screen-recorder >/dev/null; then
    # Hardware encoding on the iGPU (VA-API): almost no CPU use
    if [[ "$mode" == region ]]; then
        target=(-w region -region "$geom")
    else
        target=(-w "$mon")
    fi
    setsid -f gpu-screen-recorder "${target[@]}" -f 60 -c mp4 -q very_high \
        -a default_output -o "$FILE" >"$CACHE/record.log" 2>&1
else
    # Fallback: wf-recorder (software / VA-API)
    if [[ "$mode" == region ]]; then
        # wf-recorder wants "X,Y WxH"
        wh="${geom%%+*}"; xy="${geom#*+}"; xy="${xy/+/,}"
        target=(-g "$xy $wh")
    else
        target=(-o "$mon")
    fi
    setsid -f wf-recorder "${target[@]}" --audio -f "$FILE" >"$CACHE/record.log" 2>&1
fi

sleep 0.4
if pgrep -f "^gpu-screen-recorder" >/dev/null || pgrep -x wf-recorder >/dev/null; then
    set_state 1
else
    set_state 0
    notify "Recording failed" "See ~/.cache/hyprisland/record.log" dialog-error
fi
