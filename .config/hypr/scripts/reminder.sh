#!/bin/bash
# Reminders (Omarchy idea): reminder.sh set (Super+Ctrl+R) | list (Super+Space -> To do)
#   set:  a guided menu: pick when ("5 minutes" … "2 hours", "At a specific time…",
#         "Other duration…"), then type what to be reminded of. Typed times are
#         forgiving: 25, 25m, 25 min, 1h30m, 1 hour 30, 90s, 17:45, 5pm, 5:30 pm.
#   list: pending reminders; pick one to cancel it, or "Clear all".
# Each reminder is a transient systemd user timer (reminder-*.timer), so it survives
# closing the terminal; it doesn't survive a reboot. The bar shows an alarm icon while any is set.

theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi"
notify=$(command -v notify-send)

# The rofi theme hides the prompt, so each step says what it wants as the hint inside
# the (widened) text field.
menu() { # menu <hint> <items...>: pick from a list (typing filters it)
  printf '%s\n' "${@:2}" | rofi -dmenu -i -p "" -theme "$theme" \
    -theme-str "entry { width: 420px; placeholder: \"$1\"; }"
}
ask() { # ask <hint>: a plain text box with the hint inside it
  rofi -dmenu -p "" -theme "$theme" \
    -theme-str "listview { enabled: false; } entry { width: 420px; placeholder: \"$1\"; }" </dev/null
}

# parse_time <text>: prints "active <systemd span>|in …" or "calendar HH:MM|at HH:MM", or fails
parse_time() {
  python3 -I - "$1" <<'EOF'
import re, sys
t = sys.argv[1].strip().lower()
t = re.sub(r"^(in|after)\s+", "", t)
m = re.fullmatch(r"(\d{1,2})(?::(\d{2}))?\s*(am|pm)?", t)
if m and (m.group(2) or m.group(3)):              # a clock time: 17:45, 5pm, 5:30 pm
    h, mi, ap = int(m.group(1)), int(m.group(2) or 0), m.group(3)
    if ap == "pm" and h < 12: h += 12
    if ap == "am" and h == 12: h = 0
    if h < 24 and mi < 60:
        print(f"calendar {h:02d}:{mi:02d}|at {h:02d}:{mi:02d}"); sys.exit(0)
    sys.exit(1)
units = {"h": 3600, "hr": 3600, "hrs": 3600, "hour": 3600, "hours": 3600,
         "m": 60, "min": 60, "mins": 60, "minute": 60, "minutes": 60,
         "s": 1, "sec": 1, "secs": 1, "second": 1, "seconds": 1}
parts = re.findall(r"(\d+)\s*([a-z]*)", t)
if not parts or re.sub(r"[\d\sa-z]", "", t):
    sys.exit(1)
total, last = 0, None
for n, u in parts:
    if u == "":                                    # bare number: minutes, or minutes after "1h"
        u = "m"
    if u not in units: sys.exit(1)
    total += int(n) * units[u]
if total <= 0: sys.exit(1)
h, r = divmod(total, 3600); mi, sec = divmod(r, 60)
human = " ".join(x for x in [f"{h} h" if h else "", f"{mi} min" if mi else "", f"{sec} s" if sec else ""] if x)
print(f"active {total}s|in {human}")
EOF
}

case ${1:-set} in
  set)
    choice=$(menu "Remind me in… (pick, or type e.g. 25 min)" "5 minutes" "10 minutes" "15 minutes" "30 minutes" "1 hour" "2 hours" \
      "At a specific time…" "Other duration…") || exit 0
    case $choice in
      "At a specific time…") when=$(ask "At what time? (e.g. 17:45 or 5pm)") || exit 0 ;;
      "Other duration…")     when=$(ask "Remind me in… (e.g. 25 min, 1h30m)") || exit 0 ;;
      *)                     when=$choice ;;   # a preset, or a time typed straight into the list
    esac
    if ! parsed=$(parse_time "$when"); then
      notify-send -a Reminder "Couldn't read \"$when\"" "Try 25, 90 min, 1h30m, 17:45 or 5pm"
      exit 1
    fi
    spec=${parsed%%|*}; human=${parsed#*|}
    msg=$(ask "Remind me to…") || exit 0
    msg=${msg:-Reminder}
    if [[ $spec == calendar* ]]; then timer=(--on-calendar="${spec#calendar }"); else timer=(--on-active="${spec#active }"); fi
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
