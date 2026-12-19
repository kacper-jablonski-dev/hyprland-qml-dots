pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen-sharing picker state. ~/.local/bin/share-picker (run by the portal)
// calls `qs ipc call sharepicker pick <fifo> <allowToken> <outputs> <windows>`
// and waits on the FIFO for "<flags> <choice>" or "cancel".
//   outputs: "id:NAME:x:y:w:h;…"   windows: "handle[HC>]class[HT>]title[HE>]address[HA>]…"
Singleton {
    id: root
    property bool open: false
    property bool allowToken: false
    property bool remember: true          // the "Remember for this app" switch
    property var screens: []              // [{ name, w, h }]
    property var windows: []              // [{ handle, cls, title, address }] address as 0x… hex
    property string fifo: ""

    function parseOutputs(s) {
        return s.split(";").filter(x => x).map(x => {
            const f = x.split(":")
            return { name: f[1], w: Number(f[4]), h: Number(f[5]) }
        })
    }
    function parseWindows(s) {
        return s.split("[HA>]").filter(x => x).map(x => {
            const m = x.match(/^(\d+)\[HC>\]([\s\S]*)\[HT>\]([\s\S]*)\[HE>\](\d+)$/)
            return m ? { handle: m[1], cls: m[2], title: m[3], address: "0x" + Number(m[4]).toString(16) } : null
        }).filter(x => x)
    }

    function answer(choice) {
        if (!open) return
        const flags = (allowToken && remember) ? "r" : "-"
        reply(choice ? flags + " " + choice : "cancel")
    }
    function cancel() { if (open) reply("cancel") }

    function reply(text) {
        open = false
        writer.command = ["sh", "-c", 'printf "%s\\n" "$1" > "$2"', "share-picker", text, fifo]
        writer.running = true
    }
    Process { id: writer }

    IpcHandler {
        target: "sharepicker"
        function pick(fifo: string, allowToken: string, outputs: string, windows: string): void {
            if (root.open) root.reply("cancel")          // a newer request wins
            root.fifo = fifo
            root.allowToken = allowToken === "true"
            root.screens = root.parseOutputs(outputs)
            root.windows = root.parseWindows(windows)
            root.open = true
        }
        // For scripts and tests: answer the open picker ("" or "cancel" cancels)
        function answer(choice: string): void {
            if (choice === "" || choice === "cancel") root.cancel(); else root.answer(choice)
        }
    }
}
