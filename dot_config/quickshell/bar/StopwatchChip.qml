import QtQuick
import "../theme.js" as Theme
import "../services" as Svc

// The stopwatch (services/Stopwatch.qml). Click: pause / go on; right click: reset.
Pill {
    id: pill
    clickable: true
    padding: 9
    visible: Svc.Stopwatch.shown
    Row {
        spacing: 6
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Svc.Stopwatch.running ? "\u{F13AB}" : "\u{F03E4}"
            font.family: Theme.iconFont; font.pixelSize: 13
            color: Svc.Stopwatch.running ? Theme.accent : pill.fgDim
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Svc.Stopwatch.text
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
            color: Svc.Stopwatch.running ? pill.fg : pill.fgDim
        }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: pill.pressed = true
        onReleased: pill.pressed = false
        onClicked: e => { if (e.button === Qt.RightButton) Svc.Stopwatch.reset(); else Svc.Stopwatch.toggle() }
    }
}
