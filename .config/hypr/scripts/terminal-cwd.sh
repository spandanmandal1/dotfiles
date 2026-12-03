#!/bin/bash
# Print the folder the focused terminal's shell is in, or $HOME if the focused
# window isn't a terminal. Used by Super+Shift+Return (terminal) and Super+E
# (Thunar) so they open where you are. Adapted from Omarchy's
# omarchy-cmd-terminal-cwd (https://github.com/basecamp/omarchy, MIT).
#
# How: the focused window's process (e.g. alacritty) starts the shell as a child.
# The kernel lists each process's children in /proc/<pid>/task/*/children; the
# newest (highest PID) child is the shell, and /proc/<shell>/cwd is its folder.

pid=$(hyprctl activewindow -j 2>/dev/null | jq -r '.pid // empty')
shell=""
if [[ -n $pid && $pid -gt 0 ]]; then
  for f in /proc/"$pid"/task/*/children; do
    [[ -r $f ]] || continue
    read -ra kids <"$f" || true
    for k in "${kids[@]}"; do (( k > ${shell:-0} )) && shell=$k; done
  done
fi

# Only trust it if the child really is a shell: other apps (browsers, Electron)
# have helper children whose folder means nothing.
if [[ -n $shell ]] && [[ $(cat /proc/"$shell"/comm 2>/dev/null) =~ ^(zsh|bash|sh|fish)$ ]]; then
  dir=$(readlink -f /proc/"$shell"/cwd 2>/dev/null)
  [[ -d $dir ]] && { echo "$dir"; exit 0; }
fi
echo "$HOME"
