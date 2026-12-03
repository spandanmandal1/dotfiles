#!/bin/bash
# Close every window on every workspace (Super+Ctrl+Shift+C), e.g. before shutting down.
# From Omarchy's omarchy-hyprland-window-close-all (https://github.com/basecamp/omarchy, MIT).
# Each app gets a normal close request, so editors still ask about unsaved work; but
# terminals close at once with whatever runs in them, hence the confirmation first.
#   close-all.sh --yes   skip the confirmation

mapfile -t windows < <(hyprctl clients -j | jq -r '.[] | select(.mapped) | .address')
(( ${#windows[@]} )) || { notify-send -a Windows "No windows open"; exit 0; }

if [[ ${1:-} != --yes ]]; then
  answer=$(printf '%s\n' "No" "Yes, close all ${#windows[@]} windows" |
    rofi -dmenu -i -p "Close all windows?" -theme "$HOME/.config/rofi/style.rasi") || exit 0
  [[ $answer == Yes* ]] || exit 0
fi

for a in "${windows[@]}"; do
  hyprctl dispatch "hl.dsp.window.close({ window = \"address:$a\" })" >/dev/null
done
