#!/bin/bash
# Power menu (Super+Escape): lock, suspend, log out, restart, shut down, reboot to BIOS,
# firmware updates. Idea from Omarchy.

choice=$(printf '%s\n' "󰌾  Lock" "󰤄  Suspend" "󰍃  Log out" "󰜉  Restart" "󰐥  Shut down" "󰘚  Reboot to BIOS" "󰚰  Firmware updates" |
  rofi -dmenu -i -p "Power" -theme "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi") || exit 0

case $choice in
  *Lock)      pidof hyprlock || hyprlock ;;
  *Suspend)   systemctl suspend ;;          # hypridle locks first (before_sleep_cmd)
  *"Log out") command -v hyprshutdown >/dev/null && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()' ;;
  *Restart)   systemctl reboot ;;
  *"Shut down") systemctl poweroff ;;
  *BIOS)      systemctl reboot --firmware-setup ;;   # restarts into the UEFI setup screen
  *Firmware)  exec "$HOME/.config/waybar/scripts/tui.sh" "$HOME/.config/hypr/scripts/firmware-update.sh" ;;
esac
