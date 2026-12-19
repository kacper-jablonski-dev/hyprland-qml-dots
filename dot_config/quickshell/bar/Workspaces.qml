import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

Row {
    id: root
    required property var screen
    readonly property var monitor: Hyprland.monitorFor(screen)
    spacing: 4

    Repeater {
        // Normal workspaces (id > 0) that live on this monitor, in order
        model: Hyprland.workspaces.values
            .filter(w => w.id > 0 && w.monitor === root.monitor)
            .sort((a, b) => a.id - b.id)

        Rectangle {
            required property var modelData
            readonly property bool isActive: root.monitor && root.monitor.activeWorkspace === modelData
            width: Math.max(22, label.implicitWidth + 12)
            height: 20
            radius: 6
            color: isActive ? Theme.accent : (mouse.containsMouse ? Theme.surface : "transparent")

            Text {
                id: label
                anchors.centerIn: parent
                text: modelData.id
                font.family: Theme.font
                font.pointSize: Theme.fontSize
                font.weight: parent.isActive ? Font.DemiBold : Font.Normal
                color: parent.isActive ? Theme.bg : (modelData.urgent ? Theme.urgent : Theme.text)
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: modelData.activate()
            }
        }
    }
}
