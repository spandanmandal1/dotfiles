#!/bin/bash
# Show the current Wi-Fi network as a QR code, so a phone can join by scanning it
# (Super+Ctrl+S -> Wi-Fi QR code, or right-click the bar's network icon).
# Idea from Omarchy's omarchy-network-qr (https://github.com/basecamp/omarchy, MIT);
# NetworkManager draws the code itself (`nmcli device wifi show-password`), which also
# prints the network name and password under it. Opens in a floating terminal; any key closes it.

if [[ ${1:-} == show ]]; then
  clear
  if ! nmcli device wifi show-password 2>/dev/null; then
    echo "Not connected to a Wi-Fi network (or NetworkManager can't read its password)."
  fi
  echo
  read -rsn1 -p "Scan with the phone's camera. Press any key to close."
  exit 0
fi
exec "$HOME/.config/waybar/scripts/tui.sh" "$0" show
