--------------------------------
---- DROP-DOWN TERMINAL ----
--------------------------------

-- A Quake-style terminal on its own special workspace, toggled with Super+`
-- (binds in keybinding.lua). Simplified from Omarchy's qconsole.lua
-- (https://github.com/omacom/omarchy, MIT, Copyright (c) David Heinemeier Hansson).

local CONSOLE = "special:qconsole"

-- Start the terminal the first time the console opens, not at login,
-- so nothing runs until it's wanted.
hl.on("workspace.created", function(ws)
    if ws and ws.name == CONSOLE and ws.is_empty then
        hl.exec_cmd("alacritty --class qconsole", { workspace = CONSOLE .. " silent" })
    end
end)

-- The console terminal floats as a wide band across the top of the screen.
hl.window_rule({
    name  = "qconsole",
    match = { class = "qconsole" },

    float = true,
    size  = "monitor_w*0.8 monitor_h*0.5",
    move  = "monitor_w*0.1 40",
})

-- Dim what's behind while a special workspace (console or scratchpad) is open,
-- and slide it down from the top / back up when it closes.
hl.config({
    decoration = {
        dim_special = 0.6,
    },
})

hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 3, bezier = "fast", style = "slide top" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 2, bezier = "fast", style = "slide bottom" })
