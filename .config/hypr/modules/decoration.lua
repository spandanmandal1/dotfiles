-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/configuring/core/config-options/

-- Border colors from the theme switcher (~/.config/theme/theme.sh); Catppuccin if missing
local ok, theme = pcall(dofile, os.getenv("HOME") .. "/.local/state/theme/current/hyprland.lua")
if not ok or type(theme) ~= "table" then
    theme = { active_border = "rgb(89b4fa)", inactive_border = "rgba(585b70aa)" }
end

hl.config({
    general = {
        gaps_in     = 8,
        gaps_out    = 12,
        border_size = 2,

        col = {
            active_border   = theme.active_border,
            inactive_border = theme.inactive_border,
        },

        layout        = "master",
        allow_tearing = false,

        -- Resize by dragging any window border, with a resize cursor on hover (Omarchy)
        resize_on_border        = true,
        extend_border_grab_area = 8,
        hover_icon_on_border    = true,
    },

    decoration = {
        rounding = 4,

        active_opacity   = 1.0,
        inactive_opacity = 0.95,

        blur = {
            enabled = true,
            size    = 4,
            passes  = 1,
        },

        shadow = {
            enabled      = true,
            range        = 8,
            render_power = 2,
        },
    },
})
