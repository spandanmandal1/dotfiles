# Services: Syncthing, ActivityWatch, noisy, firewall

[← README](../README.md)

## Notes backup (Syncthing)

Notes aren't in this repo (they're data, not config); Syncthing (pacman, user service) copies them to the phone (NothingPhone). The other vaults (mindBase, yama) aren't synced, by choice. Set up in Syncthing itself (`~/.local/state/syncthing`, or the web UI at http://localhost:8384), not in `home.nix`:

| Folder | Laptop path | Laptop side | Phone side |
|---|---|---|---|
| Obsidian Vault | `~/Documents/Obsidian/understanding` | send & receive, 30-day staggered versioning | send & receive (edit on the phone too) |
| Timelines (folder ID `timelines-backup`) | `~/.config/timelines/timelines` | send only | receive only + versioning |

"Send only" means nothing on the phone can change or delete the laptop's copy; versioning keeps old versions of changed or deleted files (in each folder's `.stversions/`). Check it's working: http://localhost:8384 shows each folder "Up to Date" and the phone "Connected". New machine: install syncthing, `systemctl --user enable --now syncthing`, pair the phone, and create the same folders on the laptop first, then share them (the phone auto-accepts shared folders).

## ActivityWatch

Time tracking: which apps and windows you use, and when you're away. Dashboard: http://localhost:5600 (Firefox), or **Super+Space → Wellbeing**. Two user services in `home.nix` ("ActivityWatch"), both from Nix:

- `aw-server` (`aw-server-rust`): stores the data in `~/.local/share/activitywatch` (local only, not in this repo, not synced) and serves the dashboard.
- `awatcher`: tracks the focused window and AFK time on Wayland/Hyprland. It replaces the official `aw-watcher-window` / `aw-watcher-afk`, whose window watcher is X11-only and records nothing under Hyprland. That's why the official zip/AppImage isn't used. No tray app (`aw-qt`): the dashboard is enough.

Per-site browser tracking: the Firefox add-on "ActivityWatch - Open Source Time Tracker" (https://addons.mozilla.org/firefox/addon/aw-watcher-web/, the official `aw-watcher-web`; not "Web Watcher Plus", a third-party one). Installed by hand (Firefox isn't managed here); accept the consent in its options if asked. It shows up as the `aw-watcher-web-firefox_<host>` bucket.

```bash
systemctl --user status aw-server awatcher
journalctl --user -u aw-server -u awatcher     # logs (a "Connection refused" right at login is awatcher starting before the server; it retries)
systemctl --user stop awatcher                 # pause tracking until next login/switch
```

## noisy

Background traffic noise, run as a user service (`systemd.user.services.noisy` in `home.nix`).

```bash
nix flake update noisy                 # pull latest github:spandanmandal1/noisy, then switch
journalctl --user -u noisy -f          # logs
systemctl --user stop noisy            # pause until next login/switch
```

## Firewall

`firewall.sh` sets up ufw like Omarchy's firewall: everything incoming is blocked, everything outgoing allowed, and only these are open: LocalSend (53317), Syncthing (22000, 21027/udp) and mDNS (5353/udp, printers and devices). It's system-wide, so it's a script you run rather than part of `home.nix`:

```bash
sudo pacman -S ufw          # once
sudo ./firewall.sh          # apply (re-running resets to exactly these rules)
sudo ufw status verbose     # see what's open
```

To open something else: `sudo ufw allow <port>`, then add the same line to `firewall.sh` so a new machine gets it. Ports published with `docker run -p` bypass ufw (Docker writes its own rules).
