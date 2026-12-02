#!/bin/bash
# Start/stop a screen recording of the focused monitor, with audio (Alt+Print).
# Press again to stop. Saved to ~/Videos. Idea from Omarchy's capture tools.
# The bar shows a red dot while recording (waybar custom/recording).

dir="$HOME/Videos"
pidfile="${XDG_RUNTIME_DIR:-/tmp}/record.pid"

if [[ -f $pidfile ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
  kill -INT "$(cat "$pidfile")"           # wf-recorder finishes the file on SIGINT
  rm -f "$pidfile"
  notify-send -a "Screen recording" "Recording saved" "$(cat "$dir/.last-recording" 2>/dev/null)"
else
  mkdir -p "$dir"
  file="$dir/screencast_$(date +%Y-%m-%d_%H-%M-%S).mp4"
  output=$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')
  wf-recorder --audio -o "$output" -f "$file" >/dev/null 2>&1 &
  echo $! >"$pidfile"
  echo "$file" >"$dir/.last-recording"
  notify-send -a "Screen recording" "Recording started" "Alt+Print to stop"
fi
pkill -RTMIN+8 waybar   # refresh the bar's status icons
