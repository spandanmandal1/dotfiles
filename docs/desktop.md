# Desktop: default apps, launcher, GPU, login screen, Bluetooth at boot

[← README](../README.md)

## Default apps

`xdg.mimeApps` in `home.nix` ("Default apps") writes `~/.config/mimeapps.list`: which app opens which file or link. It's read-only, so "set as default" in Thunar or Firefox can't save; change it in `home.nix`.

| Files / links | App |
|---|---|
| Web links, HTML, XML/RSS, JSON, GIF/SVG/AVIF | Firefox |
| PNG, JPEG, WebP, BMP, TIFF | sxiv |
| Video, audio, partial downloads | mpv (music library: mpd + ncmpcpp) |
| Text, Markdown, code, shell scripts | vim in Alacritty (`vim-alacritty.desktop`; scripts open, never run) |
| PDF / EPUB | zathura |
| Folders | Thunar |
| `mailto:`, email | Thunderbird |
| Magnet, `.torrent` | Transmission |
| `obsidian://`, `tg://`, `claude-cli://` | Obsidian, Telegram, Claude Code |

Types not listed use what the installed apps register (e.g. LibreOffice for Office files, Foliate for MOBI/comics). ZIP/TAR/7z are kept away from zathura's comic reader; there's no archive app.

## Launcher cleanup

`hiddenLauncherEntries` at the top of `home.nix` lists app-launcher entries to hide from rofi (Qt/Java developer tools, test tools, rofi's own entries). Each gets an override in `~/.local/share/applications` with `NoDisplay=true`; the program stays installed. To hide another one, add its id (the `.desktop` file name, from `ls /usr/share/applications ~/.nix-profile/share/applications`) and run `hms`; remove it from the list to bring the entry back. Xfce's own panels don't need listing: they are marked "Xfce only" and rofi already skips them under Hyprland.

## GPU

Apps run on the iGPU (the dGPU sleeps when unused). There are no dGPU launchers: they kept the dGPU awake for light apps (mostly Obsidian) and only fit this laptop. For heavy work, start the app on the dGPU from a terminal:

```bash
DRI_PRIME=1 kdenlive          # Mesa (AMD/Intel) hybrid; NVIDIA uses prime-run instead
```

## Login screen

SDDM (pacman) draws its login screen on Wayland with weston in kiosk mode, not Xorg, so no X server runs during your session. The setting is `etc/sddm.conf.d/10-wayland.conf` in this repo, copied into `/etc` once (it's a system file, so Home Manager can't place it):

```bash
sudo pacman -S weston
sudo install -Dm644 ~/dotfiles/etc/sddm.conf.d/10-wayland.conf /etc/sddm.conf.d/10-wayland.conf
```

It takes effect at the next login screen (log out, or reboot). The keyring still unlocks at login (PAM, `/etc/pam.d/sddm`, unchanged). `xorg-server` stays installed because Arch's sddm package depends on it; it just isn't started.

If the login screen ever doesn't come up: Ctrl+Alt+F3, log in on the text console, `sudo rm /etc/sddm.conf.d/10-wayland.conf && sudo systemctl restart sddm` (back to the X11 login screen). SDDM calls its Wayland mode experimental.

## Bluetooth off at boot

BlueZ turns every Bluetooth adapter on when it starts (`AutoEnable=true` is its default), so Bluetooth would be on after each reboot. It's set to stay off until you turn it on (bar right-click, or Super+Space → Toggle → Bluetooth, both `bluetoothctl power on`):

```bash
sudo sed -i 's/^#\?AutoEnable=.*/AutoEnable=false/' /etc/bluetooth/main.conf   # under [Policy]
grep -n '^AutoEnable' /etc/bluetooth/main.conf                                    # AutoEnable=false
```

`main.conf` is a pacman backup file, so the edit survives bluez updates (a new default arrives as `main.conf.pacnew`). Not done with TLP's `DEVICES_TO_DISABLE_ON_STARTUP`: that rfkill-blocks the radio, and `bluetoothctl power on` then fails until it's unblocked.
