#!/usr/bin/env bash
# Tiny audio visualizer for waybar. Prints nothing when it is silent,
# so the module disappears when no music is playing.
bars="▁▂▃▄▅▆▇█"
dict="s/;//g;"
for i in {0..7}; do dict+="s/$i/${bars:$i:1}/g;"; done

conf="/tmp/hyprisland-cava-waybar.conf"
cat >"$conf" <<CONF
[general]
bars = 10
framerate = 30
sleep_timer = 2
[input]
method = pipewire
[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 7
CONF

pkill -f "cava -p $conf" 2>/dev/null
cava -p "$conf" | sed -u "s/^\(0;\)*$//; $dict"
