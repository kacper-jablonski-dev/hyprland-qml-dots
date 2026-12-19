// Based on CalcEngine.qml from quickshell-dots by Juliuszjk
// (github.com/Juliuszjk/quickshell-dots), AGPL-3.0.
import QtQuick
import Quickshell.Io

// Calculator through qalc (units and currencies too: "10 usd to pln").
// Outside calculator mode only queries with a digit are tried, so app names
// never reach qalc.
Item {
    id: root

    property string query: ""     // expression the result belongs to
    property string result: ""    // "" = nothing to show

    signal changed()

    function evaluate(q, forced) {
        q = q.trim()
        if (q === "" || (!forced && !/\d/.test(q))) {
            debounce.stop()
            if (root.result !== "") { root.result = ""; root.changed() }
            return
        }
        debounce.pending = q
        debounce.restart()
    }

    Timer {
        id: debounce
        interval: 150
        property string pending: ""
        onTriggered: {
            proc.expr = pending
            proc.command = ["qalc", "-t", pending]
            proc.running = true
        }
    }

    Process {
        id: proc
        property string expr: ""
        stdout: StdioCollector {
            onStreamFinished: {
                const res = text.trim().split("\n").pop().trim()
                // Nothing useful when qalc only echoes the input back
                const ok = res !== "" && !/error|warning/i.test(res)
                           && res.replace(/\s/g, "") !== proc.expr.replace(/\s/g, "")
                root.query = proc.expr
                root.result = ok ? res : ""
                root.changed()
            }
        }
    }
}
