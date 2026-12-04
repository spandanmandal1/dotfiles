# Themes, fonts and GTK

[← README](../README.md)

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
