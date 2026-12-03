#!/bin/bash
# Notify when one of your programs crashes (core dump) or the kernel kills one for
# running out of memory. Idea from Omarchy's omarchy-crash-watch
# (https://github.com/basecamp/omarchy, MIT). Runs as the user service crash-watch
# (home.nix). Logs: journalctl --user -u crash-watch
#
# Follows the journal for two kinds of messages:
#   - systemd-coredump's "dumped core" entry (MESSAGE_ID below), for your own UID
#   - the kernel's "Out of memory: Killed process <pid> (<name>)", for your own UID
# Each program is announced at most once a minute (crash loops), and nothing is
# announced while Hyprland isn't running (apps crashing during logout/shutdown).
# CRASH_IGNORE="regex" skips program names (set it in the service's Environment).

coredump_id=fc2e22bc6ee647b6b90729ab34a250b1
uid=$(id -u)
declare -A last

journalctl -f -n0 -q -o json --grep 'dumped core|Out of memory: Killed process' \
    MESSAGE_ID=$coredump_id + _TRANSPORT=kernel 2>/dev/null |
  jq --unbuffered -r --arg uid "$uid" '
    if .COREDUMP_COMM then
      select(.COREDUMP_UID == $uid) | ["crash", .COREDUMP_COMM, (.COREDUMP_SIGNAL_NAME // "signal"), .COREDUMP_PID] | @tsv
    else
      (.MESSAGE | capture("Killed process (?<pid>[0-9]+) \\((?<name>[^)]+)\\).*UID:(?<u>[0-9]+)")?)
      | select(.u == $uid) | ["oom", .name, "-", .pid] | @tsv
    end' |
  while IFS=$'\t' read -r kind name sig pid; do
    pgrep -x Hyprland >/dev/null || continue
    [[ -n ${CRASH_IGNORE:-} && $name =~ $CRASH_IGNORE ]] && continue
    now=$(date +%s)
    (( now - ${last[$name]:-0} < 60 )) && continue
    last[$name]=$now
    if [[ $kind == crash ]]; then
      notify-send -a "Crash" -u critical "$name crashed ($sig)" "Details: coredumpctl info $pid"
    else
      notify-send -a "Crash" -u critical "$name was closed: out of memory" "The kernel stopped it to free memory (PID $pid)"
    fi
    echo "$kind: $name $sig (pid $pid)"
  done
