#!/bin/bash
# Open a terminal tool in a floating window: tui.sh nmtui | bluetui | btop | <script>
# If that tool's window is already open, focus it instead of opening a second one
# (hypr/scripts/launch-or-focus.sh). Each tool gets its own window class,
# tui-float-<tool>; the window rule "tui-float" (hypr/modules/windowrules.lua)
# floats, sizes and centers every tui-float-* window.
# The tool starts after a short wait so it sees the window's final size; nmtui
# lays out for the size it sees at startup and draws garbled after a resize.

tool=$(basename "$1"); tool=${tool%.sh}
class="tui-float-$tool"
exec "$HOME/.config/hypr/scripts/launch-or-focus.sh" "$class" \
  alacritty --class "$class" -e sh -c 'sleep 0.3; exec "$@"' sh "$@"
