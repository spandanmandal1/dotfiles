#!/bin/bash
# Status icons for the bar, shown only while the mode is on (idea from Omarchy's indicators).
# Usage: indicator.sh recording|nightlight|dnd   (prints waybar JSON; empty text hides the icon)
# Refreshed every few seconds, and at once by `pkill -RTMIN+8 waybar` from the toggle scripts.

on=false
case $1 in
  recording)  pidfile="${XDG_RUNTIME_DIR:-/tmp}/record.pid"
              [[ -f $pidfile ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null && on=true
              icon="󰑊"; tip="Recording (Alt+Print to stop)" ;;
  nightlight) pgrep -x hyprsunset >/dev/null && on=true
              icon="󰖔"; tip="Night light on (Super+F5)" ;;
  dnd)        [[ $(swaync-client -D 2>/dev/null) == true ]] && on=true
              icon="󰂛"; tip="Do not disturb (click to turn off)" ;;
esac

if $on; then
  printf '{"text":"%s","tooltip":"%s","class":"on"}\n' "$icon" "$tip"
else
  echo '{"text":""}'
fi
