import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: Theme.bg

    // Left: this monitor's workspaces
    Workspaces {
        anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
        screen: bar.screen
    }

    // Centre: focused window title (only on the monitor that has it)
    WindowTitle {
        anchors.centerIn: parent
        width: Math.min(implicitWidth, bar.width * 0.4)
        screen: bar.screen
    }

    // Right: tray, volume, network, clock
    RowLayout {
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 14
        Tray { barWindow: bar }
        Volume {}
        Network {}
        Clock {}
    }
}
