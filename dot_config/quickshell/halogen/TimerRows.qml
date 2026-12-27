import QtQuick
import Quickshell
import "../services" as Svc

// Halogen's timer mode (t/, /t, "timer ", "alarm ", "stopwatch"): what you type
// starts a timer ("10m tea", "1h30m", "25", "14:30 meeting") or sets an alarm
// ("7:00 mon-fri wake up", "alarm 6:30"). Running timers, the stopwatch and the
// alarms are listed below. Enter: cancel a timer, switch an alarm on / off,
// start / pause the stopwatch; Shift+Del: delete an alarm, reset the stopwatch.
Item {
    id: root

    function row(section, kind, name, sub, glyph, action) {
        return { section: section, kind: kind, name: name, sub: sub, icon: "", glyph: glyph, action: action, extra: "" }
    }

    function search(query) {
        const T = Svc.Timers, A = Svc.Alarms, S = Svc.Stopwatch
        const rows = []
        const q = query.trim()
        const alarm = q ? A.parse(q) : null
        const timer = q && !(alarm && (alarm.explicit || alarm.days.length)) ? T.parse(q) : null
        for (const a of A.ringing)
            rows.push(row("Ringing", "alarm_stop", "Stop " + A.timeText(a) + (a.label ? "  ·  " + a.label : ""), "Enter stops", "\u{F0020}", "r" + a.id))
        if (timer)
            rows.push(row("New", "timer_start", "Start " + T.clock(timer.secs) + (timer.label ? "  ·  " + timer.label : ""),
                          "timer, ends " + Qt.formatTime(new Date(Date.now() + timer.secs * 1000), "HH:mm"), "\u{F051B}", q))
        if (alarm)
            rows.push(row("New", "alarm_add", "Alarm " + A.timeText(alarm) + (alarm.label ? "  ·  " + alarm.label : ""),
                          A.daysText(alarm) + ", " + A.inText(A.nextOf(alarm, Date.now())) + " · rings until stopped", "\u{F0020}", "alarm " + q.replace(/^alarms?\s+/i, "")))
        const stopwatch = /^(s|st|sto.*|sw)$/i.test(q)
        if (!timer && !alarm && !stopwatch)
            rows.push(row("New", "hint", q && !/^alarms?$/i.test(q) ? "Not a time: “" + q + "”" : "Type a time, then a label",
                          "10m tea · 1h30m · 14:30 call · 7:00 mon-fri wake up", "\u{F051B}", ""))
        for (const t of T.list)
            rows.push(row("Timers", "timer_cancel", T.clock(T.left(t)) + (t.label ? "  ·  " + t.label : ""),
                          "ends " + Qt.formatTime(new Date(t.end), "HH:mm") + " · Enter cancels", "\u{F051B}", String(t.id)))
        for (const a of A.list.filter(x => x.since === 0))
            rows.push(row("Alarms", "alarm_toggle", A.timeText(a) + "  " + A.daysText(a) + (a.label ? "  ·  " + a.label : ""),
                          (!a.on ? "off · Enter turns on" : (a.snooze > 0 ? "snoozed, " : "") + A.inText(A.due(a)) + " · Enter turns off") + " · ⇧Del deletes",
                          a.on ? "\u{F0020}" : "\u{F0023}", "a" + a.id))
        const sw = row("Stopwatch", "stopwatch", !S.shown ? "Start the stopwatch" : S.text + (S.running ? "" : "  paused"),
                       !S.shown ? "" : (S.running ? "Enter pauses" : "Enter goes on") + " · ⇧Del resets", "\u{F13AB}", "sw")
        if (stopwatch) rows.unshift(sw); else rows.push(sw)
        return rows
    }
}
