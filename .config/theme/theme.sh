#!/bin/bash
# Theme switcher (Super+Space -> Style -> Theme). Modeled on Omarchy's themes
# (https://github.com/omacom/omarchy, MIT): one palette per theme in themes/<name>/colors.toml
# (Omarchy's palettes), one template per app in templates/<file>.tpl.
#
#   theme.sh                 pick a theme in rofi
#   theme.sh set <name>      switch to <name>
#   theme.sh list            list themes
#   theme.sh current         print the current theme
#   theme.sh set <name> --no-reload   only write the files (used by home.nix on a new machine)
#   theme.sh wallpaper next          next wallpaper of the current theme (Super+Ctrl+W)
#   theme.sh wallpaper follow on|off  whether switching themes also switches the wallpaper
#   theme.sh wallpaper recolor <image> [--all]  repaint a picture in the current theme's
#                                    colors (or every theme's) into its wallpaper folder
#   theme.sh wallpaper recolor [folder]  pick pictures under folder (default: here) in fzf
#                                    with a preview (Tab marks several), then the themes
#                                    (alias: recolor)
#   theme.sh help                    this list
#
# Writes every app's colors to ~/.local/state/theme/current/ (outside the read-only
# Nix store), then reloads what's running. Templates use {{ key }} for "#rrggbb" and
# {{ key_strip }} for "rrggbb". Only bash, sed and coreutils: it also runs during `hms`.

set -euo pipefail

dir=$(dirname "$(readlink -f "$0")")
state="$HOME/.local/state/theme"
current="$state/current"

list() { for d in "$dir"/themes/*/; do basename "$d"; done; }

# --- Wallpapers (Omarchy: each theme has its own) -------------------------------------
# Downloaded the first time you switch to a theme, from Omarchy's backgrounds repo (MIT),
# pinned to a commit, into ~/.local/share/theme/backgrounds/<theme>/ (not the dotfiles repo).
# Drop your own images in a theme's folder to add them to its rotation.
walls_repo=omacom/omarchy-themes-backgrounds
walls_ref=9296ce85bd77913e15ec20176d72e6d57d698295
walls_root="$HOME/.local/share/theme/backgrounds"
walls_state="$state/wallpaper"          # last wallpaper picked per theme
fixed_flag="$state/wallpaper-fixed"     # present = switching themes keeps the wallpaper

walls() { # walls <theme>: list that theme's images
  find -L "$walls_root/$1" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) 2>/dev/null | sort
}

fetch_walls() { # fetch_walls <theme>: download its wallpapers once (needs network)
  [[ -n $(walls "$1") ]] && return 0
  local urls u
  urls=$(curl -fsSL --max-time 20 "https://api.github.com/repos/$walls_repo/contents/$1?ref=$walls_ref" 2>/dev/null |
    jq -r '.[]? | select(.type == "file") | select(.name | test("\\.(png|jpe?g|webp)$"; "i")) | .download_url') || return 1
  [[ -n $urls ]] || return 1
  mkdir -p "$walls_root/$1"
  notify-send -a Theme "Downloading $1 wallpapers…" 2>/dev/null || true
  while read -r u; do
    curl -fsSL --max-time 60 -o "$walls_root/$1/${u##*/}" "$u" || rm -f "$walls_root/$1/${u##*/}"
  done <<<"$urls"
  [[ -n $(walls "$1") ]]
}

show_wall() { # show_wall <file> <theme>
  # same transition as waypaper uses (~/.config/waypaper/config.ini)
  awww img "$1" --transition-type any --transition-step 63 --transition-angle 0 \
    --transition-duration 2 --transition-fps 60 --filter Lanczos3 >/dev/null 2>&1 || return 1
  mkdir -p "$walls_state"
  echo "$1" >"$walls_state/$2"
}

theme_wall() { # theme_wall <theme>: show its remembered (or first) wallpaper
  fetch_walls "$1" || return 0                      # offline / theme has none: keep the current one
  local last
  last=$(cat "$walls_state/$1" 2>/dev/null || true)   # none yet the first time
  [[ -f $last ]] || last=$(walls "$1" | head -1)
  show_wall "$last" "$1"
}

