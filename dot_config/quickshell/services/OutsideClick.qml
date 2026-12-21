pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Close-and-act for popups (media / drives / network menus, the dashboard).
// Hyprland reports every mouse press as the global shortcut
// "quickshell:outside-click" through a non-consuming bind (hyprland.lua), so the
// click still reaches whatever is under the cursor. Each open popup closes
// itself on `pressed` unless the pointer is over it, or over a bar chip that
// opens a popup (that chip's own click toggles it, so closing here first would
// make it reopen).
Singleton {
    id: root
    signal pressed()

    // Bar chips with `opensPopup` under the pointer (Pill.qml keeps the count)
    property int openerHovers: 0
    readonly property bool overOpener: openerHovers > 0

    GlobalShortcut {
        name: "outside-click"
        description: "Mouse press anywhere (closes shell popups; the click goes through)"
        onPressed: root.pressed()
    }
}
