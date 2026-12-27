// Power actions and tools, based on PowerEngine.qml and ToolEngine.qml from
// quickshell-dots by Juliuszjk (github.com/Juliuszjk/quickshell-dots), AGPL-3.0.
import QtQuick
import Quickshell
import "match.js" as Match

// Halogen's "System" results: power actions and the tool scripts in ~/.local/bin.
// Shown in All once the query has 2+ letters, after apps, so a short query never
// picks a tool over an app. "power" lists every power action, "tools" every tool.
Item {
    id: root

    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"

    // confirm: the first Enter only arms it, a second one runs it
    readonly property var power: [
        { name: "Lock",      glyph: "󰌾", id: "lock",     confirm: false, keys: "lock screen power" },
        { name: "Suspend",   glyph: "󰒲", id: "suspend",  confirm: true,  keys: "sleep suspend power" },
        { name: "Log out",   glyph: "󰍃", id: "logout",   confirm: true,  keys: "logout logoff exit session power" },
        { name: "Reboot",    glyph: "󰜉", id: "reboot",   confirm: true,  keys: "restart reboot power" },
        { name: "Shut down", glyph: "󰐥", id: "poweroff", confirm: true,  keys: "shutdown poweroff turn off power" }
    ]

    readonly property var tools: [
        { name: "OCR: copy text from screen", glyph: "󰊄", cmd: ["capture", "text"],                  keys: "ocr text scan read tesseract tools" },
        { name: "Translate selected text",    glyph: "󰊿", cmd: ["translate"],            keys: "translate tłumacz selection tools" },
        { name: "Translate screen area",      glyph: "󰊿", cmd: ["capture", "translate"],   keys: "translate ocr area screen tools" },
        { name: "Colour picker",              glyph: "󰈊", cmd: ["colorpick"],            keys: "color colour picker pick eyedropper hex tools" },
        { name: "Screenshot: area",           glyph: "󰹑", cmd: ["capture", "shot"], keys: "screenshot capture area region tools" },
        { name: "Screenshot: screen",         glyph: "󰹑", cmd: ["screenshot.sh", "screen"], keys: "screenshot capture screen monitor tools" },
        { name: "Screenshot: area, annotate", glyph: "󰹑", cmd: ["capture", "edit"],   keys: "screenshot annotate satty edit tools" },
        { name: "Record area (again: stop)",  glyph: "󰑋", cmd: ["capture", "record"],     keys: "record recording video capture area stop tools" },
        { name: "Record screen",              glyph: "󰑋", cmd: ["record", "screen"],     keys: "record recording video capture screen monitor tools" },
        { name: "Power profile: saver",       glyph: "\u{F0F86}", cmd: ["qs", "ipc", "call", "power", "profile", "saver"],       keys: "power profile saver save battery eco quiet" },
        { name: "Power profile: balanced",    glyph: "\u{F0F85}", cmd: ["qs", "ipc", "call", "power", "profile", "balanced"],    keys: "power profile balanced normal default" },
        { name: "Power profile: performance", glyph: "\u{F04C5}", cmd: ["qs", "ipc", "call", "power", "profile", "performance"], keys: "power profile performance fast turbo boost" },
        { name: "Stopwatch (start / pause)", glyph: "\u{F13AB}", cmd: ["qs", "ipc", "call", "stopwatch", "toggle"], keys: "stopwatch stoper time measure" },
        { name: "Game mode (on / off)", glyph: "󰊗", cmd: ["qs", "ipc", "call", "gamemode", "toggle"], keys: "game mode gaming performance animations blur off fps" },
        { name: "Wallpaper picker", glyph: "󰸉", cmd: ["qs", "ipc", "call", "wallpaper", "toggle"], keys: "wallpaper background picker theme colours colors matugen" },
        { name: "Settings: look",  glyph: "󰒓", cmd: ["qs", "ipc", "call", "settings", "open", "look"],  keys: "settings preferences look gaps border rounding blur opacity shadow animations" },
        { name: "Settings: input", glyph: "󰒓", cmd: ["qs", "ipc", "call", "settings", "open", "input"], keys: "settings preferences input keyboard layout mouse sensitivity acceleration touchpad repeat" },
        { name: "Settings: idle",  glyph: "󰒓", cmd: ["qs", "ipc", "call", "settings", "open", "idle"],  keys: "settings preferences idle lock timeout screen off hypridle" },
        { name: "Settings: audio", glyph: "󰒓", cmd: ["qs", "ipc", "call", "settings", "open", "audio"], keys: "settings preferences audio sound volume output input microphone speakers" },
        { name: "Settings: monitors", glyph: "󰍺", cmd: ["qs", "ipc", "call", "settings", "open", "monitors"], keys: "settings preferences monitors displays screens resolution refresh rate scale rotation vrr freesync layout" }
    ]

    function search(query, limit, armed) {
        const terms = Match.terms(query)
        if (terms.join("").length < 2) return []
        const hits = []
        for (const p of root.power) {
            const s = Match.rank([[p.name, 1.0, false], [p.keys, 0.8, false]], terms)
            if (s > 0) hits.push({ s: s, row: {
                section: "System", kind: "power", name: p.name,
                sub: armed === p.id ? "Press Enter again to " + p.name.toLowerCase()
                   : p.confirm ? "Power · asks to confirm" : "Power",
                icon: "", glyph: p.glyph, action: p.id, extra: p.confirm ? "confirm" : "" } })
        }
        for (const t of root.tools) {
            const s = Match.rank([[t.name, 1.0, false], [t.keys, 0.7, false]], terms)
            if (s > 0) hits.push({ s: s, row: {
                section: "System", kind: "tool", name: t.name, sub: "Tool",
                icon: "", glyph: t.glyph, action: JSON.stringify(t.cmd), extra: "" } })
        }
        hits.sort((a, b) => b.s - a.s)
        // The group's own name lists the whole group
        const whole = query.trim().toLowerCase()
        if (whole === "power") return hits.filter(h => h.row.kind === "power").map(h => h.row)
        if (whole === "tools" || whole === "tool") return hits.filter(h => h.row.kind === "tool").map(h => h.row)
        return hits.slice(0, limit).map(h => h.row)
    }

    // Halogen closes first; the short wait lets its layer go before slurp,
    // hyprpicker or the lock screen take the screen
    function runPower(id) {
        const cmd = ({
            lock:     ["loginctl", "lock-session"],
            suspend:  ["systemctl", "suspend"],
            logout:   ["uwsm", "stop"],
            reboot:   ["systemctl", "reboot"],
            poweroff: ["systemctl", "poweroff"]
        })[id]
        if (cmd) Quickshell.execDetached(["bash", "-c", 'sleep 0.3; exec "$@"', "halogen"].concat(cmd))
    }

    function runTool(cmdJson) {
        const cmd = JSON.parse(cmdJson)
        Quickshell.execDetached(["bash", "-c", 'sleep 0.3; exec "$@"', "halogen", (cmd[0] === "qs" ? "qs" : root.bin + cmd[0])].concat(cmd.slice(1)))
    }
}
