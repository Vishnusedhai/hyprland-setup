#!/usr/bin/env bash
# App launcher (press again to close)
pkill -x rofi && exit 0
case "${1:-drun}" in
    run)    rofi -show run ;;
    window) rofi -show window ;;
    *)      rofi -show drun ;;
esac
