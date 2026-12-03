#!/bin/bash
# Text size everywhere, one setting (Super+Space -> Style -> Text size, or `textsize`).
# Idea from Omarchy's omarchy-display-text-size (https://github.com/basecamp/omarchy, MIT).
#
#   textsize.sh              pick a size in rofi
#   textsize.sh 125          set 125% (any whole number from 70 to 200)
#   textsize.sh up | down    one step bigger / smaller
#   textsize.sh current      print the current size
#   textsize.sh 100 --no-reload   only write the files (home.nix, on a new machine)
#
# What it scales, from one percentage:
#   GTK apps and the bar  gsettings text-scaling-factor (waybar's sizes are in pt, so
#                         they follow it); live
#   Alacritty             ~/.local/state/textsize/alacritty.toml (imported); live
#   kitty                 ~/.local/state/textsize/kitty.conf (included); reloaded
#   rofi                  ~/.local/state/textsize/rofi.rasi (imported); next time it opens
# Sizes at 100%: terminals 16, rofi 13 (the values that used to be in their configs).

set -euo pipefail
dir="$HOME/.local/state/textsize"
steps=(80 90 100 110 125 150 175)

current() { cat "$dir/percent" 2>/dev/null || echo 100; }

# size <base> <percent>: base * percent / 100 with one decimal, in bash only
# (no awk: this also runs during `hms`, where PATH is minimal)
size() { local t=$(( $1 * $2 / 10 )); echo "$(( t / 10 )).$(( t % 10 ))"; }

apply() { # apply <percent> [--no-reload]
  local p=$1 term ui
  term=$(size 16 "$p"); ui=$(size 13 "$p")
  mkdir -p "$dir"
  # replace the files' contents in place (>), so Alacritty's file watcher sees the change
  printf '# written by textsize.sh\n[font]\nsize = %s\n' "$term" >"$dir/alacritty.toml"
  printf '# written by textsize.sh\nfont_size %s\n' "$term" >"$dir/kitty.conf"
  printf '/* written by textsize.sh */\n* { font: "JetBrainsMono Nerd Font %s"; }\n' "$ui" >"$dir/rofi.rasi"
  echo "$p" >"$dir/percent"
  [[ ${2:-} == --no-reload ]] && return 0
  gsettings set org.gnome.desktop.interface text-scaling-factor "$(( p / 100 )).$(printf %02d $(( p % 100 )))"
  for pid in $(pgrep -x kitty); do kill -USR1 "$pid"; done
  notify-send -a "Text size" "Text size: $p%" 2>/dev/null || true
}

pick() {
  local cur choice
  cur=$(current)
  choice=$(for s in "${steps[@]}"; do
             if [[ $s == "$cur" ]]; then echo "$s%  (current)"; else echo "$s%"; fi
           done | rofi -dmenu -i -p "Text size" -theme "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi") || exit 0
  apply "${choice%%%*}"
}

step() { # step +1|-1: next size in the list from the current one
  local cur i
  cur=$(current)
  for i in "${!steps[@]}"; do
    if (( $1 > 0 && steps[i] > cur )); then apply "${steps[i]}"; return; fi
  done
  for (( i = ${#steps[@]} - 1; i >= 0; i-- )); do
    if (( $1 < 0 && steps[i] < cur )); then apply "${steps[i]}"; return; fi
  done
}

case ${1:-} in
  "")       pick ;;
  up)       step 1 ;;
  down)     step -1 ;;
  current)  echo "$(current)%" ;;
  *[!0-9]*) echo "usage: textsize.sh [percent|up|down|current]" >&2; exit 1 ;;
  *)        (( $1 >= 70 && $1 <= 200 )) || { echo "textsize: pick 70 to 200" >&2; exit 1; }
            apply "$1" "${2:-}" ;;
esac
