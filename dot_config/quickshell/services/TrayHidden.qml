pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Tray icons the user hid behind the tray's "⋯" (middle click toggles). New
// icons always show: only what is listed here hides. Keyed by the tray item's
// id, saved in Quickshell's state dir so it survives restarts.
// Idea from quickshell-dots by Juliuszjk (AGPL-3.0), inverted: his pins the
// shown icons, this lists the hidden ones.
Singleton {
    id: root

    readonly property var hidden: adapter.hidden
    property bool expanded: false        // "⋯" pressed: hidden icons shown too

    function isHidden(id) { return root.hidden.includes(id) }
    function toggle(id) {
        if (!id) return
        adapter.hidden = isHidden(id) ? root.hidden.filter(h => h !== id) : root.hidden.concat([id])
    }

    FileView {
        path: Quickshell.statePath("tray.json")
        printErrors: false               // missing until the first icon is hidden
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: adapter
            property var hidden: []
        }
    }
}
