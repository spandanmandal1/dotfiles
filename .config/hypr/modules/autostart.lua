-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/configuring/core/autostart/
-- exec-once is replaced by the "hyprland.start" event, which fires once per session
-- (not on config reload).

hl.on("hyprland.start", function()
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("waybar")
    hl.exec_cmd("swaync") -- notifications; from Nix, nothing else starts it (Super+R restarts both)
    hl.exec_cmd("swayosd-server") -- volume/brightness pop-ups (swayosd-client in keybinding.lua)

    -- Clipboard
    hl.exec_cmd("wl-paste --type text --watch cliphist store")  -- Stores only text data
    hl.exec_cmd("wl-paste --type image --watch cliphist store") -- Stores only image data

    hl.exec_cmd("wl-clip-persist --clipboard regular")
end)
