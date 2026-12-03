#!/bin/bash
# Wi-Fi sign-in pages (hotels, colleges, airports) open by themselves.
# Idea from Omarchy's omarchy-network-captive-portal (https://github.com/basecamp/omarchy, MIT).
#
# NetworkManager checks connectivity when a network connects (and every few minutes):
# it reports "portal" when a login page intercepts the traffic. This watches for that,
# then opens http://neverssl.com in the default browser: a plain-http site that never
# redirects by itself, so the network's login page shows up instead. After you sign in,
# it says so once the connection is fully online.
# Started once per session from hypr/modules/autostart.lua.

state() { LC_ALL=C nmcli -t -f CONNECTIVITY general 2>/dev/null; }

handled=0
check() {
  if [[ $(state) == portal ]]; then
    (( handled )) && return
    handled=1
    notify-send -a Wi-Fi "This network needs you to sign in" "Opening its sign-in page in the browser"
    xdg-open http://neverssl.com >/dev/null 2>&1 &
    # wait (up to 15 minutes) for the sign-in to go through
    for _ in {1..180}; do
      sleep 5
      [[ $(LC_ALL=C nmcli networking connectivity check 2>/dev/null) == full ]] && {
        notify-send -a Wi-Fi "Signed in: you're online"; break; }
    done
  else
    handled=0    # next portal (another network, or this one asks again) opens again
  fi
}

# check once at start, then on every line nmcli monitor prints (each network change,
# including connectivity changes); one loop, so `handled` is shared
{ echo start; LC_ALL=C nmcli monitor 2>/dev/null; } | while read -r _; do check; done
