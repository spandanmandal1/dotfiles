#!/bin/bash
# Share menu (Super+Ctrl+S): send clipboard, files or a folder to a nearby device with
# LocalSend (same Wi-Fi), open LocalSend to receive, or show the Wi-Fi as a QR code. Adapted from Omarchy's
# omarchy-menu-share (https://github.com/omacom/omarchy, MIT).
# Needs localsend (AUR localsend-bin), zenity (Nix, file picker), wl-paste.

theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi"
choice=$(printf '%s\n' "󰅌  Clipboard" "󰈔  Files" "󰉋  Folder" "󰁅  Receive" "󰐲  Wi-Fi QR code (join from a phone)" |
  rofi -dmenu -i -p "Share" -theme "$theme") || exit 0

case $choice in
  *Clipboard)
    file=$(mktemp --suffix=.txt)
    wl-paste >"$file"
    files=("$file") ;;
  *Files)
    picked=$(zenity --file-selection --multiple --separator=$'\n' --title="Share files") || exit 0
    readarray -t files <<<"$picked" ;;
  *Folder)
    picked=$(zenity --file-selection --directory --title="Share a folder") || exit 0
    files=("$picked") ;;
  *Receive)
    exec localsend ;;
  *QR*)
    exec "$HOME/.config/hypr/scripts/wifi-qr.sh" ;;
esac

# LocalSend shows its send window and asks which device; detached from this script
systemd-run --user --quiet --collect localsend --headless send "${files[@]}"
