#!/bin/bash
# Open a terminal tool from the bar in a floating window: tui.sh nmtui | bluetui | btop
# The window rule "tui-float" (hypr/modules/windowrules.lua) floats, sizes and centers it.
# The tool starts after a short wait so it sees the window's final size; nmtui
# lays out for the size it sees at startup and draws garbled after a resize.

exec alacritty --class tui-float -e sh -c 'sleep 0.3; exec "$@"' sh "$@"
