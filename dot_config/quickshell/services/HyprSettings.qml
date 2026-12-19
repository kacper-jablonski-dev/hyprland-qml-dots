pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Hyprland and hypridle values for the Settings window.
//   Hyprland: set(path, value) applies a value now (hyprctl eval) and saves it in
//   ~/.config/hypr/settings.lua, which hyprland.lua loads last, so it overrides
//   hyprland.lua and survives restarts. One line per changed option; delete a
//   line (or press Reset) to go back to hyprland.lua's value.
//   hypridle: setIdle(lockSec, offSec) rewrites the two timeouts in
//   hypridle.conf and restarts hypridle.
Singleton {
    id: root

    readonly property string hyprDir: Quickshell.env("HOME") + "/.config/hypr"
    readonly property string settingsLua: hyprDir + "/settings.lua"
    readonly property string idleConf: hyprDir + "/hypridle.conf"

    // Every option the window shows (read with hyprctl getoption)
    readonly property var keys: [
        "general:gaps_in", "general:gaps_out", "general:border_size", "general:resize_on_border",
        "decoration:rounding", "decoration:active_opacity", "decoration:inactive_opacity",
        "decoration:blur:enabled", "decoration:blur:size", "decoration:blur:passes",
        "decoration:shadow:enabled", "decoration:shadow:range", "animations:enabled",
        "input:kb_layout", "input:kb_options", "input:sensitivity", "input:accel_profile",
        "input:repeat_rate", "input:repeat_delay", "input:numlock_by_default",
        "input:touchpad:natural_scroll", "input:touchpad:disable_while_typing",
        "input:touchpad:scroll_factor"
    ]

    property var values: ({})        // path → current value (live)
    property var overrides: ({})     // path → value saved in settings.lua
    property bool loaded: false
    property bool hasTouchpad: false
    property int idleLock: 600       // seconds
    property int idleOff: 630

    function get(path, fallback) { return values[path] !== undefined ? values[path] : fallback }
    function isOverridden(path) { return overrides[path] !== undefined }

    // ── HYPRLAND ─────────────────────────────────────────────────────────────
    function luaValue(v) {
        if (typeof v === "boolean") return v ? "true" : "false"
        if (typeof v === "number") return String(Math.round(v * 1000) / 1000)
        return JSON.stringify(String(v))
    }
    // "decoration:blur:size", 3 → hl.config({ decoration = { blur = { size = 3 } } })
    function luaLine(path, v) {
        const parts = path.split(":")
        let inner = parts[parts.length - 1] + " = " + luaValue(v)
        for (let i = parts.length - 2; i >= 0; i--) inner = parts[i] + " = { " + inner + " }"
        return "hl.config({ " + inner + " })"
    }

    function set(path, v) {
        const vals = Object.assign({}, values); vals[path] = v; values = vals
        const ov = Object.assign({}, overrides); ov[path] = v; overrides = ov
        pendingLive[path] = v
        liveTimer.restart()
        saveTimer.restart()
    }

    // Slider drags send many values: apply the latest every 50 ms
    property var pendingLive: ({})
    Timer {
        id: liveTimer
        interval: 50
        onTriggered: {
            const p = root.pendingLive
            root.pendingLive = {}
            const lua = Object.keys(p).map(k => root.luaLine(k, p[k])).join("; ")
            if (lua !== "") Quickshell.execDetached(["hyprctl", "eval", lua])
        }
    }

    Timer {
        id: saveTimer
        interval: 400
        onTriggered: {
            const lines = ["-- Written by Quickshell's Settings window (Super+I); loaded last by",
                           "-- hyprland.lua, so these win. Delete a line to go back to hyprland.lua's value.", ""]
            Object.keys(root.overrides).sort().forEach(k =>
                lines.push(root.luaLine(k, root.overrides[k]) + "  -- " + k))
            settingsFile.setText(lines.join("\n") + "\n")
        }
    }

    // Forget every override: empty settings.lua and reload Hyprland
    function resetAll() {
        overrides = {}
        settingsFile.setText("-- Written by Quickshell's Settings window (Super+I). Empty: hyprland.lua's values.\n")
        Quickshell.execDetached(["bash", "-c", "sleep 0.2; hyprctl reload >/dev/null"])
        rereadTimer.restart()
    }
    Timer { id: rereadTimer; interval: 900; onTriggered: reader.running = true }

    FileView {
        id: settingsFile
        path: root.settingsLua
        printErrors: false
        blockLoading: true
        atomicWrites: true
    }

    function parseOverrides() {
        const ov = {}
        String(settingsFile.text() || "").split("\n").forEach(l => {
            const m = l.match(/=\s*("(?:[^"\\]|\\.)*"|[^\s{},]+)(?:\s*\})+\s*\)\s*--\s*(\S+)\s*$/)
            if (!m) return
            let v = m[1]
            if (v === "true" || v === "false") v = v === "true"
            else if (v.startsWith('"')) { try { v = JSON.parse(v) } catch (e) { v = v.slice(1, -1) } }
            else v = Number(v)
            ov[m[2]] = v
        })
        overrides = ov
    }

    Process {
        id: reader
        command: ["bash", "-c",
            "for o in " + root.keys.join(" ") + "; do hyprctl getoption \"$o\" -j | tr -d '\\n'; echo; done;"
            + " echo \"TOUCHPAD $(hyprctl devices -j | grep -ci touchpad)\";"
            + " awk '/^[ \\t]*timeout *=/{print \"IDLE \" $3}' '" + root.idleConf + "'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const vals = {}
                const idle = []
                String(text).split("\n").forEach(l => {
                    if (l.startsWith("TOUCHPAD ")) { root.hasTouchpad = parseInt(l.slice(9)) > 0; return }
                    if (l.startsWith("IDLE ")) { idle.push(parseInt(l.slice(5))); return }
                    try {
                        const o = JSON.parse(l)
                        let v = o.int ?? o.float ?? o.bool ?? o.str
                        if (v === "[[EMPTY]]") v = ""
                        if (o.bool === undefined && o.int !== undefined && typeof v === "number") v = o.int
                        vals[o.option] = v
                    } catch (e) {}
                })
                root.values = vals
                if (idle.length >= 2) { root.idleLock = idle[0]; root.idleOff = idle[1] }
                root.loaded = true
            }
        }
    }

    // Read everything (the window calls this when it opens)
    function refresh() {
        parseOverrides()
        reader.running = true
    }

    // ── HYPRIDLE ─────────────────────────────────────────────────────────────
    // First listener locks, second turns the screens off (see hypridle.conf)
    function setIdle(lockSec, offSec) {
        idleLock = lockSec; idleOff = offSec
        idleTimer.restart()
    }
    function minutes(s) { return (s / 60).toFixed(s % 60 ? 1 : 0).replace(/\.0$/, "") }
    Timer {
        id: idleTimer
        interval: 600
        onTriggered: {
            const py = "import re,sys\n"
                + "p,a,b,ma,mb=sys.argv[1:]\n"
                + "s=open(p).read()\n"
                + "it=iter([a,b])\n"
                + "s=re.sub(r'(timeout\\s*=\\s*)\\d+', lambda m: m.group(1)+next(it,m.group(0)[len(m.group(1)):]), s, count=2)\n"
                + "s=re.sub(r'^# [\\d.]+ min: lock', '# '+ma+' min: lock', s, count=1, flags=re.M)\n"
                + "s=re.sub(r'^# [\\d.]+ min: screens off', '# '+mb+' min: screens off', s, count=1, flags=re.M)\n"
                + "open(p,'w').write(s)\n"
            Quickshell.execDetached(["bash", "-c",
                "python3 -c \"$1\" \"$2\" \"$3\" \"$4\" \"$5\" \"$6\" && { pkill -x hypridle; sleep 0.3; uwsm app -- hypridle; }",
                "idle", py, root.idleConf, String(root.idleLock), String(root.idleOff),
                root.minutes(root.idleLock), root.minutes(root.idleOff)])
        }
    }
}
