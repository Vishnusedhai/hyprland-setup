#!/usr/bin/env bash
# agenda.sh [--sync] [days]   Upcoming events as JSON for the island (via khal).
#   Calendars: set up khal (+ vdirsyncer for Google / iCloud / Nextcloud): see docs/CALENDAR.md
#   --sync runs `vdirsyncer sync` first (quietly; works offline from the local copy).
# Output: {"available":bool, "events":[{title,date,time,end,location,calendar,allDay}]}
source "$(dirname "$0")/common.sh"
sync=0; [[ "${1:-}" == --sync ]] && { sync=1; shift; }
days="${1:-7}"
OUT="$CACHE/agenda.json"

if ! command -v khal >/dev/null || ! khal printcalendars >/dev/null 2>&1; then
    jq -cn '{available:false, events:[]}' | tee "$OUT"; exit 0
fi
if (( sync )) && command -v vdirsyncer >/dev/null && [[ -e "${XDG_CONFIG_HOME:-$HOME/.config}/vdirsyncer/config" ]]; then
    timeout 60 vdirsyncer sync >/dev/null 2>&1 || true
fi

fields=(title start-date start-time end-time location calendar all-day)
args=(); for f in "${fields[@]}"; do args+=(--json "$f"); done
raw=$(khal list "${args[@]}" --day-format "" today "${days}d" 2>/dev/null)
# some khal versions print one JSON array per day: slurp + flatten them all
events=$(jq -cs '[.[] | if type == "array" then .[] else . end]
    | map({title: (.title // ""), date: (.["start-date"] // ""), time: (.["start-time"] // ""),
           end: (.["end-time"] // ""), location: (.location // ""), calendar: (.calendar // ""),
           allDay: ((.["all-day"] // "") | tostring | test("^(true|True|1|yes)$"))})
    | map(select(.title != ""))' <<<"$raw" 2>/dev/null) || events='[]'
jq -cn --argjson e "${events:-[]}" '{available:true, events:$e}' | tee "$OUT"
