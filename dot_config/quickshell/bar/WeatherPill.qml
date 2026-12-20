import QtQuick
import "../theme.js" as Theme
import "../services" as Svc

// Weather icon and temperature; click for the dashboard's Weather tab.
Pill {
    id: pill
    required property var barWindow
    clickable: true
    padding: 13
    visible: Svc.Weather.configured

    Row {
        spacing: 7
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Svc.Weather.ready && Svc.Weather.error === "" ? Svc.Weather.glyph(Svc.Weather.icon) : "\u{F0590}"
            font.family: Theme.iconFont; font.pixelSize: 16
            color: Svc.Weather.error !== "" ? Theme.fgMuted : Theme.accent
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Svc.Weather.error !== "" ? "–" : Svc.Weather.ready ? Math.round(Svc.Weather.temp) + "°" : "…"
            font.family: Theme.textFont; font.pixelSize: 14; font.weight: 700
            color: Theme.fgMain
        }
    }

    MouseArea {
        anchors.fill: parent
        onPressed: pill.pressed = true
        onReleased: pill.pressed = false
        onCanceled: pill.pressed = false
        // Opens the dashboard's Weather tab on this monitor
        onClicked: Svc.Dashboard.openTab("weather", pill.barWindow.screen?.name ?? "")
    }
}
