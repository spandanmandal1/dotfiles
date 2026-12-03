#!/bin/bash
# Screenshot (Print, Super+Print, Super+Shift+Print): saved to $HYPRSHOT_DIR and copied, as
# before, then one notification with a thumbnail and an "Edit" button that opens it in
# satty (annotate, crop; Ctrl+S saves a copy, Ctrl+C copies). Idea from Omarchy's
# omarchy-cmd-screenshot (https://github.com/basecamp/omarchy, MIT).
#   screenshot.sh region | output | window   (more than one: passed as several -m)

dir=${HYPRSHOT_DIR:-$HOME/Pictures}
mkdir -p "$dir"
name="$(date +%Y-%m-%d-%H%M%S)_hyprshot.png"
modes=()
for m in "${@:-region}"; do modes+=(-m "$m"); done

hyprshot "${modes[@]}" -o "$dir" -f "$name" --silent
[[ -f $dir/$name ]] || exit 0   # Escape while selecting: nothing saved, nothing to say

# waits for a click (or the notification to time out); only "Edit" does anything
action=$(notify-send -a Screenshot -i "$dir/$name" -A edit=Edit \
  "Screenshot saved and copied" "$name")
[[ $action == edit ]] && exec satty --filename "$dir/$name"
