# Repo: GitHub mirror, rollback

[← README](../README.md)

## GitHub mirror

GitLab (`origin`) push-mirrors to `github.com/spandanmandal1/dotfiles` over SSH, using a GitHub deploy key named "GitLab push mirror" (write access). It used to use a GitHub token, which expired and silently stopped the sync.

If GitHub falls behind, check GitLab → Settings → Repository → Mirroring repositories (the page can show a stale "Updating"; the API `/api/v4/projects/spandanmandal%2Fdotfiles/remote_mirrors` has the real status). A push right after another sync can wait ~5–10 min for GitLab's mirror interval. GitLab `main` is protected (no force-push); GitHub `main` is not.

## Rollback

```bash
git checkout pre-lua-migration -- .config/hypr     # restore old .conf files
```

`.conf` only works on Hyprland ≤ 0.56. If `hyprland.lua` exists, it wins.

Backup: `~/hypr-conf-backup-2026-11-03.tar.gz`
