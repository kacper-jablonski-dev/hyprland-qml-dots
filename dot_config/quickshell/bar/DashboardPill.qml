import QtQuick
import "../theme.js" as Theme
import "../services" as Svc
import "../dashboard"

// Right end of the bar: bell (crossed out in silent mode) with the number of
// unread notifications, plus small marks for caffeine and night light.
// Click: the dashboard on this monitor.
Pill {
    id: pill
    required property var barWindow
    clickable: true
    padding: 13

    Row {
        spacing: 7
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Svc.Dashboard.caffeine
            text: "\u{F0176}"
            font.family: Theme.iconFont; font.pixelSize: 15
            color: Theme.accent
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Svc.Dashboard.nightLight
            text: "\u{F0594}"
            font.family: Theme.iconFont; font.pixelSize: 15
            color: Theme.accent
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Svc.Notifications.dnd ? "\u{F009B}" : "\u{F009A}"
            font.family: Theme.iconFont; font.pixelSize: 16
            color: Svc.Notifications.unread > 0 ? Theme.accent : Theme.fgMuted
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Svc.Notifications.unread > 0
            text: Svc.Notifications.unread
            font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
            color: Theme.accent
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
