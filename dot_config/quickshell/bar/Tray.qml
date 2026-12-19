import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

// Tray icons in one pill (20 px icons, like quickshell-dots). Hidden when empty.
Pill {
    id: root
    padding: 8
    visible: SystemTray.items.values.length > 0

    Row {
        spacing: 6
        Repeater {
            model: SystemTray.items.values

            MouseArea {
                id: item
                required property var modelData
                width: 20; height: 34
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                hoverEnabled: true

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 18
                    source: item.modelData.icon
                    scale: item.containsMouse ? 1.15 : 1.0
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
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
}
