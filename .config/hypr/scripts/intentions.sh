#!/bin/bash
# Intentions: notifications for the AniList-style list in the Obsidian vault
# (Categories/Intentions.md, Templates/Bases/Intentions.base). Run hourly by the
# intentions timer (home.nix); catches up at login if the laptop was off.
#   intentions.sh           notify about items that newly went Paused or Dropped
#   intentions.sh status    print every item with its status (changes nothing)
#   intentions.sh add       add an item from rofi (name, status, pattern; last = today)
#
# Apart from `add`, read-only: it never edits notes (no Syncthing conflicts with the phone). The status
# rules are the same as the Base's formulas, so both show the same thing:
#   an item = a note with categories [[Intentions]], or a `Pending -` note
#   touched = its `last` date, else when the note file was last changed
#   Current not touched for 14 days -> Paused; 30 days more -> Dropped
#   Paused not touched for 30 days  -> Dropped
# What it already told you is kept in ~/.local/state/intentions/ (not in the vault), so
# each change is announced once. Vault path: $INTENTIONS_VAULT.

export INTENTIONS_VAULT="${INTENTIONS_VAULT:-$HOME/Documents/Obsidian/understanding}"
export INTENTIONS_STATE="${XDG_STATE_HOME:-$HOME/.local/state}/intentions"

# add (Super+Space -> Intentions -> Add): asks in rofi for the name, status and pattern,
# then creates <name>.md in the vault root (I write in it) with last = today. The only time this script writes
# to the vault, and only a new note, never an existing one.
if [[ ${1:-} == add ]]; then
  theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi"
  pick() { printf '%s\n' "${@:2}" | rofi -dmenu -i -no-custom -p "" -theme "$theme" \
    -theme-str "entry { width: 420px; placeholder: \"$1\"; }"; }
  ask() { rofi -dmenu -p "" -theme "$theme" \
    -theme-str "listview { enabled: false; } entry { width: 420px; placeholder: \"$1\"; }" </dev/null; }

  name=$(ask "Name (book, course, project…)") || exit 0
  # characters Obsidian can't use in note names or links, or Android can't store
  name=$(printf '%s' "$name" | tr -d '/\\:*?"<>|#^[]' | tr -s ' ' | sed 's/^ *//; s/ *$//')
  [[ -n $name ]] || exit 0
  file="$INTENTIONS_VAULT/$name.md"   # root: I write in it (vault README: root = my own words)
  # same name anywhere in the vault would make [[links]] ambiguous
  if [[ -e $file ]] || [[ -n $(find "$INTENTIONS_VAULT" -path '*/.*' -prune -o -name "$name.md" -print -quit) ]]; then
    notify-send -a Intentions "Already on the list" "$name"
    exit 1
  fi
  # each choice shows when to use it; the name (before " — ") goes into the note as a [[link]]
  status=$(pick "Status: where is it now?" \
    "Current — doing it now (Paused after 14 days untouched)" \
    "Completed — finished" \
    "Planning — want to do it, not started yet" \
    "Dropped — decided not to do it") || exit 0
  status="[[${status%% —*}]]"
  pattern=$(pick "Pattern: which trap is it? (Esc: none)" \
    "Collecting — got it, but owning it feels like progress" \
    "Preparing — groundwork for something not started" \
    "Consuming — taking in info instead of practising" \
    "Planning — an intention not acted on yet" \
    "Postponing — keep pushing it to later") || pattern=""
  [[ -n $pattern ]] && pattern="[[${pattern%% —*}]]"
  why=""
  if [[ $status == "[[Dropped]]" ]]; then why=$(ask "Why dropped? (optional)") || why=""; fi
  today=$(date +%F)

  {
    printf -- '---\ncategories:\n  - "[[Intentions]]"\n'
    printf 'status: "%s"\n' "$status"
    if [[ -n $pattern ]]; then printf 'pattern: "%s"\n' "$pattern"; else printf 'pattern:\n'; fi
    printf 'last: %s\n' "$today"
    if [[ -n $why ]]; then printf 'why: "%s"\n' "${why//\"/\'}"; else printf 'why:\n'; fi
    printf 'topics: []\ncreated: %s\n---\n' "$today"
  } >"$file"
  notify-send -a Intentions "Added: $name" "${status//[\[\]]/}${pattern:+ · ${pattern//[\[\]]/}}"
  exit 0
