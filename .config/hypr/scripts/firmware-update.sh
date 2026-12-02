#!/bin/bash
# Firmware updates (Super+Escape -> Firmware updates), from Omarchy's omarchy-update-firmware.
# fwupd fetches BIOS/SSD/dock firmware from the Linux Vendor Firmware Service (LVFS).
# Needs fwupd (pacman). Runs in a terminal window: it asks before installing anything.

if ! command -v fwupdmgr >/dev/null; then
  echo "fwupd isn't installed. Install it with:  sudo pacman -S fwupd"
  read -rp "Press Enter to close"
  exit 1
fi

echo -e "\e[32mFirmware updates\e[0m\n"
fwupdmgr refresh --force
echo
if fwupdmgr get-updates; then
  echo
  fwupdmgr update          # asks for confirmation (and your password) per device
else
  echo -e "\nNothing to update."
fi
echo
read -rp "Press Enter to close"
