import QtQuick
import Quickshell
import "../theme.js" as Theme
import "../calendar"

// "Sat, Dec 19 • 19:05": date in the accent colour, bold time.
// Click: month calendar below the clock.
Pill {
    id: clockPill
    required property var barWindow
    padding: 15
    clickable: true
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Row {
        spacing: 8
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "ddd, MMM d")
            font.family: Theme.textFont; font.pixelSize: 14; font.weight: 600
            color: Theme.accent
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "•"; font.pixelSize: 12; color: Theme.fgMuted
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            font.family: Theme.textFont; font.pixelSize: 15; font.weight: 800
            color: Theme.fgMain
        }
    }

    MouseArea {
        anchors.fill: parent
        onPressed: clockPill.pressed = true
        onReleased: clockPill.pressed = false
        onCanceled: clockPill.pressed = false
        onClicked: {
            if (!calendar.visible) calendar.reset()
            calendar.visible = !calendar.visible
        }
    }

    CalendarPopup {
        id: calendar
        anchorItem: clockPill
        visible: false
    }
    // Keyboard for the add-event form
    Binding {
        target: clockPill.barWindow
        property: "wantsKeyboard"
        value: calendar.visible && calendar.formOpen
    }
}
