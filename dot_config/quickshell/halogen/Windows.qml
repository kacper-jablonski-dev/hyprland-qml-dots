// Based on WindowEngine.qml from quickshell-dots by Juliuszjk
// (github.com/Juliuszjk/quickshell-dots), AGPL-3.0.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../services" as Svc
import "../utils"
import "match.js" as Match

// Open windows from Hyprland.toplevels (live through Quickshell's IPC).
Item {
    id: root

    // Real, mapped windows only (apps like Spotify open short-lived helpers)
    readonly property var windows: Hyprland.toplevels.values.filter(t =>
        t.address && t.workspace && t.title && t.lastIpcObject?.mapped !== false)

    // Changes when a window opens or closes, not on every title change
    readonly property string signature: windows.map(t => t.address + ":" + Svc.Hypr.classOf(t)).join(" ")

    Component.onCompleted: Hyprland.refreshToplevels()

    function search(query, limit) {
        const terms = Match.terms(query)
        let hits = root.windows.map(t => ({ t: t, s: terms.length === 0 ? 1 : Match.rank([
            [t.title, 1.0, false],
            [Svc.Hypr.classOf(t), 0.9, true]
        ], terms) })).filter(h => h.s > 0)
        if (terms.length > 0) hits.sort((a, b) => b.s - a.s)
        return hits.slice(0, limit).map(h => {
            const t = h.t
            const cls = Svc.Hypr.classOf(t)
            const ws = t.workspace?.name ?? ""
            const glyph = Svc.Hypr.getIcon(cls, t.title) || "󰖯"
            return {
                section: "Windows",
                kind: "window",
                name: t.title || cls,
                sub: (ws.startsWith("special:") ? "scratchpad " + ws.slice(8) : "workspace " + ws)
                     + (cls ? " · " + cls : ""),
                icon: "",
                glyph: glyph,
                action: t.address,
                extra: ws
            }
        })
    }

    function focus(address, workspaceName) {
        // Leave an open scratchpad first, unless the window lives in it
        const special = Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.name ?? ""
        if (special && special !== workspaceName)
            Hyprland.dispatch(`hl.dsp.workspace.toggle_special("${special.slice(8)}")`)
        Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${address}" })`)
    }
}
