import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme.js" as Theme

// Floating pills over the wallpaper, like Juliuszjk's quickshell-dots:
// workspaces left, window title centre, tray / connectivity / clock right.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    implicitHeight: 40
    exclusiveZone: 40
    color: "transparent"
    WlrLayershell.namespace: "shell-bar"   // Hyprland blurs this layer (hyprland.lua)

    // The bar never takes the keyboard, except while a popup of it has a text
    // field open (the calendar's add-event form): then it takes it exclusively.
    property bool wantsKeyboard: false
    WlrLayershell.keyboardFocus: wantsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Item {
        anchors { fill: parent; margins: 4; leftMargin: 12; rightMargin: 12 }

        Workspaces {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            screen: bar.screen
        }

        WindowTitle {
            anchors.centerIn: parent
            maxWidth: bar.width * 0.35
            screen: bar.screen
        }

        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 10
            Tray {}
            Connectivity {}
            Clock { barWindow: bar }
        }
    }
}
