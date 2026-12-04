#!/bin/bash
# Main menu (Super+Space): apps, capture, share, toggles, style, to do (reminders +
# intentions), digital wellbeing (ActivityWatch dashboard), keybindings, system.
# Nested rofi menus; Esc in a submenu goes back. Idea from Omarchy's menu
# (https://github.com/omacom/omarchy, MIT). Usage: menu.sh [submenu]

theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi"
scripts="$HOME/.config/hypr/scripts"

pick() { # pick <prompt> <items...>: prints the chosen line, fails on Esc
  printf '%s\n' "${@:2}" | rofi -dmenu -i -p "$1" -theme "$theme"
}
back() { exec "$0"; }

capture() {
  case $(pick "Capture" "󰩭  Screenshot: region" "󰹑  Screenshot: screen" "󰖯  Screenshot: window" \
    "󰏫  Screenshot: region, then edit" "󰊄  Copy text from screen" "󰐲  Read a QR code" "󰈊  Color picker" "󰑊  Screen recording: start / stop") in
    *"region, then edit") hyprshot -m region --raw | satty --filename - ;;
    *region)   "$scripts/screenshot.sh" region ;;
    *screen)   "$scripts/screenshot.sh" output ;;
    *window)   "$scripts/screenshot.sh" window ;;
    *text*)    "$scripts/ocr.sh" ;;
    *QR*)      "$scripts/qr.sh" ;;
    *Color*)   hyprpicker -a ;;
    *recording*) "$scripts/record.sh" ;;
    *) back ;;
  esac
}

toggle() {
  idle=$(pgrep -x hypridle >/dev/null && echo on || echo off)
  case $(pick "Toggle" "󰖚  Night light" "󰂛  Do not disturb" "󰍜  Top bar" "󰒲  Idle lock (now: $idle)" \
    "󱄄  Screensaver" "󰂵  Window transparency" "󰍉  Reset zoom" "󰾆  Performance mode" "󰊓  Full-screen desktop" "󰂯  Bluetooth" "󰍬  Microphone" "󰓅  Power profile") in
    *Night*)   "$scripts/nightlight.sh" ;;
    *disturb)  swaync-client -d >/dev/null && pkill -RTMIN+8 waybar ;;
    *bar)      pkill -SIGUSR1 waybar ;;
    *Idle*)    if [[ $idle == on ]]; then pkill -x hypridle; notify-send -a Idle "Idle lock off" "The screen won't lock or turn off by itself"
               else hypridle >/dev/null 2>&1 & disown; notify-send -a Idle "Idle lock on" "Locks after 5 minutes"; fi ;;
    *Screensaver) "$scripts/screensaver.sh" toggle ;;
    *transparency) hyprctl dispatch 'hl.dsp.window.tag({ tag = "transparent" })' >/dev/null ;;
    *zoom)     hyprctl dispatch 'function() hl.config({ cursor = { zoom_factor = 1 } }) end' >/dev/null ;;
    *Performance*) hyprctl dispatch performance_toggle >/dev/null ;;
    *Full-screen*) hyprctl dispatch fullscreen_desktop_toggle >/dev/null ;;
    *Bluetooth) if bluetoothctl show | grep -q 'Powered: yes'; then bluetoothctl power off >/dev/null && notify-send -a Bluetooth "Bluetooth off"
                else bluetoothctl power on >/dev/null && notify-send -a Bluetooth "Bluetooth on"; fi ;;
    *Microphone) "$scripts/mic-mute.sh" ;;
    *"Power profile") "$scripts/power-profile.sh" ;;
    *) back ;;
  esac
}

style() {
  case $(pick "Style" "󰏘  Theme" "󰸉  Next wallpaper (this theme)" "󰸉  Pick any wallpaper (waypaper)" "󰑓  Wallpaper follows theme: on/off" "󰏘  Recolor a picture for every theme" "󰛖  Text size") in
    *Theme)     "$HOME/.config/theme/theme.sh" ;;
    *Next*)     "$HOME/.config/theme/theme.sh" wallpaper next ;;
    *waypaper*) waypaper ;;
    *follows*)  "$HOME/.config/theme/theme.sh" wallpaper follow toggle ;;
    *"Text size") "$HOME/.config/hypr/scripts/textsize.sh" ;;
    *Recolor*)  f=$(zenity --file-selection --title "Picture to recolor for every theme" \
                  --file-filter "Images | *.jpg *.jpeg *.png *.webp *.JPG *.PNG") || exit 0
                notify-send -a Theme "Recoloring for every theme…" "About 15 seconds"
                "$HOME/.config/theme/theme.sh" wallpaper recolor "$f" --all >/dev/null &&
                  notify-send -a Theme "Done" "Each theme has a recolored copy; Super+Ctrl+W cycles them" ;;
    *) back ;;
  esac
}

main() {
  case $(pick "Menu" "󰀻  Apps" "󰄀  Capture" "󰒖  Share" "󰔡  Toggle" "󰏘  Style" "󰄲  To do" "󰋕  Digital Wellbeing" "󰌌  Keybindings" "󰁨  Fix it" "󰐥  System") in
    *Apps)        exec bash "$HOME/.config/rofi/launcher.sh" ;;
    *Capture)     capture ;;
    *Share)       exec "$scripts/share.sh" ;;
    *Toggle)      toggle ;;
    *Style)       style ;;
    *"To do")     case $(pick "To do" "󰀠  Remind me at a time…" "󰄉  See / cancel reminders" "󰐕  Add something I mean to do" "󰄲  Open my list") in
                    *"at a time…") exec "$scripts/reminder.sh" set ;;
                    *reminders)    exec "$scripts/reminder.sh" list ;;
                    *"mean to do") exec "$scripts/intentions.sh" add ;;
                    *list)         exec xdg-open "obsidian://open?vault=understanding&file=Categories%2FIntentions" ;;
                    *) back ;;
                  esac ;;
    *"Digital Wellbeing") if systemctl --user is-active --quiet aw-server; then exec xdg-open http://localhost:5600
                  else notify-send -a ActivityWatch "ActivityWatch isn't running" "systemctl --user start aw-server awatcher"; fi ;;
    *Keybindings) exec "$scripts/keybinds.sh" ;;
    *"Fix it")    exec "$scripts/fixit.sh" ;;
    *System)      exec "$scripts/powermenu.sh" ;;
  esac
}

case ${1:-main} in
  capture) capture ;; toggle) toggle ;; style) style ;; *) main ;;
esac
