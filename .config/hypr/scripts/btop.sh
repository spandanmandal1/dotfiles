#!/bin/bash
# btop, then ask about any settings it saved. Run by Super+Shift+T and the bar's CPU
# icon (through waybar/scripts/tui.sh) and by the `btop` / `htop` aliases (aliasrc).
#
# btop saves its options menu to btop.conf when it closes, and that file is the repo's
# own (live link in home.nix), so a stray click used to stay behind as an uncommitted
# change (and blocked `update`). Now, after btop closes, if btop.conf differs from the
# last commit, a notification lists what changed:
#   Undo  puts btop.conf back as it was: the default (left, highlighted; also a click on
#         the notification itself, or Super+, which runs a notification's first button)
#   Keep  commits btop.conf in ~/dotfiles (on the current branch; not pushed)
# Ignoring the notification leaves the change as it is; the next close asks again.

repo="$HOME/dotfiles"
conf=".config/btop/btop.conf"

if [[ ${1:-} != --ask ]]; then
  btop "$@"
  status=$?
  # detached, so the question outlives the terminal window that closes now
  setsid -f "$0" --ask >/dev/null 2>&1
  exit $status
fi

cd "$repo" || exit 0
pgrep -x btop >/dev/null && exit 0           # another btop is open: ask when that one closes
git diff --quiet HEAD -- "$conf" && exit 0   # nothing changed

# "proc_per_core = true" lines added since the last commit, shown as "proc_per_core → true"
changes=$(git diff -U0 HEAD -- "$conf" | sed -n 's/^+\([a-z0-9_]*\) = \(.*\)$/\1 → \2/p')
[[ -n $changes ]] || changes="(btop.conf changed)"

# waits for a click (or the notification to time out)
# buttons in this order; "default" is a click on the notification body, not a button
action=$(notify-send -a btop -i utilities-system-monitor -A undo=Undo -A keep=Keep -A default=Undo \
  "btop changed its settings" "$changes")

case $action in
  keep)
    # "-- file": commits only btop.conf, whatever else is staged
    if git commit -q -m "btop: keep settings ($(paste -sd ',' <<<"$changes" | sed 's/,/, /g'))" -- "$conf"; then
      notify-send -a btop "btop settings kept" "Committed in ~/dotfiles (not pushed)"
    else
      notify-send -a btop -u critical "btop settings not committed" "git commit failed; see: git -C ~/dotfiles status"
    fi ;;
  undo|default)
    git checkout -q HEAD -- "$conf" &&
      notify-send -a btop "btop settings undone" "Back to the last committed btop.conf" ;;
esac
