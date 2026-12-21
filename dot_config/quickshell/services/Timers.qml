pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Countdown timers: started from Halogen ("timer 10m tea", "t/25m", "timer 14:30
// meeting") or `qs ipc call timers add "10m tea"`, shown as a bar chip
// (bar/TimerChip.qml). A finished timer plays a sound and leaves a critical
// notification (stays until dismissed, also in silent mode).
// Saved to ~/.local/state/quickshell/timers.json with absolute end times, so a
// shell reload or a logout doesn't lose them; one that ended while the shell
// wasn't running fires on the next start, saying when it ended.
// Ticks once a second only while a timer runs.
Singleton {
    id: root

    property var list: []        // [{ id, label, end (ms), total (s) }], soonest first
    property real now: Date.now()
    readonly property string sound: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"

    // ── PARSING ──────────────────────────────────────────────────────────────
    // "10m tea", "1h30m", "1h 30m", "90s", "25" (minutes), "1.5h", "14:30 meeting"
    // (next 14:30), "at 9:05". Returns { secs, label } or null.
    function parse(text) {
        let t = String(text).trim()
        let secs = 0, m
        if ((m = t.match(/^(?:at\s+)?(\d{1,2}):(\d{2})(?:\s+|$)(.*)$/i)) && Number(m[1]) < 24 && Number(m[2]) < 60) {
            const end = new Date(); end.setHours(Number(m[1]), Number(m[2]), 0, 0)
            if (end <= new Date()) end.setDate(end.getDate() + 1)
            return { secs: Math.round((end - Date.now()) / 1000), label: m[3].trim() }
        }
        const unit = { h: 3600, m: 60, s: 1 }
        const re = /^(\d+(?:[.,]\d+)?)\s*(h|hours?|godz|m|mins?|minutes?|s|secs?|seconds?)?(?:\s+|$|(?=\d))/i
        let any = false
        while ((m = t.match(re))) {
            const n = Number(m[1].replace(",", "."))
            const u = m[2] ? unit[m[2][0].toLowerCase()] ?? (m[2].toLowerCase().startsWith("godz") ? 3600 : 60) : 60
            secs += n * u
            any = true
            t = t.slice(m[0].length)
            if (!m[2]) break            // a bare number is minutes; the rest is the label
        }
        if (!any || secs < 1 || secs > 7 * 86400) return null
        return { secs: Math.round(secs), label: t.trim() }
    }

    // 59 → "0:59", 600 → "10:00", 5400 → "1:30:00"
    function clock(secs) {
        secs = Math.max(0, Math.ceil(secs))
        const h = Math.floor(secs / 3600), m = Math.floor(secs % 3600 / 60), s = secs % 60
        const ss = String(s).padStart(2, "0")
        return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + ss : m + ":" + ss
    }
    function left(t) { return (t.end - root.now) / 1000 }

    // ── ACTIONS ──────────────────────────────────────────────────────────────
    function add(secs, label) {
        const id = (list.length ? Math.max(...list.map(t => t.id)) : 0) + 1
        const t = { id: id, label: label || "", end: Date.now() + secs * 1000, total: secs }
        list = list.concat([t]).sort((a, b) => a.end - b.end)
        now = Date.now()
        Toasts.show("\u{F051B}", "Timer " + clock(secs), t.label || "started", true)
    }
    function addText(text) {
        const p = parse(text)
        if (p) add(p.secs, p.label)
        return p !== null
    }
    function cancel(id) { list = list.filter(t => t.id !== id) }

    function finish(t, late) {
        const name = t.label || "Timer"
        const body = clock(t.total) + " timer" + (late ? " · ended " + Qt.formatTime(new Date(t.end), "HH:mm") : "")
        Quickshell.execDetached(["notify-send", "-a", "Timer", "-u", "critical", "-i", "alarm-symbolic", name + " is done", body])
        if (!late) Quickshell.execDetached(["pw-play", root.sound])
    }

    // ── TICK ─────────────────────────────────────────────────────────────────
    Timer {
        interval: 1000
        repeat: true
        running: root.list.length > 0
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now()
            const done = root.list.filter(t => t.end <= root.now)
            if (!done.length) return
            for (const t of done) root.finish(t, root.now - t.end > 60000)
            root.list = root.list.filter(t => t.end > root.now)
        }
    }

    // ── SAVED ────────────────────────────────────────────────────────────────
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell"
    property bool loaded: false
    FileView {
        id: store
        path: root.stateDir + "/timers.json"
        printErrors: false
        blockLoading: true
        atomicWrites: true
        onLoaded: {
            try { root.list = JSON.parse(text()) } catch (e) { root.list = [] }
            root.loaded = true
        }
        onLoadFailed: root.loaded = true
    }
    onListChanged: if (loaded) store.setText(JSON.stringify(list))

    IpcHandler {
        target: "timers"
        function add(text: string): void { root.addText(text) }
        function list(): string { return root.list.map(t => root.clock(root.left(t)) + " " + t.label).join("\n") }
        function cancelAll(): void { root.list = [] }
    }
}
