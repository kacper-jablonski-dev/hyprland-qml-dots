import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import ".."

Row {
    id: root
    required property var barWindow
    spacing: 8

    Repeater {
        model: SystemTray.items.values

        MouseArea {
            id: item
            required property var modelData
            width: Theme.iconSize + 2
            height: Theme.iconSize + 2
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

            IconImage {
                anchors.fill: parent
                source: item.modelData.icon
            }

            QsMenuAnchor {
                id: menu
                menu: item.modelData.menu
                anchor.item: item
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom
            }

            onClicked: event => {
                if (event.button === Qt.LeftButton && !item.modelData.onlyMenu)
                    item.modelData.activate();
                else if (event.button === Qt.MiddleButton)
                    item.modelData.secondaryActivate();
                else if (item.modelData.hasMenu)
                    menu.open();
            }
            onWheel: wheel => item.modelData.scroll(wheel.angleDelta.y / 120, false)
        }
    }
}
