#!/bin/bash
# launch-or-focus.sh <window-class> <command...>
# Focus the app's window if one is open (switching workspace if needed),
# otherwise start it. <window-class> is matched in full, ignoring case
# (see classes with: hyprctl clients -j | jq -r '.[].class').
# Adapted from Omarchy's omarchy-launch-or-focus (https://github.com/basecamp/omarchy, MIT).

class=$1; shift
[[ -n $class && $# -gt 0 ]] || { echo "usage: launch-or-focus.sh <window-class> <command...>" >&2; exit 1; }

addr=$(hyprctl clients -j | jq -r --arg c "$class" \
  '[.[] | select(.class | ascii_downcase == ($c | ascii_downcase))] | sort_by(.focusHistoryID) | .[0].address // empty')

if [[ -n $addr ]]; then
  hyprctl dispatch "hl.dsp.focus({ window = \"address:$addr\" })" >/dev/null
else
  exec setsid "$@" >/dev/null 2>&1
fi
