import QtQuick
import Quickshell.Hyprland
import "../theme.js" as Theme
import "../services" as Svc

// This monitor's window title: the focused window if it is on this monitor's
// workspace, else that workspace's last focused window. Dimmed on monitors
// without focus; empty on an empty workspace.
Text {
    required property var screen
    property real maxWidth: 600
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property var win: {
        const _ = [Hyprland.activeToplevel, Svc.Hypr.wsMap, Svc.Hypr.lastByWs, monitor?.activeWorkspace]
        return Svc.Hypr.titleWindowFor(monitor)
    }

    width: Math.min(implicitWidth, maxWidth)
    text: win ? win.title : ""
    elide: Text.ElideRight
    font.family: Theme.textFont
    font.pixelSize: 12
    font.weight: 500
    color: Hyprland.focusedMonitor === monitor ? Theme.fgMain : Theme.fgMuted
}
