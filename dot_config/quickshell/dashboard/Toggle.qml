import QtQuick
import "../theme.js" as Theme

// A quick-toggle button: icon and label in one line (compact restyle);
// filled with the accent colour while on.
Rectangle {
    id: tile
    property string icon
    property string label
    property bool on: false
    signal clicked()

    width: 80; height: 30
    radius: Theme.radiusInner
    color: on ? Theme.accent : (mouse.containsMouse ? Theme.bgItemHover : Theme.bgItem)
    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    Row {
        anchors.centerIn: parent
        spacing: 6
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: tile.icon
            font.family: Theme.iconFont
            font.pixelSize: 14
            color: tile.on ? Theme.fgOnAccent : Theme.fgMain
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: tile.label
            font.family: Theme.textFont
            font.pixelSize: 11
            font.weight: 600
            color: tile.on ? Theme.fgOnAccent : Theme.fgMain
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: tile.clicked()
    }
}
