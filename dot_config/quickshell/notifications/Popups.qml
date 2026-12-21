import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../services" as Svc

// Notification cards in the top-right corner of the focused monitor, under the bar.
PanelWindow {
    id: win
    // Focused monitor's screen; the first screen until Hyprland reports focus
    screen: {
        const m = Hyprland.focusedMonitor
        return (m && Quickshell.screens.find(s => s.name === m.name)) || Quickshell.screens[0]
    }

    visible: Svc.Notifications.list.length > 0
    anchors { top: true; right: true }
    margins { top: 8; right: 12 }
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    implicitWidth: 320
    implicitHeight: Math.max(1, column.implicitHeight)
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-notifications"   // blurred like the bar

    Column {
        id: column
        width: parent.width
        spacing: 8
        Repeater {
            model: Svc.Notifications.list
            NotificationCard {}
        }
    }
}
