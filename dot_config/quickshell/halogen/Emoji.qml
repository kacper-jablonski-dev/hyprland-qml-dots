// Based on EmojiEngine.qml from quickshell-dots by Juliuszjk
// (github.com/Juliuszjk/quickshell-dots), AGPL-3.0; assets/emoji-data/emoji.csv
// comes from the same repo (names and keywords from Unicode CLDR).
import QtQuick
import Quickshell
import Quickshell.Io
import "match.js" as Match

// Emoji search: "🔥 fire <small>(flame, fire, tool)</small>" lines, matched on the
// name first, then the keywords. Emoji you picked before rank higher.
// Usage: ~/.cache/quickshell/halogen-emoji.json ({ emoji: count }).
Item {
    id: root

    property var items: []     // [{ symbol, name, keys }]
    property var usage: ({})

    FileView {
        path: Quickshell.shellPath("assets/emoji-data/emoji.csv")
        onLoaded: {
            const out = []
            for (const line of text().split("\n")) {
                const m = line.trim().match(/^(\S+)\s+([^<]*?)\s*(?:<small>\((.*)\)<\/small>)?$/)
                if (m) out.push({ symbol: m[1], name: m[2],
                                  keys: (m[3] || "").split(",").map(k => k.trim().toLowerCase()) })
            }
            root.items = out
        }
    }

    FileView {
        id: usageFile
        path: Quickshell.env("HOME") + "/.cache/quickshell/halogen-emoji.json"
        printErrors: false
        onLoaded: {
            try { root.usage = JSON.parse(text()) || {} } catch (e) { root.usage = {} }
        }
    }

    function search(query, limit) {
        const terms = Match.terms(query)
        let hits
        if (terms.length === 0) {
            // Most used first, then the file's order
            hits = root.items.map((e, i) => ({ e: e, s: (root.usage[e.symbol] || 0) * 10000 - i }))
        } else {
            hits = []
            for (const e of root.items) {
                // A keyword that is exactly the term ("heart" → ❤️) beats a name that
                // only starts with it ("heart with arrow"); shorter names win ties
                let s = 0
                for (const t of terms) {
                    const ts = Math.max(Match.score(e.name, t, false),
                                        e.keys.includes(t) ? 90 : Match.score(e.keys.join(" "), t, false) * 0.6)
                    if (ts === 0) { s = 0; break }
                    s += ts
                }
                if (s > 0) hits.push({ e: e, s: s + Math.min(root.usage[e.symbol] || 0, 10) * 3 - e.name.length * 0.01 })
            }
        }
        hits.sort((a, b) => b.s - a.s)
        return hits.slice(0, limit).map(h => ({
            section: "Emoji", kind: "emoji", name: h.e.name, sub: "",
            icon: "", glyph: h.e.symbol, action: h.e.symbol, extra: ""
        }))
    }

    function pick(symbol) {
        Quickshell.execDetached(["wl-copy", "--", symbol])
        const u = Object.assign({}, root.usage)
        u[symbol] = (u[symbol] || 0) + 1
        root.usage = u
        usageFile.setText(JSON.stringify(u))
    }
}
