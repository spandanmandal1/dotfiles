# dotfiles

Arch Linux + Hyprland, managed with Nix Home Manager (flake).

## Structure

```
dotfiles/
├── flake.nix            # Home Manager flake (config: spandan), inputs incl. noisy, ranger-devicons
├── home.nix             # packages, env vars, symlinks, AppImages, user services (noisy, ActivityWatch)
├── assets/icons/        # launcher icons
├── update-appimages.sh  # bumps AppImage versions (monthly timer)
├── update.sh            # `update`: pacman + AUR + Nix + orphans + package lists, one command
├── check.sh             # checks config before switching (run by `hms`)
├── firewall.sh          # ufw rules (run once with sudo): block incoming except LocalSend, Syncthing, mDNS
├── docs/ideas/          # one-pagers for ideas before building them (intentions.md)
├── pkglist.txt          # pacman packages installed explicitly (official repos)
├── pkglist-aur.txt      # AUR / foreign packages (install with paru)
├── .config/
│   ├── hypr/            # Hyprland (Lua, 0.57+)
│   │   ├── hyprland.lua # entry point, requires modules in order
│   │   ├── modules/     # one .lua per topic (keybinding, windowrules, autostart...); the
│   │   │                # require() list in hyprland.lua is the full set, in load order
│   │   ├── scripts/     # helpers run by keys, menus, the bar or timers; each starts with a
│   │   │                # comment saying what it does and what runs it
│   │   └── hyprlock.conf, hypridle.conf  # still classic .conf format
│   ├── theme/           # theme switcher: themes/ (one palette each), templates/, theme.sh
│   ├── waybar/          # bar; scripts/ holds its helpers (indicators, updates, tui.sh, launch.sh)
│   ├── rofi/  swaync/  swayosd/  satty/  zsh/  newsboat/  alacritty/
│   ├── ranger/          # rc.conf only; devicons plugin comes from the flake input
│   ├── btop/            # btop.conf, live-linked (btop rewrites it on exit); colors from the theme switcher
│   ├── noisy/           # config.json for the noisy service (read from the store, not linked)
│   └── kitty/           # backup terminal (Alacritty is the default), live-linked
└── .local/share/fonts/  # Google Sans Flex, packaged by home.nix
```

## Apply changes

```bash
cd ~/dotfiles
git add -N .                                       # only after creating new files: lets the flake see them (stages nothing)
hms                                                # check, switch, apply
```

`hms` (`hms.sh`, alias in `.config/zsh/aliasrc`; `update` runs it too) registers new files with git (`git add -N .`: the flake only sees files git knows, and this marks them without staging their content), runs `./check.sh`, and only runs `home-manager switch --flake "$HOME/dotfiles#spandan"` if every check passes. Then it applies the result: Hyprland reloads its config and the bar and notifications restart (as Super+R). `home-manager switch` on its own only catches `home.nix` mistakes; a broken Hyprland or zsh file would still be switched in. `check.sh` changes nothing and can be run on its own:

