#!/bin/bash
# Quick notices (Omarchy): notices.sh time (Super+Ctrl+Alt+T) | battery (Super+Ctrl+Alt+B)
# Handy when the bar is hidden or a full-screen app covers it.

case $1 in
  time)
    notify-send -a Clock "$(date +%H:%M)" "$(date '+%A, %d %B %Y · week %V')" ;;
  battery)
    info=$(upower -i "$(upower -e | grep -m1 -i bat)")
    pct=$(sed -n 's/.*percentage: *//p' <<<"$info")
    state=$(sed -n 's/.*state: *//p' <<<"$info")
    left=$(sed -nE 's/.*time to (empty|full): *//p' <<<"$info")
    profile=$(tlpctl get 2>/dev/null || echo "?")
    case $state in
      discharging) detail="${left:+$left left}" ;;
      charging) detail="charging${left:+, full in $left}" ;;
      *) detail="$state" ;;
    esac
    notify-send -a Battery "Battery $pct" "$detail · power profile: $profile" ;;
  *) echo "usage: notices.sh time|battery" >&2; exit 1 ;;
esac
