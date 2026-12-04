--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/configuring/core/rules/ for more
-- See https://wiki.hypr.land/configuring/core/rules/workspace-rules/ for workspace rules

-- Example windowrules that are useful

hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

-- Terminal tools opened from the bar (nmtui, bluetui, btop: class tui-float-<tool>) open
-- floating and centered, big enough for nmtui (~80 columns) and btop (80x24):
-- about 92x26 at font size 16.
-- The bar starts the tool a moment after the window opens (waybar/scripts/tui.sh):
-- nmtui lays out for the size it sees at startup and draws garbled if it starts
-- before Hyprland has given the window this size.
hl.window_rule({
    name  = "tui-float",
    match = { class = "tui-float-.*" },

    float  = true,
    size   = "1280 860",
    center = true,
})

-- Screenshot editor (Edit on a screenshot notification, or Super+Space -> Capture) opens floating, centered and large
hl.window_rule({
    name  = "satty",
    match = { class = "com.gabm.satty" },

    float  = true,
    size   = "monitor_w*0.8 monitor_h*0.8",
    center = true,
})

-- Screensaver (hypr/scripts/screensaver.sh): full screen, no open/close animation
hl.window_rule({
    name  = "screensaver",
    match = { class = "screensaver" },

    fullscreen = true,
    no_anim    = true,
})

-- Windows tagged "transparent" (Super+Backspace) are see-through (Omarchy)
hl.window_rule({
    name  = "transparent-tag",
    match = { tag = "transparent" },

    opacity = "0.85 0.85",
})

-- Swaync windowrule
hl.layer_rule({ match = { namespace = "swaync-control-center" },     blur = true, ignore_alpha = 0.5 })
hl.layer_rule({ match = { namespace = "swaync-notification-window" }, blur = true, ignore_alpha = 0.5 })

-- Ref https://wiki.hypr.land/configuring/core/rules/workspace-rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--
--     border_size = 0,
--     rounding    = 0,
-- })
--
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--
--     border_size = 0,
--     rounding    = 0,
-- })
