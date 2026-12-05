#!/usr/bin/env bash
# copy.sh [-m] SOURCE... DEST — copy (or move with -m) and show the progress in the island.
#   Aliases in zsh: cpv / mvv.   Works from Thunar too (Edit → Configure custom actions).
# Progress is written to ~/.cache/hyprisland/transfers/<pid>.json, which the island watches.
source "$(dirname "$0")/common.sh"
move=0
[[ "${1:-}" == -m ]] && { move=1; shift; }
(( $# >= 2 )) || { echo "usage: copy.sh [-m] SOURCE... DEST"; exit 1; }
command -v rsync >/dev/null || { notify "Copy" "rsync isn't installed" dialog-error; exec cp -r "$@"; }

dest="${!#}"
srcs=("${@:1:$#-1}")
DIR="$CACHE/transfers"; mkdir -p "$DIR"
STATE="$DIR/$$.json"
trap 'rm -f "$STATE" "$STATE.tmp"' EXIT INT TERM

if (( ${#srcs[@]} == 1 )); then name=$(basename -- "${srcs[0]}"); else name="${#srcs[@]} items"; fi
verb=$([[ $move == 1 ]] && echo Moving || echo Copying)
args=(-a --info=progress2 --no-inc-recursive)
(( move )) && args+=(--remove-source-files)

# rsync progress2 lines: "  12,345,678  45%   12.34MB/s    0:00:10 (xfr#3, to-chk=7/12)"
# bash `read` takes the \r-separated updates as they come (awk/tr would buffer them)
jesc() { local s=${1//\\/\\\\}; printf '%s' "${s//\"/\\\"}"; }
progress() {
    local line last="" bytes pct speed eta _
    while IFS= read -r -d $'\r' line || [[ -n $line ]]; do
        read -r bytes pct speed eta _ <<<"${line//$'\n'/ }"
        [[ $pct == *% ]] || continue
        pct=${pct%\%}
        [[ $pct == "$last" ]] && continue
        last=$pct
        printf '{"kind":"copy","name":"%s","verb":"%s","pct":%d,"done":%d,"speed":"%s","eta":"%s"}\n' \
            "$(jesc "$name")" "$verb" "$pct" "${bytes//,/}" "$(jesc "$speed")" "$(jesc "$eta")" > "$STATE.tmp" && mv -f "$STATE.tmp" "$STATE"
    done
}
rsync "${args[@]}" -- "${srcs[@]}" "$dest" 2>"$DIR/$$.err" | progress
rc=${PIPESTATUS[0]}
if (( rc == 0 )); then
    if (( move )); then for s in "${srcs[@]}"; do [[ -d "$s" ]] && find "$s" -depth -type d -empty -delete 2>/dev/null; done; fi
    notify "$([[ $move == 1 ]] && echo Moved || echo Copied)" "$name" copy ok
else
    notify "Copy failed" "$(head -c 160 "$DIR/$$.err")" dialog-error
fi
rm -f "$DIR/$$.err"
exit "$rc"
