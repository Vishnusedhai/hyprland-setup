#!/usr/bin/env bash
# volume.sh up|down|mute|mic — the island shows the slider by itself (PipeWire)
source "$(dirname "$0")/common.sh"
case "$1" in
    up)   wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+ ;;
    down) wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- ;;
    mute) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
    mic)
        wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
        if wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | grep -q MUTED; then island mic true; else island mic false; fi ;;
    *) echo "usage: volume.sh up|down|mute|mic"; exit 1 ;;
esac
# a soft tick, like macOS (SOUNDS=0 turns all UI sounds off)
[[ $1 == up || $1 == down ]] && { island sound volume & }
