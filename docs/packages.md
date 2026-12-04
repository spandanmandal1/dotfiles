# Packages and updates

[← README](../README.md)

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

The lists are a snapshot of what's *explicitly* installed (`update` rewrites them), not a hand-picked list, so keep the system tidy and they stay tidy: remove what you stop using with `sudo pacman -Rs`, and mark packages that something else needs with `sudo pacman -D --asdeps <name>` (they leave the list and come back with whatever needs them). Things the setup uses directly but nothing depends on are marked explicit (`sudo pacman -D --asexplicit <name>`), e.g. `polkit-gnome`, `playerctl`, `gnome-themes-extra` (Adwaita-dark for GTK 2). The AMD-only lines are listed in [New machine](new-machine.md).

```bash
# update after installing/removing packages
pacman -Qqen > pkglist.txt && pacman -Qqem | grep -v -- '-debug$' > pkglist-aur.txt

# new machine: see [New machine](new-machine.md)
```

### pacman cache cleanup

pacman keeps every package it downloads in `/var/cache/pacman/pkg`, and nothing removed them: by 2026-12 it was 32 GB. `paccache.timer` (pacman `pacman-contrib`, a system timer, enabled by hand) cleans it weekly and keeps the last 3 versions of each package, so a broken update can still be rolled back with `sudo pacman -U /var/cache/pacman/pkg/<old file>`.

```bash
sudo systemctl enable --now paccache.timer   # weekly, keeps 3 versions
paccache -dk3                                # dry run: what it would remove
sudo paccache -ruk0                          # also drop packages no longer installed
```

### Nix garbage collection

`nix.gc` in `home.nix` runs a weekly user timer: it deletes Home Manager generations older than 30 days, then removes store paths nothing uses. Rollback to any generation from the last 30 days still works.

```bash
systemctl --user start nix-gc          # run now
systemctl --user list-timers nix-gc
journalctl --user -u nix-gc
```

## Updates

```bash
update                  # everything (alias for ./update.sh)
update --no-nix         # only pacman + AUR
```

`update.sh` (steps adapted from Omarchy's `omarchy-update`): checks there are 3 GB free, asks for the sudo password once, updates the keyring then the whole system with pacman (it shows the list and asks), AUR packages with paru, then `nix flake update` followed by `check.sh` and `home-manager switch` (if a check fails, `flake.lock` is put back and nothing is switched). Then it lists orphaned packages and offers to remove them, rewrites `pkglist*.txt`, commits `flake.lock` and the lists locally (not pushed), and says whether to reboot (new kernel) or log out (new Hyprland). It won't start the Nix step on uncommitted changes in the repo. pacman's own log is `/var/log/pacman.log`.

Working on a branch? `update` still records the new `flake.lock` and package lists on `main` (in a temporary checkout, `git worktree`), and the same change on your branch, so merging the branch later has nothing to conflict and the record isn't lost if you drop the branch.

`sudo pacman -Syu` on its own still works; it upgrades hyprland and its libs together.

Use official repos, not AUR, for hyprland, aquamarine, hyprgraphics, hyprtoolkit, hyprland-guiutils.
