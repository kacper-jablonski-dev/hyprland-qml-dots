pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// KDE Connect devices for the dashboard, through ~/.local/bin/phone.
// Event-driven: `phone watch` prints a line per KDE Connect D-Bus signal
// (connect, disconnect, battery, pairing…); a short debounce then re-reads
// `phone status`. Nothing polls.
Singleton {
    id: root
    property var devices: []          // reachable first, then paired-but-offline
    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/phone"

    function refresh() { if (!status.running) status.running = true; else again = true }
    property bool again: false

    function run(action, id) { Quickshell.execDetached([bin, action, id]) }
    function ring(id)   { run("ring", id) }
    function send(id)   { run("send", id) }
    function browse(id) { run("browse", id) }
    function pair(id)   { run("pair", id); Qt.callLater(refresh) }
    function unpair(id) { run("unpair", id); Qt.callLater(refresh) }

    Process {
        id: status
        command: [root.bin, "status"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text).devices
                    root.devices = d.sort((a, b) => (b.reachable - a.reachable) || (b.paired - a.paired))
                } catch (e) { root.devices = [] }
            }
        }
        onExited: if (root.again) { root.again = false; running = true }
    }

    // Signals come in bursts: refresh once they settle
    Timer { id: settle; interval: 400; onTriggered: root.refresh() }
    Process {
        id: watcher
        command: [root.bin, "watch"]
        running: true
        stdout: SplitParser { onRead: settle.restart() }
        // KDE Connect restarted or gdbus died: start watching again shortly
        onExited: restartWatch.start()
    }
    Timer { id: restartWatch; interval: 5000; onTriggered: { watcher.running = true; root.refresh() } }
}
