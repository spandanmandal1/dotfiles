#!/bin/bash
# Status icons for the bar, shown only while the mode is on (idea from Omarchy's indicators).
# Usage: indicator.sh recording|nightlight|reminder|dnd|awake   (prints waybar JSON; empty text hides the icon)
#        indicator.sh awake drawer   always shows the icon, class "off" (faded) while off
# Refreshed every few seconds, and at once by `pkill -RTMIN+8 waybar` from the toggle scripts.

on=false
case $1 in
  recording)  pidfile="${XDG_RUNTIME_DIR:-/tmp}/record.pid"
              [[ -f $pidfile ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null && on=true
              icon="󰑊"; tip="Recording (Alt+Print to stop)" ;;
  nightlight) pgrep -x hyprsunset >/dev/null && on=true
              icon="󰖚"; tip="Night light on (Super+F5)" ;;
  reminder)   n=$(systemctl --user list-units --type=timer --state=active --no-legend --plain 'reminder-*' 2>/dev/null | wc -l)
              ((n > 0)) && on=true
              icon="󰀠"; tip="$n reminder(s) set (click to see)" ;;
  dnd)        [[ $(swaync-client -D 2>/dev/null) == true ]] && on=true
              icon="󰂛"; tip="Do not disturb (click to turn off)" ;;
  awake)      [[ $(~/.config/hypr/scripts/keep-awake.sh status) == on ]] && on=true
              icon="󰅶"; tip="Keep awake on: no screensaver, lock or screen off (click to turn off)"
              if [[ ${2:-} == drawer ]] && ! $on; then
                printf '{"text":"%s","tooltip":"%s","class":"off"}\n' "$icon" "Keep awake off\nClick: no screensaver, lock or screen off"
                exit 0
              fi ;;
esac

if $on; then
  printf '{"text":"%s","tooltip":"%s","class":"on"}\n' "$icon" "$tip"
else
  echo '{"text":""}'
fi
