# Intentions: an offline AniList for things I mean to do

## Problem
How might we make every "for later" item either move forward or be dropped on
purpose, without me maintaining a tracker? (Reading List.md failed because its
weekly rule needed me.)

The five traps it targets:

| Behaviour  | What actually happens              |
| ---------- | ---------------------------------- |
| Collecting | Mistaking ownership for progress   |
| Preparing  | Mistaking preparation for action   |
| Consuming  | Mistaking information for learning |
| Planning   | Mistaking intention for execution  |
| Postponing | Assuming future time is unlimited  |

## Direction
- Each item is a note in the vault (References/), categories: [[Intentions]],
  with status (Planning/Current/Paused/Completed/Dropped), last, optional pattern
  (one of the five traps) and why (when dropped).
- Intentions.base (Templates/Bases/) shows the tabs. The status shown is computed:
  Current untouched for 14 days shows as Paused, 30 more days shows as Dropped;
  Paused for 30 days shows as Dropped. Nothing is written to notes, so there are no
  sync conflicts and phone and desktop always match.
- `Pending -` notes in root count as Current.
- Desktop: a read-only script, run hourly (catches up at login), notifies only
  new changes.
- Dropped items get a one-line `why` (by hand) linked to a Failure/Pattern note.

## Assumptions to check
- [ ] Bases formulas can do date math (`today() - "14d"`): in the docs, not yet seen rendered
- [ ] The Base shows the right tabs on the phone too
- [ ] I open the Base often enough to see it (the notifications cover this on the desktop)
- [ ] `last` stays honest: I update it when I touch an item (or the script uses
      mpv/zathura/git activity later)

## MVP
Template + Intentions.base + Categories/Intentions.md + Reading List migrated +
hourly notification script. Nothing else.

## Not doing (and why)
- Script editing notes: sync conflicts; Obsidian can compute the status itself.
- Automatic tracking from mpv/zathura/git: later, only if keeping `last` up to date by hand fails.
- Reminders that ring on the phone: needs a plugin/app; desktop reminders first.
- rofi "Add" and reminders from a `next:` date: after the MVP has been used for a while.
- Habit stats/dashboards: tracking isn't changing.
- A separate repo: one script; split out later if it grows.
