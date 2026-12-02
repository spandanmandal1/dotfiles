#!/bin/bash
# Firewall (ufw), set up like Omarchy's: block everything incoming, allow everything
# outgoing, and open only what this laptop uses. System-wide, so it needs root:
#
#   sudo pacman -S ufw      # once
#   sudo ./firewall.sh      # applies these rules (re-running resets to exactly these)
#   sudo ufw status verbose # see what's open
#   sudo ufw disable        # turn it off again
#
# Note: Docker writes its own rules, so ports published with `docker run -p` bypass ufw.

set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run as root: sudo $0"; exit 1; }
command -v ufw >/dev/null || { echo "Install ufw first: sudo pacman -S ufw"; exit 1; }

ufw --force reset >/dev/null          # start clean (ufw keeps a backup of the old rules)
ufw default deny incoming
ufw default allow outgoing

ufw allow 53317 comment 'LocalSend'
ufw allow 22000 comment 'Syncthing'
ufw allow 21027/udp comment 'Syncthing discovery'
ufw allow 5353/udp comment 'mDNS: printers and devices on the network'
# KDE Connect (installed, not in use): uncomment to allow
# ufw allow 1714:1764/tcp comment 'KDE Connect'
# ufw allow 1714:1764/udp comment 'KDE Connect'

ufw --force enable
systemctl enable --now ufw.service
ufw status verbose
