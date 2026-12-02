-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/configuring/core/config-options/

-- Border colors from the theme switcher (~/.config/theme/theme.sh); Catppuccin if missing
local ok, theme = pcall(dofile, os.getenv("HOME") .. "/.local/state/theme/current/hyprland.lua")
if not ok or type(theme) ~= "table" then
    theme = {
        active_border   = { colors = { "rgba(89b4faee)", "rgba(a6e3a1ee)" }, angle = 45 },
        inactive_border = "rgba(585b70aa)",
    }
end

hl.config({
    general = {
        -- Window style from Omarchy: tight gaps, gradient border, thin crisp shadow,
        -- darker frosted blur (corners kept rounded)
        gaps_in     = 5,
        gaps_out    = 10,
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
            enabled    = true,
            size       = 2,
            passes     = 2,
            special    = true,  -- blur behind the scratchpad / drop-down terminal too
            brightness = 0.60,
            contrast   = 0.75,
        },

        shadow = {
            enabled      = true,
            range        = 2,
            render_power = 3,
            color        = "rgba(1a1a1aee)",
        },
    },
})

-- Window groups (Super+G) use the same border colors
hl.config({
    group = {
        col = {
            border_active          = theme.active_border,
            border_inactive        = theme.inactive_border,
            border_locked_active   = theme.active_border,
            border_locked_inactive = theme.inactive_border,
        },
    },
})
