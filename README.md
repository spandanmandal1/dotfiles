# dotfiles

Arch Linux + Hyprland, managed with Nix Home Manager (flake).

## Structure

```
dotfiles/
├── flake.nix            # Home Manager flake (config: spandan), inputs incl. ranger-devicons
├── home.nix             # packages, env vars, symlinks, AppImages, user services (ActivityWatch, alerts, timers)
├── assets/icons/        # launcher icons
├── update-appimages.sh  # bumps AppImage versions (monthly timer)
├── update.sh            # `update`: pacman + AUR + Nix + orphans + package lists, one command
├── check.sh             # checks config before switching (run by `hms`): build, Hyprland, zsh/bash syntax, shellcheck
├── firewall.sh          # ufw rules (run once with sudo): block incoming except LocalSend, Syncthing, mDNS
├── docs/               # how each part works (index below); ideas/ = one-pagers before building
├── pkglist.txt          # pacman packages installed explicitly (official repos)
├── pkglist-aur.txt      # AUR / foreign packages (install with paru)
├── .config/
│   ├── hypr/            # Hyprland (Lua, 0.57+)
│   │   ├── hyprland.lua # entry point, requires modules in order
│   │   ├── modules/     # one .lua per topic (keybinding, windowrules, autostart...); the
│   │   │                # require() list in hyprland.lua is the full set, in load order
│   │   ├── scripts/     # helpers run by keys, menus, the bar or timers; each starts with a
│   │   │                # comment saying what it does and what runs it
│   │   └── hyprlock.conf, hypridle.conf, hypridle-awake.conf  # still classic .conf format
│   ├── theme/           # theme switcher: themes/ (one palette each), templates/, theme.sh
│   ├── waybar/          # bar; scripts/ holds its helpers (indicators, updates, tui.sh, launch.sh)
│   ├── rofi/  swaync/  swayosd/  satty/  zsh/  newsboat/  alacritty/
│   ├── ranger/          # rc.conf only; devicons plugin comes from the flake input
│   ├── btop/            # btop.conf, live-linked (btop rewrites it on exit; closing btop asks Keep/Undo); colors from the theme switcher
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
| every `hl.…` name in scripts, the bar and hypridle, checked against the installed Hyprland | a Hyprland update that renamed or removed a command the scripts send as text (`hyprctl dispatch 'hl.dsp…'`), which the config check can't see |
| `zsh -n` on `.zshrc`, `.zshenv`, `aliasrc`, `optionrc`, `functionrc` | zsh syntax errors |
| `bash -n` on `update-appimages.sh`, `firewall.sh`, `.config/rofi/launcher.sh` | syntax errors in the updater, firewall rules and rofi launcher |
| `bash -n` on every `.config/waybar/scripts/*.sh`, `.config/hypr/scripts/*.sh`, `.config/theme/*.sh` | syntax errors in the bar, Hyprland and theme switcher scripts |
| `shellcheck -S warning` on all of the above bash scripts | real script bugs `bash -n` misses (unquoted variables, `cd` without `|| exit`, unset vars…); notes and style hints don't fail. Silence a deliberate one with a `disable=SCxxxx` directive comment |
| `pacman -Qqen` / `-Qqem` vs `pkglist*.txt` | out-of-date package lists (a `warn`, not a failure) |

A failed check prints `FAIL` with the error and nothing is switched. Plain `home-manager switch` still works if you need to skip the checks.

Always edit here, never in `~/.config`. Most of `~/.config` is a read-only copy in the Nix store (run `hms` after editing). `btop/btop.conf`, `kitty`, and the files of `waybar` and `swaync` are live-linked: `~/.config/<name>` *is* the file or folder here, so edits work without `hms`, and anything the app writes itself (btop settings, `kitten themes`) shows up in `git status` here. btop asks when it closes: a notification lists the settings it saved, with **Keep** (commits `btop.conf`, not pushed) and **Undo** (`hypr/scripts/btop.sh`), so a stray click never lingers. Waybar reloads `style.css` as soon as you save; its `config.jsonc` and scripts, and swaync, take **Super+R**. Live-linked files skip `check.sh`, so a typo shows up straight away instead of at the next `hms`.

Keep Home Manager config in `home.nix` (one `####` section per topic). Don't split it into extra `.nix` modules.

## Docs

One file per topic in `docs/`. When you change a feature, update its doc in the same commit.

| Doc | What's in it |
|---|---|
| [New machine](docs/new-machine.md) | Getting this exact setup on a fresh Arch install |
| [Packages and updates](docs/packages.md) | Nix vs pacman, the package lists, Nix garbage collection, `update` |
| [Hyprland](docs/hyprland.md) | Modules, every keybinding, menu, bar, idle/lock, alerts |
| [Themes, fonts and GTK](docs/look.md) | Theme switcher, wallpapers, fonts, GTK theme |
| [Shell](docs/shell.md) | zsh startup, helpers (`ff`, `transcode`, `ga`…), tools (zoxide, eza, bat…) |
| [Desktop](docs/desktop.md) | Default apps, hidden launcher entries, GPU, login screen, Bluetooth off at boot |
| [Services](docs/services.md) | Syncthing notes backup, ActivityWatch, firewall |
| [Intentions](docs/intentions.md) | The intentions list in the Obsidian vault and its notifier |
| [AppImages](docs/appimages.md) | Pinned AppImages and their monthly updater |
| [Repo](docs/repo.md) | GitHub mirror, Hyprland .conf rollback |
| [Ideas](docs/ideas/) | One-pagers written before building something |
