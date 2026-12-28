local cmd = hl.dsp.exec_cmd
local bind = hl.bind

local repeat_locked = { locked = true, repeating = true }

local function bind_super(keys, call, options)
    bind(("%s + %s"):format("SUPER", keys), call, options)
end

-- Vicinae (launcher)
local vicinaeUrl = "vicinae://launch"

local function vicinae(path)
    return cmd("vicinae " .. vicinaeUrl .. path)
end

bind("SUPER + SUPER_L", cmd("vicinae toggle"), { release = true })

bind_super("V", vicinae("/clipboard/history"))
bind_super("period", vicinae("/core/search-emojis"))

-- Hex dictation (see `home/hex.nix`)
bind_super("apostrophe", hl.dsp.global("anomaly.hex:dictation"))

-- Ghostty dropdown terminal
bind_super("semicolon", cmd("ghostty +toggle-quick-terminal"))

-- Screenshots
bind("CTRL + PRINT", cmd("hyprshot --clipboard-only --mode active --mode output"))
bind("SHIFT + PRINT", cmd("hyprshot --clipboard-only --mode window"))
bind("PRINT", cmd("hyprshot --clipboard-only --mode region"))

-- Manage windows
bind_super("Q", hl.dsp.window.close())
bind_super("X", hl.dsp.window.float({ action = "toggle" }))
bind_super("SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
-- This no longer toggles, there's a discussion here:
-- https://github.com/hyprwm/Hyprland/discussions/14646
bind_super("F", hl.dsp.window.fullscreen({ mode = "maximized" }))

bind_super("SHIFT + L", hl.dsp.window.move({ direction = "r" }))
bind_super("SHIFT + K", hl.dsp.window.move({ direction = "u" }))
bind_super("SHIFT + J", hl.dsp.window.move({ direction = "d" }))
bind_super("SHIFT + H", hl.dsp.window.move({ direction = "l" }))

bind_super("ALT + L", hl.dsp.window.resize({ x = 20, y = 0, relative = true }), repeat_locked)
bind_super("ALT + H", hl.dsp.window.resize({ x = -20, y = 0, relative = true }), repeat_locked)
bind_super("ALT + K", hl.dsp.window.resize({ x = 0, y = -20, relative = true }), repeat_locked)
bind_super("ALT + J", hl.dsp.window.resize({ x = 0, y = 20, relative = true }), repeat_locked)

-- Move window focus
bind_super("H", hl.dsp.focus({ direction = "l" }))
bind_super("J", hl.dsp.focus({ direction = "d" }))
bind_super("K", hl.dsp.focus({ direction = "u" }))
bind_super("L", hl.dsp.focus({ direction = "r" }))
bind_super("grave", hl.dsp.focus({ last = true })) -- Backtick

-- Switch workspaces with SUPER + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    bind_super(key, hl.dsp.focus({ workspace = i }))
    bind_super("SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

bind_super("J", hl.dsp.focus({ workspace = 'e+1' }))
bind_super("K", hl.dsp.focus({ workspace = 'e-1' }))

-- Horizontal resizing
bind_super("R", hl.dsp.layout("colresize +conf"))
bind_super("SHIFT + R", hl.dsp.layout("colresize -conf"))
bind_super("equal", hl.dsp.layout("colresize +0.05"))
bind_super("minus", hl.dsp.layout("colresize -0.05"))

-- Focus/move to other monitor
bind_super("CTRL + L", hl.dsp.focus({ monitor = "r" }))
bind_super("CTRL + H", hl.dsp.focus({ monitor = "l" }))
bind_super("SHIFT + J", hl.dsp.window.move({ workspace = "+1" }))
bind_super("SHIFT + K", hl.dsp.window.move({ workspace = "-1" }))
bind_super("CTRL + SHIFT + L", hl.dsp.window.move({ monitor = "r" }))
bind_super("CTRL + SHIFT + H", hl.dsp.window.move({ monitor = "l" }))

-- Scroll through existing workspaces with mainMod + scroll
bind_super("mouse_down", hl.dsp.focus({ workspace = "e+1" }))
bind_super("mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
bind_super("mouse:272", hl.dsp.window.drag(), { mouse = true })
bind_super("mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for LCD brightness
bind("XF86MonBrightnessUp", cmd("brightnessctl -e4 -n2 set 5%+"), repeat_locked)
bind("XF86MonBrightnessDown", cmd("brightnessctl -e4 -n2 set 5%-"), repeat_locked)

-- Handled by DMS in `dux.lua`
-- bind("XF86AudioRaiseVolume", cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), repeat_locked)
-- bind("XF86AudioLowerVolume", cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), repeat_locked)
-- bind("XF86AudioMute", cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), repeat_locked)
-- bind("XF86AudioMicMute", cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), repeat_locked)
