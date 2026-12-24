import QtQuick
import "../theme.js" as Theme

// Round icon button. With `confirm`, the first click arms it (red, for 3 s)
// and only a second click runs the action. `on`: accent-filled (a toggle that's on).
Rectangle {
    id: btn
    property string icon
    property bool confirm: false
    property bool armed: false
    property bool on: false
    signal activated()

    width: 26; height: 26; radius: 13
    color: armed ? Theme.accentRed : on ? Theme.accent : (mouse.containsMouse ? Theme.bgItemHover : Theme.bgItem)
    Behavior on color { ColorAnimation { duration: 120 } }

    Text {
        anchors.centerIn: parent
        text: btn.icon
        font.family: Theme.iconFont
        font.pixelSize: 13
        color: btn.armed ? Theme.bgCard : btn.on ? Theme.fgOnAccent : Theme.fgMain
    }
    Timer { id: disarm; interval: 3000; onTriggered: btn.armed = false }
    onVisibleChanged: armed = false
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            if (btn.confirm && !btn.armed) { btn.armed = true; disarm.restart(); return }
            btn.armed = false
            btn.activated()
        }
    }
}
