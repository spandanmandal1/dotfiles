#!/bin/bash
# Low-battery warning, run every minute by the battery-warn timer (home.nix).
# Warns once at 10% and once more (urgent) at 5% while discharging; resets when plugged in.
# Idea from Omarchy's battery service.

bat=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1)
[[ -n $bat ]] || exit 0
cap=$(<"$bat/capacity")
status=$(<"$bat/status")
flag="${XDG_RUNTIME_DIR:-/tmp}/battery-warned"   # last level we warned at

if [[ $status != Discharging ]]; then
  rm -f "$flag"
  exit 0
fi

last=$(cat "$flag" 2>/dev/null || echo 100)
left=$(upower -i "$(upower -e | grep -m1 -i bat)" 2>/dev/null | sed -n 's/.*time to empty: *//p')

if ((cap <= 5 && last > 5)); then
  notify-send -u critical -a Battery "Battery at ${cap}%" "Plug in now${left:+ (about $left left)}"
  echo 5 >"$flag"
elif ((cap <= 10 && last > 10)); then
  notify-send -u normal -a Battery "Battery low: ${cap}%" "${left:+About $left left. }Plug in soon"
  echo 10 >"$flag"
fi
