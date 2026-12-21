pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Monitors for the Settings window: read from `hyprctl monitors all -j`,
// changed live with hl.monitor() through hyprctl eval.
// Every change starts a 15 s "Keep these settings?" countdown (Settings shows
// it); without Keep the previous layout comes back, so a mode the screen
// can't show never sticks. Keep writes ~/.config/hypr/monitors.lua, which
// hyprland.lua loads after the host file, so it wins and survives restarts.
// Monitors are placed side by side, top-aligned, in `order` (left to right).
Singleton {
    id: root

    readonly property string monitorsLua: Quickshell.env("HOME") + "/.config/hypr/monitors.lua"
    readonly property int confirmSecs: 15

    // [{ name, desc, enabled, mode: "1920x1200@59.95", modes: [...], scale, transform, vrr, w, h }]
    // in left-to-right order
    property var list: []
    property var previous: null      // list before the change being confirmed
    property int countdown: 0        // > 0: waiting for Keep
    readonly property bool pending: countdown > 0
    property bool saved: false       // monitors.lua exists

    function refresh() { if (!reader.running) reader.running = true }
    Component.onCompleted: refresh()

    // Plugging or unplugging a monitor
    Connections {
        target: Hyprland
        function onRawEvent(e) { if (e.name.startsWith("monitoradded") || e.name.startsWith("monitorremoved")) root.refresh() }
    }

    Process {
        id: reader
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let mons = []
                try { mons = JSON.parse(text) } catch (e) { return }
                const fmt = r => (Math.round(r * 100) / 100).toFixed(2)
                const out = mons.map(m => ({
                    name: m.name,
                    desc: (m.make + " " + m.model).trim() || m.description,
                    enabled: !m.disabled,
                    mode: m.width + "x" + m.height + "@" + fmt(m.refreshRate),
                    modes: [...new Set((m.availableModes || []).map(s => s.replace(/Hz$/, "")))],
                    scale: m.scale,
                    transform: m.transform,
                    vrr: m.vrr === true,
                    w: m.width, h: m.height,
                    x: m.x
                }))
                // Left to right as they are now; disabled ones at the end
                out.sort((a, b) => (b.enabled - a.enabled) || (a.x - b.x))
                if (!root.pending) root.list = out
            }
        }
    }

    FileView {
        id: savedFile
        path: root.monitorsLua
        printErrors: false
        atomicWrites: true
        onLoaded: root.saved = text().trim() !== ""
        onLoadFailed: root.saved = false
    }

    // ── LUA ──────────────────────────────────────────────────────────────────
    // Logical size: rotated by 90/270, divided by the scale
    function logicalWidth(m) {
        const [w, h] = m.mode.split("@")[0].split("x").map(Number)
        return Math.round((m.transform % 2 === 1 ? h : w) / m.scale)
    }
    function luaLines(l) {
        let x = 0
        return l.map(m => {
            if (!m.enabled) return `hl.monitor({ output = ${JSON.stringify(m.name)}, disabled = true })`
            const line = `hl.monitor({ output = ${JSON.stringify(m.name)}, mode = ${JSON.stringify(m.mode)}, `
                       + `position = "${x}x0", scale = ${m.scale}, transform = ${m.transform}, vrr = ${m.vrr ? 1 : 0} })`
            x += logicalWidth(m)
            return line
        })
    }
    function applyLua(l) { Quickshell.execDetached(["hyprctl", "eval", luaLines(l).join("\n")]) }

    // ── CHANGES ──────────────────────────────────────────────────────────────
    // change(name, { mode | scale | transform | vrr | enabled }) and move(name, ±1)
    function change(name, props) {
        const l = list.map(m => m.name === name ? Object.assign({}, m, props) : m)
        if (!l.some(m => m.enabled)) return              // never turn off the last screen
        commit(l)
    }
    function move(name, step) {
        const l = list.slice()
        const i = l.findIndex(m => m.name === name), j = i + step
        if (i < 0 || j < 0 || j >= l.length || !l[j].enabled) return
        ;[l[i], l[j]] = [l[j], l[i]]
        commit(l)
    }
    function commit(l) {
        if (!pending) previous = list                    // the layout to go back to
        list = l
        applyLua(l)
        countdown = confirmSecs
    }

    Timer {
        interval: 1000; repeat: true
        running: root.pending
        onTriggered: if (--root.countdown <= 0) root.revert()
    }

    function keep() {
        countdown = 0
        previous = null
        savedFile.setText("-- Written by Quickshell's Settings window (Super+I, Monitors). Loaded after the\n"
                          + "-- host file, so it wins. Delete this file (or Reset) to go back to hosts/*.lua.\n"
                          + luaLines(list).join("\n") + "\n")
        saved = true
    }
    function revert() {
        countdown = 0
        if (previous) { list = previous; applyLua(previous) }
        previous = null
    }
    // Back to the host file's layout: empty monitors.lua, reload Hyprland
    function resetAll() {
        countdown = 0
        previous = null
        savedFile.setText("")
        saved = false
        Quickshell.execDetached(["bash", "-c", "sleep 0.2; hyprctl reload >/dev/null"])
        rereadSoon.restart()
    }
    Timer { id: rereadSoon; interval: 1200; onTriggered: root.refresh() }
}
