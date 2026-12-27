pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// State of the frozen-screen area picker (areapicker/). ~/.local/bin/capture
// grabs every monitor to $XDG_RUNTIME_DIR/capture/<monitor>.ppm, then calls
// `qs ipc call areapicker open <action>`; the chosen area goes back to
// `capture run`, which cuts it out of the frozen frame.
Singleton {
    id: root

    property bool   open: false
    property string action: "shot"
    property string keyScreen: ""     // the monitor whose picker takes the keyboard
    // The selection, in layout coordinates, so it can cross monitors: from the
    // press (ax, ay) to the pointer (bx, by)
    property bool   selecting: false
    property real   ax: 0
    property real   ay: 0
    property real   bx: 0
    property real   by: 0
    readonly property real sx: Math.min(ax, bx)
    readonly property real sy: Math.min(ay, by)
    readonly property real sw: Math.abs(bx - ax)
    readonly property real sh: Math.abs(by - ay)
    readonly property string frames: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/capture/"
    readonly property string script: Quickshell.env("HOME") + "/.local/bin/capture"

    // What letting go of the mouse does. No recording while one runs already
    readonly property var actions: [
        { id: "shot",      label: "Screenshot", icon: "\u{F0E51}" },
        { id: "edit",      label: "Annotate",   icon: "\u{F03EB}" },
        { id: "text",      label: "Copy text",  icon: "\u{F113A}" },
        { id: "translate", label: "Translate",  icon: "\u{F05CA}" },
        { id: "record",    label: "Record",     icon: "\u{F044B}" }
    ].filter(a => a.id !== "record" || !Recorder.active)

    function show(name) {
        action = actions.some(a => a.id === name) ? name : "shot"
        keyScreen = Hyprland.focusedMonitor?.name ?? Quickshell.screens[0].name
        selecting = false
        open = true
    }
    function cancel() {
        if (!open) return
        open = false
        Quickshell.execDetached([script, "clean"])
    }
    function cycle(step) {
        const i = actions.findIndex(a => a.id === action)
        action = actions[(i + step + actions.length) % actions.length].id
    }

    function begin(x, y)  { ax = bx = x; ay = by = y; selecting = true }
    function moveTo(x, y) { bx = x; by = y }
    // The button is up: act on the area; a click without a drag does nothing
    function finish() {
        if (!selecting) return
        const x = sx, y = sy, w = sw, h = sh
        selecting = false
        take(x, y, w, h)
    }
    // Layout coordinates
    function take(x, y, w, h) {
        const x0 = Math.round(x), y0 = Math.round(y)
        const w0 = Math.round(x + w) - x0, h0 = Math.round(y + h) - y0
        if (!open || w0 < 3 || h0 < 3) return
        open = false
        Quickshell.execDetached([script, "run", action, w0 + "x" + h0 + "+" + x0 + "+" + y0])
    }

    IpcHandler {
        target: "areapicker"
        function open(action: string): void { root.show(action) }
        function close(): void { root.cancel() }
        function isOpen(): bool { return root.open }
    }
}
