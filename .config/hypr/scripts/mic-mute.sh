#!/bin/bash
# Toggle microphone mute and show a pop-up (mic key, bar mic icon).
# swayosd 0.3.1's `--input-volume mute-toggle` doesn't change anything, so wpctl
# does the muting and swayosd only shows the result.

wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
if wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | grep -q MUTED; then
  swayosd-client --custom-icon microphone-sensitivity-muted-symbolic --custom-message "Microphone muted"
else
  swayosd-client --custom-icon microphone-sensitivity-high-symbolic --custom-message "Microphone on"
fi