fi

exec python3 -I - "${1:-notify}" <<'EOF'
import datetime as dt, json, os, re, subprocess, sys

mode = sys.argv[1]
vault = os.environ["INTENTIONS_VAULT"]
state_file = os.path.join(os.environ["INTENTIONS_STATE"], "announced.json")
today = dt.date.today()
if mode not in ("notify", "status"):
    sys.exit("usage: intentions.sh [status]")
if not os.path.isdir(vault):
    sys.exit(0)  # vault not here (other machine): nothing to do

def frontmatter(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        if f.readline().strip() != "---":
            return ""
        lines = []
        for line in f:
            if line.strip() == "---":
                return "".join(lines)
            lines.append(line)
    return ""

def prop(fm, key):
    m = re.search(rf"^{key}:[ \t]*(.*)$", fm, re.M)
    return m.group(1).strip().strip("\"'") if m else ""

items = []
for root, dirs, files in os.walk(vault):
    dirs[:] = [d for d in dirs if not d.startswith(".") and d != "Templates"]
    for name in files:
        if not name.endswith(".md") or "Template" in name or ".sync-conflict-" in name:
            continue
        path = os.path.join(root, name)
        fm = frontmatter(path)
        pending = "Pending -" in name
        if "[[Intentions]]" not in fm and not pending:
            continue
        raw = prop(fm, "status").lower()   # "Completed" or "[[Completed]]", any case
        base = next((s for k, s in [("current", "Current"), ("complete", "Completed"), ("pause", "Paused"),
                                    ("drop", "Dropped")] if k in raw),
                    "Planning" if raw else ("Current" if pending else "Planning"))
        try:
            touched = dt.date.fromisoformat(prop(fm, "last")[:10])
        except ValueError:
            touched = dt.date.fromtimestamp(os.path.getmtime(path))
        idle = (today - touched).days
        state = base
        if base == "Current" and idle > 44:   state = "Dropped"
        elif base == "Current" and idle > 14: state = "Paused"
        elif base == "Paused" and idle > 30:  state = "Dropped"
        items.append((os.path.relpath(path, vault), name[:-3], base, state, idle))

order = ["Current", "Paused", "Planning", "Completed", "Dropped"]
if mode == "status":
    for rel, title, base, state, idle in sorted(items, key=lambda i: (order.index(i[3]) if i[3] in order else 9, -i[4])):
        moved = f"  (was {base})" if state != base else ""
        print(f"{state:<10} {idle:>4}d  {title}{moved}")
    sys.exit(0)

try:
    with open(state_file) as f:
        announced = json.load(f)
except (OSError, ValueError):
    announced = {}

new, keep = [], {}
for rel, title, base, state, idle in items:
    if state == base:
        continue                      # touched again or set by hand: forget it
    keep[rel] = state
    if announced.get(rel) != state:
        new.append((title, state, idle))

if new:
    paused = [n for n in new if n[1] == "Paused"]
    dropped = [n for n in new if n[1] == "Dropped"]
    head = ", ".join(x for x in [f"{len(paused)} paused" if paused else "", f"{len(dropped)} dropped" if dropped else ""] if x)
    body = [f"Paused: {t} ({d} days untouched)" for t, _, d in paused]
    body += [f"Dropped: {t} ({d} days untouched)" for t, _, d in dropped]
    if dropped:
        body.append("Write why in the note, or set last to today to keep it.")
    elif paused:
        body.append("Set last to today to keep it, or let it drop.")
    subprocess.run(["notify-send", "-a", "Intentions", f"Intentions: {head}", "\n".join(body[:8])])

os.makedirs(os.path.dirname(state_file), exist_ok=True)
with open(state_file, "w") as f:
    json.dump(keep, f, indent=1)
EOF
