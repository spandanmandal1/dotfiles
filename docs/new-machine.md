# New machine

[← README](../README.md)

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
   sudo install -Dm644 ~/dotfiles/etc/sddm.conf.d/10-wayland.conf /etc/sddm.conf.d/10-wayland.conf   # login screen on Wayland
   sudo sed -i 's/^#\?AutoEnable=.*/AutoEnable=false/' /etc/bluetooth/main.conf   # Bluetooth off at boot
   systemctl --user enable --now syncthing
   ```
7. **By hand:**
   - SSH key → add it to GitLab, then `git -C ~/dotfiles remote set-url origin git@gitlab.com:spandanmandal/dotfiles.git` (the AppImage timer pushes over SSH).
   - Syncthing: pair the phone and add the folders (see [Services → Notes backup](services.md#notes-backup-syncthing)); the Obsidian vault and Timelines come back this way.
   - Firefox: the Betterfox profile and its add-ons (incl. the ActivityWatch one) aren't managed here; copy `~/.mozilla/firefox/` over or set them up again.
   - Data that only lives on the old machine (`~/Pictures`, `~/Documents`, ActivityWatch history in `~/.local/share/activitywatch`).
8. **Reboot** and log in to Hyprland from SDDM.
