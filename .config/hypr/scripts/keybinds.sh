#!/bin/bash
# Show all keybindings in rofi (Super+F1). Lists every bind that has a
# description in hypr/modules/keybinding.lua. Idea from Omarchy's Super+K menu.

hyprctl binds -j | jq -r '
  def mods:
    [ (if . / 64 % 2 >= 1 then "Super" else empty end),
      (if . / 4  % 2 >= 1 then "Ctrl"  else empty end),
      (if . / 8  % 2 >= 1 then "Alt"   else empty end),
      (if . % 2 == 1      then "Shift" else empty end) ];
  .[] | select(.has_description)
  | ((.modmask | mods) + [ (.key | if . == "code:49" then "`" else . end) ] | join(" + "))
    + "\t" + .description
' | awk -F'\t' '!seen[$0]++ { printf "%-32s %s\n", $1, $2 }' |
  rofi -dmenu -i -p "Keys" -theme "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi" >/dev/null
