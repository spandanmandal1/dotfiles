--------------------------
---- PERFORMANCE MODE ----
--------------------------

-- Turns off blur, shadows and animations (the biggest per-frame GPU cost on the iGPU),
-- e.g. on battery. Like Omarchy's "Animations, blur and shadows" toggle.
-- Toggle: Super+Ctrl+Alt+A, or Super+Space -> Toggle -> Performance mode
-- (`hyprctl dispatch performance_toggle`). Loaded last, so it wins over
-- decoration.lua and animation.lua, and the state file keeps it on across reloads
-- (the theme switcher reloads Hyprland).

local flag = os.getenv("HOME") .. "/.local/state/hypr/performance-mode"

local function apply(on)
    hl.config({
        decoration = {
            blur   = { enabled = not on },
            shadow = { enabled = not on },
        },
        animations = { enabled = not on },
    })
end

local function is_on()
    local f = io.open(flag, "r")
    if f then f:close() return true end
    return false
end

if is_on() then apply(true) end

-- global, so the menu can call it: hyprctl dispatch performance_toggle
function performance_toggle()
    local on = not is_on()
    if on then
        os.execute("mkdir -p '" .. os.getenv("HOME") .. "/.local/state/hypr'")
        local f = io.open(flag, "w")
        if f then f:close() end
    else
        os.remove(flag)
    end
    apply(on)
    hl.exec_cmd("notify-send -a Hyprland 'Performance mode " .. (on and "on" or "off") .. "' '" ..
        (on and "Blur, shadows and animations off" or "Blur, shadows and animations back") .. "'")
end
