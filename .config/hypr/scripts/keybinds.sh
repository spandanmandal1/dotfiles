#!/bin/bash
# Show all keybindings in rofi, grouped (Super+F1). Lists every bind that has a
# description in hypr/modules/keybinding.lua; type to search, Enter runs the selected
# one (as Omarchy's Super+K does), through run_bind() in keybinding.lua.
# Idea from Omarchy's Super+K.
# Repeats are folded (Super+1…0, arrow keys), key names made readable, and the
# window uses a monospace font so the columns line up.

choice=$(hyprctl binds -j | python3 -I -c '
import json, re, sys

MODS = [(64, "Super"), (4, "Ctrl"), (8, "Alt"), (1, "Shift")]
KEYS = {"RIGHT": "→", "LEFT": "←", "UP": "↑", "DOWN": "↓", "TAB": "Tab", "SPACE": "Space",
        "BACKSPACE": "Backspace", "ESCAPE": "Esc", "Return": "Enter", "comma": ",",
        "code:49": "`", "mouse_down": "Scroll ↓", "mouse_up": "Scroll ↑", "Print": "Print"}
XF86 = {"AudioRaiseVolume": "Volume Up", "AudioLowerVolume": "Volume Down", "AudioMute": "Mute",
        "AudioMicMute": "Mic Mute", "MonBrightnessUp": "Brightness Up",
        "MonBrightnessDown": "Brightness Down", "AudioNext": "Next", "AudioPrev": "Previous",
        "AudioPlay": "Play", "AudioPause": "Pause"}

def keyname(k):
    if k.startswith("XF86"):
        return XF86.get(k[4:], k[4:]) + " key"
    return KEYS.get(k, k)

CODES = {49: "`"}   # binds made with code:N arrive as key "" + keycode N

def combo(b):
    mods = [n for bit, n in MODS if b["modmask"] & bit]
    key = b["key"] or CODES.get(b.get("keycode"), "key %s" % b.get("keycode"))
    return " + ".join(mods + [keyname(key)])

SECTIONS = [  # (title, regex on the description), in display order
    ("Apps & menus", r"Terminal|launcher|^Menu|File manager|Omawrite|Emoji|Share|keybindings|Power menu|Log out|Lock screen"),
    ("Workspaces", r"(Go to|Move window to|Send window to|Next|Previous|Last-used) workspace|scratchpad|[Dd]rop-down"),
    ("Windows", r"window|Close|floating|fullscreen|master|group|[Pp]op |gaps|[Tt]ransparen"),
    ("Clipboard & capture", r"Copy|Paste|Cut|Select all|Clipboard|Screenshot|text from screen|Color picker|recording|URL|video"),
    ("Notifications", r"[Nn]otification|Do not disturb"),
    ("Toggles & tools", r"night light|bar|Performance|Full-screen desktop|[Zz]oom|Notice|[Rr]eminder|Restart waybar"),
    ("Media & hardware keys", r"."),
]

# matching order: specific sections before "Windows", whose regex is broad
MATCH = [SECTIONS[i] for i in (0, 1, 3, 4, 5, 2, 6)]

binds = [b for b in json.load(sys.stdin) if b.get("has_description")]
rows = {}  # (section, description) -> list of key combos, in order
for b in binds:
    desc = b["description"]
    key = b["key"]
    # fold workspace numbers and arrow keys into one line each
    real = desc   # what run_bind() knows it by; folded rows stand for several keys: none
    if re.fullmatch(r"[0-9]", key) and re.search(r"workspace \d+", desc):
        desc = re.sub(r" \d+", "", desc, count=1)
        b = dict(b, key="1…0")
        real = ""
    elif key in ("LEFT", "RIGHT", "UP", "DOWN"):
        desc = re.sub(r" (left|right|up|down)$", "", desc)
        b = dict(b, key="ARROWS")
        real = ""
    section = next(t for t, rx in MATCH if re.search(rx, desc))
    if b["key"].startswith("XF86"):
        section = "Media & hardware keys"
    c = combo(b).replace("ARROWS", "←↑→↓")
    lst, _ = rows.setdefault((section, desc), ([], real))
    if c not in lst:
        lst.append(c)

width = max(len(" / ".join(v)) for v, _ in rows.values())
for title, _ in SECTIONS:
    items = [(d, v) for (s, d), v in rows.items() if s == title]
    if not items:
        continue
    print(f"── {title} " + "─" * max(0, width + 30 - len(title)))
    for d, (v, real) in items:
        keys = " / ".join(v)
        # hidden 2nd column (after a tab): the description to run, or "@keys" when folded
        run = real or "@" + keys
        print(f"  {keys:<{width}}   {d}\t{run}")
' | rofi -dmenu -i -p "Keys" -no-custom \
    -display-columns 1 -display-column-separator '\t' \
    -theme "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi" \
    -theme-str 'window { width: 1000px; } inputbar { background-image: none; padding: 12px; }
                listview { lines: 24; spacing: 0px; } element { padding: 3px 12px; }
                element-text { font: "JetBrainsMono Nerd Font 10"; }') || exit 0

target=${choice#*$'\t'}
[[ $choice == *$'\t'* && -n $target ]] || exit 0   # a section heading: nothing to run
if [[ $target == @* ]]; then
  # folded row (workspaces 1…0, arrow keys): one entry for several keys, so no single action
  notify-send -a Keys "Press the key itself" "${target#@}"
  exit 0
fi
# rofi has closed, so the action applies to the window that had focus before
hyprctl eval "run_bind([==[$target]==])" >/dev/null
