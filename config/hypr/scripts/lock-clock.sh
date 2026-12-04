#!/usr/bin/env bash
# hyprlock calls this every second for each screen (image reload_cmd). It redraws the clock picture only
# when the minute changes and prints its path.   lock-clock.sh <output> <digit-height>
CACHE="$HOME/.cache/hyprisland"; LOCKDIR="$CACHE/lock"
out=${1:?output}; h=${2:?height}
png="$LOCKDIR/clock-$out.png"
# settings captured by lock.sh at lock time: FAMILY WEIGHT TINT H12
# shellcheck disable=SC1091
source "$LOCKDIR/clock.env" 2>/dev/null
if [[ ${H12:-0} == 1 ]]; then now=$(date +%-I:%M); else now=$(date +%H:%M); fi
stamp="$now|$h|${FAMILY:-}|${WEIGHT:-}|${TINT:-}"
if [[ ! -s $png || "$(cat "$png.stamp" 2>/dev/null)" != "$stamp" ]]; then
    python3 "$(dirname "$0")/lock-clock.py" "$png" "$now" --family "${FAMILY:-Poppins}" --weight "${WEIGHT:-700}" \
        --height "$h" --tint "${TINT:-#c6a0f6}" 2>/dev/null && echo "$stamp" > "$png.stamp"
fi
echo "$png"
