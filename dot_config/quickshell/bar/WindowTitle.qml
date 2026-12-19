import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

Text {
    required property var screen
    readonly property var win: Hyprland.activeToplevel
    readonly property bool here: win && win.monitor === Hyprland.monitorFor(screen)

    text: here ? win.title : ""
    elide: Text.ElideRight
    font.family: Theme.font
    font.pointSize: Theme.fontSize
    color: Theme.dim
}
