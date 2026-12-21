import QtQuick
import "../theme.js" as Theme
import "../services" as Svc

// Running timers (services/Timers.qml): the soonest one counting down, with its
// label and "+N" for the others. Grey chip; red in the last minute.
// Click: Halogen's timer list (start another, Enter on one cancels it).
Pill {
    id: pill
    clickable: true
    padding: 9
    visible: Svc.Timers.list.length > 0

    readonly property var first: Svc.Timers.list[0] ?? null
    readonly property real secsLeft: first ? Svc.Timers.left(first) : 0
    readonly property bool soon: secsLeft < 60
    tint: soon ? Theme.accentRed : "transparent"

    Row {
        spacing: 6
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "\u{F051B}"
            font.family: Theme.iconFont; font.pixelSize: 13
            color: pill.soon ? pill.fg : Theme.accent
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: pill.first ? Svc.Timers.clock(pill.secsLeft) : ""
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
            color: pill.fg
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            width: Math.min(implicitWidth, 120)
            elide: Text.ElideRight
            text: (pill.first?.label ?? "") + (Svc.Timers.list.length > 1 ? "  +" + (Svc.Timers.list.length - 1) : "")
            font.family: Theme.textFont; font.pixelSize: 12
            color: pill.fgDim
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: pill.pressed = true
        onReleased: pill.pressed = false
        onClicked: Svc.Halogen.show("t")
    }
}
