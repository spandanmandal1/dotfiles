#!/bin/bash
# Keep awake on/off: no screensaver, idle lock or screen off while on; closing the lid
# still locks. Run by the bar (coffee cup in the ‹ drawer, and the centre icon while on)
# and Super+Space -> Toggle -> Keep awake.
# Works by restarting hypridle with hypridle-awake.conf (lock before suspend only) or
# back with the normal hypridle.conf. Back to normal at every login (autostart).
#
#   keep-awake.sh          toggle
#   keep-awake.sh status   prints on / off

# started through Hyprland, so it doesn't belong to the bar (Super+R restarts the bar)
start() { hyprctl dispatch "hl.dsp.exec_cmd(\"$1\")" >/dev/null; }
awake() { pgrep -a -x hypridle | grep -q hypridle-awake; }

case ${1:-} in
  status) awake && echo on || echo off ;;
  *)
    if awake; then
      pkill -x hypridle
      start hypridle
      notify-send -a "Keep awake" "Keep awake off" "Screensaver at 2.5 minutes, lock at 5"
    else
      pkill -x hypridle
      start "hypridle -c $HOME/.config/hypr/hypridle-awake.conf"
      notify-send -a "Keep awake" "Keep awake on" "No screensaver, lock or screen off until you turn it off"
    fi
    sleep 0.3
    pkill -RTMIN+8 waybar   # refresh the bar's icons
    ;;
esac