next_wall() {
  local name all cur n i
  name=$(now)
  fetch_walls "$name" || { notify-send -a Theme "No wallpapers for $name" 2>/dev/null; return 1; }
  mapfile -t all < <(walls "$name")
  cur=$(cat "$walls_state/$name" 2>/dev/null || true)
  n=${#all[@]}
  for i in "${!all[@]}"; do [[ ${all[$i]} == "$cur" ]] && break; done
  [[ ${all[$i]:-} == "$cur" ]] && i=$(((i + 1) % n)) || i=0
  show_wall "${all[$i]}" "$name"
}
now() { cat "$current/name" 2>/dev/null || echo none; }

# recolor <image> [--all]: repaint <image> using only a theme's palette (lutgen, from Nix)
# and save it as <name>-recolored.<ext> in that theme's wallpaper folder, so your own
# pictures follow the themes. A theme folder that has pictures is never downloaded into.
recolor() {
  local img=$1 t out ext name cur
  local -a themes colors
  [[ -f $img ]] || { echo "usage: theme.sh wallpaper recolor <image> [--all]" >&2; return 1; }
  command -v lutgen >/dev/null || { echo "lutgen not found (home.packages)" >&2; return 1; }
  cur=$(now)
  if [[ ${2:-} == --all ]]; then mapfile -t themes < <(list); else themes=("$cur"); fi
  ext=${img##*.}; ext=${ext,,}
  [[ $ext == jpg || $ext == jpeg || $ext == png || $ext == webp ]] || ext=png
  name=$(basename "${img%.*}")
  for t in "${themes[@]}"; do
    mapfile -t colors < <(grep -o '"#[0-9a-fA-F]\{6\}"' "$dir/themes/$t/colors.toml" | tr -d '"' | sort -u)
    mkdir -p "$walls_root/$t"
    out="$walls_root/$t/$name-recolored.$ext"
    if lutgen apply -o "$out" "$img" -- "${colors[@]}" >/dev/null 2>&1; then
      echo "$t: $out"
    else
      echo "$t: failed" >&2
    fi
  done
  # show the current theme's version straight away
  [[ -f $walls_root/$cur/$name-recolored.$ext ]] && show_wall "$walls_root/$cur/$name-recolored.$ext" "$cur"
  return 0
}

# recolor_pick [folder]: choose pictures in fzf (kitty preview), then this theme or all
recolor_pick() {
  local root=${1:-$PWD} cur scope f
  local -a imgs
  command -v fzf >/dev/null || { echo "fzf not found" >&2; return 1; }
  cur=$(now)
  local preview='kitten icat --clear --transfer-mode=memory --stdin=no --place=${FZF_PREVIEW_COLUMNS}x${FZF_PREVIEW_LINES}@0x0 {}'
  [[ ${TERM:-} == *kitty* ]] || preview='file -b {}'
  mapfile -t imgs < <(cd "$root" && find -L . -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) |
    sed 's|^\./||' | sort |
    fzf --multi --prompt "Recolor > " --header "Enter: choose   Tab: mark several   Esc: cancel" \
        --preview "cd ${root@Q} && $preview" --preview-window right,60%)
  [[ ${imgs[0]:-} ]] || return 0
  scope=$(printf '%s\n' "All themes" "Only $cur (current)" |
    fzf --prompt "Recolor ${#imgs[@]} picture(s) for > " --height 6 --reverse) || return 0
  for f in "${imgs[@]}"; do
    echo "== $f"
    if [[ $scope == All* ]]; then recolor "$root/$f" --all; else recolor "$root/$f"; fi
  done
}

usage() { sed -n '/^#   theme.sh/,/^#$/{/^#$/d;s/^# \{0,1\}//;p}' "$0"; }

# darken "#rrggbb" by mixing with black: mix_black <hex> <percent-of-original>
mix_black() {
  local h=${1#\#} p=$2
  printf '#%02x%02x%02x' $((16#${h:0:2} * p / 100)) $((16#${h:2:2} * p / 100)) $((16#${h:4:2} * p / 100))
}

render() { # render <theme>: write all files for <theme> into a new folder, then swap it in
  local name=$1 file="$dir/themes/$1/colors.toml"
  [[ -f $file ]] || { echo "No theme '$name'. Themes: $(list | tr '\n' ' ')" >&2; exit 1; }

  declare -A c=()
  local key val
  while IFS='=' read -r key val; do
    key=${key//[[:space:]]/}
    val=$(sed -E 's/^[[:space:]]*"([^"]*)".*/\1/' <<<"$val")
    [[ $key =~ ^[a-z_0-9]+$ && $val =~ ^#[0-9a-fA-F]{6}$ ]] && c[$key]=$val
  done < <(grep -E '^[a-z_0-9]+[[:space:]]*=' "$file")

  # Keys some palettes leave out, filled in the way Omarchy does
  : "${c[orange]:=${c[yellow]}}"
  : "${c[brown]:=$(mix_black "${c[orange]}" 50)}"
  : "${c[selection_background]:=${c[selection]}}"
  : "${c[selection_foreground]:=${c[bright_foreground]}}"

  local sedfile new
  mkdir -p "$state"
  new=$(mktemp -d "$state/.new.XXXXXX")
  sedfile="$new/.sed"
  for key in "${!c[@]}"; do
    printf 's/{{ %s }}/%s/g\ns/{{ %s_strip }}/%s/g\n' "$key" "${c[$key]}" "$key" "${c[$key]#\#}" >>"$sedfile"
  done
  for tpl in "$dir"/templates/*.tpl; do
    sed -f "$sedfile" "$tpl" >"$new/$(basename "${tpl%.tpl}")"
  done
  rm "$sedfile"
  install -m 644 "$file" "$new/colors.toml"
  # Code-preview style for pygmentize (ranger): an exact match where Pygments has one,
  # otherwise Catppuccin Mocha for dark themes and Latte for light ones
  local mode pyg
  mode=$(sed -nE 's/^mode[[:space:]]*=[[:space:]]*"([a-z]+)".*/\1/p' "$file")
  case $name in
    catppuccin) pyg=catppuccin-mocha ;;
    catppuccin-latte) pyg=catppuccin-latte ;;
    gruvbox) pyg=gruvbox-dark ;;
    nord) pyg=nord ;;
    *) [[ $mode == light ]] && pyg=catppuccin-latte || pyg=catppuccin-mocha ;;
  esac
  echo "$pyg" >"$new/pygments-style"   # install, not cp: the store copy is read-only
  echo "$name" >"$new/name"

  # Move each file into current/ (one rename per file, same filesystem). Replacing the
  # files, not the folder, keeps current/ the folder apps watch: Alacritty only
  # reloads when a file changes in the folder it saw at start.
  mkdir -p "$current"
  local f
  for f in "$new"/* "$new"/.[!.]*; do
    [[ -e $f ]] && mv -f "$f" "$current/"
  done
  rmdir "$new"

  # files apps read from their own places
  mkdir -p "$HOME/.config/btop/themes" "$HOME/.local/state/omarchy/current/theme"
  install -m 644 "$current/btop.theme" "$HOME/.config/btop/themes/theme.theme"       # btop.conf: color_theme = "theme"
  install -m 644 "$current/colors.toml" "$HOME/.local/state/omarchy/current/theme/colors.toml"   # Omawrite
}

reload() {
  pkill -USR1 -x kitty 2>/dev/null || true                 # kitty re-reads its config
  pkill -SIGUSR2 waybar 2>/dev/null || true                # waybar reloads config + style
  swaync-client -rs >/dev/null 2>&1 || true                 # swaync reloads its CSS
  local osd='swayosd-server'                                # also matches Nix's ".swayosd-server"
  if pgrep "$osd" >/dev/null; then                          # swayosd reads its CSS at start
    pkill "$osd"
    for _ in $(seq 20); do pgrep "$osd" >/dev/null || break; sleep 0.1; done
    setsid swayosd-server >/dev/null 2>&1 </dev/null &
  fi
  hyprctl reload >/dev/null 2>&1 || true                   # window borders
  # wallpaper follows the theme unless turned off (Super+Space -> Style)
  [[ -e $fixed_flag ]] || theme_wall "$1" &
  # Alacritty and Omawrite pick up the change by themselves
  notify-send -a Theme "Theme: $1" 2>/dev/null || true
}

pick() {
  local cur choice
  cur=$(now)
  choice=$(list | sed "s/^$cur\$/$cur  (current)/" |
    rofi -dmenu -i -p "Theme" -theme "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi") || exit 0
  set_theme "${choice%%  (current)}"
}

set_theme() { render "$1"; [[ ${2:-} == --no-reload ]] || reload "$1"; }

case ${1:-pick} in
  pick)    pick ;;
  set)     set_theme "${2:?usage: theme.sh set <name>}" "${3:-}" ;;
  list)    list ;;
  wallpaper)
    case ${2:-next} in
      next) next_wall ;;
      recolor)
        if [[ -z ${3:-} || -d $3 ]]; then recolor_pick "${3:-}"; else recolor "$3" "${4:-}"; fi ;;
      follow)
        case ${3:-toggle} in
          on) rm -f "$fixed_flag" ;;
          off) mkdir -p "$state"; touch "$fixed_flag" ;;
          *) [[ -e $fixed_flag ]] && rm -f "$fixed_flag" || { mkdir -p "$state"; touch "$fixed_flag"; } ;;
        esac
        [[ -e $fixed_flag ]] && notify-send -a Theme "Wallpaper stays when you switch themes" ||
          notify-send -a Theme "Wallpaper follows the theme" ;;
    esac ;;
  current) now ;;
  help|-h|--help) usage ;;
  *)       usage >&2; exit 1 ;;
esac
