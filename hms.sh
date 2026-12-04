#!/usr/bin/env bash
# hms: check, switch Home Manager, then apply it (alias in .config/zsh/aliasrc; also run
# by update.sh), so there is nothing to do by hand:
#  - new files: the flake only sees files git knows, so register them first (git add -N
#    marks them without staging their content; a forgotten new script used to fail the
#    switch with "No such file")
#  - check.sh first: a broken Hyprland / zsh / script file is never switched in
#  - after the switch Hyprland re-reads its config and the bar + notifications restart
#    (same as Super+R), through Hyprland so they don't belong to this terminal
set -uo pipefail
cd "$(dirname "$(readlink -f "$0")")" || exit 1

git add -N . || exit 1
./check.sh || exit 1
echo "Switching..."
home-manager switch --flake "$PWD#spandan" || exit 1

if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  hyprctl reload >/dev/null &&
    hyprctl dispatch 'hl.dsp.exec_cmd("~/.config/waybar/scripts/launch.sh")' >/dev/null &&
    echo "Applied: Hyprland reloaded, bar and notifications restarted"
fi
