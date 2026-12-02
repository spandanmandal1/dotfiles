#!/bin/bash
# Power menu (Super+Escape): lock, suspend, log out, restart, shut down. Idea from Omarchy.

choice=$(printf '%s\n' "󰌾  Lock" "󰤄  Suspend" "󰍃  Log out" "󰜉  Restart" "󰐥  Shut down" |
  rofi -dmenu -i -p "Power" -theme "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi") || exit 0

case $choice in
  *Lock)      pidof hyprlock || hyprlock ;;
  *Suspend)   systemctl suspend ;;          # hypridle locks first (before_sleep_cmd)
  *"Log out") command -v hyprshutdown >/dev/null && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()' ;;
  *Restart)   systemctl reboot ;;
  *"Shut down") systemctl poweroff ;;
esac
