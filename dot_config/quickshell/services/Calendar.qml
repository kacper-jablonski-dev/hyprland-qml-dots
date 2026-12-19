pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Google Calendar through gcalcli (logged in once with `gcalcli init`).
// Events are fetched per month (the 6-week grid the popup shows), cached, and
// refreshed every 15 min for the months in use. add() creates an event in the
// calendar you own, then refetches.
Singleton {
    id: root

    // "YYYY-MM" → [{ id, date, start, endDate, end, title, location, allDay }]
    property var months: ({})
    property bool loading: fetcher.running
    property string error: ""
    property string busyKey: ""
    readonly property var queue: []          // months waiting to be fetched
    property var wanted: ({})                // months shown since start (kept fresh)

    function key(y, m) { return y + "-" + String(m + 1).padStart(2, "0") }
    function iso(d) {
        return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0")
    }

    // Events on one day (Date), all-day first, then by start time
    function eventsOn(d) {
        const list = months[key(d.getFullYear(), d.getMonth())] ?? []
        const day = iso(d)
        return list.filter(e => e.date <= day && day <= (e.endDate || e.date) && !(e.allDay && e.endDate === day && e.date !== day))
                   .sort((a, b) => (a.allDay === b.allDay) ? a.start.localeCompare(b.start) : (a.allDay ? -1 : 1))
    }

    // Make sure a month is loaded (and kept fresh from now on)
    function ensure(y, m) {
        const k = key(y, m)
        wanted[k] = true
        if (months[k] === undefined) fetch(y, m)
    }

    function fetch(y, m) {
        const k = key(y, m)
        if (busyKey === k || queue.some(q => q.k === k)) return
        queue.push({ k: k, y: y, m: m })
        next()
    }

    function next() {
        if (fetcher.running || busyKey !== "" || queue.length === 0) return
        const q = queue.shift()
        // The popup's grid: Monday on/before the 1st, 6 weeks
        const first = new Date(q.y, q.m, 1)
        const from = new Date(q.y, q.m, 1 - (first.getDay() + 6) % 7)
        const to = new Date(from.getFullYear(), from.getMonth(), from.getDate() + 42)
        busyKey = q.k
        fetcher.fetchKey = q.k
        fetcher.command = ["gcalcli", "--nocolor", "agenda", "--tsv", "--nodeclined",
                           "--details", "id", "--details", "location", iso(from), iso(to)]
        fetcher.running = true
    }

    function parse(k, text) {
        const lines = text.split("\n").filter(l => l.length > 0)
        if (lines.length === 0 || !lines[0].startsWith("id\t")) {
            error = lines.length ? lines[0] : "gcalcli returned nothing"
            return
        }
        const cols = lines[0].split("\t")
        const at = name => cols.indexOf(name)
        const out = []
        for (const line of lines.slice(1)) {
            const f = line.split("\t")
            const start = f[at("start_time")] ?? ""
            out.push({
                id: f[at("id")] ?? "",
                date: f[at("start_date")] ?? "",
                start: start,
                endDate: f[at("end_date")] ?? "",
                end: f[at("end_time")] ?? "",
                title: f[at("title")] ?? "",
                location: at("location") >= 0 ? (f[at("location")] ?? "") : "",
                allDay: start === ""
            })
        }
        error = ""
        const copy = Object.assign({}, months)
        copy[k] = out
        months = copy
    }

    // The output can be read after the process already counts as finished, so
    // the month is held on the process and the next fetch waits for the output
    Process {
        id: fetcher
        property string fetchKey: ""
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.parse(fetcher.fetchKey, this.text) }
                finally { root.busyKey = ""; Qt.callLater(root.next) }   // never stall the queue
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (this.text.trim() !== "") root.error = this.text.trim().split("\n").pop()
        }
    }

    // Refresh the months in use every 15 minutes
    Timer {
        interval: 15 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refreshAll()
    }
    function refreshAll() {
        for (const k of Object.keys(wanted)) {
            const [y, m] = k.split("-").map(Number)
            fetch(y, m - 1)
        }
    }

    // ── NEXT EVENT (clock hover) ──────────────────────────────────────────────
    // The running or next timed event in the coming 7 days, and how many timed
    // events are still ahead today. Uses the cached months; this month and the
    // next are loaded at start (and then kept fresh by the 15-minute refresh).
    // Re-evaluated every minute by the clock and whenever events arrive.
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Component.onCompleted: {
        const d = new Date()
        ensure(d.getFullYear(), d.getMonth())
        const n = new Date(d.getFullYear(), d.getMonth() + 1, 1)   // Dec → Jan of next year
        ensure(n.getFullYear(), n.getMonth())
    }
    function upcoming() {
        const now = clock.date
        const horizon = now.getTime() + 7 * 86400000
        const seen = {}, out = []
        for (const k of Object.keys(months)) {
            for (const e of months[k]) {
                if (e.allDay || !e.start) continue
                const id = e.id + e.date + e.start
                if (seen[id]) continue
                seen[id] = true
                const s = new Date(e.date + "T" + e.start)
                const f = new Date((e.endDate || e.date) + "T" + (e.end || e.start))
                if (f <= now || s.getTime() > horizon) continue
                out.push(Object.assign({ startsAt: s, endsAt: f }, e))
            }
        }
        return out.sort((a, b) => a.startsAt - b.startsAt)
    }
    readonly property var upcomingList: { const _ = [months, clock.date]; return upcoming() }
    readonly property var nextEvent: upcomingList.length ? upcomingList[0] : null
    readonly property int leftToday: upcomingList.filter(e => e.date === iso(clock.date)).length

    // "now", "in 25 min", "in 2 h 5 min", "tomorrow 09:00", "Mon 14:00"
    function relative(e) {
        const now = clock.date
        if (e.startsAt <= now) return "now, until " + e.end
        const min = Math.round((e.startsAt - now) / 60000)
        if (min < 60) return "in " + min + " min"
        if (e.date === iso(now) && min < 12 * 60) return "in " + Math.floor(min / 60) + " h" + (min % 60 ? " " + (min % 60) + " min" : "")
        const tomorrow = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1)
        if (e.date === iso(now)) return "today " + e.start
        if (e.date === iso(tomorrow)) return "tomorrow " + e.start
        return Qt.formatDate(e.startsAt, "ddd") + " " + e.start
    }

    // ── ADD ───────────────────────────────────────────────────────────────────
    // date: Date; start/end: "HH:MM" ("" start = all day; "" end = 1 hour)
    property bool adding: adder.running
    signal added(bool ok, string message)

    function add(title, date, start, end) {
        if (adder.running || title.trim() === "") return
        const when = start ? iso(date) + " " + start : iso(date)
        // gcalcli takes either --end or --duration
        const length = !start ? ["--duration", "1", "--allday"]
                     : end ? ["--end", iso(date) + " " + end]
                     : ["--duration", "60"]
        // The calendar you own, looked up by gcalcli itself; values go in as
        // arguments, never into the script text
        const script = 'cal=$(gcalcli --nocolor list | awk \'$1=="owner"{ $1=""; sub(/^ +/,""); print; exit }\'); '
                     + 'exec gcalcli --nocolor add --noprompt --default-reminders --calendar "$cal" '
                     + '--title "$1" --when "$2" "${@:3}"'
        adder.command = ["bash", "-c", script, "qs-calendar-add", title.trim(), when].concat(length)
        adder.running = true
        adder.month = [date.getFullYear(), date.getMonth()]
    }

    Process {
        id: adder
        property var month: [0, 0]
        stderr: StdioCollector { id: addErr }
        onExited: (code, status) => {
            root.added(code === 0, code === 0 ? "" : addErr.text.trim().split("\n").pop())
            if (code === 0) root.fetch(month[0], month[1])
        }
    }
}
