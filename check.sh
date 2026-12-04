#!/usr/bin/env bash
# Check the dotfiles for mistakes without changing anything: ./check.sh
# Used by the `hms` alias (aliasrc), which runs this and switches only if it passes.
set -uo pipefail
cd "$(dirname "$(readlink -f "$0")")" || exit 1

fail=0
run() {  # run <label> <command...>
  # In a terminal, show "...   <label>" while it runs; the result line replaces it.
  [ -t 1 ] && printf '...   %s' "$1"
  if out=$("${@:2}" 2>&1); then
    [ -t 1 ] && printf '\r\033[K'
    echo "ok    $1"
  else
    [ -t 1 ] && printf '\r\033[K'
    echo "FAIL  $1"
    echo "$out" | tail -5 | sed 's/^/      /'
    fail=1
  fi
}

echo "Checking dotfiles..."
run "home-manager build (~15s)" home-manager build --flake ".#spandan" --no-out-link
if command -v Hyprland >/dev/null; then
  run "hyprland config" Hyprland --verify-config -c "$PWD/.config/hypr/hyprland.lua"
else
  echo "skip  hyprland config (Hyprland not on PATH)"
fi
for f in .config/zsh/.zshrc .config/zsh/.zshenv .config/zsh/aliasrc .config/zsh/optionrc .config/zsh/functionrc; do
  run "zsh $f" zsh -n "$f"
done
run "update-appimages.sh" bash -n update-appimages.sh
run "update.sh" bash -n update.sh
run "hms.sh" bash -n hms.sh
run "firewall.sh" bash -n firewall.sh
run "rofi/launcher.sh" bash -n .config/rofi/launcher.sh
for f in .config/waybar/scripts/*.sh .config/hypr/scripts/*.sh .config/theme/*.sh; do
  run "${f#.config/}" bash -n "$f"
done

# Lint with shellcheck (from home.nix): errors and warnings fail; notes/style are ignored.
# To silence a deliberate one, put a "disable=SCxxxx" shellcheck directive comment above the line.
# zsh files aren't covered (shellcheck doesn't support zsh).
scripts=(*.sh .config/rofi/launcher.sh .config/waybar/scripts/*.sh .config/hypr/scripts/*.sh .config/theme/*.sh)
if command -v shellcheck >/dev/null; then
  run "shellcheck (${#scripts[@]} scripts)" shellcheck -S warning -f gcc "${scripts[@]}"
else
  echo "skip  shellcheck (not on PATH yet: it comes with the next switch)"
fi

# pacman package lists: a warning, not a failure (the switch still goes ahead)
if command -v pacman >/dev/null; then
  if [ "$(pacman -Qqen)" = "$(cat pkglist.txt)" ] &&
     [ "$(pacman -Qqem | grep -v -- '-debug$')" = "$(cat pkglist-aur.txt)" ]; then
    echo "ok    pacman package lists"
  else
    echo "warn  pacman package lists are out of date. Update them with:"
    echo "      pacman -Qqen > pkglist.txt && pacman -Qqem | grep -v -- '-debug\$' > pkglist-aur.txt"
  fi
fi

if [ $fail -eq 0 ]; then
  echo "All checks passed."
else
  echo "Some checks failed: fix the FAIL lines above (nothing was switched)."
fi
exit $fail
