-- Laptop: internal panel eDP-1 plus whatever gets plugged in.
-- Starting point only: tune scale, touchpad and lid once it runs on the machine.

-- Internal panel: preferred mode at scale 1 ("auto" picks 1.5 on this panel).
hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1 })

-- Touchpad: natural scrolling (tap to click and disable-while-typing are on by default).
hl.config({
    input = {
        touchpad = {
            natural_scroll = true,
        },
    },
})

-- Workspaces: one screen, no blocks. (Two screens = 1-5 | 6-9, see plan; not written yet.)
