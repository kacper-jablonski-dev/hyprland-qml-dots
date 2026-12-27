pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What needs attention on this computer, from ~/.local/bin/health: nearly full
// drives, failed services, config updates to merge, a restart after a kernel
// update. Checked shortly after the shell starts, then hourly, and whenever the
// chip's menu opens. Empty = bar/HealthChip.qml stays hidden.
Singleton {
    id: root
    property var items: []       // [{ kind, title, detail }]
    readonly property bool serious: items.some(i => i.kind === "disk" || i.kind === "unit")
    readonly property string script: Quickshell.env("HOME") + "/.local/bin/health"

    function refresh() { check.running = true }
    function terminal(args) { Quickshell.execDetached(["uwsm", "app", "--", "kitty", "--class", "health"].concat(args)) }
    // The button of an item: { label, run } or null
    function actionOf(i) {
        return i.kind === "pacnew" ? { label: "Merge", run: () => terminal([script, "merge"]) }
             : i.kind === "unit"   ? { label: "Log",   run: () => terminal([script, "log", i.title, i.detail]) }
             : null
    }

    Process {
        id: check
        command: [root.script]
        stdout: StdioCollector {
            onStreamFinished: root.items = text.split("\n").filter(l => l).map(l => {
                const f = l.split("\t")
                return { kind: f[0], title: f[1] ?? "", detail: f[2] ?? "" }
            })
        }
    }
    // Services started at login get a moment to settle first
    Timer { interval: 20000; running: true; onTriggered: root.refresh() }
    Timer { interval: 3600000; running: true; repeat: true; onTriggered: root.refresh() }

    IpcHandler {
        target: "health"
        function refresh(): void { root.refresh() }
        function list(): string { return root.items.map(i => i.kind + ": " + i.title + " (" + i.detail + ")").join("\n") }
    }
}
