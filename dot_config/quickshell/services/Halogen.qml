pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Halogen launcher state. The window itself (halogen/Halogen.qml) only exists
// while `open` is true (LazyLoader in shell.qml), on the monitor that had focus.
//   Super+Space  → quickshell:halogen            (everything)
//   Super+V      → quickshell:halogen-clipboard  (clipboard mode)
//   Super+Tab    → quickshell:halogen-windows    (open windows)
//   Super+/      → quickshell:keys               (keyboard shortcuts)
//   qs ipc call halogen toggle|clipboard|close
Singleton {
    id: root

    property bool   open: false
    property string startMode: ""     // "", "a", "w", "c", "e", "?", "s", "t", "k"
    property string screenName: ""
    property string startText: ""     // typed into the field on open (IPC search)

    function show(mode, text) {
        if (open && text) { open = false; Qt.callLater(() => root.show(mode, text)); return }
        startText = text ?? ""
        if (open) {
            const same = startMode === mode
            open = false
            if (same) return
            // Another mode was asked for: reopen fresh in that one
            Qt.callLater(() => root.show(mode))
            return
        }
        screenName = Hyprland.focusedMonitor?.name ?? ""
        startMode = mode
        open = true
    }
    function close() { open = false }

    // Hyprland refuses to focus a window (and so to switch workspace) while a
    // layer has exclusive keyboard focus, so a picked window waits here until
    // Halogen's layer is really gone.
    property var pendingFocus: null
    function focusAfterClose(address, workspaceName) {
        pendingFocus = { address: address, workspace: workspaceName }
    }
    onOpenChanged: if (open) pendingFocus = null

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "closelayer" || event.data !== "shell-halogen" || !root.pendingFocus) return
            const p = root.pendingFocus
            root.pendingFocus = null
            // Leave an open scratchpad first, unless the window lives in it
            const special = Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.name ?? ""
            if (special && special !== p.workspace)
                Hyprland.dispatch(`hl.dsp.workspace.toggle_special("${special.slice(8)}")`)
            Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${p.address}" })`)
        }
    }

    GlobalShortcut {
        name: "halogen"
        description: "Open or close Halogen"
        onPressed: root.show("")
    }
    GlobalShortcut {
        name: "halogen-windows"
        description: "Halogen: open windows"
        onPressed: root.show("w")
    }
    GlobalShortcut {
        name: "keys"
        description: "Halogen: list of keyboard shortcuts"
        onPressed: root.show("k")
    }
    GlobalShortcut {
        name: "halogen-clipboard"
        description: "Halogen: clipboard history"
        onPressed: root.show("c")
    }

    IpcHandler {
        target: "halogen"
        function toggle(): void { root.show("") }
        function clipboard(): void { root.show("c") }
        function close(): void { root.close() }
        function search(text: string): void { root.show("", text) }
    }
}
