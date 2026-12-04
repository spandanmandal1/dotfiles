# Shell

[← README](../README.md)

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
