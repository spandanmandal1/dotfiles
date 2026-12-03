#!/bin/bash
# Bar icon when updates are waiting (idea from Omarchy's update badge); click runs `update`.
#   updates.sh       print waybar JSON: icon + count in the tooltip, empty text hides it
#   updates.sh run   run ~/dotfiles/update.sh (the bar opens it in a floating terminal),
#                    then refresh the icon
# Counts pacman updates with checkupdates (pacman-contrib: checks a temporary copy of the
# package database, so it needs no root and never half-updates the system) and AUR
# updates with paru. Checked every 3 hours (interval in config.jsonc) and after `run`.

if [[ ${1:-} == run ]]; then
  "$HOME/dotfiles/update.sh"
  echo; read -rp "Press Enter to close " _
  pkill -RTMIN+9 waybar
  exit 0
fi

command -v checkupdates >/dev/null || { echo '{"text":""}'; exit 0; }
repo=$(checkupdates 2>/dev/null | wc -l)     # offline or nothing new: 0
aur=$(paru -Qua 2>/dev/null | grep -vc '\[ignored\]')
n=$((repo + aur))

if ((n > 0)); then
  printf '{"text":"%s","tooltip":"%s updates waiting (%s pacman, %s AUR): click to run update","class":"on"}\n' \
    "󰚰" "$n" "$repo" "$aur"
else
  echo '{"text":""}'
fi
