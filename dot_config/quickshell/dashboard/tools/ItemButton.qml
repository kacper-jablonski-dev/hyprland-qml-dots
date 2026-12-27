import QtQuick
import "../../theme.js" as Theme

// Small icon button on a screenshot or recording (copy, edit, open, delete)
Rectangle {
    id: root
    property string icon
    property bool danger: false
    signal clicked()
    width: 26; height: 26
    radius: Theme.radiusInner
    color: mouse.containsMouse ? Theme.bgItemHover : Theme.bgItem
    Text {
        anchors.centerIn: parent
        text: root.icon
        font.family: Theme.iconFont; font.pixelSize: 13
        color: root.danger ? Theme.accentRed : Theme.fgMain
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
