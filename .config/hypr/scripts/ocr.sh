#!/bin/bash
# Select an area of the screen; its text is copied to the clipboard (Super+Space -> Capture).
# Adapted from Omarchy's omarchy-capture-text (https://github.com/omacom/omarchy, MIT).
# Needs grim, slurp (pacman), tesseract (Nix, English only), wl-copy, notify-send.

region=$(slurp) || exit 0   # Escape cancels
text=$(grim -g "$region" - | tesseract stdin stdout 2>/dev/null)

if [[ -n ${text//[[:space:]]/} ]]; then
  printf '%s' "$text" | wl-copy
  notify-send -a "Screen text" "Copied text to clipboard" "$(head -c 200 <<<"$text")"
else
  notify-send -a "Screen text" "No text found in that area"
fi
