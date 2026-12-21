-- Laptop: internal panel eDP-1 plus whatever gets plugged in.
-- Starting point only: tune scale, touchpad and lid once it runs on the machine.

-- Internal panel: preferred mode, Hyprland picks the scale (fractional on
-- small HiDPI panels; set it by hand if XWayland apps look blurry).
hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = "auto" })

-- Touchpad: natural scrolling (tap to click and disable-while-typing are on by default).
hl.config({
    input = {
        touchpad = {
            natural_scroll = true,
        },
    },
})

-- Workspaces: one screen, no blocks. (Two screens = 1-5 | 6-9, see plan; not written yet.)
