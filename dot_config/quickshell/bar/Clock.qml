import QtQuick
import Quickshell
import "../theme.js" as Theme

// "Sat, Dec 19 • 19:05": date in the accent colour, bold time (quickshell-dots look)
Pill {
    padding: 15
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
}
