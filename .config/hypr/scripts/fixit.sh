#!/bin/bash
# Fix it (Super+Space -> Fix it): one-click recovery for things that break.
# Ideas from Omarchy's omarchy-restart-wifi / -audio / -bluetooth / -app
# (https://github.com/basecamp/omarchy, MIT).
#
#   Wi-Fi      unblock it, turn networking and the radio on, rescan (no password)
#   Audio      restart PipeWire and WirePlumber (user services, no password)
#   Bluetooth  unblock it, then restart the bluetooth service (asks for your password
#              in a small terminal: there's no polkit agent for a pop-up)
#   App        close the focused app and start it again (asks first)

theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi"
pick() { printf '%s\n' "${@:2}" | rofi -dmenu -i -p "$1" -theme "$theme"; }
say() { notify-send -a "Fix it" "$@"; }

wifi() {
  rfkill unblock wifi
  nmcli networking on 2>/dev/null
  nmcli radio wifi on
  nmcli device wifi rescan 2>/dev/null
  if LC_ALL=C rfkill --raw --noheadings --output TYPE,HARD list | grep -qx 'wlan blocked'; then
    say -u critical "Wi-Fi is blocked by a hardware switch" "Software can't undo this: check the laptop's Wi-Fi key or switch"
  else
    say "Wi-Fi restarted" "Unblocked, radio on, rescanning for networks"
  fi
}

audio() {
  if systemctl --user restart wireplumber pipewire pipewire-pulse; then
    say "Audio restarted" "PipeWire and WirePlumber are running again"
  else
    say -u critical "Audio restart failed" "See: journalctl --user -u pipewire -u wireplumber"
  fi
}

bluetooth() {
  rfkill unblock bluetooth
  exec "$HOME/.config/waybar/scripts/tui.sh" sh -c \
    'echo "Restarting Bluetooth (needs your password)"; sudo systemctl restart bluetooth && echo "Done." || echo "Failed."; sleep 2'
}

app() {
  local win pid class cmd
  win=$(hyprctl activewindow -j)
  pid=$(jq -r '.pid // empty' <<<"$win"); class=$(jq -r '.class // empty' <<<"$win")
  [[ -n $pid && $pid -gt 0 ]] || { say "No app is focused"; exit 0; }
  # the command line it was started with, to start it the same way again
  mapfile -d '' -t cmd </proc/"$pid"/cmdline
  [[ ${#cmd[@]} -gt 0 ]] || { say "Can't tell how $class was started"; exit 1; }
  # AppImages (Obsidian, Timelines) run from a temporary mount that goes away when
  # they close: start the AppImage file itself again instead
  local appimage
  appimage=$(tr '\0' '\n' </proc/"$pid"/environ 2>/dev/null | sed -n 's/^APPIMAGE=//p')
  [[ -n $appimage ]] && cmd=("$appimage" "${cmd[@]:1}")
  [[ $(pick "Restart $class? Unsaved work is lost" "Yes, restart $class" "No") == Yes* ]] || exit 0
  kill "$pid"
  for _ in {1..20}; do kill -0 "$pid" 2>/dev/null || break; sleep 0.25; done
  kill -0 "$pid" 2>/dev/null && kill -9 "$pid"
  setsid "${cmd[@]}" >/dev/null 2>&1 &
  say "Restarted $class"
}

case $(pick "Fix it" "󰖩  Wi-Fi: unblock, turn on, rescan" "󰕾  Audio: restart PipeWire" \
  "󰂯  Bluetooth: unblock and restart" "󰜉  Restart the focused app") in
  *Wi-Fi*)     wifi ;;
  *Audio*)     audio ;;
  *Bluetooth*) bluetooth ;;
  *app)        app ;;
  *)           exec "$HOME/.config/hypr/scripts/menu.sh" ;;   # Esc: back to the menu
esac
