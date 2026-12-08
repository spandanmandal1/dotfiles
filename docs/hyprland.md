# Hyprland

[← README](../README.md)

## Hyprland

```bash
Hyprland --verify-config 2>&1 | tail -1            # must say: config ok
hyprctl configerrors                               # empty = fine
```

- New module: create `modules/<name>.lua`, add `require("modules.<name>")` to `hyprland.lua`.
- `hyprctl dispatch` takes Lua: `hyprctl dispatch 'hl.dsp.exit()'`.
- Docs: https://wiki.hypr.land/configuring/
- Give every bind a description (the `bind()` helper in `keybinding.lua`): `Super+F1` lists them.

### Look borrowed from Omarchy

Animations (`modules/animation.lua`: windows pop in, short fades, instant workspace switch), the window-group tab bar (`modules/decoration.lua`), notification pop-ups (`swaync/themes/nova-dark/notifications.css`: flat, 2px accent border), the launcher and every rofi menu (`rofi/style.rasi`: one bordered box, search line, plain list; the older banner style with `rofi/images/img.jpg` is in git history) and Alacritty's font (JetBrains Mono Nerd Font, 14px padding) follow Omarchy. Corners stay slightly rounded (4px) to match the windows.

### Features borrowed from Omarchy

Some binds, scripts and bar behavior are adapted from [Omarchy](https://github.com/omacom/omarchy) (MIT, Copyright (c) David Heinemeier Hansson); those lines say "(Omarchy)". Only the ideas and small pieces of code were copied: nothing here depends on Omarchy, its package repo or its servers. Omarchy's own key layout wasn't copied, only binds on keys that were free here.

| Keys | What |
|---|---|
| `Super+F1` | All keybindings (rofi); type to search, **Enter runs the selected one** (rows that stand for several keys, like workspaces 1…0, just show the keys). `bind()` in `keybinding.lua` keeps each action by its description; `keybinds.sh` runs it with `hyprctl eval 'run_bind("…")'` |
| `Super+Shift+Return` / `Super+E` | Terminal / Thunar open in the focused terminal's folder (else `~`): `hypr/scripts/terminal-cwd.sh` reads the shell's folder from `/proc` |
| `Super+Shift+B / O / M` | Firefox / Obsidian / Telegram: focus the open window (on any workspace) instead of starting a second copy (`hypr/scripts/launch-or-focus.sh <class> <command>`) |
| `Super+Shift+T`, bar clicks (btop, nmtui, bluetui) | Terminal tools focus their open window instead of opening a second one (`waybar/scripts/tui.sh`: class `tui-float-<tool>`). btop (also the `btop` / `htop` aliases) runs through `hypr/scripts/btop.sh`: if you changed a setting in its menu, closing it shows a notification with the changes and **Keep** (commit `btop.conf`, not pushed) / **Undo** |
| `Super+C / V / X / A` | Copy / paste / cut / select all, also in terminals (sends Ctrl+Shift+C/V there) |
| ``Super+` `` | Drop-down terminal (`modules/console.lua`); ``Super+Shift+` `` moves a window into it |
| `Super+Tab`, `Super+Shift+Tab`, `Super+Ctrl+Tab` | Next / previous / last-used workspace |
| `Alt+Tab`, `Alt+Shift+Tab` | Cycle windows on the workspace |
| `Super+Shift+S`, `Super+S` | Scratchpad: park the window out of sight (you stay where you are), then pop it up over any workspace and hide it again. Switching workspace hides it (`hide_special_on_workspace_change`), as does the drop-down terminal |
| `Super+Ctrl+Shift+C` | Close all windows on every workspace, after a Yes/No (`hypr/scripts/close-all.sh`; `--yes` skips the question). Apps get a normal close, so editors still ask about unsaved work; terminals close at once |
| `Super+Arrows`, `Super+Shift+Arrows` | Focus / swap in a direction (next to J/K) |
| `Super+G`, `Super+Alt+G`, `Super+Alt+Tab`, `Super+Alt+Arrows` | Group windows as tabs, leave the group, next tab, join a group |
| `Super+Backspace` | Window transparency on/off (tag `transparent`, rule in `windowrules.lua`) |
| `Super+Shift+Backspace` | Gaps and borders on/off |
| `Super+Shift+Space` | Hide / show the bar |
| Super+Space → Capture | Edit a region screenshot in satty, copy text from the screen (OCR, tesseract English only), color picker (hyprpicker), read a QR code: copied to the clipboard only, never shown in the notification, since QR codes often hold 2FA secrets or Wi-Fi passwords (`hypr/scripts/qr.sh`, zbar from pacman) |
| `Alt+Print` | Start / stop screen recording of the focused monitor with audio, to `~/Videos` |
| `Super+F5` | Night light on/off (hyprsunset 3000K) |
| `Super+Shift+W` | Omawrite (Markdown writer) |
| `Super+Ctrl+L` | Lock screen (hyprlock, `hypr/hyprlock.conf`) |
| `Super+Escape` | Power menu: lock, suspend, log out, restart, shut down, reboot to BIOS (`systemctl reboot --firmware-setup`), firmware updates (`hypr/scripts/firmware-update.sh`, fwupd from pacman) (`hypr/scripts/powermenu.sh`) |
| `Super+,` / `Super+Alt+,` / `Super+Shift+,` | Notification: run its action / dismiss latest / dismiss all |
| `Print`, `Super+Print`, `Super+Shift+Print` | Screenshot of a region / a monitor / a window: saved to `~/Pictures/screenshorts` and copied, then a notification with a thumbnail and an **Edit** button that opens it in satty (`hypr/scripts/screenshot.sh`; the button stays in the notification centre after the pop-up goes) |
| `Super+Space` | Menu (rofi, `hypr/scripts/menu.sh`): apps, capture, share, toggles (night light, DND, bar, keep awake, transparency, zoom), style, to do (reminders and intentions), wellbeing (ActivityWatch dashboard), keybindings, system. Esc in a submenu goes back |
| Any rofi list (launcher, menu, clipboard, emoji…) | Typing filters forgivingly: letters only have to appear in order, so typos like `obsdian` or `kep awk` still find Obsidian or Keep awake; best match first, and with nothing typed the order stays as listed (`rofi/style.rasi`: `matching`, `sort`) |
| `Super+Space` → Fix it | Wi-Fi (unblock, radio on, rescan), audio (restart PipeWire/WirePlumber), Bluetooth (unblock, `sudo systemctl restart bluetooth` in a small terminal: no polkit agent), restart the focused app (asks first; AppImages restart from their file) (`hypr/scripts/fixit.sh`) |
| `Super+Alt+O` | Pop the window out: float 1300x900, centered, pinned on every workspace (e.g. a video); again to put it back |
| `Super+Ctrl+R` | Reminder: a guided menu: pick *5 minutes … 2 hours*, *At a specific time…* or *Other duration…* (or type a time into the list), then type what to be reminded of. Times can be written naturally: `25`, `25 min`, `1h30m`, `2 hours`, `17:45`, `5pm`. List and cancel: Super+Space → To do (`hypr/scripts/reminder.sh`; transient systemd timers, gone after a reboot; alarm icon on the bar while one is set) |
| Super+Space → Toggle | Performance mode: blur, shadows and animations off/on (`hypr/modules/performance.lua`; kept across reloads via `~/.local/state/hypr/performance-mode`) |
| `Super+Ctrl+F` | Tiled fullscreen: the app goes into its fullscreen mode (browser without tabs/toolbar, video without controls) but stays in its tile; again to go back (`hypr/scripts/tiled-fullscreen.sh`) |
| Super+Space → Toggle | Full-screen desktop: bar and gaps off together, again to restore. Also there: do not disturb, reset zoom |
| `Alt+Shift+L` / `Alt+Shift+D` | With a browser focused: copy the page's URL / download its video with yt-dlp into `~/Videos` (`hypr/scripts/browser-url.sh` sends Ctrl+L, Ctrl+C, Esc; logs: `journalctl --user -u 'video-dl-*'`) |
| `Super+Ctrl+E` | Emoji picker (rofi-emoji plugin; Enter types it into the focused window, Shift+Enter shows more actions such as copy) |
| `Super+Ctrl+Z` / `Super+Ctrl+Alt+Z` | Zoom in around the cursor (repeat for more) / reset to normal size (also Super+Space → Toggle → Reset zoom) |
| `Super+Ctrl+S` | Share via LocalSend: clipboard, files, folder, or open it to receive; also *Wi-Fi QR code*, which shows the current network as a QR code a phone can scan to join (`hypr/scripts/wifi-qr.sh`, also right-click the bar's network icon) (`hypr/scripts/share.sh`; localsend-bin from the AUR, zenity picks files) |

Text size: **Super+Space → Style → Text size** (or `textsize 125`, `textsize up`/`down`) scales GTK apps, the bar, Alacritty, kitty and rofi together from one percentage (`hypr/scripts/textsize.sh`, from Omarchy's idea). GTK apps and the bar follow `text-scaling-factor` (the bar's font sizes are in pt for that); the terminals and rofi import files from `~/.local/state/textsize/` (at 100%: terminals 16, rofi 12). `home.nix` writes 100% once on a new machine.

Crash alerts: the user service `crash-watch` (`home.nix`, `hypr/scripts/crash-watch.sh`) follows the journal and notifies when one of your programs crashes ("<name> crashed (SIGSEGV)", details with `coredumpctl info <pid>`) or the kernel kills it for running out of memory. Once a minute per program at most; quiet while Hyprland isn't running (logout). Silence a program with `CRASH_IGNORE` in the service. Logs: `journalctl --user -u crash-watch`.

Low battery: a user timer (`battery-warn` in `home.nix`, `hypr/scripts/battery-warn.sh`) notifies at 10% and again at 5% while discharging. Logs: `journalctl --user -u battery-warn`.

Idle (`hypr/hypridle.conf`, hypridle started in autostart): screensaver after 2.5 minutes, lock after 5, screen off 30 s later, and lock before suspend. The screensaver (`hypr/scripts/screensaver.sh`, idea from Omarchy) is a black full-screen terminal per monitor playing a random `tte` animation of the time; any key or focusing another window ends it, and locking closes it (hypridle's `lock_cmd` runs `screensaver.sh stop`), so unlocking goes straight back to your windows. **Keep awake** (coffee cup in the bar's `‹` drawer, or Super+Space → Toggle) skips the screensaver, lock and screen off until you turn it off; a coffee cup sits by the clock while it's on (click it to turn off). Closing the lid still locks: `hypr/scripts/keep-awake.sh` restarts hypridle with `hypridle-awake.conf`, which only locks before suspend. Every login starts with it off. Turn it off/on in Super+Space → Toggle → Screensaver; try it with `~/.config/hypr/scripts/screensaver.sh force`. Key repeat is 40/s after 250 ms (`input.lua`), as in Omarchy. hyprlock, hypridle and satty come from pacman; hyprlock and hypridle still use the classic `.conf` format, not Lua.

Bar: Omarchy's classic Waybar look (thin, full width, icons only; ported from Omarchy v3.8.4, its last Waybar release). Left: workspaces (scroll to switch); no launcher icon, apps are on Super+P / Super+Space. Center, as in Omarchy: status icons before the clock, then the clock (hover: calendar, click: date, scroll: other timezones, set in `timezones`), status icons that appear only while recording, night light, keep awake, a reminder or do-not-disturb is on (click one to turn it off), an update icon while pacman or AUR updates are waiting (`waybar/scripts/updates.sh`, checked every 3 hours with `checkupdates` from pacman `pacman-contrib`; hover: count, click: runs `update` in a floating terminal), and now playing when a player is running (click: play/pause, middle: next, scroll: previous/next). Right: icons appear only when they matter, and hovering the `‹` arrow slides out all the controls (Bluetooth, mic, brightness, keep awake, power profile, CPU), faded when off, with their usual clicks. Tray apps (only when an app is in the tray), Bluetooth (only while on; click: `bluetui`, right-click: off), microphone (only while live, in red; click: mute), audio (click: pavucontrol, right-click: mute, scroll: volume), network (click: `nmtui`), power profile (only when not balanced; click: cycle), battery (hover: time left, click: percentage). Brightness is on the brightness keys and CPU/btop on `Super+Shift+T`. Turn Bluetooth on, unmute the mic or change the power profile from **Super+Space → Toggle** (or the mic key).

Wi-Fi sign-in pages (hotels, colleges, airports) open by themselves: `hypr/scripts/portal-watch.sh` (started in autostart) watches NetworkManager, and when it reports a captive portal opens `http://neverssl.com` in the browser, so the network's login page shows up; it notifies once you're online.

Volume, brightness and media keys (and bar scrolling) show a pop-up from swayosd (Nix; `swayosd-server` starts in hypr autostart, style in `.config/swayosd/`). Volume is capped at 100% there (`max_volume`).

Power profiles come from TLP's own daemon (`tlp-pd`, pacman), which offers the standard power-profiles D-Bus API on top of TLP. Don't install `power-profiles-daemon`: it conflicts with TLP.

Omawrite comes from the AUR (`paru -S omawrite`), hyprpicker from pacman. Omawrite reads Omarchy's theme file if it exists, so the theme switcher writes the current palette to `~/.local/state/omarchy/current/theme/colors.toml`.
