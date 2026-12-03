#!/bin/bash
# Tiled fullscreen (Super+Ctrl+F): the app goes into its own fullscreen mode (a browser
# hides its tabs and toolbar, a video player its controls) but the window stays in its
# tile, so the rest of the layout stays visible. Again to go back.
# From Omarchy's omarchy-hyprland-window-tiled-fullscreen-toggle
# (https://github.com/basecamp/omarchy, MIT): Hyprland tells only the app it is
# fullscreen (client state 2) while the window itself stays as it is (internal state 0).

client=$(hyprctl activewindow -j | jq -r '.fullscreenClient // 0')
if [[ $client == 2 ]]; then
  hyprctl dispatch 'hl.dsp.window.fullscreen_state({ internal = 0, client = 0 })' >/dev/null
else
  hyprctl dispatch 'hl.dsp.window.fullscreen_state({ internal = 0, client = 2 })' >/dev/null
fi
