-------------------
----  IMPORTS  ----
-------------------

require("keybinds")
require("dux")
require("hyprexpo")

--------------------
----  MONITORS  ----
--------------------

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

local scaling = 1

-- `disabled` has to be passed every time, a rule without it keeps the old value
local function laptop_monitor(disabled)
    hl.monitor({
        output   = "eDP-1",
        mode     = "1920x1080",
        position = "auto",
        scale    = scaling,
        disabled = disabled,
    })
end

-- Check the lid on (re)load, otherwise saving this file turns on the panel while it's closed
local function lid_closed()
    local f = io.open("/proc/acpi/button/lid/LID/state")
    if not f then return false end
    local closed = f:read("a"):find("closed") ~= nil
    f:close()
    return closed
end

laptop_monitor(lid_closed())

local function docked()
    for _, monitor in ipairs(hl.get_monitors()) do
        if monitor.name ~= "eDP-1" then return true end
    end
    return false
end

-- The panel is only turned off when docked, since otherwise closing the lid
-- suspends anyway. Turning off the only monitor makes Hyprland add a
-- temporary FALLBACK output, and removing it on wake can kill clients, like
-- DMS's lock screen and Xwayland (hyprwm/Hyprland#15635)
hl.bind("switch:off:Lid Switch", function() laptop_monitor(false) end, { locked = true })
hl.bind("switch:on:Lid Switch", function()
    if docked() then laptop_monitor(true) end
end, { locked = true })

hl.monitor({
    output   = "HDMI-A-2",
    mode     = "1920x1080@120",
    position = "auto-left",
    scale    = "auto",
})

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("brave-origin")
    hl.exec_cmd("neovide")
    hl.exec_cmd("ghostty")
    hl.exec_cmd("beeper")

    hl.exec_cmd("maestral_qt")
end)

---Always open program on the given workspace
---@param class string
---@param ws string
local function open_on_workspace(class, ws)
    hl.window_rule({ match = { class = class }, workspace = ws })
end

open_on_workspace("brave-origin", "1")
open_on_workspace("neovide", "2")
open_on_workspace("com.mitchellh.ghostty", "3")
open_on_workspace("Spotify", "4")
open_on_workspace("beepertexts", "5")

-- Bitwarden browser extension popouts (e.g. sign-in), matched by its permanent Web Store extension ID
hl.window_rule({ match = { class = ".*nngceckbapebfimnlniiiahkandclblb.*" }, float = true })

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("GDK_SCALE", tostring(scaling))
hl.env("XCURSOR_SIZE", "20")
hl.env("HYPRCURSOR_SIZE", "20")

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in           = 3,
        gaps_out          = 6,

        border_size       = 2,

        col               = {
            active_border = {
                colors = { "rgba(33ccffee)", "rgba(00ff99ee)" },
                angle = 45,
            },
            inactive_border = "rgba(595959aa)",
        },

        resize_on_border  = true,
        allow_tearing     = false,

        layout            = "scrolling",

        no_focus_fallback = true,
    },

    decoration = {
        rounding         = 18,
        rounding_power   = 2,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow           = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = "rgba(1a1a1aee)",
        },

        blur             = {
            enabled  = true,
            size     = 3,
            passes   = 3,
            vibrancy = 0.1696,
        },
    },
})

local function bezier_curve(name, c1, c2)
    hl.curve(name, { type = "bezier", points = { c1, c2 } })
end

local function animation(leaf, speed, bezier, style)
    local opts = { leaf = leaf, enabled = true, speed = speed, bezier = bezier }
    if style then opts.style = style end
    hl.animation(opts)
end

bezier_curve("easeOutQuint", { 0.23, 1 }, { 0.32, 1 })
bezier_curve("easeInOutCubic", { 0.65, 0.05 }, { 0.36, 1 })
bezier_curve("linear", { 0, 0 }, { 1, 1 })
bezier_curve("almostLinear", { 0.5, 0.5 }, { 0.75, 1.0 })
bezier_curve("quick", { 0.15, 0 }, { 0.1, 1 })

animation("global", 10, "default")
animation("border", 5.39, "easeOutQuint")
animation("windows", 2.5, "easeOutQuint")
animation("fadeIn", 1.73, "almostLinear")
animation("fadeOut", 1.46, "almostLinear")
animation("fade", 2, "quick")
animation("layers", 3.81, "easeOutQuint")
animation("layersIn", 4, "easeOutQuint", "fade")
animation("layersOut", 10.5, "linear", "fade")
animation("workspaces", 1, "easeOutQuint", "slidevert")

hl.config({
    dwindle = {
        preserve_split = true,
    },
    master = {
        new_status = "master",
    },
    scrolling = {
        explicit_column_widths = "0.5, 0.667, 0.333",
    },
    misc = {
        force_default_wallpaper    = 0,
        disable_hyprland_logo      = true,
        focus_on_activate          = true,
        -- When docked, the lid binds re-add eDP-1 on wake, and DMS needs >1s (the
        -- default) to put its lock surface on it, so Hyprland briefly shows
        -- "lockscreen app died". Only hides it within 5s (awake time) of locking
        lockdead_screen_delay      = 5000,
        -- If DMS dies while locked, let it take the lock back when systemd
        -- restarts it, instead of being stuck on "lockscreen app died"
        allow_session_lock_restore = true,
    },
})

---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout                   = "se, se",
        kb_variant                  = "us,",
        kb_model                    = "",
        kb_options                  = "grp:win_space_toggle",
        kb_rules                    = "",

        follow_mouse                = 2,
        float_switch_override_focus = 0,

        accel_profile               = "flat",

        touchpad                    = {
            natural_scroll = true,
            scroll_factor  = 0.3,
            drag_3fg       = 1,
        },
    },
})

-- ThinkPad's trackpoint
hl.device({
    name = "elan-trackpoint",
    sensitivity = 1,
})

-- ThinkPad's touchpad
hl.device({
    name = "elan-touchpad",
    sensitivity = 1,
})

hl.config({
    cursor = {
        inactive_timeout = 1,
    },
})

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- Workspace 9 lives on the laptop panel, everything else on the external monitor
for workspace = 1, 10 do
    hl.workspace_rule({
        workspace = tostring(workspace),
        monitor   = workspace == 9 and "eDP-1" or "HDMI-A-2",
        default   = workspace == 9 or workspace == 1, -- what each monitor shows when it turns on
    })
end
