pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// One stopwatch, shown in the bar (bar/StopwatchChip.qml) from its start until
// it's reset. Started from Halogen ("stopwatch") or `qs ipc call stopwatch
// toggle`. Survives shell reloads, not a logout. Ticks only while it runs.
Singleton {
    id: root
    readonly property bool running: state.startedAt > 0
    readonly property bool shown: running || state.before > 0
    property real now: Date.now()
    readonly property real secs: Math.floor((state.before + (running ? Math.max(0, now - state.startedAt) : 0)) / 1000)
    readonly property string text: {
        const h = Math.floor(secs / 3600), m = Math.floor(secs % 3600 / 60), s = String(secs % 60).padStart(2, "0")
        return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + s : m + ":" + s
    }

    PersistentProperties {
        id: state
        reloadableId: "stopwatch"
        property real startedAt: 0      // ms, 0 = paused
        property real before: 0         // ms counted before the last start
    }
    function toggle() {
        now = Date.now()
        if (running) { state.before += now - state.startedAt; state.startedAt = 0 }
        else state.startedAt = now
    }
    function reset() { state.startedAt = 0; state.before = 0 }

    Timer { interval: 1000; repeat: true; running: root.running; triggeredOnStart: true; onTriggered: root.now = Date.now() }

    IpcHandler {
        target: "stopwatch"
        function toggle(): void { root.toggle() }
        function reset(): void { root.reset() }
        function read(): string { return root.text }
    }
}
