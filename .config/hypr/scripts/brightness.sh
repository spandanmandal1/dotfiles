#!/bin/bash
# Screen brightness: brightness.sh up | down | status
# brightnessctl changes it on a curve (-e4) with a floor (-n2), so low levels get fine
# steps; swayosd only shows the pop-up. (swayosd's own --brightness is linear and won't
# go below 5%, which is far too bright at the low end.)
# Used by the brightness keys (keybinding.lua) and the bar (waybar custom/brightness).

percent() { brightnessctl -e4 -m info | cut -d, -f4 | tr -d %; }

case $1 in
  up | down)
    [[ $1 == up ]] && step=5%+ || step=5%-
    brightnessctl -q -e4 -n2 set "$step"
    p=$(percent)
    swayosd-client --custom-icon display-brightness-symbolic \
      --custom-progress "$(awk -v p="$p" 'BEGIN { print p / 100 }')" --custom-progress-text "$p%"
    pkill -RTMIN+9 waybar   # refresh the bar icon
    ;;
  status)
    p=$(percent)
    icons=(󰃞 󰃟 󰃠)
    printf '{"text":"%s","tooltip":"Brightness %s%% (scroll)\\nClick: night light","percentage":%s}\n' "${icons[$((p * 3 / 101))]}" "$p" "$p"
    ;;
esac
