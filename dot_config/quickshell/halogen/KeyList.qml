import QtQuick
import Quickshell
import Quickshell.Io
import "match.js" as Match

// Halogen's key list (Super+/, or "/h" → Keys): every Hyprland bind that has a
// description, read live from `hyprctl binds -j`, so it can't go stale.
// Descriptions are "Category: what it does" (hyprland.lua); numbered ones
// ("go to 1" … "go to 9") fold into one row ("Super + 1–9").
Item {
    id: root

    property var binds: []           // [{ cat, text, keys }]

    function refresh() { if (!reader.running) reader.running = true }
    Component.onCompleted: refresh()

    // Hyprland modmask bits → names, in the usual order
    function mods(mask) {
        const names = []
        if (mask & 64) names.push("Super")
        if (mask & 4) names.push("Ctrl")
        if (mask & 8) names.push("Alt")
        if (mask & 1) names.push("Shift")
        return names
    }
    readonly property var keyNames: ({
        "slash": "/", "left": "←", "right": "→", "up": "↑", "down": "↓", "Print": "PrtSc",
        "mouse_down": "wheel down", "mouse_up": "wheel up", "mouse:272": "left drag", "mouse:273": "right drag",
        "XF86AudioRaiseVolume": "Vol+", "XF86AudioLowerVolume": "Vol−", "XF86AudioMute": "Mute",
        "XF86AudioMicMute": "Mic mute", "XF86MonBrightnessUp": "Bright+", "XF86MonBrightnessDown": "Bright−",
        "XF86AudioNext": "Next", "XF86AudioPrev": "Prev", "XF86AudioPlay": "Play", "XF86AudioPause": "Pause"
    })
    function keyName(k) { return keyNames[k] ?? (k.length === 1 ? k.toUpperCase() : k) }

    Process {
        id: reader
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = []
                try { list = JSON.parse(text) } catch (e) { return }
                const out = [], folded = {}
                for (const b of list) {
                    const d = String(b.description || "")
                    if (!d) continue
                    const c = d.indexOf(": ")
                    const cat = c > 0 ? d.slice(0, c) : "Other"
                    let txt = c > 0 ? d.slice(c + 2) : d
                    let key = root.keyName(b.key)
                    // "go to 4" with key "4": fold into "go to 1–9"
                    const num = txt.match(/^(.*\D)\s(\d)$/)
                    if (num && b.key === num[2]) {
                        const id = b.modmask + "|" + num[1]
                        if (folded[id]) { folded[id].nums.push(Number(num[2])); continue }
                        const row = { cat: cat, base: num[1], mask: b.modmask, nums: [Number(num[2])] }
                        folded[id] = row
                        out.push(row)
                        continue
                    }
                    out.push({ cat: cat, text: txt, keys: root.mods(b.modmask).concat([key]).join(" + ") })
                }
                for (const r of out) if (r.nums) {
                    const lo = Math.min(...r.nums), hi = Math.max(...r.nums)
                    r.text = r.base + " " + lo + "–" + hi
                    r.keys = root.mods(r.mask).concat([lo + "–" + hi]).join(" + ")
                }
                // Same description on two keys (screenshot on PrtSc and Super+Shift+S): one row
                const merged = []
                for (const r of out) {
                    const same = merged.find(x => x.cat === r.cat && x.text === r.text)
                    if (same) same.keys += "  ·  " + r.keys
                    else merged.push(r)
                }
                const order = ["Shell", "Apps", "Windows", "Workspaces", "Tools", "Media", "Session"]
                merged.sort((a, b) => {
                    const ia = order.indexOf(a.cat), ib = order.indexOf(b.cat)
                    return (ia < 0 ? 99 : ia) - (ib < 0 ? 99 : ib)
                })
                root.binds = merged
            }
        }
    }

    function search(query) {
        const terms = Match.terms(query)
        return root.binds
            .filter(b => terms.length === 0 || Match.rank([[b.text, 1.0, false], [b.keys, 0.9, false], [b.cat, 0.6, false]], terms) > 0)
            .map(b => ({ section: b.cat, kind: "hint", name: b.keys, sub: b.text,
                         icon: "", glyph: "\u{F030C}", action: "", extra: "" }))
    }
}
