# AppImages

[← README](../README.md)

## AppImages

Declared in `home.nix` (`appimages` at the top): Nix downloads each pinned AppImage (hash-checked) and creates a launcher. Icons are in `assets/icons/`. The host needs `fuse2` from its own package manager.

Updates: a monthly timer runs `./update-appimages.sh` (Obsidian → latest release, Timelines → second-newest, incl. pre-releases). It bumps `home.nix`, switches and commits, then sends a notification. It never pushes: you check the commit and run `git push` yourself. On `main` it skips the run if the repo has uncommitted changes. On a branch it works in a temporary checkout of `main` (`git worktree`): the bump is built to check it and committed on `main`, and your branch, its uncommitted work and the running system are left alone; you get the new versions when you merge `main` into the branch or go back to `main`.

```bash
./update-appimages.sh                      # run now (or: systemctl --user start appimage-update)
journalctl --user -u appimage-update       # logs
systemctl --user list-timers appimage-update
```

On a new machine, the first `home-manager switch` sets up the timer (a systemd user timer, not cron). It needs:

- the repo cloned at `~/dotfiles` (the timer runs the script from there)
- a systemd distro (Arch, Fedora, Debian, Ubuntu, openSUSE…). Without systemd (Void, Alpine, Artix) the timer doesn't run, so run `./update-appimages.sh` by hand or from cron
- an SSH key that GitLab accepts, so it can pull first. Without one the run is skipped, with a notification.

Add an AppImage: add an entry to `appimages` in `home.nix`, an icon at `assets/icons/<id>.png`, and a line to `APPS` in `update-appimages.sh`.

Why it's set up this way:

- **Raw AppImages, not nixpkgs / `appimageTools`.** Outside NixOS those use Nix's Mesa and need nixGL. A raw AppImage uses the host's GPU drivers.
- **Pinned version + hash.** Nix needs the hash before downloading, and pinning makes every machine get the same file. The script handles the "find the newest" part.
- **Timelines runs one release behind (N-1).** It's alpha software, so a new release gets time to settle first. Its built-in updater can't replace the read-only store file, so updates only come through the script.
- **Obsidian uses latest.** It updates itself inside `~/.config/obsidian`, so the pinned installer version barely matters.
- **Monthly, not weekly.** That's often enough. The script pulls first and won't run on uncommitted changes, so two machines don't commit the same bump.
- **Timelines data isn't in this repo.** `~/.config/timelines` is a normal folder the app owns (timelines, settings, Electron cache). It's personal data, not config, so back it up separately.
