import QtQuick
import Quickshell.Hyprland
import "../theme.js" as Theme

// Focused window title, only on the monitor that has it
Text {
    required property var screen
    property real maxWidth: 600
    readonly property var win: Hyprland.activeToplevel
    readonly property bool here: win && win.monitor === Hyprland.monitorFor(screen)

    width: Math.min(implicitWidth, maxWidth)
    text: here ? win.title : ""
    elide: Text.ElideRight
    font.family: Theme.textFont
    font.pixelSize: 14
    font.weight: 600
    color: Theme.fgMain
}
