pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen recording state for the bar. The recording itself is run by
// ~/.local/bin/record (so a shell reload can't stop it); the script calls
// `qs ipc call recorder refresh` on start and stop, and this re-reads
// $XDG_RUNTIME_DIR/record.info ("<start epoch> <file>", absent when idle).
Singleton {
    id: root
    property bool active: false
    property real startedAt: 0        // ms since epoch
    property string file: ""

    function refresh() { info.reload() }
    function stop() { Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/record", "stop"]) }

    FileView {
        id: info
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/record.info"
        printErrors: false
        onLoaded: {
            const m = text().trim().match(/^(\d+) (.+)$/)
            root.active = m !== null
            root.startedAt = m ? Number(m[1]) * 1000 : 0
            root.file = m ? m[2] : ""
        }
        onLoadFailed: { root.active = false; root.startedAt = 0; root.file = "" }
    }

    IpcHandler {
        target: "recorder"
        function refresh(): void { root.refresh() }
    }
}
