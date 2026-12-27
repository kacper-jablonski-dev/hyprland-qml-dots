pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Alarms at a time of day, once or on picked weekdays (the idea is from
// quickshell-dots by Juliuszjk; own code). Set from Halogen's timer mode
// ("7:00 mon-fri wake up", "alarm 6:30") or `qs ipc call alarms add "…"`.
// An alarm rings until stopped or snoozed (osd/AlarmCard.qml), at most 5 min.
// Saved to ~/.local/state/quickshell/alarms.json. One that came due while the
// shell wasn't running still rings within 10 min, later it's only reported.
// It can't wake a sleeping or switched-off computer.
Singleton {
    id: root

    // [{ id, label, h, m, days: [0 = Sun … 6], on, next (ms), snooze (ms, 0 = no),
    //    since (ms, ringing since, 0 = not) }]
    property var list: []
    readonly property var ringing: list.filter(a => a.since > 0)
    readonly property int snoozeMin: 10
    readonly property int ringMax: 5 * 60000
    readonly property int lateMax: 10 * 60000
    readonly property string sound: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"

    // ── TEXT ─────────────────────────────────────────────────────────────────
    readonly property var names: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    readonly property var words: ({
        sun: 0, sunday: 0, nd: 0, mon: 1, monday: 1, pn: 1, tue: 2, tues: 2, tuesday: 2, wt: 2,
        wed: 3, wednesday: 3, "śr": 3, sr: 3, thu: 4, thur: 4, thurs: 4, thursday: 4, czw: 4,
        fri: 5, friday: 5, pt: 5, sat: 6, saturday: 6, sob: 6, sb: 6
    })
    // "mon-fri", "sat,sun", "daily", "weekdays" → [days], anything else → null
    function parseDays(word) {
        const w = word.toLowerCase()
        if (["daily", "everyday", "codziennie"].includes(w)) return [0, 1, 2, 3, 4, 5, 6]
        if (["weekday", "weekdays"].includes(w)) return [1, 2, 3, 4, 5]
        if (["weekend", "weekends"].includes(w)) return [0, 6]
        const out = []
        for (const part of w.split(",").filter(p => p)) {
            const ends = part.split("-").map(p => root.words[p])
            if (ends.length > 2 || ends.some(d => d === undefined)) return null
            let d = ends[0]
            out.push(d)
            while (d !== ends[ends.length - 1]) { d = (d + 1) % 7; out.push(d) }
        }
        return out.length ? out : null
    }
    // "[alarm] 7:00 [days] [label]" → { h, m, days, label, explicit } or null.
    // An hour alone ("7") needs the word alarm or days, else it's a 7 min timer
    function parse(text) {
        const explicit = /^\s*alarms?\s/i.test(text)
        const m = String(text).replace(/^\s*alarms?\s+/i, "").trim().match(/^(?:at\s+)?(\d{1,2})(?::(\d{2}))?(?:\s+|$)(.*)$/i)
        if (!m || Number(m[1]) > 23 || Number(m[2] ?? 0) > 59) return null
        const days = []
        let rest = m[3].trim().replace(/^every\s+day\b/i, "daily").replace(/^every\s+/i, "")
        while (rest) {
            const word = rest.split(/\s+/)[0]
            const d = parseDays(word)
            if (!d) break
            for (const x of d) if (!days.includes(x)) days.push(x)
            rest = rest.slice(word.length).trim()
        }
        if (m[2] === undefined && !explicit && !days.length) return null
        return { h: Number(m[1]), m: Number(m[2] ?? 0), days: days.sort(), label: rest, explicit: explicit }
    }
    function timeText(a) { return String(a.h).padStart(2, "0") + ":" + String(a.m).padStart(2, "0") }
    function daysText(a) {
        const key = a.days.join("")
        return !a.days.length ? "once" : key === "0123456" ? "every day" : key === "12345" ? "Mon–Fri"
             : key === "06" ? "Sat, Sun" : [1, 2, 3, 4, 5, 6, 0].filter(d => a.days.includes(d)).map(d => names[d]).join(", ")
    }
    function inText(ms) {
        const min = Math.max(1, Math.round((ms - Date.now()) / 60000)), d = Math.floor(min / 1440), h = Math.floor(min / 60) % 24
        return "in " + (d ? d + " d " : "") + (d || h ? h + " h " : "") + (d ? "" : min % 60 + " min")
    }

    // ── ACTIONS ──────────────────────────────────────────────────────────────
    // The next time it rings after `from`
    function nextOf(a, from) {
        for (let i = 0; i <= 7; i++) {
            const t = new Date(from)
            t.setDate(t.getDate() + i)
            t.setHours(a.h, a.m, 0, 0)
            if (t.getTime() > from && (!a.days.length || a.days.includes(t.getDay()))) return t.getTime()
        }
        return 0
    }
    function due(a) { return !a.on || a.since > 0 ? 0 : a.snooze > 0 ? a.snooze : a.next }
    function change(id, fields) { list = list.map(a => a.id === id ? Object.assign({}, a, fields) : a) }

    function addText(text) {
        const p = parse(text)
        if (!p) return false
        const a = { id: Math.max(0, ...list.map(x => x.id)) + 1, label: p.label, h: p.h, m: p.m, days: p.days,
                    on: true, next: 0, snooze: 0, since: 0 }
        a.next = nextOf(a, Date.now())
        list = list.concat([a]).sort((x, y) => x.h * 60 + x.m - y.h * 60 - y.m)
        Toasts.show("\u{F0020}", "Alarm " + timeText(a), inText(a.next), true, 3000)
        return true
    }
    function remove(id) { list = list.filter(a => a.id !== id) }
    function toggle(id) {
        const a = list.find(x => x.id === id)
        if (a) change(id, { on: !a.on, next: nextOf(a, Date.now()), snooze: 0, since: 0 })
    }
    // Done with this ring: a one-off alarm is gone, a repeating one waits for its next day
    function stop(id) {
        const a = list.find(x => x.id === id)
        if (!a) return
        if (a.days.length) change(id, { since: 0, snooze: 0, next: nextOf(a, Date.now()) })
        else remove(id)
    }
    function snooze(id) { change(id, { since: 0, snooze: Date.now() + snoozeMin * 60000 }) }

    function missed(a) {
        Quickshell.execDetached(["notify-send", "-a", "Alarm", "-u", "critical", "-i", "alarm-symbolic",
                                 "Missed alarm " + timeText(a), a.label])
        stop(a.id)
    }

    // ── CLOCK ────────────────────────────────────────────────────────────────
    // Sleeps until the next alarm, 30 s at most: a changed clock or a wake from
    // suspend is then noticed too. Doesn't run without alarms
    function check() {
        const now = Date.now()
        for (const a of list.slice()) {
            if (a.since > 0 && now - a.since > ringMax) missed(a)
            else if (due(a) > 0 && due(a) <= now) {
                if (now - due(a) > lateMax) missed(a)
                else change(a.id, { since: now, snooze: 0 })
            }
        }
        arm()
    }
    function arm() {
        const times = list.map(a => a.since > 0 ? a.since + ringMax : due(a)).filter(t => t > 0)
        if (!times.length) { timer.stop(); return }
        timer.interval = Math.max(50, Math.min(30000, Math.min(...times) - Date.now() + 20))
        timer.restart()
    }
    Timer { id: timer; onTriggered: root.check() }

    // The sound again and again while something rings
    Process {
        id: player
        command: ["pw-play", root.sound]
        running: false
        onExited: if (root.ringing.length) again.restart()
    }
    Timer { id: again; interval: 400; onTriggered: if (root.ringing.length) player.running = true }
    onRingingChanged: {
        if (!ringing.length) player.running = false
        else if (!player.running && !again.running) player.running = true
    }

    // ── SAVED ────────────────────────────────────────────────────────────────
    property bool loaded: false
    FileView {
        id: store
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell/alarms.json"
        printErrors: false
        blockLoading: true
        atomicWrites: true
        onLoaded: {
            try { root.list = JSON.parse(text()) } catch (e) { root.list = [] }
            root.loaded = true
            root.check()
        }
        onLoadFailed: root.loaded = true
    }
    onListChanged: if (loaded) { store.setText(JSON.stringify(list)); arm() }

    IpcHandler {
        target: "alarms"
        function add(text: string): bool { return root.addText("alarm " + text.replace(/^\s*alarms?\s+/i, "")) }
        function list(): string {
            return root.list.map(a => a.id + "  " + root.timeText(a) + "  " + root.daysText(a) + "  " + (a.on ? "on" : "off") + "  " + a.label).join("\n")
        }
        function remove(id: int): void { root.remove(id) }
        function stop(): void { for (const a of root.ringing) root.stop(a.id) }
        function snooze(): void { for (const a of root.ringing) root.snooze(a.id) }
    }
}
