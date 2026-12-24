import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme.js" as Theme
import "../services" as Svc

// Right-click menu of a tray icon, drawn like the bar's other menus instead of
// Qt's own (Breeze) one. The app supplies the entries over D-Bus. Centred under
// the icon, kept on the screen; scrolls when taller than the screen. Closes on
// a pick or a click outside (clicks on the tray itself are Tray.qml's).
PanelWindow {
    id: menu
    required property var handle
    required property var barWindow
    required property real centerX      // the icon's centre, in the bar
    required property bool overTray
    signal dismissed()

    screen: barWindow.screen
    anchors { top: true; left: true }
    margins.top: 6
    margins.left: Math.round(Math.max(6, Math.min(centerX - implicitWidth / 2, barWindow.width - implicitWidth - 6)))
    exclusiveZone: 0
    implicitWidth: Math.max(160, Math.min(420, Math.ceil(list.wanted) + 10))
    implicitHeight: Math.max(1, Math.min(list.implicitHeight + 10, (screen?.height ?? 1080) - barWindow.height - 12))
    visible: list.entries.length > 0    // some apps send their entries only when asked
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-traymenu"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    HoverHandler { id: menuHover }
    Connections {
        target: Svc.OutsideClick
        function onPressed() { if (!menuHover.hovered && !menu.overTray) menu.dismissed() }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bgCard
        radius: Theme.radiusOuter
        border.width: 1
        border.color: Theme.accent

        Flickable {
            anchors { fill: parent; margins: 5 }
            contentHeight: list.implicitHeight
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            TrayMenuList {
                id: list
                width: parent.width
                handle: menu.handle
                onTriggered: menu.dismissed()
            }
        }
    }
}
