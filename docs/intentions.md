# Intentions

[← README](../README.md)

## Intentions

An AniList-style list of things I mean to do (books, courses, projects), kept in the Obsidian vault so it works offline on the phone too (via Syncthing). The idea and what's left out on purpose: `docs/ideas/intentions.md`.

- **Items:** notes with `categories: [[Intentions]]` (template `Templates/Intention Template.md`; new ones from rofi go in root, where I write; the books moved from Reading List are in `References/`), plus every `Pending -` note. Properties: `status` (Planning / Current / Paused / Completed / Dropped), `last` (when I last worked on it), optional `pattern` (Collecting / Preparing / Consuming / Planning / Postponing) and `why` (reason for dropping, linked to a Failure or Pattern note).
- **View:** `Categories/Intentions.md` shows `Templates/Bases/Intentions.base`, one tab per status. The status shown is worked out by the Base: Current not touched for 14 days shows as Paused, 30 days later as Dropped; Paused for 30 days shows as Dropped. "Touched" is `last`, or the note's file date if `last` is empty. Notes are never edited for this, so the phone and the laptop can't conflict.
- **Add from rofi:** Super+Space → To do → *Add something I mean to do* asks "What do you mean to do?", then the status (Current, Completed, Planning, Dropped, each with a short hint; saved as `[[Current]]` etc.), the pattern (Esc for none) and, for Dropped, a why; `last` is today. It creates `<name>.md` in the vault root, since I write in it (never overwrites an existing note). *Open my list* opens `Categories/Intentions` in Obsidian. The same To do menu has the reminders (*Remind me at a time…*, *See / cancel reminders*). Statuses work as links or plain text, any case.
- **Notifications:** the hourly `intentions` timer (`home.nix`) runs `hypr/scripts/intentions.sh`, which reads the vault with the same rules and notifies once per item that newly went Paused or Dropped (what it already said is kept in `~/.local/state/intentions/`). Runs at login if a run was missed.

```bash
~/.config/hypr/scripts/intentions.sh status   # every item and its status (changes nothing)
journalctl --user -u intentions               # logs
```

Keep it going: set `last` to today whenever you work on something. Changing `status` alone isn't enough: an old item set to Current shows as Paused or Dropped until `last` is today. Write a `why` for drops.
