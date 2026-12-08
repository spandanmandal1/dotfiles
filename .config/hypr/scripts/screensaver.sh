#!/bin/bash
# Screensaver: after 2.5 minutes idle (hypridle.conf), a black full-screen terminal on
# each monitor plays a random text animation of the current time. Any key (or focusing
# another window) ends it; the lock still comes at 5 minutes.
# Idea and loop from Omarchy's omarchy-launch-screensaver / omarchy-screensaver
# (https://github.com/basecamp/omarchy, MIT); text is the time in figlet letters
# instead of Omarchy's logo. Animations: tte (terminaltexteffects, home.nix).
#
#   screensaver.sh        start it (does nothing if it's already running or turned off)
#   screensaver.sh force  start it even when turned off (to try it)
#   screensaver.sh toggle turn the idle screensaver off / on (Super+Space -> Toggle)
#   screensaver.sh stop   close it (hypridle's lock_cmd, so unlocking goes straight back)
#   screensaver.sh run    the animation loop (runs inside the terminal)

class=screensaver
off="$HOME/.local/state/hypr/screensaver-off"

stop() {
  hyprctl eval 'hl.config({ cursor = { invisible = false } })' >/dev/null 2>&1
  pkill -x 'tte|\.tte-wrapped' 2>/dev/null   # Nix runs it as .tte-wrapped
  # close every screensaver window (one per monitor)
  for a in $(hyprctl clients -j | jq -r ".[] | select(.class == \"$class\") | .address"); do
    hyprctl dispatch "hl.dsp.window.close({ window = \"address:$a\" })" >/dev/null
  done
  exit 0
}

in_focus() { [[ $(hyprctl activewindow -j | jq -r '.class // empty') == "$class" ]]; }

case ${1:-} in
  run)
    trap stop INT TERM HUP
    printf '\033]11;rgb:00/00/00\007'   # black background
    hyprctl eval 'hl.config({ cursor = { invisible = true } })' >/dev/null 2>&1
    # wait (up to 3 s) until the window is full screen: tte measures the terminal once
    # at start, so starting early draws in a corner of a small canvas
    for _ in {1..30}; do
      [[ $(hyprctl activewindow -j | jq -r '"\(.class) \(.fullscreen)"') == "$class 2" ]] && break
      sleep 0.1
    done
    sleep 0.3
    while true; do
      figlet -f big "$(date +%H:%M)" | tte --frame-rate 60 --canvas-width 0 --canvas-height 0 \
        --reuse-canvas --anchor-canvas c --anchor-text c --random-effect --no-eol --no-restore-cursor &
      while kill -0 $! 2>/dev/null; do
        if read -rsn1 -t 1 || ! in_focus; then stop; fi
      done
    done
    ;;
  stop)
    stop
    ;;
  toggle)
    mkdir -p "${off%/*}"
    if [[ -e $off ]]; then rm "$off"; notify-send -a Screensaver "Screensaver on" "Starts after 2.5 minutes idle"
    else touch "$off"; notify-send -a Screensaver "Screensaver off" "Idle goes straight to the lock screen"; fi
    ;;
  *)
    command -v tte >/dev/null || exit 1
    [[ -e $off && ${1:-} != force ]] && exit 0
    hyprctl clients -j | jq -e ".[] | select(.class == \"$class\")" >/dev/null && exit 0
    pidof hyprlock >/dev/null && exit 0
    pkill -x rofi 2>/dev/null
    for m in $(hyprctl monitors -j | jq -r '.[].name'); do
      hyprctl dispatch "hl.dsp.focus({ monitor = \"$m\" })" >/dev/null
      setsid alacritty --class "$class" -o window.opacity=1 -o 'window.padding={x=0,y=0}' \
        -o 'colors.primary.background="#000000"' -o font.size=20 -e "$0" run >/dev/null 2>&1 &
      sleep 0.3
    done
    ;;
esac
