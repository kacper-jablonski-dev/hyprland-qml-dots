import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../theme.js" as Theme
import "../services" as Svc

// Drive chip: shown while a removable drive is plugged in (like KDE's Disks &
// Devices icon). Click: the drive menu (DrivesMenu.qml) under it. A newly
// plugged drive opens the menu by itself on the focused monitor; it closes
// again after a while unless the pointer is on it.
Pill {
    id: pill
    opensPopup: true
    required property var barWindow
    padding: 7
    clickable: true
    visible: Svc.Drives.removable.length > 0 || open

    property bool open: false
    property bool auto: false           // opened by a plug-in, not by a click

    Row {
        spacing: 4
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "\u{F129E}"
            font.family: Theme.iconFont; font.pixelSize: 14
            color: pill.fg
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Svc.Drives.removable.length > 1
            text: Svc.Drives.removable.length
            font.family: Theme.textFont; font.pixelSize: 12
            color: pill.fg
        }
    }
    // Direct child, so Pill moves it onto the whole chip
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { pill.auto = false; pill.open = !pill.open }
    }

    Connections {
        target: Svc.Drives
        function onAdded(name) {
            if (pill.barWindow.screen?.name !== Hyprland.focusedMonitor?.name) return
            if (!pill.open) { pill.auto = true; pill.open = true }
        }
    }
    Connections {
        target: Svc.DrivesIpc
        function onToggleRequested(screenName) {
            if (pill.barWindow.screen?.name !== screenName) return
            pill.auto = false
            pill.open = !pill.open
        }
    }

    Loader {
        active: pill.open
        sourceComponent: DrivesMenu {
            anchorItem: pill
            barWindow: pill.barWindow
            autoClose: pill.auto
            onDismissed: { pill.open = false; pill.auto = false }
        }
    }
}
