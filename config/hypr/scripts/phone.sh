#!/usr/bin/env bash
# phone.sh — your Android phone through KDE Connect
#   status              JSON for the shell: {available, running, devices:[{id,name,reachable,charge,charging}]}
#   ring | ping         find my phone / say hi
#   clipboard           send this PC's clipboard
#   share [file...]     send files (no file → pick one)
#   pair                open KDE Connect's own settings to pair a phone
# The phone is PHONE_ID in settings.env, or the first paired phone that is in reach.
source "$(dirname "$0")/common.sh"
SVC=org.kde.kdeconnect
BASE=/modules/kdeconnect

bus() { busctl --user --json=short "$@" 2>/dev/null; }
has_name() { # has_name <ListNames|ListActivatableNames>
    bus call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus "$1" | jq -e --arg s "$SVC" '.data[0] | index($s) != null' >/dev/null 2>&1
}
prop() { # prop <path> <iface> <name>  → raw value or empty
    bus get-property "$SVC" "$1" "$2" "$3" | jq -r '.data // empty' 2>/dev/null
}

status() {
    local running=false available=false
    if has_name ListNames; then running=true; available=true
    elif has_name ListActivatableNames || command -v kdeconnectd >/dev/null; then available=true; fi
    if [[ $running != true ]]; then
        jq -cn --argjson a "$available" '{available:$a, running:false, devices:[]}'
        return
    fi
    local ids devs="[]" id name reach charge charging
    # devices(onlyReachable, onlyPaired)
    ids=$(bus call "$SVC" "$BASE" org.kde.kdeconnect.daemon devices bb false true | jq -r '.data[0][]?' 2>/dev/null)
    for id in $ids; do
        name=$(prop "$BASE/devices/$id" org.kde.kdeconnect.device name)
        reach=$(prop "$BASE/devices/$id" org.kde.kdeconnect.device isReachable)
        charge=$(prop "$BASE/devices/$id/battery" org.kde.kdeconnect.device.battery charge)
        charging=$(prop "$BASE/devices/$id/battery" org.kde.kdeconnect.device.battery isCharging)
        devs=$(jq -c --arg id "$id" --arg n "${name:-Phone}" --arg r "${reach:-false}" --arg c "${charge:--1}" --arg ch "${charging:-false}" \
            '. + [{id:$id, name:$n, reachable:($r=="true"), charge:($c|tonumber? // -1), charging:($ch=="true")}]' <<<"$devs")
    done
    jq -cn --argjson d "$devs" '{available:true, running:true, devices:$d}'
}

device() {
    [[ -n "${PHONE_ID:-}" ]] && { echo "$PHONE_ID"; return; }
    status | jq -r '[.devices[] | select(.reachable)][0].id // empty'
}

need_phone() {
    command -v kdeconnect-cli >/dev/null || { notify "Phone" "KDE Connect isn't installed. Run: doctor.sh --fix" dialog-error; exit 1; }
    DEV=$(device)
    [[ -n "$DEV" ]] || { notify "Phone" "No phone in reach. Open KDE Connect on your phone (same Wi-Fi)." phone; exit 1; }
}

pick_file() {
    if command -v zenity >/dev/null; then zenity --file-selection --multiple --separator=$'\n' --title="Send to phone" 2>/dev/null
    elif command -v kdialog >/dev/null; then kdialog --getopenfilename "$HOME" --multiple --separate-output 2>/dev/null
    elif command -v yad >/dev/null; then yad --file --multiple --separator=$'\n' --title="Send to phone" 2>/dev/null
    else notify "Phone" "Install zenity to pick files (or drag files onto KDE Connect)" dialog-error; fi
}

case "${1:-status}" in
    status) status ;;
    ring)  need_phone; kdeconnect-cli -d "$DEV" --ring >/dev/null && notify "Phone" "Ringing your phone…" phone ;;
    ping)  need_phone; kdeconnect-cli -d "$DEV" --ping >/dev/null ;;
    clipboard) need_phone; kdeconnect-cli -d "$DEV" --send-clipboard >/dev/null && notify "Phone" "Clipboard sent" clipboard ok ;;
    share)
        need_phone; shift
        files=("$@")
        if (( ${#files[@]} == 0 )); then mapfile -t files < <(pick_file); fi
        (( ${#files[@]} )) || exit 0
        n=0
        for f in "${files[@]}"; do [[ -e "$f" ]] && kdeconnect-cli -d "$DEV" --share "$f" >/dev/null && n=$((n + 1)); done
        notify "Phone" "Sent $n file(s)" send ok ;;
    pair) (command -v kdeconnect-app >/dev/null && kdeconnect-app || kdeconnect-settings) >/dev/null 2>&1 & disown ;;
    *) echo "usage: phone.sh status|ring|ping|clipboard|share [files]|pair"; exit 1 ;;
esac
