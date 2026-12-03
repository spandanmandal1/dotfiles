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
    hl.exec_cmd("hypridle") -- lock after 5 min idle, screen off after 5.5, lock before suspend (hypridle.conf)
    hl.exec_cmd("swayosd-server") -- volume/brightness pop-ups (swayosd-client in keybinding.lua)
    hl.exec_cmd("~/.config/hypr/scripts/portal-watch.sh") -- opens Wi-Fi sign-in pages (hotels, colleges)
    -- password prompt for GUI apps that need root (mount a disk in Thunar, LACT, network
    -- settings); without an agent they fail silently. Omarchy uses hyprpolkitagent.
    hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
    -- USB drives and SD cards mount by themselves (under /run/media/$USER) with a
    -- notification whose button opens them in Thunar; unmount: Thunar's eject button
    hl.exec_cmd("udiskie --automount --notify --no-tray --file-manager thunar")

    -- Clipboard
    hl.exec_cmd("wl-paste --type text --watch cliphist store")  -- Stores only text data
    hl.exec_cmd("wl-paste --type image --watch cliphist store") -- Stores only image data

    hl.exec_cmd("wl-clip-persist --clipboard regular")
end)
