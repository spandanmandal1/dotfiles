#!/usr/bin/env bash
# Update everything in one go: `update` (alias in .config/zsh/aliasrc).
# Steps are adapted from Omarchy's omarchy-update (https://github.com/basecamp/omarchy, MIT).
#
#   1. checks free space (stops below 3 GB) and asks for the sudo password once
#   2. pacman: keyring first, then the whole system (pacman shows the list and asks)
#   3. AUR packages (paru)
#   4. Nix: `nix flake update`, then hms.sh (check, switch, apply). If a check
#      fails, flake.lock goes back to how it was and nothing is switched.
#   5. lists orphaned packages and offers to remove them
#   6. rewrites pkglist.txt / pkglist-aur.txt; commits them with flake.lock (local
#      commit, not pushed). On a branch: committed to main as well (via a temporary
#      git worktree), so the record is never lost with the branch
#   7. says whether to reboot (new kernel) or log out (new Hyprland)
#
#   update --no-nix     skip step 4 (only pacman + AUR)
#
# pacman logs every change to /var/log/pacman.log; Home Manager keeps generations
# (rollback: home-manager generations, then run the old one's activate).
set -uo pipefail
cd "$(dirname "$(readlink -f "$0")")" || exit 1

nix=1
[[ ${1:-} == --no-nix ]] && nix=0

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m%s\033[0m\n' "$*"; }
die()  { printf '\033[1;31m%s\033[0m\n' "$*"; exit 1; }

[[ $EUID -ne 0 ]] || die "Run update as your user, not with sudo."

# Nix step changes flake.lock: refuse if there is other uncommitted work, so the
# commit at the end holds only what this script changed
if (( nix )) && [[ -n $(git status --porcelain) ]]; then
  # shellcheck disable=SC2088  # the ~ is printed as-is in the message
  die "~/dotfiles has uncommitted changes. Commit or stash them first (or: update --no-nix)."
fi

step "Checking free space"
free_gb=$(df --output=avail -BG / | tail -1 | tr -dc 0-9)
(( free_gb >= 3 )) || die "Only ${free_gb} GB free on /. Free some space first (e.g. sudo paccache -r, nix-collect-garbage -d)."
echo "${free_gb} GB free"

# One password for the whole run: refresh sudo's timestamp every minute until we exit
sudo -v || die "sudo failed"
( while kill -0 $$ 2>/dev/null; do sudo -n true; sleep 60; done ) 2>/dev/null &
keepalive=$!
trap 'kill $keepalive 2>/dev/null' EXIT

kernel_before=$(pacman -Q linux 2>/dev/null)
hypr_before=$(pacman -Q hyprland 2>/dev/null)

step "Updating the keyring"
# A stale keyring makes the main upgrade fail on new signing keys. Arch's own advice:
# -Sy the keyring, then -Su straight after (no partial upgrade in between).
sudo pacman -Sy --needed --noconfirm archlinux-keyring || die "Keyring update failed."

step "Updating system packages (pacman)"
sudo pacman -Su || die "pacman failed: nothing after this step was run."

step "Updating AUR packages (paru)"
if command -v paru >/dev/null; then
  paru -Sua || warn "paru failed; continuing."
else
  warn "paru not installed; skipping."
fi

if (( nix )); then
  step "Updating Nix packages (flake.lock, then check + switch)"
  if nix flake update; then
    if git diff --quiet flake.lock; then
      echo "flake.lock already up to date"
    elif ./hms.sh; then   # check, switch, reload Hyprland, restart the bar
      echo "Switched to the new packages"
    else
      git checkout -- flake.lock
      warn "Nix update failed its checks: flake.lock restored, nothing switched."
    fi
  else
    warn "nix flake update failed (offline?); skipping."
  fi
fi

step "Orphaned packages (installed as dependencies, no longer needed)"
orphans=$(pacman -Qdtq)
if [[ -z $orphans ]]; then
  echo "None"
else
  echo "$orphans" | sed 's/^/  /'
  read -rp "Remove them? [y/N] " ans
  [[ $ans == [yY]* ]] && sudo pacman -Rns $orphans
fi

step "Package lists and commit"
pacman -Qqen > pkglist.txt
pacman -Qqem | grep -v -- '-debug$' > pkglist-aur.txt
files=(flake.lock pkglist.txt pkglist-aur.txt)
mapfile -t changed < <(git diff --name-only -- "${files[@]}")
branch=$(git branch --show-current)
if (( ${#changed[@]} == 0 )); then
  echo "Nothing changed"
else
  msg="update: ${changed[*]}"
  # These files describe this machine, so they belong on main even when you're working on
  # a branch: commit them to main in a temporary second checkout (git worktree), then the
  # same content on this branch too, so merging the branch later has nothing to conflict.
  if [[ $branch != main ]]; then
    wt=$(mktemp -d)
    git worktree prune   # forget checkouts left by a crashed earlier run
    if git worktree add -q "$wt" main && cp -- "${changed[@]}" "$wt/" &&
      git -C "$wt" commit -q -m "$msg" -- "${changed[@]}"; then
      echo "Committed on main: $(git -C "$wt" log --oneline -1) (not pushed)"
    else
      warn "Couldn't commit to main; committing on $branch only."
    fi
    git worktree remove --force "$wt" 2>/dev/null; rm -rf "$wt"
  fi
  git add -- "${changed[@]}"
  git commit -q -m "$msg" && echo "Committed on $branch: $(git log --oneline -1) (not pushed)"
fi

step "Done"
if [[ ! -d /usr/lib/modules/$(uname -r) ]] || [[ $(pacman -Q linux 2>/dev/null) != "$kernel_before" ]]; then
  if pacman -Q kernel-modules-hook >/dev/null 2>&1; then
    # the hook keeps the running kernel's modules, so new USB/Wi-Fi devices keep working
    warn "New kernel installed: reboot when convenient to use it."
  else
    warn "New kernel installed: reboot soon (until then, new USB/Wi-Fi devices may not work)."
  fi
elif [[ $(pacman -Q hyprland 2>/dev/null) != "$hypr_before" ]]; then
  warn "Hyprland was updated: log out and back in (Super+Shift+Q) to run the new version."
else
  echo "No reboot needed."
fi
