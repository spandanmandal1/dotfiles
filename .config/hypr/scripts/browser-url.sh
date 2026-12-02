#!/bin/bash
# Alt+Shift+L / Alt+Shift+D (keybinding.lua), with a browser window focused:
#   browser-url.sh copy      copy the page's address (shown in a notification)
#   browser-url.sh download  download the page's video with yt-dlp into ~/Videos
# The address is copied by sending the browser Ctrl+L, Ctrl+C, Esc through Hyprland.
# Idea from Omarchy. The download runs as a transient systemd unit, so it keeps going
# if you close things; logs: journalctl --user -u 'video-dl-*'

case $(hyprctl activewindow -j | jq -r .class) in
  firefox | librewolf | google-chrome | chromium) ;;
  *) notify-send -a Browser "Focus a browser window first"; exit 1 ;;
esac

key() { # key <mods> <key>: press and release on the focused window
  hyprctl dispatch "hl.dsp.send_key_state({ mods = \"$1\", key = \"$2\", state = \"down\" })" >/dev/null
  sleep 0.05
  hyprctl dispatch "hl.dsp.send_key_state({ mods = \"$1\", key = \"$2\", state = \"up\" })" >/dev/null
  sleep 0.2
}
sleep 0.2          # let go of Alt+Shift first
key CTRL L         # focus the address bar
key CTRL C         # copy the address
key "" Escape      # back to the page
url=$(wl-paste -n 2>/dev/null)
if [[ ! $url =~ ^https?:// ]]; then
  notify-send -a Browser "Couldn't read the page address" "Click into the page and try again"
  exit 1
fi

case $1 in
  copy)
    notify-send -a Browser "URL copied" "$url" ;;
  download)
    notify-send -a Video "Downloading video" "$url"
    mkdir -p "$HOME/Videos"
    # absolute paths: systemd units don't get the shell's PATH
    systemd-run --user --quiet --collect --unit="video-dl-$(date +%s)" \
      --description="Video download: $url" \
      bash -c '
        if "$1" --no-playlist -o "$HOME/Videos/%(title).80s [%(id)s].%(ext)s" "$3"; then
          "$2" -a Video "Video downloaded" "Saved to ~/Videos"
        else
          "$2" -u critical -a Video "Video download failed" "$3 (journalctl --user -u video-dl-*)"
        fi' _ "$(command -v yt-dlp)" "$(command -v notify-send)" "$url" ;;
  *) echo "usage: browser-url.sh copy|download" >&2; exit 1 ;;
esac
