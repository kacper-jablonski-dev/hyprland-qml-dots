// Based on AppEngine.qml from quickshell-dots by Juliuszjk
// (github.com/Juliuszjk/quickshell-dots), AGPL-3.0.
import QtQuick
import Quickshell
import Quickshell.Io
import "match.js" as Match

// Apps from Quickshell's DesktopEntries (all XDG dirs, live updates), ranked by
// match quality plus how often each one was launched from Halogen.
// Launch counts: ~/.cache/quickshell/halogen-usage.json ({ desktopId: count }).
Item {
    id: root

    property var usage: ({})

    FileView {
        id: usageFile
        path: Quickshell.env("HOME") + "/.cache/quickshell/halogen-usage.json"
        printErrors: false
        onLoaded: {
            try { root.usage = JSON.parse(text()) || {} } catch (e) { root.usage = {} }
        }
    }

    // Apps deleted in the KDE Menu Editor (kmenuedit) are not changed on disk:
    // they are listed under <Exclude> in this menu file, so skip those too
    property var excluded: []

    FileView {
        path: Quickshell.env("HOME") + "/.config/menus/applications-kmenuedit.menu"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const ids = []
            for (const block of text().match(/<Exclude>[\s\S]*?<\/Exclude>/g) ?? [])
                for (const f of block.match(/<Filename>[^<]+<\/Filename>/g) ?? [])
                    ids.push(f.slice(10, -11).replace(/\.desktop$/, ""))
            root.excluded = ids
        }
    }

    // Visible entries, one per name
    readonly property var entries: {
        const seen = new Set()
        const out = []
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay || !e.name || seen.has(e.name) || root.excluded.includes(e.id)) continue
            seen.add(e.name)
            out.push(e)
        }
        return out
    }

    function uses(e) { return root.usage[e.id] || 0 }

    function search(query, limit) {
        const terms = Match.terms(query)
        let hits
        if (terms.length === 0) {
            hits = root.entries.slice().sort((a, b) => (uses(b) - uses(a))
                                                    || a.name.localeCompare(b.name))
        } else {
            hits = []
            for (const e of root.entries) {
                const s = Match.rank([
                    [e.name, 1.0, true],
                    [e.genericName, 0.6, false],
                    [e.keywords.join(" "), 0.5, false],
                    [e.id, 0.5, false]
                ], terms)
                if (s > 0) hits.push({ e: e, s: s + Math.min(uses(e), 20) * 1.5 })
            }
            hits.sort((a, b) => (b.s - a.s) || a.e.name.localeCompare(b.e.name))
            hits = hits.map(h => h.e)
        }
        return hits.slice(0, limit).map(e => ({
            section: "Applications",
            kind: "app",
            name: e.name,
            sub: e.genericName || e.comment || "",
            icon: e.icon || "",
            glyph: "󰀻",
            action: e.id,
            extra: ""
        }))
    }

    function launch(id) {
        const e = DesktopEntries.byId(id)
        if (!e) return
        // uwsm gives each app its own systemd scope, like the binds do
        if (e.runInTerminal)
            Quickshell.execDetached(["uwsm", "app", "--", "kitty", "-e", ...e.command])
        else
            Quickshell.execDetached(["uwsm", "app", "--", id + ".desktop"])
        const u = Object.assign({}, root.usage)
        u[id] = (u[id] || 0) + 1
        root.usage = u
        usageFile.setText(JSON.stringify(u))
    }
}
