import QtQuick
import "../theme.js" as Theme
import "../services" as Svc
import "../dashboard"

// Right end of the bar: bell (crossed out in silent mode) with the number of
// unread notifications, plus small marks for caffeine and night light.
// Click: the dashboard on this monitor.
Pill {
    id: pill
    opensPopup: true
    required property var barWindow
    clickable: true
    padding: 9

    Row {
        spacing: 5
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Svc.Dashboard.caffeine
            text: "\u{F0176}"
            font.family: Theme.iconFont; font.pixelSize: 13
            color: pill.fg
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Svc.Dashboard.nightLight
            text: "\u{F0594}"
            font.family: Theme.iconFont; font.pixelSize: 13
            color: pill.fg
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Svc.Notifications.dnd ? "\u{F009B}" : "\u{F009A}"
            font.family: Theme.iconFont; font.pixelSize: 13
            color: Svc.Notifications.unread > 0 ? pill.fg : pill.fgDim
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Svc.Notifications.unread > 0
            text: Svc.Notifications.unread
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
            color: pill.fg
        }
    }

    MouseArea {
        anchors.fill: parent
        onPressed: pill.pressed = true
        onReleased: pill.pressed = false
        onCanceled: pill.pressed = false
        onClicked: Svc.Dashboard.toggle(pill.barWindow.screen.name)
    }

    Dashboard { barWindow: pill.barWindow }
}
