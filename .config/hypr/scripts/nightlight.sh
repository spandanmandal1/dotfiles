#!/bin/bash
# Night light on/off (Super+F5): hyprsunset at 3000K, or no filter.
# The bar shows a moon while it's on (waybar custom/nightlight).

if pgrep -x hyprsunset >/dev/null; then
  pkill -x hyprsunset
else
  hyprsunset -t 3000 >/dev/null 2>&1 &
fi
sleep 0.2
pkill -RTMIN+8 waybar   # refresh the bar's status icons
