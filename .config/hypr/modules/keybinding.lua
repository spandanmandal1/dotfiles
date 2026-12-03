---------------------
---- KEYBINDINGS ----
---------------------

-- See https://wiki.hypr.land/configuring/core/binds/
-- Old bind flags: binde -> { repeating = true }, bindl -> { locked = true },
--                 bindel -> { locked = true, repeating = true }
--
-- Every bind has a description: Super+F1 lists them (hypr/scripts/keybinds.sh).
-- Several binds are adapted from Omarchy (https://github.com/omacom/omarchy,
-- MIT, Copyright (c) David Heinemeier Hansson); marked "(Omarchy)" below.

local programs = require("modules.programs")

local mainMod = "SUPER" -- Sets "Windows" key as main modifier
local scripts = "~/.config/hypr/scripts/"

-- Every action is also kept by its description, so Super+F1 can run the one you pick:
-- keybinds.sh calls `hyprctl eval 'run_bind("<description>")'` (Idea from Omarchy, whose
-- keybindings menu runs the selection; with a Lua config, `hyprctl binds` only shows an
-- internal reference for each action, so it can't be re-run from there.)
BINDS = {}
function run_bind(description)
    local action = BINDS[description]
    if type(action) == "function" then
        action()
    elseif action ~= nil then
        hl.dispatch(action)
    end
end

-- bind(keys, description, dispatcher[, options])
local function bind(keys, description, dispatcher, options)
    options = options or {}
    options.description = description
    BINDS[description] = dispatcher
    hl.bind(keys, dispatcher, options)
end

local function exec(cmd)
    return hl.dsp.exec_cmd(cmd)
end

-------------------------------------------------------------------------------
-- Apps and session
-------------------------------------------------------------------------------

-- Terminal and file manager open in the focused terminal's folder (else ~) (Omarchy)
local cwd = "$(" .. scripts .. "terminal-cwd.sh)"
bind(mainMod .. " + SHIFT + Return", "Terminal (in the focused terminal's folder)", exec(programs.terminal .. ' --working-directory "' .. cwd .. '"'))
bind(mainMod .. " + P",              "App launcher",        exec(programs.menu))
bind(mainMod .. " + SPACE",          "Menu: apps, capture, share, toggles, style, system", exec(scripts .. "menu.sh")) -- (Omarchy)
bind(mainMod .. " + E",              "File manager (in the focused terminal's folder)", exec(programs.fileManager .. ' "' .. cwd .. '"'))
bind(mainMod .. " + SHIFT + W",      "Omawrite (Markdown writer)", exec("omawrite"))

-- Apps: focus the open window (on any workspace) instead of starting a second copy (Omarchy)
local function focus_or_launch(class, cmd)
    return exec(scripts .. "launch-or-focus.sh " .. class .. " " .. cmd)
end
bind(mainMod .. " + SHIFT + B", "Firefox (focus if open)",  focus_or_launch("firefox", "firefox"))
bind(mainMod .. " + SHIFT + O", "Obsidian (focus if open)", focus_or_launch("obsidian", "gtk-launch obsidian"))
bind(mainMod .. " + SHIFT + M", "Telegram (focus if open)", focus_or_launch("org.telegram.desktop", "Telegram"))
bind(mainMod .. " + SHIFT + C",      "Close window",        hl.dsp.window.close()) -- killactive
bind(mainMod .. " + CTRL + SHIFT + C", "Close all windows (asks first)", exec(scripts .. "close-all.sh")) -- (Omarchy)
-- Logout (exit Hyprland). hyprshutdown closes apps gracefully first; fallback exits directly.
-- `hyprctl dispatch exit` no longer works with a Lua config; hyprctl dispatch takes Lua now
bind(mainMod .. " + SHIFT + Q",      "Log out",             exec("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
bind(mainMod .. " + R",              "Restart waybar and swaync", exec("~/.config/waybar/scripts/launch.sh"))
bind(mainMod .. " + SHIFT + Space",  "Hide/show the bar",   exec("pkill -SIGUSR1 waybar")) -- (Omarchy)
bind(mainMod .. " + F1",             "Show keybindings",    exec(scripts .. "keybinds.sh"))
bind(mainMod .. " + SHIFT + T",      "Activity monitor (btop)", exec("~/.config/waybar/scripts/tui.sh btop")) -- (Omarchy)
bind(mainMod .. " + N",              "Notification center", exec("swaync-client -t"))
bind(mainMod .. " + CTRL + L",       "Lock screen",         exec("pidof hyprlock || hyprlock")) -- (Omarchy)
bind(mainMod .. " + ESCAPE",         "Power menu",          exec(scripts .. "powermenu.sh"))          -- (Omarchy)
bind(mainMod .. " + CTRL + E",       "Emoji picker",        exec([[rofi -modi emoji -show emoji -theme "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi"]])) -- (Omarchy)
bind(mainMod .. " + CTRL + S",       "Share (LocalSend)",   exec(scripts .. "share.sh"))              -- (Omarchy)

-- Screen zoom around the cursor, e.g. for presentations (Omarchy)
bind(mainMod .. " + CTRL + Z", "Zoom in", function()
    local zoom = hl.get_config("cursor.zoom_factor") or 1
    hl.config({ cursor = { zoom_factor = zoom + 1 } })
end, { repeating = true })
bind(mainMod .. " + CTRL + ALT + Z", "Reset zoom", function()
    hl.config({ cursor = { zoom_factor = 1 } })
end)

-- Notifications (Omarchy); xkb names the comma key "comma"
bind(mainMod .. " + comma",               "Notification: open / run its action", exec("swaync-client -a 0"))
bind(mainMod .. " + ALT + comma",         "Notification: dismiss latest",        exec("swaync-client --close-latest"))
bind(mainMod .. " + SHIFT + comma",       "Notifications: dismiss all",          exec("swaync-client -C"))
bind(mainMod .. " + SHIFT + ALT + comma", "Notification history",                exec("swaync-client -t"))
bind(mainMod .. " + CTRL + ALT + comma",  "Do not disturb on/off",               exec("swaync-client -d && pkill -RTMIN+8 waybar"))

-------------------------------------------------------------------------------
-- Windows and layout
-------------------------------------------------------------------------------

bind(mainMod .. " + T", "Toggle floating",   hl.dsp.window.float({ action = "toggle" }))
bind(mainMod .. " + F", "Toggle fullscreen", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
bind(mainMod .. " + CTRL + F", "Tiled fullscreen: the app goes fullscreen inside its tile", exec(scripts .. "tiled-fullscreen.sh")) -- (Omarchy)

-- Master layout
bind(mainMod .. " + J",         "Focus next window",     hl.dsp.layout("cyclenext"))
bind(mainMod .. " + K",         "Focus previous window", hl.dsp.layout("cycleprev"))
bind(mainMod .. " + SHIFT + J", "Swap with next window", hl.dsp.layout("swapnext"))
bind(mainMod .. " + SHIFT + K", "Swap with previous window", hl.dsp.layout("swapprev"))
bind(mainMod .. " + O",         "Cycle master orientation", hl.dsp.layout("orientationcycle left top"))

-- Pop a window out: float it at 1300x900, centered, pinned above everything on every
-- workspace (e.g. a video). Again to put it back. (Omarchy's Super+O; Super+O is taken here)
bind(mainMod .. " + ALT + O", "Pop window out / back in", function()
    local w = hl.get_active_window()
    if not w then return end
    local win = "address:" .. w.address
    -- explicit set/unset: chained toggles in one callback don't all apply
    if w.pinned then
        hl.dispatch(hl.dsp.window.pin({ window = win, action = "unset" }))
        hl.dispatch(hl.dsp.window.float({ window = win, action = "unset" }))
    else
        hl.dispatch(hl.dsp.window.float({ window = win, action = "set" }))
        hl.dispatch(hl.dsp.window.resize({ window = win, x = 1300, y = 900 }))
        hl.dispatch(hl.dsp.window.center({ window = win }))
        hl.dispatch(hl.dsp.window.pin({ window = win, action = "set" }))
        hl.dispatch(hl.dsp.window.alter_zorder({ window = win, mode = "top" }))
    end
end)
bind(mainMod .. " + Return",    "Swap with master",      hl.dsp.layout("swapwithmaster"))
bind(mainMod .. " + H", "Shrink master area", hl.dsp.layout("mfact -0.02"), { repeating = true })
bind(mainMod .. " + L", "Grow master area",   hl.dsp.layout("mfact +0.02"), { repeating = true })

-- Arrow keys: focus / swap in a direction (Omarchy)
for key, dir in pairs({ LEFT = "l", RIGHT = "r", UP = "u", DOWN = "d" }) do
    bind(mainMod .. " + " .. key,             "Focus window " .. key:lower(), hl.dsp.focus({ direction = dir }))
    bind(mainMod .. " + SHIFT + " .. key,     "Swap window " .. key:lower(),  hl.dsp.window.swap({ direction = dir }))
    bind(mainMod .. " + ALT + " .. key,       "Move window into group " .. key:lower(), hl.dsp.window.move({ into_group = dir }))
end

-- Alt+Tab: cycle windows on this workspace and raise the one you land on (Omarchy)
bind("ALT + TAB", "Next window on workspace", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.bring_to_top())
end)
bind("ALT + SHIFT + TAB", "Previous window on workspace", hl.dsp.window.cycle_next({ next = false }))

-- Window groups (tabs) (Omarchy)
bind(mainMod .. " + G",               "Toggle window group",       hl.dsp.group.toggle())
bind(mainMod .. " + ALT + G",         "Move window out of group",  hl.dsp.window.move({ out_of_group = true }))
bind(mainMod .. " + ALT + TAB",       "Next window in group",      hl.dsp.group.next())
bind(mainMod .. " + ALT + SHIFT + TAB", "Previous window in group", hl.dsp.group.prev())
bind(mainMod .. " + ALT + mouse_down", "Next window in group",     hl.dsp.group.next())
bind(mainMod .. " + ALT + mouse_up",   "Previous window in group", hl.dsp.group.prev())

-- Per-window transparency: toggles the "transparent" tag; the rule is in windowrules.lua (Omarchy)
bind(mainMod .. " + BACKSPACE", "Toggle window transparency", hl.dsp.window.tag({ tag = "transparent" }))

-- Gaps on/off for all windows (Omarchy). Values must match decoration.lua.
local gaps_off = false
local function set_gaps(off)
    gaps_off = off
    if off then
        hl.config({ general = { gaps_in = 0, gaps_out = 0, border_size = 0 }, decoration = { rounding = 0 } })
    else
        hl.config({ general = { gaps_in = 5, gaps_out = 10, border_size = 2 }, decoration = { rounding = 4 } })
    end
end
bind(mainMod .. " + SHIFT + BACKSPACE", "Toggle gaps and borders", function() set_gaps(not gaps_off) end)

-- Full-screen desktop: bar and gaps off together for the most screen; again to restore (Omarchy)
-- global, so the menu can call it: hyprctl dispatch fullscreen_desktop_toggle
local desktop_full = false
function fullscreen_desktop_toggle()
    desktop_full = not desktop_full
    set_gaps(desktop_full)
    hl.exec_cmd("pkill -SIGUSR1 waybar")   -- toggles the bar
end
bind(mainMod .. " + CTRL + ALT + F", "Full-screen desktop (no bar, no gaps)", function() fullscreen_desktop_toggle() end)

-------------------------------------------------------------------------------
-- Workspaces
-------------------------------------------------------------------------------

-- Super+[0-9] switch, Super+Shift+[0-9] move window and follow,
-- Super+Shift+Alt+[0-9] move window and stay here (Omarchy)
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    bind(mainMod .. " + " .. key,               "Go to workspace " .. i,           hl.dsp.focus({ workspace = i }))
    bind(mainMod .. " + SHIFT + " .. key,       "Move window to workspace " .. i,  hl.dsp.window.move({ workspace = i }))
    bind(mainMod .. " + SHIFT + ALT + " .. key, "Send window to workspace " .. i .. " (stay)", hl.dsp.window.move({ workspace = i, follow = false }))
end

-- Next / previous / last-used workspace on this monitor (Omarchy)
bind(mainMod .. " + TAB",         "Next workspace",      hl.dsp.focus({ workspace = "m+1" }))
bind(mainMod .. " + SHIFT + TAB", "Previous workspace",  hl.dsp.focus({ workspace = "m-1" }))
bind(mainMod .. " + CTRL + TAB",  "Last-used workspace", hl.dsp.focus({ workspace = "previous_per_monitor" }))

-- Scroll through existing workspaces with mainMod + scroll
bind(mainMod .. " + mouse_down", "Next workspace",     hl.dsp.focus({ workspace = "e+1" }))
bind(mainMod .. " + mouse_up",   "Previous workspace", hl.dsp.focus({ workspace = "e-1" }))

-- Scratchpad
-- switching workspace hides an open scratchpad / drop-down terminal (Hyprland's default
-- keeps it on top, so the switch seemed to do nothing)
hl.config({ binds = { hide_special_on_workspace_change = true } })
bind(mainMod .. " + S",         "Toggle scratchpad",         hl.dsp.workspace.toggle_special("magic"))
bind(mainMod .. " + SHIFT + S", "Move window to scratchpad", hl.dsp.window.move({ workspace = "special:magic", follow = false }))

-- Drop-down terminal (code:49 = the key above Tab); set up in console.lua (Omarchy)
bind(mainMod .. " + code:49",         "Drop-down terminal",               hl.dsp.workspace.toggle_special("qconsole"))
bind(mainMod .. " + SHIFT + code:49", "Move window to drop-down terminal", hl.dsp.window.move({ workspace = "special:qconsole", follow = false }))

-------------------------------------------------------------------------------
-- Universal clipboard: Super+C/V/X/A work in terminals and everywhere else (Omarchy)
-------------------------------------------------------------------------------

-- Press and release the shortcut on the focused window. Released after 50 ms
-- because Hyprland's send_shortcut can leave a key stuck down otherwise.
local function send_shortcut(mods, key)
    return function()
        hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
        hl.timer(function()
            hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
        end, { timeout = 50, type = "oneshot" })
    end
end

local terminals = { Alacritty = true, kitty = true, qconsole = true }

local function terminal_aware(key)
    return function()
        local window = hl.get_active_window()
        if window and terminals[window.class] then
            send_shortcut("CTRL SHIFT", key)()
        else
            send_shortcut("CTRL", key)()
        end
    end
end

bind(mainMod .. " + C", "Copy",       terminal_aware("C"))
bind(mainMod .. " + V", "Paste",      terminal_aware("V"))
bind(mainMod .. " + X", "Cut",        send_shortcut("CTRL", "X"))
bind(mainMod .. " + A", "Select all", send_shortcut("CTRL", "A"))
bind(mainMod .. " + SHIFT + V", "Clipboard history", exec([[sh -c 'cliphist list | rofi -dmenu -display-columns 2 -p "Clipboard" -theme "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/style.rasi" | cliphist decode | wl-copy']]))

-------------------------------------------------------------------------------
-- Capture
-------------------------------------------------------------------------------

bind("Print",                         "Screenshot: region",       exec(scripts .. "screenshot.sh region")) -- notification: Edit opens satty (Omarchy)
bind(mainMod .. " + Print",           "Screenshot: full screen",  exec(scripts .. "screenshot.sh output"))
bind(mainMod .. " + SHIFT + Print",   "Screenshot: active window", exec(scripts .. "screenshot.sh window"))
bind("SHIFT + Print",                 "Screenshot: region, then edit (satty)", exec("hyprshot -m region --raw | satty --filename -")) -- (Omarchy)
bind(mainMod .. " + CTRL + Print",    "Copy text from screen (OCR)", exec(scripts .. "ocr.sh"))   -- (Omarchy)
bind(mainMod .. " + ALT + Print",     "Color picker",             exec("pkill hyprpicker || hyprpicker -a")) -- (Omarchy)
bind(mainMod .. " + SHIFT + ALT + Print", "Read a QR code on screen (copies it)", exec(scripts .. "qr.sh")) -- (Omarchy)
bind("ALT + Print",                   "Start/stop screen recording", exec(scripts .. "record.sh")) -- (Omarchy)

-------------------------------------------------------------------------------
-- Hardware keys
-------------------------------------------------------------------------------

-- Volume, brightness and media keys show a pop-up (swayosd, as in Omarchy v3).
-- Brightness goes through brightness.sh (brightnessctl curve; swayosd only shows it).
-- Volume is capped at 100% by ~/.config/swayosd/config.toml (max_volume).
local osd = "swayosd-client "
bind("XF86AudioRaiseVolume",  "Volume up",       exec(osd .. "--output-volume +5"),          { locked = true, repeating = true })
bind("XF86AudioLowerVolume",  "Volume down",     exec(osd .. "--output-volume -5"),          { locked = true, repeating = true })
bind("XF86AudioMute",         "Mute",            exec(osd .. "--output-volume mute-toggle"), { locked = true })
bind("XF86AudioMicMute",      "Mute microphone", exec(scripts .. "mic-mute.sh"),  { locked = true })
bind("XF86MonBrightnessUp",   "Brightness up",   exec(scripts .. "brightness.sh up"),             { locked = true, repeating = true })
bind("XF86MonBrightnessDown", "Brightness down", exec(scripts .. "brightness.sh down"),             { locked = true, repeating = true })

bind("XF86AudioNext",  "Next track",     exec(osd .. "--playerctl next"),       { locked = true })
bind("XF86AudioPause", "Play/pause",     exec(osd .. "--playerctl play-pause"), { locked = true })
bind("XF86AudioPlay",  "Play/pause",     exec(osd .. "--playerctl play-pause"), { locked = true })
bind("XF86AudioPrev",  "Previous track", exec(osd .. "--playerctl prev"),       { locked = true })

-- Quick notices, reminders, performance mode (Omarchy)
bind(mainMod .. " + CTRL + ALT + T", "Notice: date and time",  exec(scripts .. "notices.sh time"))
bind(mainMod .. " + CTRL + ALT + B", "Notice: battery",        exec(scripts .. "notices.sh battery"))
bind(mainMod .. " + CTRL + R",       "Set a reminder",         exec(scripts .. "reminder.sh set"))
bind(mainMod .. " + CTRL + ALT + R", "Reminders: list / cancel", exec(scripts .. "reminder.sh list"))
bind(mainMod .. " + CTRL + ALT + A", "Performance mode on/off (blur, shadows, animations)", function() performance_toggle() end)

-- Browser (Omarchy idea): copy the page's URL / download its video with yt-dlp.
-- browser-url.sh sends Ctrl+L, Ctrl+C, Esc to the focused browser (Firefox has no Omarchy extension).
bind("ALT + SHIFT + L", "Copy the browser page's URL", exec(scripts .. "browser-url.sh copy"))
bind("ALT + SHIFT + D", "Download the video on the browser page (yt-dlp)", exec(scripts .. "browser-url.sh download"))

-- Next wallpaper of the current theme (Omarchy's Super+Ctrl+W)
bind(mainMod .. " + CTRL + W", "Next wallpaper (this theme)", exec("~/.config/theme/theme.sh wallpaper next"))

-- Night light on/off (hyprsunset at 3000K)
bind(mainMod .. " + F5", "Toggle night light", exec(scripts .. "nightlight.sh"))
