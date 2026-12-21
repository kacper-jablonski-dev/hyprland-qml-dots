pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Opens the drive menu from outside the bar: `qs ipc call drives toggle`
// (on the focused monitor; the chip is only in the bar while a drive is in).
Singleton {
    signal toggleRequested(string screenName)

    IpcHandler {
        target: "drives"
        function toggle(): void { toggleRequested(Hyprland.focusedMonitor?.name ?? "") }
    }
}
