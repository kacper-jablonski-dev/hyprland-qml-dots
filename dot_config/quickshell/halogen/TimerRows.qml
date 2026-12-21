import QtQuick
import Quickshell
import "../services" as Svc

// Halogen's timer mode (t/, /t, "timer "): what you type starts a timer
// ("10m tea", "1h30m", "25", "14:30 meeting"); the running ones are listed
// below with their time left, Enter cancels one.
Item {
    id: root

    function search(query) {
        const rows = []
        const q = query.trim()
        const p = q ? Svc.Timers.parse(q) : null
        if (p) {
            const end = new Date(Date.now() + p.secs * 1000)
            rows.push({ section: "New timer", kind: "timer_start",
                        name: "Start " + Svc.Timers.clock(p.secs) + (p.label ? "  ·  " + p.label : ""),
                        sub: "ends " + Qt.formatTime(end, "HH:mm"), icon: "", glyph: "\u{F051B}", action: q, extra: "" })
        } else {
            rows.push({ section: "New timer", kind: "hint",
                        name: q ? "Not a time: “" + q + "”" : "Type a time, then a label",
                        sub: "10m tea · 1h30m · 90s · 25 (minutes) · 14:30 meeting",
                        icon: "", glyph: "\u{F051B}", action: "", extra: "" })
        }
        for (const t of Svc.Timers.list)
            rows.push({ section: "Running", kind: "timer_cancel",
                        name: Svc.Timers.clock(Svc.Timers.left(t)) + (t.label ? "  ·  " + t.label : ""),
                        sub: "ends " + Qt.formatTime(new Date(t.end), "HH:mm") + " · Enter cancels",
                        icon: "", glyph: "\u{F051B}", action: String(t.id), extra: "" })
        return rows
    }
}
