import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import "../theme.js" as Theme
import "../services" as Svc

// Tray icons in one grey chip (16 px icons). Hidden when empty.
//   left click: activate · right click: menu · wheel: scroll
//   middle click: hide the icon behind "⋯" (or show it again)
//   "⋯" (only when something is hidden): shows the hidden icons, dimmed, until
//   pressed again or 4 s after the pointer leaves the tray
Pill {
    id: root
    padding: 7
    visible: SystemTray.items.values.length > 0

    readonly property int hiddenCount: SystemTray.items.values.filter(it => Svc.TrayHidden.isHidden(it.id)).length

    // Fold the hidden icons away again once the pointer has left for a while
    Timer {
        id: fold
        interval: 4000
        running: Svc.TrayHidden.expanded && !root.hovered
        onTriggered: Svc.TrayHidden.expanded = false
    }

    Row {
        spacing: 6
        Repeater {
            model: SystemTray.items.values

            MouseArea {
                id: item
                required property var modelData
                readonly property bool isHidden: Svc.TrayHidden.isHidden(modelData.id)
                visible: !isHidden || Svc.TrayHidden.expanded
                width: 16; height: 22
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                hoverEnabled: true

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 15
                    source: item.modelData.icon
                    opacity: item.containsMouse ? 1 : item.isHidden ? 0.45 : 0.85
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
                        Svc.TrayHidden.toggle(item.modelData.id);
                    else if (item.modelData.hasMenu)
                        menu.open();
                }
                onWheel: wheel => item.modelData.scroll(wheel.angleDelta.y / 120, false)
            }
        }

        // "⋯": shows / folds the hidden icons. Its hint says how to hide one.
        MouseArea {
            visible: root.hiddenCount > 0
            width: more.implicitWidth; height: 22
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Svc.TrayHidden.expanded = !Svc.TrayHidden.expanded
            Text {
                id: more
                anchors.verticalCenter: parent.verticalCenter
                text: Svc.TrayHidden.expanded ? "\u{F0142} middle-click: hide / show" : "\u{F01D8}"
                font.family: Theme.iconFont
                font.pixelSize: Svc.TrayHidden.expanded ? 11 : 14
                color: parent.containsMouse ? root.fg : root.fgDim
            }
        }
    }
}
