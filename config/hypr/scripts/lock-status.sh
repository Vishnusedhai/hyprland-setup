#!/usr/bin/env bash
# Bottom-right lock screen info: battery (laptop) or uptime (PC)
for b in /sys/class/power_supply/BAT*; do
    [[ -r "$b/capacity" ]] || continue
    cap=$(cat "$b/capacity"); st=$(cat "$b/status")
    icon=$''
    (( cap < 80 )) && icon=$''; (( cap < 55 )) && icon=$''
    (( cap < 30 )) && icon=$''; (( cap < 12 )) && icon=$''
    [[ "$st" == Charging ]] && icon=$''
    echo "$icon  $cap%"
    exit 0
done
echo $''"  up $(uptime -p | sed 's/^up //')"
