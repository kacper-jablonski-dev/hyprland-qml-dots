pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Wallpaper picker state: open, and on which monitor (the focused one).
// Super+W · qs ipc call wallpaper toggle · Halogen "wallpaper"
Singleton {
    id: root
    property bool open: false
    property string screenName: ""

    function toggle() {
        if (open) { open = false; return }
        screenName = Hyprland.focusedMonitor?.name ?? ""
        open = true
    }
    function close() { open = false }

    GlobalShortcut {
        name: "wallpaper"
        description: "Open or close the wallpaper picker"
        onPressed: root.toggle()
    }
    IpcHandler {
        target: "wallpaper"
        function toggle(): void { root.toggle() }
        function close(): void { root.close() }
    }
}