| Check | Catches |
|---|---|
| `home-manager build` | `home.nix` errors, bad hashes, missing files (builds, doesn't activate) |
| `Hyprland --verify-config` on the repo's `hyprland.lua` | Lua errors in the Hyprland config |
| `zsh -n` on `.zshrc`, `.zshenv`, `aliasrc`, `optionrc`, `functionrc` | zsh syntax errors |
| `bash -n` on `update-appimages.sh`, `firewall.sh`, `.config/rofi/launcher.sh` | syntax errors in the updater, firewall rules and rofi launcher |
| `bash -n` on every `.config/waybar/scripts/*.sh`, `.config/hypr/scripts/*.sh`, `.config/theme/*.sh` | syntax errors in the bar, Hyprland and theme switcher scripts |
| `pacman -Qqen` / `-Qqem` vs `pkglist*.txt` | out-of-date package lists (a `warn`, not a failure) |

A failed check prints `FAIL` with the error and nothing is switched. Plain `home-manager switch` still works if you need to skip the checks.

Always edit here, never in `~/.config`. Most of `~/.config` is a read-only copy in the Nix store (run `hms` after editing). `btop/btop.conf`, `kitty`, and the files of `waybar` and `swaync` are live-linked: `~/.config/<name>` *is* the file or folder here, so edits work without `hms`, and anything the app writes itself (btop settings, `kitten themes`) shows up in `git status` here. Waybar reloads `style.css` as soon as you save; its `config.jsonc` and scripts, and swaync, take **Super+R**. Live-linked files skip `check.sh`, so a typo shows up straight away instead of at the next `hms`.

Keep Home Manager config in `home.nix` (one `####` section per topic). Don't split it into extra `.nix` modules.

## New machine

Gets this exact setup on a fresh Arch install. Steps 1–5 come from the repo; step 7 is what the repo doesn't hold.

0. **Install Arch** (archinstall is fine) with a user named **`spandan`**: the flake output is `spandan` and `home.nix` uses `/home/spandan`. Worth choosing LUKS encryption and btrfs here (this laptop has neither).
1. **Clone** over HTTPS (no SSH key yet):
   ```bash
   sudo pacman -S --needed git base-devel
   git clone https://github.com/spandanmandal1/dotfiles ~/dotfiles
   ```
2. **pacman packages.** On a non-AMD machine, first take the AMD-only lines out of `pkglist.txt` (`amd-ucode`, `vulkan-radeon`, `xf86-video-amdgpu`, `lact`, `radeontop`, `acpi_call`) and use that machine's (e.g. `intel-ucode`, `vulkan-intel`):
   ```bash
   sudo pacman -S --needed - < ~/dotfiles/pkglist.txt
   ```
3. **AUR packages.** paru is itself in the AUR list, so build it once by hand:
   ```bash
   git clone https://aur.archlinux.org/paru-bin.git /tmp/paru-bin && (cd /tmp/paru-bin && makepkg -si)
   paru -S --needed - < ~/dotfiles/pkglist-aur.txt
   ```
4. **Nix** (multi-user, not in the package lists), with flakes on:
   ```bash
   sh <(curl -L https://nixos.org/nix/install) --daemon
   echo 'experimental-features = nix-command flakes' | sudo tee -a /etc/nix/nix.conf
   sudo systemctl restart nix-daemon
   ```
5. **First Home Manager switch** (`-b backup` renames files that are in the way); after this, `hms` works:
   ```bash
   nix run home-manager/master -- switch -b backup --flake ~/dotfiles#spandan
   chsh -s /usr/bin/zsh
   ```
   This brings all of `home.nix`: tools, configs, fonts, GTK look, AppImages, the user services (ActivityWatch, crash-watch, battery, intentions, noisy, timers) and the default theme.
6. **System services and firewall** (outside Home Manager):
   ```bash
   # lactd is AMD only: leave it out elsewhere
   sudo systemctl enable NetworkManager bluetooth sddm tlp tlp-pd cups acpid lactd \
     linux-modules-cleanup systemd-resolved systemd-timesyncd
   sudo ~/dotfiles/firewall.sh
   systemctl --user enable --now syncthing
   ```
7. **By hand:**
   - SSH key → add it to GitLab, then `git -C ~/dotfiles remote set-url origin git@gitlab.com:spandanmandal/dotfiles.git` (the AppImage timer pushes over SSH).
   - Syncthing: pair the phone and add the folders (see Notes backup); the Obsidian vault and Timelines come back this way.
   - Firefox: the Betterfox profile and its add-ons (incl. the ActivityWatch one) aren't managed here; copy `~/.mozilla/firefox/` over or set them up again.
   - Data that only lives on the old machine (`~/Pictures`, `~/Documents`, ActivityWatch history in `~/.local/share/activitywatch`).
8. **Reboot** and log in to Hyprland from SDDM.

## Shell environment and colors

zsh startup: `~/.zshenv` (written by `home.nix`) sets `ZDOTDIR=~/.config/zsh` and sources `.config/zsh/.zshenv`; zsh then reads `.config/zsh/.zshrc` in interactive shells. No `programs.zsh`: the repo's files are the whole config. `~/.zshenv` also runs in SDDM's login shell that starts Hyprland, so keep it silent and error-free (a mistake there can break graphical login).

`home.sessionVariables` in `home.nix` reach zsh through `.config/zsh/.zshenv`, which sources `hm-session-vars.sh`. Open a new terminal after a switch to pick up changes.

zsh plugins (powerlevel10k, zsh-autosuggestions, zsh-history-substring-search, fzf-tab, F-Sy-H) come from nixpkgs (`home.packages`), not the repo; `.zshrc` sources them from `~/.nix-profile/share`. They update with `nix flake update`. The prompt config stays in `.config/zsh/.p10k.zsh`.

### Shell helpers

In `.config/zsh/functionrc` (from Omarchy): `ff` fuzzy-finds a file below the current folder with a bat preview and prints it; `eff` does the same and opens it in vim. `open <file|url>` opens it in its default app in the background, without the app's messages in the terminal. `transcode [file] [format] [size]` shrinks a picture (jpg/png; high/medium/low) or video (mp4/gif; 1080p/720p/480p) for sharing and writes `<name>-<size>.<format>` next to it; missing arguments are picked with fzf. `compress <dir>` makes `<dir>.tar.gz`, `decompress <file.tar.gz>` extracts it. Git worktrees: `ga <branch>` creates the branch in a worktree next to the repo (`../<repo>--<branch>`) and moves you there; `gd` (inside it) asks, then removes the worktree and the branch. `iso2sd <file.iso>` writes a bootable ISO to a USB stick: it only offers USB/removable drives (never the internal disks), asks you to type `yes`, unmounts, writes with `dd` and ejects.

### Shell tools

From Omarchy's defaults, all from Nix (`home.packages`), set up in `.config/zsh`:

| Tool | Use |
|---|---|
| zoxide | `z part-of-path` jumps to a folder you've been to; `zi` picks one with fzf. `cd` falls back to it: `cd proj` uses `./proj` if it exists, otherwise jumps like `z proj` (`functionrc`) |
| eza | `ll` (long, git column), `la`, `l`, `lt` (tree, 2 levels). Plain `ls` is unchanged |
| bat | `bat file`: cat with syntax colors. Uses the terminal's 16 colors (`~/.config/bat/config`), so it follows the theme |
| fd | `fd name` (skips hidden folders and .gitignored files; `-H` includes hidden). Also fzf's file source: `FZF_DEFAULT_COMMAND` / Ctrl+T / Alt+C in `home.sessionVariables` |
| lazygit | `lg`: git in a terminal UI |

## Themes

Colors come from one theme across the desktop (GTK apps stay Adwaita-dark, see Fonts and GTK theme). Switch with **Super+Space → Style → Theme**, or:

```bash
~/.config/theme/theme.sh                 # pick in rofi
~/.config/theme/theme.sh set tokyo-night # switch directly
~/.config/theme/theme.sh list            # all themes
~/.config/theme/theme.sh current
```

How it works (modeled on [Omarchy](https://github.com/omacom/omarchy), MIT; the palettes are Omarchy's):

- `.config/theme/themes/<name>/colors.toml`: one palette per theme (accent, background shades, foreground shades, the 16 terminal colors).
- `.config/theme/templates/<file>.tpl`: one template per app. `{{ key }}` becomes `#rrggbb`, `{{ key_strip }}` becomes `rrggbb`.
- `theme.sh` fills the templates into `~/.local/state/theme/current/` (writable, outside the Nix store), then reloads what's running. No `hms` needed to switch.
- On a new machine, `home.nix` (`home.activation.theme`) writes Catppuccin once; after that the chosen theme stays across switches.

| App | Reads its colors from | Picks up a switch |
|---|---|---|
| Alacritty | `general.import` in `alacritty.toml` | live (terminals opened before the import existed need reopening once) |
| kitty | `include` in `kitty.conf` | live (SIGUSR1) |
| Waybar, swaync, swayosd | `theme.css` / `colors.css`, linked into their folders by `home.nix` | reloaded by the script |
| rofi (launcher, menus, clipboard, emoji) | `@import` in `style.rasi` | next time it opens |
| Hyprland window borders | `modules/decoration.lua` (falls back to Catppuccin) | `hyprctl reload` by the script |
| hyprlock | `source =` in `hyprlock.conf` | next lock |
| btop | `~/.config/btop/themes/theme.theme` (`color_theme = "theme"`) | next start |
| Omawrite | `~/.local/state/omarchy/current/theme/colors.toml` | live |
| ranger code previews (pygmentize) | `PYGMENTIZE_STYLE=theme`; the `pygmentize` wrapper in `home.nix` reads `current/pygments-style` (Catppuccin/Gruvbox/Nord exact, else Catppuccin Mocha or Latte by dark/light) | next preview (after the next login, once: the old value is still in the session) |

Not themed: GTK apps, Firefox and vim.

**Wallpapers follow the theme** (as in Omarchy). The first time you switch to a theme, its wallpapers are downloaded from [omarchy-themes-backgrounds](https://github.com/omacom/omarchy-themes-backgrounds) (MIT, pinned commit) into `~/.local/share/theme/backgrounds/<theme>/` (not this repo, 1–11 MB per theme); switching shows the one you last picked for that theme. `Super+Ctrl+W` (or Style → Next wallpaper) goes to the next one; drop your own images into a theme's folder to add them. Style → *Wallpaper follows theme: on/off* keeps your current wallpaper across theme switches; Style → *Pick any wallpaper* opens waypaper for `~/Pictures/wallpapers`. Offline, the wallpaper just stays as it is. Light themes (catppuccin-latte, flexoki-light, white…) work, but GTK apps stay dark. Waybar, swaync and swayosd are "recursive" folders in `home.nix` (real folders with each file linked) so the generated file can sit next to the Nix-managed ones.

**Your own wallpapers per theme:** put pictures in `~/.local/share/theme/backgrounds/<theme>/` (delete the downloaded ones if you don't want them). A theme folder that has any picture is never downloaded into again. To make one picture fit every theme, **Super+Space → Style → Recolor a picture for every theme** repaints it with each theme's palette (`lutgen`, from Nix) and saves `<name>-recolored.<ext>` in each theme's folder; the current theme's copy is shown at once. For many pictures, run `recolor` in a terminal inside a picture folder (or `recolor <folder>`): fzf lists the pictures with a preview, **Tab** marks several, **Enter** goes on to "All themes" or "Only the current one". `theme.sh help` lists every command. Palette-matched collections: Gruvbox `AngelJumbo/gruvbox-wallpapers`, Nord `linuxdotexe/nordic-wallpapers`, Rosé Pine `rose-pine/wallpapers`, Catppuccin `zhichaoh/catppuccin-wallpapers`, Everforest `Apeiros-46B/everforest-walls`, Tokyo Night `atraxsrc/tokyonight-wallpapers` (all on GitHub).

Add a theme: copy a `themes/<name>/` folder and change the colors. Theme another app: add a template, then point the app at `~/.local/state/theme/current/<file>`.

ranger and pygmentize come from Nix (`home.packages`), so they work on any distro. pygmentize is wrapped so it includes the Catppuccin styles and only `pygmentize` (not a second `python3`) lands on PATH. `~/.nix-profile/bin` comes before `/usr/bin`, so the pacman `ranger` / `python-pygments` packages aren't needed.

```bash
nix flake update ranger-devicons       # update the ranger icons plugin, then switch
```

## Fonts and GTK theme

Set in `home.nix` ("Fonts and GTK theme"), so a new machine gets the same look after the first switch:

| What | Comes from |
|---|---|
| GTK theme Adwaita-dark (GTK 3 and 4) | built into GTK |
| GTK font Noto Sans Mono 10 | the distro (pacman `noto-fonts`) |
| Google Sans Flex (waybar, rofi, swaync) | `.local/share/fonts/GoogleSansFlex/`, packaged by `home.nix` |
| JetBrainsMono Nerd Font (waybar/swaync icons), Mononoki Nerd Font | nixpkgs `nerd-fonts.*` |
| Papirus-Dark icons, Adwaita cursor | nixpkgs (cursor via `home.pointerCursor`: GTK, Hyprland and the rest use it) |

`gtk` in `home.nix` writes `~/.gtkrc-2.0`, `gtk-{3,4}.0/settings.ini` and the dconf `org/gnome/desktop/interface` keys. On Wayland, GTK apps read the theme, font and cursor from **dconf**, not `settings.ini`. These are read-only (nwg-look, which couldn't save here, was removed): change the theme in `home.nix`.

## Packages: Nix vs pacman

Command-line tools come from Nix (`home.packages` in `home.nix`), so they work on any distro. These stay on pacman:

- kernel, drivers, firmware, boot, and root/system services (NetworkManager, bluez, pipewire, docker, sddm, tlp, cups)
- Hyprland and its packages (see Updates), plus `hyprshot`, whose Nix build bundles its own Hyprland
- GUI apps that need GPU acceleration (from Nix on Arch they'd need nixGL), e.g. Firefox (`BROWSER=firefox` uses pacman's)
- anything not open source (e.g. terraform)
- `nodejs`/`npm` (with Nix, `npm install -g` can't write to the store)
- `zsh` (login shell and terminals use `/usr/bin/zsh`)
- `xarchiver`, `thunar-archive-plugin`: archives (zip, tar, 7z, rar) open in xarchiver; right-click in Thunar for "Extract here" / "Compress"
- `polkit-gnome`: the password prompt for GUI apps that need root, started in `modules/autostart.lua`
- `gvfs`: Thunar's drives in the sidebar, Trash and eject button (USB drives mount by themselves via `udiskie`, started in `modules/autostart.lua`)
- `kernel-modules-hook` (+ `sudo systemctl enable linux-modules-cleanup`): after a kernel update the running kernel keeps its modules, so USB drives, Wi-Fi and Bluetooth keep working until you reboot, whenever suits you
- `zbar` (QR reader for `hypr/scripts/qr.sh`): Nix's build pulls in ~360 MB of ImageMagick/Qt, pacman's is under 1 MB plus graphicsmagick

After moving a tool to Nix, the pacman copy can be removed with `sudo pacman -Rs <name>`.

### pacman package lists

Nix rebuilds its half from `home.nix`; the pacman half is recorded in `pkglist.txt` (official repos) and `pkglist-aur.txt` (AUR, `-debug` packages left out). `check.sh` prints a `warn` line when they no longer match what's installed. That's only a warning: `hms` still switches.

The lists are a snapshot of what's *explicitly* installed (`update` rewrites them), not a hand-picked list, so keep the system tidy and they stay tidy: remove what you stop using with `sudo pacman -Rs`, and mark packages that something else needs with `sudo pacman -D --asdeps <name>` (they leave the list and come back with whatever needs them). Things the setup uses directly but nothing depends on are marked explicit (`sudo pacman -D --asexplicit <name>`), e.g. `polkit-gnome`, `playerctl`, `gnome-themes-extra` (Adwaita-dark for GTK 2). The AMD-only lines are listed under New machine.

```bash
# update after installing/removing packages
pacman -Qqen > pkglist.txt && pacman -Qqem | grep -v -- '-debug$' > pkglist-aur.txt

# new machine: see "New machine"
```

### Nix garbage collection

`nix.gc` in `home.nix` runs a weekly user timer: it deletes Home Manager generations older than 30 days, then removes store paths nothing uses. Rollback to any generation from the last 30 days still works.

```bash
systemctl --user start nix-gc          # run now
systemctl --user list-timers nix-gc
journalctl --user -u nix-gc
```

## Notes backup (Syncthing)

Notes aren't in this repo (they're data, not config); Syncthing (pacman, user service) copies them to the phone (NothingPhone). The other vaults (mindBase, yama) aren't synced, by choice. Set up in Syncthing itself (`~/.local/state/syncthing`, or the web UI at http://localhost:8384), not in `home.nix`:

| Folder | Laptop path | Laptop side | Phone side |
|---|---|---|---|
| Obsidian Vault | `~/Documents/Obsidian/understanding` | send & receive, 30-day staggered versioning | send & receive (edit on the phone too) |
| Timelines (folder ID `timelines-backup`) | `~/.config/timelines/timelines` | send only | receive only + versioning |

"Send only" means nothing on the phone can change or delete the laptop's copy; versioning keeps old versions of changed or deleted files (in each folder's `.stversions/`). Check it's working: http://localhost:8384 shows each folder "Up to Date" and the phone "Connected". New machine: install syncthing, `systemctl --user enable --now syncthing`, pair the phone, and create the same folders on the laptop first, then share them (the phone auto-accepts shared folders).

## Intentions

An AniList-style list of things I mean to do (books, courses, projects), kept in the Obsidian vault so it works offline on the phone too (via Syncthing). The idea and what's left out on purpose: `docs/ideas/intentions.md`.

- **Items:** notes with `categories: [[Intentions]]` (template `Templates/Intention Template.md`; new ones from rofi go in root, where I write; the books moved from Reading List are in `References/`), plus every `Pending -` note. Properties: `status` (Planning / Current / Paused / Completed / Dropped), `last` (when I last worked on it), optional `pattern` (Collecting / Preparing / Consuming / Planning / Postponing) and `why` (reason for dropping, linked to a Failure or Pattern note).
- **View:** `Categories/Intentions.md` shows `Templates/Bases/Intentions.base`, one tab per status. The status shown is worked out by the Base: Current not touched for 14 days shows as Paused, 30 days later as Dropped; Paused for 30 days shows as Dropped. "Touched" is `last`, or the note's file date if `last` is empty. Notes are never edited for this, so the phone and the laptop can't conflict.
- **Add from rofi:** Super+Space → To do → *Add something I mean to do* asks "What do you mean to do?", then the status (Current, Completed, Planning, Dropped, each with a short hint; saved as `[[Current]]` etc.), the pattern (Esc for none) and, for Dropped, a why; `last` is today. It creates `<name>.md` in the vault root, since I write in it (never overwrites an existing note). *Open my list* opens `Categories/Intentions` in Obsidian. The same To do menu has the reminders (*Remind me at a time…*, *See / cancel reminders*). Statuses work as links or plain text, any case.
- **Notifications:** the hourly `intentions` timer (`home.nix`) runs `hypr/scripts/intentions.sh`, which reads the vault with the same rules and notifies once per item that newly went Paused or Dropped (what it already said is kept in `~/.local/state/intentions/`). Runs at login if a run was missed.

```bash
~/.config/hypr/scripts/intentions.sh status   # every item and its status (changes nothing)
journalctl --user -u intentions               # logs
```

Keep it going: set `last` to today whenever you work on something. Changing `status` alone isn't enough: an old item set to Current shows as Paused or Dropped until `last` is today. Write a `why` for drops.

## Firewall

`firewall.sh` sets up ufw like Omarchy's firewall: everything incoming is blocked, everything outgoing allowed, and only these are open: LocalSend (53317), Syncthing (22000, 21027/udp) and mDNS (5353/udp, printers and devices). It's system-wide, so it's a script you run rather than part of `home.nix`:

```bash
sudo pacman -S ufw          # once
sudo ./firewall.sh          # apply (re-running resets to exactly these rules)
sudo ufw status verbose     # see what's open
```

To open something else: `sudo ufw allow <port>`, then add the same line to `firewall.sh` so a new machine gets it. Ports published with `docker run -p` bypass ufw (Docker writes its own rules).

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
| `Super+Shift+T`, bar clicks (btop, nmtui, bluetui) | Terminal tools focus their open window instead of opening a second one (`waybar/scripts/tui.sh`: class `tui-float-<tool>`) |
| `Super+C / V / X / A` | Copy / paste / cut / select all, also in terminals (sends Ctrl+Shift+C/V there) |
| ``Super+` `` | Drop-down terminal (`modules/console.lua`); ``Super+Shift+` `` moves a window into it |
| `Super+Tab`, `Super+Shift+Tab`, `Super+Ctrl+Tab` | Next / previous / last-used workspace |
| `Alt+Tab`, `Alt+Shift+Tab` | Cycle windows on the workspace |
| `Super+Shift+S`, `Super+S` | Scratchpad: park the window out of sight (you stay where you are), then pop it up over any workspace and hide it again. Switching workspace hides it (`hide_special_on_workspace_change`), as does the drop-down terminal |
| `Super+Ctrl+Shift+C` | Close all windows on every workspace, after a Yes/No (`hypr/scripts/close-all.sh`; `--yes` skips the question). Apps get a normal close, so editors still ask about unsaved work; terminals close at once |
| `Super+Arrows`, `Super+Shift+Arrows` | Focus / swap in a direction (next to J/K) |
| `Super+G`, `Super+Alt+G`, `Super+Alt+Tab`, `Super+Alt+Arrows` | Group windows as tabs, leave the group, next tab, join a group |
| `Super+Shift+Alt+1…0` | Send window to a workspace without following it |
| `Super+Backspace` | Window transparency on/off (tag `transparent`, rule in `windowrules.lua`) |
| `Super+Shift+Backspace` | Gaps and borders on/off |
| `Super+Shift+Space` | Hide / show the bar |
| `Super+Ctrl+Print` | Copy text from a screen area (OCR, tesseract English only) |
| `Super+Shift+Alt+Print` | Read a QR code in a screen area (also Super+Space → Capture): copied to the clipboard only, never shown in the notification, since QR codes often hold 2FA secrets or Wi-Fi passwords (`hypr/scripts/qr.sh`, zbar from pacman) |
| `Super+Alt+Print` | Color picker (hyprpicker, copies the color) |
| `Alt+Print` | Start / stop screen recording of the focused monitor with audio, to `~/Videos` |
| `Super+F5` | Night light on/off (hyprsunset 3000K) |
| `Super+Shift+W` | Omawrite (Markdown writer) |
| `Super+Ctrl+L` | Lock screen (hyprlock, `hypr/hyprlock.conf`) |
| `Super+Escape` | Power menu: lock, suspend, log out, restart, shut down, reboot to BIOS (`systemctl reboot --firmware-setup`), firmware updates (`hypr/scripts/firmware-update.sh`, fwupd from pacman) (`hypr/scripts/powermenu.sh`) |
| `Super+,` / `Super+Alt+,` / `Super+Shift+,` | Notification: run its action / dismiss latest / dismiss all |
| `Super+Shift+Alt+,` / `Super+Ctrl+Alt+,` | Notification history / do not disturb |
| `Shift+Print` | Region screenshot, then annotate in satty (Ctrl+C copy, Ctrl+S save) |
| `Print`, `Super+Print`, `Super+Shift+Print` | Screenshot of a region / a monitor / a window: saved to `~/Pictures/screenshorts` and copied, then a notification with a thumbnail and an **Edit** button that opens it in satty (`hypr/scripts/screenshot.sh`; the button stays in the notification centre after the pop-up goes) |
| `Super+Space` | Menu (rofi, `hypr/scripts/menu.sh`): apps, capture, share, toggles (night light, DND, bar, idle lock, transparency, zoom), style, to do (reminders and intentions), wellbeing (ActivityWatch dashboard), keybindings, system. Esc in a submenu goes back |
| `Super+Space` → Fix it | Wi-Fi (unblock, radio on, rescan), audio (restart PipeWire/WirePlumber), Bluetooth (unblock, `sudo systemctl restart bluetooth` in a small terminal: no polkit agent), restart the focused app (asks first; AppImages restart from their file) (`hypr/scripts/fixit.sh`) |
| `Super+Alt+O` | Pop the window out: float 1300x900, centered, pinned on every workspace (e.g. a video); again to put it back |
| `Super+Ctrl+R` / `Super+Ctrl+Alt+R` | Reminder: a guided menu: pick *5 minutes … 2 hours*, *At a specific time…* or *Other duration…* (or type a time into the list), then type what to be reminded of. Times can be written naturally: `25`, `25 min`, `1h30m`, `2 hours`, `17:45`, `5pm`. / List and cancel (`hypr/scripts/reminder.sh`; transient systemd timers, gone after a reboot; alarm icon on the bar while one is set) |
| `Super+Ctrl+Alt+T` / `Super+Ctrl+Alt+B` | Notice: date and time / battery, time left, power profile (`hypr/scripts/notices.sh`) |
| `Super+Ctrl+Alt+A` | Performance mode: blur, shadows and animations off/on (`hypr/modules/performance.lua`; kept across reloads via `~/.local/state/hypr/performance-mode`) |
| `Super+Ctrl+F` | Tiled fullscreen: the app goes into its fullscreen mode (browser without tabs/toolbar, video without controls) but stays in its tile; again to go back (`hypr/scripts/tiled-fullscreen.sh`) |
| `Super+Ctrl+Alt+F` | Full-screen desktop: bar and gaps off together, again to restore (also Super+Space → Toggle) |
| `Alt+Shift+L` / `Alt+Shift+D` | With a browser focused: copy the page's URL / download its video with yt-dlp into `~/Videos` (`hypr/scripts/browser-url.sh` sends Ctrl+L, Ctrl+C, Esc; logs: `journalctl --user -u 'video-dl-*'`) |
| `Super+Ctrl+E` | Emoji picker (rofi-emoji plugin; Enter types it into the focused window, Shift+Enter shows more actions such as copy) |
| `Super+Ctrl+Z` / `Super+Ctrl+Alt+Z` | Zoom in around the cursor (repeat for more) / reset |
| `Super+Ctrl+S` | Share via LocalSend: clipboard, files, folder, or open it to receive; also *Wi-Fi QR code*, which shows the current network as a QR code a phone can scan to join (`hypr/scripts/wifi-qr.sh`, also right-click the bar's network icon) (`hypr/scripts/share.sh`; localsend-bin from the AUR, zenity picks files) |

Text size: **Super+Space → Style → Text size** (or `textsize 125`, `textsize up`/`down`) scales GTK apps, the bar, Alacritty, kitty and rofi together from one percentage (`hypr/scripts/textsize.sh`, from Omarchy's idea). GTK apps and the bar follow `text-scaling-factor` (the bar's font sizes are in pt for that); the terminals and rofi import files from `~/.local/state/textsize/` (at 100%: terminals 16, rofi 12). `home.nix` writes 100% once on a new machine.

Crash alerts: the user service `crash-watch` (`home.nix`, `hypr/scripts/crash-watch.sh`) follows the journal and notifies when one of your programs crashes ("<name> crashed (SIGSEGV)", details with `coredumpctl info <pid>`) or the kernel kills it for running out of memory. Once a minute per program at most; quiet while Hyprland isn't running (logout). Silence a program with `CRASH_IGNORE` in the service. Logs: `journalctl --user -u crash-watch`.

Low battery: a user timer (`battery-warn` in `home.nix`, `hypr/scripts/battery-warn.sh`) notifies at 10% and again at 5% while discharging. Logs: `journalctl --user -u battery-warn`.

Idle (`hypr/hypridle.conf`, hypridle started in autostart): screensaver after 2.5 minutes, lock after 5, screen off 30 s later, and lock before suspend. The screensaver (`hypr/scripts/screensaver.sh`, idea from Omarchy) is a black full-screen terminal per monitor playing a random `tte` animation of the time; any key or focusing another window ends it. Turn it off/on in Super+Space → Toggle → Screensaver; try it with `~/.config/hypr/scripts/screensaver.sh force`. Key repeat is 40/s after 250 ms (`input.lua`), as in Omarchy. hyprlock, hypridle and satty come from pacman; hyprlock and hypridle still use the classic `.conf` format, not Lua.

Bar: Omarchy's classic Waybar look (thin, full width, icons only; ported from Omarchy v3.8.4, its last Waybar release). Left: workspaces (scroll to switch); no launcher icon, apps are on Super+P / Super+Space. Center, as in Omarchy: status icons before the clock, then the clock (hover: calendar, click: date, scroll: other timezones, set in `timezones`), status icons that appear only while recording, night light, a reminder or do-not-disturb is on (click one to turn it off), an update icon while pacman or AUR updates are waiting (`waybar/scripts/updates.sh`, checked every 3 hours with `checkupdates` from pacman `pacman-contrib`; hover: count, click: runs `update` in a floating terminal), and now playing when a player is running (click: play/pause, middle: next, scroll: previous/next). Right: icons appear only when they matter, and hovering the `‹` arrow slides out all the controls (Bluetooth, mic, brightness, power profile, CPU), faded when off, with their usual clicks. Tray apps (only when an app is in the tray), Bluetooth (only while on; click: `bluetui`, right-click: off), microphone (only while live, in red; click: mute), audio (click: pavucontrol, right-click: mute, scroll: volume), network (click: `nmtui`), power profile (only when not balanced; click: cycle), battery (hover: time left, click: percentage). Brightness is on the brightness keys and CPU/btop on `Super+Shift+T`. Turn Bluetooth on, unmute the mic or change the power profile from **Super+Space → Toggle** (or the mic key).

Wi-Fi sign-in pages (hotels, colleges, airports) open by themselves: `hypr/scripts/portal-watch.sh` (started in autostart) watches NetworkManager, and when it reports a captive portal opens `http://neverssl.com` in the browser, so the network's login page shows up; it notifies once you're online.

Volume, brightness and media keys (and bar scrolling) show a pop-up from swayosd (Nix; `swayosd-server` starts in hypr autostart, style in `.config/swayosd/`). Volume is capped at 100% there (`max_volume`).

Power profiles come from TLP's own daemon (`tlp-pd`, pacman), which offers the standard power-profiles D-Bus API on top of TLP. Don't install `power-profiles-daemon`: it conflicts with TLP.

Omawrite comes from the AUR (`paru -S omawrite`), hyprpicker from pacman. Omawrite reads Omarchy's theme file if it exists, so the theme switcher writes the current palette to `~/.local/state/omarchy/current/theme/colors.toml`.

## Updates

```bash
update                  # everything (alias for ./update.sh)
update --no-nix         # only pacman + AUR
```

`update.sh` (steps adapted from Omarchy's `omarchy-update`): checks there are 3 GB free, asks for the sudo password once, updates the keyring then the whole system with pacman (it shows the list and asks), AUR packages with paru, then `nix flake update` followed by `check.sh` and `home-manager switch` (if a check fails, `flake.lock` is put back and nothing is switched). Then it lists orphaned packages and offers to remove them, rewrites `pkglist*.txt`, commits `flake.lock` and the lists locally (not pushed), and says whether to reboot (new kernel) or log out (new Hyprland). It won't start the Nix step on uncommitted changes in the repo. pacman's own log is `/var/log/pacman.log`.

Working on a branch? `update` still records the new `flake.lock` and package lists on `main` (in a temporary checkout, `git worktree`), and the same change on your branch, so merging the branch later has nothing to conflict and the record isn't lost if you drop the branch.

`sudo pacman -Syu` on its own still works; it upgrades hyprland and its libs together.

Use official repos, not AUR, for hyprland, aquamarine, hyprgraphics, hyprtoolkit, hyprland-guiutils.

## noisy

Background traffic noise, run as a user service (`systemd.user.services.noisy` in `home.nix`).

```bash
nix flake update noisy                 # pull latest github:spandanmandal1/noisy, then switch
journalctl --user -u noisy -f          # logs
systemctl --user stop noisy            # pause until next login/switch
```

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

## AppImages

Declared in `home.nix` (`appimages` at the top): Nix downloads each pinned AppImage (hash-checked) and creates a launcher. Icons are in `assets/icons/`. The host needs `fuse2` from its own package manager.

Updates: a monthly timer runs `./update-appimages.sh` (Obsidian → latest release, Timelines → second-newest, incl. pre-releases). It bumps `home.nix`, switches, commits and pushes, then sends a notification. On `main` it skips the run if the repo has uncommitted changes. On a branch it works in a temporary checkout of `main` (`git worktree`): the bump is built to check it, committed and pushed on `main`, and your branch, its uncommitted work and the running system are left alone; you get the new versions when you merge `main` into the branch or go back to `main`.

```bash
./update-appimages.sh                      # run now (or: systemctl --user start appimage-update)
journalctl --user -u appimage-update       # logs
systemctl --user list-timers appimage-update
```

On a new machine, the first `home-manager switch` sets up the timer (a systemd user timer, not cron). It needs:

- the repo cloned at `~/dotfiles` (the timer runs the script from there)
- a systemd distro (Arch, Fedora, Debian, Ubuntu, openSUSE…). Without systemd (Void, Alpine, Artix) the timer doesn't run, so run `./update-appimages.sh` by hand or from cron
- an SSH key that GitLab accepts, so it can push. Without one it still updates the machine and notifies you that the push failed.

Add an AppImage: add an entry to `appimages` in `home.nix`, an icon at `assets/icons/<id>.png`, and a line to `APPS` in `update-appimages.sh`.

Why it's set up this way:

- **Raw AppImages, not nixpkgs / `appimageTools`.** Outside NixOS those use Nix's Mesa and need nixGL. A raw AppImage uses the host's GPU drivers.
- **Pinned version + hash.** Nix needs the hash before downloading, and pinning makes every machine get the same file. The script handles the "find the newest" part.
- **Timelines runs one release behind (N-1).** It's alpha software, so a new release gets time to settle first. Its built-in updater can't replace the read-only store file, so updates only come through the script.
- **Obsidian uses latest.** It updates itself inside `~/.config/obsidian`, so the pinned installer version barely matters.
- **Monthly, not weekly.** That's often enough. The script pulls first and won't run on uncommitted changes, so two machines don't push the same bump.
- **Timelines data isn't in this repo.** `~/.config/timelines` is a normal folder the app owns (timelines, settings, Electron cache). It's personal data, not config, so back it up separately.

## GitHub mirror

GitLab (`origin`) push-mirrors to `github.com/spandanmandal1/dotfiles` over SSH, using a GitHub deploy key named "GitLab push mirror" (write access). It used to use a GitHub token, which expired and silently stopped the sync.

If GitHub falls behind, check GitLab → Settings → Repository → Mirroring repositories (the page can show a stale "Updating"; the API `/api/v4/projects/spandanmandal%2Fdotfiles/remote_mirrors` has the real status). A push right after another sync can wait ~5–10 min for GitLab's mirror interval. GitLab `main` is protected (no force-push); GitHub `main` is not.

## Rollback

```bash
git checkout pre-lua-migration -- .config/hypr     # restore old .conf files
```

`.conf` only works on Hyprland ≤ 0.56. If `hyprland.lua` exists, it wins.

Backup: `~/hypr-conf-backup-2026-11-03.tar.gz`
