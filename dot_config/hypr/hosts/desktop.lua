-- Desktop (Mara): 3x Dell U2412M, left to right DP-1, DP-2, DP-3.
-- Connector names follow the cables: moving a cable changes them, and the EDID fix too.

hl.monitor({ output = "DP-1", mode = "1920x1200@60", position = "0x0",    scale = 1 })
hl.monitor({ output = "DP-2", mode = "1920x1200@60", position = "1920x0", scale = 1 })
hl.monitor({ output = "DP-3", mode = "1920x1200@60", position = "3840x0", scale = 1 })

-- Workspaces in blocks of three, one block per monitor, left to right:
-- 1-3 left, 4-6 middle, 7-9 right. 1, 4 and 7 are where each monitor starts.
-- (The bar draws the same blocks, with a separator between them.)
local outputs = { "DP-1", "DP-2", "DP-3" }
for i = 1, 9 do
    hl.workspace_rule({
        workspace = tostring(i),
        monitor   = outputs[math.ceil(i / 3)],
        default   = (i % 3 == 1),
    })
end

-- Mouse: flat acceleration, as set in Plasma (kcminputrc PointerAccelerationProfile=1).
-- libinput's default is "adaptive", which speeds up fast movements.
hl.device({
    name          = "keychron-keychron-ultra-link-8k",
    accel_profile = "flat",
})
