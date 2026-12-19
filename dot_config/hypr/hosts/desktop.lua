-- Desktop (Mara): 3x Dell U2412M, left to right DP-1, DP-2, DP-3.
-- Connector names follow the cables: moving a cable changes them, and the EDID fix too.

hl.monitor({ output = "DP-1", mode = "1920x1200@60", position = "0x0",    scale = 1 })
hl.monitor({ output = "DP-2", mode = "1920x1200@60", position = "1920x0", scale = 1 })
hl.monitor({ output = "DP-3", mode = "1920x1200@60", position = "3840x0", scale = 1 })

-- Workspaces 1-3 live on the left, middle and right monitor
hl.workspace_rule({ workspace = "1", monitor = "DP-1", default = true })
hl.workspace_rule({ workspace = "2", monitor = "DP-2", default = true })
hl.workspace_rule({ workspace = "3", monitor = "DP-3", default = true })
