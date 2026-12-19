pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Weather from OpenWeatherMap (free "current" + "5 day / 3 hour" endpoints).
// Key, city and units come from private.json (never in the repo). Refreshes
// every 30 min, and when private.json changes.
Singleton {
    id: root

    // Settings
    readonly property var settings: {
        try { return JSON.parse(cfg.text()).weather ?? {} } catch (e) { return {} }
    }
    readonly property string apiKey: settings.apiKey ?? ""
    readonly property string city: settings.city ?? ""
    readonly property string units: settings.units ?? "metric"
    readonly property bool configured: apiKey !== "" && !apiKey.startsWith("PASTE") && city !== ""

    // State
    property bool ready: false
    property string error: ""
    property string place: ""
    property real temp: 0
    property real feels: 0
    property int humidity: 0
    property real wind: 0
    property string description: ""
    property string icon: ""              // OWM icon code, e.g. "10d"
    property var sunrise: null
    property var sunset: null
    property var hours: []                // next 8 × 3 h: { time, temp, icon }
    property var days: []                 // next 5 days: { date, min, max, icon }
    property date updated: new Date(0)

    readonly property string unitSign: units === "imperial" ? "°F" : "°C"

    function glyph(code) {
        const night = code.endsWith("n")
        switch (code.slice(0, 2)) {
        case "01": return night ? "\u{F0594}" : "\u{F0599}"
        case "02": return night ? "\u{F0F31}" : "\u{F0595}"
        case "03": case "04": return "\u{F0590}"
        case "09": return "\u{F0596}"
        case "10": return "\u{F0597}"
        case "11": return "\u{F0593}"
        case "13": return "\u{F0598}"
        case "50": return "\u{F0591}"
        default:   return "\u{F0590}"
        }
    }

    function refresh() {
        if (!configured) { error = "Set the key and city in private.json"; return }
        if (fetcher.running) return
        fetcher.running = true
    }

    FileView {
        id: cfg
        path: Quickshell.shellPath("private.json")
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.refresh()
    }

    // Both requests in one go; values passed as arguments, never in the script
    Process {
        id: fetcher
        command: ["bash", "-c",
            'base=https://api.openweathermap.org/data/2.5; ' +
            'for ep in weather forecast; do ' +
            '  curl -s --max-time 15 -G "$base/$ep" --data-urlencode "q=$1" --data-urlencode "units=$2" --data-urlencode "appid=$3"; echo; ' +
            'done',
            "qs-weather", root.city, root.units, root.apiKey]
        stdout: StdioCollector { onStreamFinished: root.parse(this.text) }
    }

    function parse(text) {
        const parts = text.split("\n").filter(l => l.trim() !== "")
        let cur, fc
        try { cur = JSON.parse(parts[0]); fc = JSON.parse(parts[1] ?? "{}") }
        catch (e) { error = "No connection to OpenWeatherMap"; return }
        if (String(cur.cod) !== "200") { error = cur.message ? cur.message.split(".")[0] : "Weather unavailable"; return }

        error = ""
        place = cur.name ?? ""
        temp = cur.main.temp
        feels = cur.main.feels_like
        humidity = cur.main.humidity
        wind = cur.wind?.speed ?? 0
        description = cur.weather[0].description
        icon = cur.weather[0].icon
        sunrise = new Date(cur.sys.sunrise * 1000)
        sunset = new Date(cur.sys.sunset * 1000)

        const list = fc.list ?? []
        hours = list.slice(0, 8).map(e => ({ time: new Date(e.dt * 1000), temp: e.main.temp, icon: e.weather[0].icon }))
        // Daily min/max; the icon from the entry closest to midday
        const byDay = {}
        for (const e of list) {
            const d = new Date(e.dt * 1000)
            const k = d.toDateString()
            const b = byDay[k] ?? (byDay[k] = { date: d, min: 1e9, max: -1e9, icon: e.weather[0].icon, noon: 99 })
            b.min = Math.min(b.min, e.main.temp_min)
            b.max = Math.max(b.max, e.main.temp_max)
            const off = Math.abs(d.getHours() - 13)
            if (off < b.noon) { b.noon = off; b.icon = e.weather[0].icon }
        }
        days = Object.values(byDay).slice(0, 5)
        updated = new Date()
        ready = true
    }

    Timer {
        interval: 30 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
