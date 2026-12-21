import QtQuick
import Quickshell
import Quickshell.Io
import "match.js" as Match

// SSH hosts from ~/.ssh/config (Host aliases without wildcards; HostName and
// User shown beside them). Anything typed that looks like [user@]host also
// gets a "Connect" row, so a host not in the config still works.
// Enter opens kitty running ssh. Re-read when the file changes.
Item {
    id: root

    property var hosts: []          // [{ name, hostName, user }]

    FileView {
        id: config
        path: Quickshell.env("HOME") + "/.ssh/config"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.hosts = root.parse(text())
        onLoadFailed: root.hosts = []
    }

    function parse(text) {
        const out = []
        let cur = []
        for (const raw of String(text).split("\n")) {
            const line = raw.replace(/#.*/, "").trim()
            const m = line.match(/^(\w+)\s*=?\s*(.+)$/)
            if (!m) continue
            const key = m[1].toLowerCase(), val = m[2].trim()
            if (key === "host") {
                cur = val.split(/\s+/).filter(h => !/[*?!]/.test(h)).map(h => ({ name: h, hostName: "", user: "" }))
                out.push(...cur)
            } else if (key === "match") cur = []
            else if (key === "hostname") cur.forEach(h => h.hostName = val)
            else if (key === "user") cur.forEach(h => h.user = val)
        }
        return out
    }

    function row(name, sub) {
        return { section: "SSH", kind: "ssh", name: name, sub: sub, icon: "", glyph: "\u{F08C0}", action: name, extra: "" }
    }

    function search(query, limit) {
        const terms = Match.terms(query)
        let hits = root.hosts.map(h => ({ h: h, s: terms.length === 0 ? 1 : Match.rank([
            [h.name, 1.0, true], [h.hostName, 0.7, false], [h.user, 0.4, false]], terms) }))
            .filter(x => x.s > 0)
        if (terms.length) hits.sort((a, b) => b.s - a.s)
        const rows = hits.slice(0, limit).map(x => row(x.h.name,
            (x.h.user ? x.h.user + "@" : "") + (x.h.hostName || x.h.name)))
        // Typed [user@]host that isn't a configured alias
        const q = query.trim()
        if (/^([\w.-]+@)?[\w.-]+(:\d+)?$/.test(q) && (q.includes(".") || q.includes("@"))
                && !root.hosts.some(h => h.name === q))
            rows.push(row(q, "Connect (not in ~/.ssh/config)"))
        return rows
    }

    function connect(host) {
        Quickshell.execDetached(["uwsm", "app", "--", "kitty", "--title", "ssh " + host, "ssh", host])
    }
}
