import QtQuick
import "../theme.js" as Theme
import "../services" as Svc

// Weather icon and temperature; click for the dashboard's Weather tab.
Pill {
    id: pill
    opensPopup: true
    required property var barWindow
    clickable: true
    padding: 9
    visible: Svc.Weather.configured

    Row {
        spacing: 5
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Svc.Weather.ready && Svc.Weather.error === "" ? Svc.Weather.glyph(Svc.Weather.icon) : "\u{F0590}"
            font.family: Theme.iconFont; font.pixelSize: 13
            color: Svc.Weather.error !== "" ? pill.fgDim : pill.fg
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Svc.Weather.error !== "" ? "–" : Svc.Weather.ready ? Math.round(Svc.Weather.temp) + "°" : "…"
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: 600
            color: pill.fg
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
