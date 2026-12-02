#!/bin/bash
# Reminders (Omarchy): reminder.sh set (Super+Ctrl+R) | list (Super+Ctrl+Alt+R)
#   set:  type "25 tea", "1h30m call", or "17:45 leave". A bare number means minutes.
#   list: pending reminders; pick one to cancel it, or "Clear all".
# Each reminder is a transient systemd user timer (reminder-*.timer), so it survives
# closing the terminal; it doesn't survive a reboot. The bar shows an alarm icon while any is set.

theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi"
notify=$(command -v notify-send)

case ${1:-set} in
  set)
    input=$(rofi -dmenu -p "Remind" -mesg "25 tea · 1h30m call · 17:45 leave" -theme "$theme" </dev/null) || exit 0
    when=${input%% *}
    msg=${input#"$when"}; msg=${msg# }; msg=${msg:-Reminder}
    if [[ $when =~ ^[0-9]+$ ]]; then
      timer=(--on-active="${when}m"); human="in $when min"
    elif [[ $when =~ ^([0-9]+[hms])+$ ]]; then
      timer=(--on-active="$when"); human="in $when"
    elif [[ $when =~ ^([01]?[0-9]|2[0-3]):[0-5][0-9]$ ]]; then
      timer=(--on-calendar="$when"); human="at $when"
    else
      notify-send -a Reminder "Couldn't read \"$input\"" "Start with minutes (25), a span (1h30m) or a time (17:45)"
      exit 1
    fi
    systemd-run --user --quiet --unit="reminder-$(date +%s%N)" --description="$msg" \
      --timer-property=AccuracySec=1s "${timer[@]}" \
      "$notify" -u critical -a Reminder "Reminder" "$msg"
    notify-send -a Reminder "Reminder set $human" "$msg"
    pkill -RTMIN+8 waybar ;;
  list)
    # next run time from list-timers' JSON (microseconds): it covers both "in 25 min"
    # (monotonic) and "at 17:45" (calendar) timers, which keep it in different fields
    mapfile -t rows < <(systemctl --user list-timers 'reminder-*' -o json --no-pager |
      jq -r 'sort_by(.next) | .[] | "\(.next)\t\(.unit)"')
    if ((${#rows[@]} == 0)); then
      notify-send -a Reminder "No reminders set" "Super+Ctrl+R sets one"
      exit 0
    fi
    lines=()
    for r in "${rows[@]}"; do
      u=${r#*$'\t'}
      desc=$(systemctl --user show -p Description --value "${u%.timer}.service")
      lines+=("$(date -d "@$((${r%%$'\t'*} / 1000000))" +%H:%M)  $desc	$u")
    done
    choice=$( (printf '%s\n' "${lines[@]}"; printf 'Clear all\t*\n') |
      rofi -dmenu -i -p "Cancel" -display-columns 1 -display-column-separator $'\t' -theme "$theme") || exit 0
    [[ $choice == *$'\t'* ]] || exit 0   # nothing picked
    target=${choice##*$'\t'}
    if [[ $target == '*' ]]; then
      systemctl --user stop 'reminder-*.timer'
      notify-send -a Reminder "All reminders cleared"
    else
      systemctl --user stop "$target"
      notify-send -a Reminder "Reminder cancelled" "${choice%%$'\t'*}"
    fi
    pkill -RTMIN+8 waybar ;;
  *) echo "usage: reminder.sh set|list" >&2; exit 1 ;;
esac
