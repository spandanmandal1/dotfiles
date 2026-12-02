#!/bin/bash
# Cycle the power profile: balanced -> performance -> power-saver -> balanced
# (Super+Space -> Toggle -> Power profile). Uses tlp-pd's power-profiles D-Bus API,
# like the bar icon did. The bar shows an icon only when the profile isn't balanced.

bus=(net.hadess.PowerProfiles /net/hadess/PowerProfiles net.hadess.PowerProfiles ActiveProfile)
now=$(busctl get-property "${bus[@]}" | cut -d'"' -f2)
case $now in
  balanced) next=performance ;;
  performance) next=power-saver ;;
  *) next=balanced ;;
esac
busctl set-property "${bus[@]}" s "$next" && notify-send -a Power "Power profile: $next"
