import QtQuick
import "../theme.js" as Theme

// A quick-toggle tile: icon on top, label under it; filled with the accent
// colour while on.
Rectangle {
    id: tile
    property string icon
    property string label
    property bool on: false
    signal clicked()

    width: 80; height: 72
    radius: Theme.radiusInner
    color: on ? Theme.accent : (mouse.containsMouse ? Theme.bgItemHover : Theme.bgItem)
    Behavior on color { ColorAnimation { duration: 140 } }
    scale: mouse.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    Column {
        anchors.centerIn: parent
        spacing: 6
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.icon
            font.family: Theme.iconFont
            font.pixelSize: 22
            color: tile.on ? Theme.fgOnAccent : Theme.fgMain
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.label
            font.family: Theme.textFont
            font.pixelSize: 11
            font.weight: 600
            color: tile.on ? Theme.fgOnAccent : Theme.fgMuted
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: tile.clicked()
    }
}
