import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme.js" as Theme
import "../services" as Svc

// The list under the health chip, with a button where there is something to do
PanelWindow {
    id: menu
    required property Item anchorItem
    required property var barWindow
    signal dismissed()

    screen: barWindow.screen
    anchors { top: true; right: true }
    margins.top: 6
    margins.right: {
        const _ = [anchorItem.x, anchorItem.width, barWindow.width, visible]
        const p = anchorItem.mapToItem(null, anchorItem.width, 0)
        return Math.max(6, barWindow.width - p.x)
    }
    exclusiveZone: 0
    implicitWidth: 380
    implicitHeight: card.height
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-healthmenu"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // A click outside closes it and still reaches what's under it (services/OutsideClick.qml)
    HoverHandler { id: menuHover }
    Connections {
        target: Svc.OutsideClick
        function onPressed() { if (!menuHover.hovered && !Svc.OutsideClick.overOpener) menu.dismissed() }
    }

    Rectangle {
        id: card
        width: parent.width
        height: col.implicitHeight + 16
        color: Theme.bgCard
        border { width: 1; color: Theme.accent }

        Column {
            id: col
            x: 8; y: 8
            width: parent.width - 16
            spacing: 6
            Repeater {
                model: Svc.Health.items
                Rectangle {
                    id: row
                    required property var modelData
                    readonly property var action: Svc.Health.actionOf(modelData)
                    readonly property bool serious: modelData.kind === "disk" || modelData.kind === "unit"
                    width: col.width
                    height: texts.implicitHeight + 14
                    radius: Theme.radiusInner
                    color: Theme.subtleFill
                    Text {
                        id: icon
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: ({ disk: "\u{F02CA}", unit: "\u{F0028}", pacnew: "\u{F0219}", reboot: "\u{F0709}" })[row.modelData.kind] ?? "\u{F0026}"
                        font.family: Theme.iconFont; font.pixelSize: 16
                        color: row.serious ? Theme.accentRed : Theme.accent
                    }
                    Column {
                        id: texts
                        anchors { left: icon.right; leftMargin: 10; right: row.action ? btn.left : parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        spacing: 2
                        Text {
                            width: parent.width
                            text: row.modelData.title
                            elide: Text.ElideMiddle
                            font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
                            color: Theme.fgMain
                        }
                        Text {
                            width: parent.width
                            text: row.modelData.kind === "unit" ? "service failed (" + row.modelData.detail + ")" : row.modelData.detail
                            wrapMode: Text.Wrap
                            font.family: Theme.textFont; font.pixelSize: 11
                            color: Theme.fgMuted
                        }
                    }
                    Rectangle {
                        id: btn
                        visible: row.action !== null
                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        width: 60; height: 26
                        radius: Theme.radiusInner
                        color: btnMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem
                        Text {
                            anchors.centerIn: parent
                            text: row.action?.label ?? ""
                            font.family: Theme.textFont; font.pixelSize: 11; font.weight: 700
                            color: Theme.fgMain
                        }
                        MouseArea { id: btnMouse; anchors.fill: parent; hoverEnabled: true; onClicked: { row.action.run(); menu.dismissed() } }
                    }
                }
            }
        }
    }
}
