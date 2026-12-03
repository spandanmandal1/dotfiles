#!/bin/bash
# Select an area of the screen with a QR code; what it says is copied to the clipboard
# (Super+Shift+Alt+Print, or Super+Space -> Capture). Adapted from Omarchy's
# omarchy-capture-qr (https://github.com/basecamp/omarchy, MIT).
# QR codes often carry secrets (2FA otpauth:// setup codes, Wi-Fi passwords), so the
# content goes to the clipboard only: never into the notification or a log.
# Needs grim, slurp, hyprpicker, zbar (all pacman; zbar from Nix would add ~360 MB of
# ImageMagick and Qt, pacman's is under 1 MB), wl-copy, notify-send.

command -v zbarimg >/dev/null || {
  notify-send -a "QR code" -u critical "zbarimg is missing" "Install it with: sudo pacman -S zbar"
  exit 1
}

# freeze the screen while selecting, so a moving video or page can't shift the code
hyprpicker -r -z >/dev/null 2>&1 &
freeze=$!
trap 'kill $freeze 2>/dev/null' EXIT
sleep 0.1

region=$(slurp) || exit 0   # Escape cancels
# QR only: with every barcode type on, dense text can be misread as a barcode
result=$(grim -g "$region" - | zbarimg -q --raw -Sdisable -Sqrcode.enable - 2>/dev/null)
kill $freeze 2>/dev/null

if [[ -z $result ]]; then
  notify-send -a "QR code" -u critical "No QR code found" "Select the whole code, a little larger than it"
  exit 1
fi
printf '%s' "$result" | wl-copy
case $result in
  otpauth://*)       what="a 2FA setup code" ;;
  WIFI:*)            what="Wi-Fi details" ;;
  http://*|https://*) what="a link" ;;
  *)                 what="text" ;;
esac
notify-send -a "QR code" "QR code copied" "It contains $what. Paste it where you need it."
