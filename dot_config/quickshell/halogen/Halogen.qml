import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../theme.js" as Theme
import "../utils"
import "../services" as Svc

// Halogen — the launcher (a Spotlight-style search card). Created on open by
// shell.qml's LazyLoader on the focused monitor, destroyed on close, so every
// open starts clean.
// Modes: All, Apps (/a ), Windows (/w ), Clipboard (/c  or "clipboard "),
// Emoji (/e  or "emoji "), Web (?), SSH (/s  or "ssh "), Timers (/t  or
// "timer ", "alarm ", "stopwatch "), Keys (/k  or "keys ", Super+/: every Hyprland shortcut).
// "x/" works like "/x ". "/h", "h/" or "help" lists all of them (Enter switches). Tab / Shift+Tab cycle them, Backspace on
// an empty field goes back to All. All also lists power actions and tools
// ("System"), SSH hosts from ~/.ssh/config, a few emoji and a web search row
// at the end.
// Sums show at the top of All when the query has a digit ("=" in front forces
// one: "=pi"), with a row that continues in KCalc.
PanelWindow {
    id: win

    screen: {
        const list = Quickshell.screens
        for (let i = 0; i < list.length; i++)
            if (list[i].name === Svc.Halogen.screenName) return list[i]
        return null
    }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "shell-halogen"

    readonly property var modes: [
        { key: "",  name: "All",        glyph: "󰍉" },
        { key: "a", name: "Apps",       glyph: "󰀻" },
        { key: "w", name: "Windows",    glyph: "󰖯" },
        { key: "c", name: "Clipboard",  glyph: "󰅍" },
        { key: "e", name: "Emoji",      glyph: "󰞅" },
        { key: "?", name: "Web",        glyph: "󰖟" },
        { key: "s", name: "SSH",        glyph: "\u{F08C0}" },
        { key: "t", name: "Timers",     glyph: "\u{F051B}" },
        { key: "k", name: "Keys",       glyph: "\u{F030C}" }
    ]
    // Power action waiting for its second Enter (reboot, shut down…)
    property string armed: ""
    Timer {
        id: disarm
        interval: 4000
        onTriggered: { win.armed = ""; win.refresh(true) }
    }
    property string mode: Svc.Halogen.startMode
    property int selected: 0
    // The pointer only selects rows after it really moved: a cursor resting
    // where the card opens must not take the selection
    property bool mouseLive: false
    property point mouseStart: Qt.point(-1, -1)
    readonly property var modeInfo: modes.find(m => m.key === mode) ?? modes[0]

    onModeChanged: refresh(false)

    Apps {
        id: apps
        onEntriesChanged: win.refresh(true)   // DesktopEntries fills in after start
    }
    Windows {
        id: wins
        onSignatureChanged: win.refresh(true)
    }
    System { id: sys }
    TimerRows { id: timerRows }
    Ssh { id: ssh }
    KeyList {
        id: keys
        onBindsChanged: if (win.mode === "k") win.refresh(true)
    }

    // Time left in the timer list counts down while it is shown
    Timer {
        interval: 1000; repeat: true
        running: win.mode === "t" && (Svc.Timers.list.length > 0 || Svc.Stopwatch.running)
        onTriggered: win.refresh(true)
    }
    Connections {
        target: Svc.Timers
        function onListChanged() { if (win.mode === "t") win.refresh(true) }
    }
    Connections {
        target: Svc.Alarms
        function onListChanged() { if (win.mode === "t") win.refresh(true) }
    }
    Emoji { id: emoji }
    Calc {
        id: calc
        onChanged: win.refresh(true)
    }
    Loader {
        id: clipLoader
        // cliphist is only read once the clipboard is wanted
        active: win.mode === "c" || (win.mode === "" && field.text.trim() !== "")
        sourceComponent: Clipboard {
            onReadyChanged: if (ready) win.refresh(true)
        }
    }

    ListModel { id: results }

    // ── QUERY ────────────────────────────────────────────────────────────────
    function refresh(keep) {
        const q = field.text
        const keepAction = keep && selected < results.count ? results.get(selected).action : ""
        const clip = clipLoader.item
        let rows = []

        if (mode === "" && calc.result !== "" && calc.query === calcText(q)) {
            rows.push({ section: "Calculator", kind: "calc", name: calc.result, sub: calc.query + " =  ·  Enter copies",
                        icon: "", glyph: "󰪚", action: calc.result, extra: "" })
            rows.push({ section: "Calculator", kind: "kcalc", name: "Continue in KCalc", sub: "Copies the result: Ctrl+V in KCalc",
                        icon: "accessories-calculator", glyph: "󰪚", action: calcNumber(calc.result), extra: "" })
        }

        if (mode === "" && ["/h", "h/", "help", "/help"].includes(q.trim())) {
            rows = helpRows()
        } else if (mode === "") {
            if (q.trim() === "") {
                // Open windows first (a quick switcher), then the most used apps
                rows = rows.concat(wins.search("", 8), apps.search("", 6))
            } else {
                rows = rows.concat(wins.search(q, 3), apps.search(q, 6), sys.search(q, 4, armed),
                                   q.trim().length >= 2 ? ssh.search(q, 2, false) : [],
                                   q.trim().length >= 3 ? emoji.search(q, 3) : [],
                                   clip ? clip.search(q, 3) : [], webRows(q))
            }
        } else if (mode === "a") rows = apps.search(q, 50)
        else if (mode === "e")   rows = emoji.search(q, 100)
        else if (mode === "?")   rows = webRows(q)
        else if (mode === "w")   rows = wins.search(q, 50)
        else if (mode === "c")   rows = clip ? clip.search(q, 200) : []
        else if (mode === "s")   rows = ssh.search(q, 50, true)
        else if (mode === "t")   rows = timerRows.search(q)
        else if (mode === "k")   rows = keys.search(q)

        results.clear()
        if (rows.length > 0) results.append(rows)

        let idx = 0
        if (keepAction !== "")
            for (let i = 0; i < results.count; i++)
                if (results.get(i).action === keepAction) { idx = i; break }
        selected = idx
        list.positionViewAtIndex(idx, ListView.Contain)
    }

    function textEdited() {
        const t = field.text
        if (mode === "") {
            // Prefixes: "/a x", "a/x", "/w", "/c", "/e", "/s", "/t", "/k",
            // "clipboard x", "emoji x", "ssh x", "timer x", "keys x", "?x"
            const m = t.match(/^(?:\/([awcestk])\s|([awcestk])\/|(clipboard|emoji|ssh|timers?|alarms?|stopwatch|keys)\s|(\?)\s?)(.*)$/)
            if (m) {
                // "alarm 7" keeps its word: without it that would be 7 minutes
                const rest = /^(alarm|stopwatch)/.test(m[3] ?? "") ? t : m[5]
                const words = { clipboard: "c", emoji: "e", ssh: "s", timer: "t", timers: "t", alarm: "t", alarms: "t", stopwatch: "t", keys: "k" }
                mode = m[3] ? words[m[3]] : (m[1] || m[2] || m[4])
                Qt.callLater(() => { field.text = rest })
                return
            }
        }
        if (mode === "") calc.evaluate(calcText(t), t.trim().startsWith("="))
        refresh(false)
    }

    function cycleMode(step) {
        const i = modes.findIndex(m => m.key === mode)
        mode = modes[(i + step + modes.length) % modes.length].key
        if (mode === "") calc.evaluate(calcText(field.text), field.text.trim().startsWith("="))
    }

    // KCalc only pastes a plain number: "38,4338 zł" → "38,4338"
    function calcNumber(res) {
        const m = res.match(/^-?[\d\s.,]+/)
        return m ? m[0].replace(/\s/g, "").replace(/[.,]$/, "") : res
    }

    // "Search the web" row, plus "Open …" when the query looks like an address
    function webRows(q) {
        const t = q.trim()
        if (t.length < 2) return []
        const rows = []
        if (!/\s/.test(t) && /^(https?:\/\/)?([\w-]+\.)+[a-z]{2,}(:\d+)?(\/\S*)?$/i.test(t))
            rows.push({ section: "Web", kind: "web", name: "Open " + t, sub: "In the browser",
                        icon: "", glyph: "󰖟", action: /^https?:/i.test(t) ? t : "https://" + t, extra: "" })
        rows.push({ section: "Web", kind: "web", name: "Search the web for “" + t + "”", sub: "Brave Search",
                    icon: "", glyph: "󰍉", action: "https://search.brave.com/search?q=" + encodeURIComponent(t), extra: "" })
        return rows
    }

    // "/h": every mode with its prefixes (Enter switches to it), then the other
    // things All understands and the keys
    readonly property var helpModes: ({
        a: ["a/  ·  /a ", "installed apps, most used first"],
        w: ["w/  ·  /w ", "open windows, Enter focuses"],
        c: ["c/  ·  clipboard ", "clipboard history, ⇧Del removes an entry"],
        e: ["e/  ·  emoji ", "emoji, Enter copies"],
        "?": ["?", "web search; an address opens directly"],
        s: ["s/  ·  ssh ", "hosts from ~/.ssh/config, or user@host"],
        t: ["t/  ·  timer  ·  alarm ", "10m tea · 14:30 call · 7:00 mon-fri wake up · stopwatch"],
        k: ["k/  ·  keys  ·  Super+/", "every keyboard shortcut, searchable"]
    })
    function helpRows() {
        const rows = modes.filter(m => m.key !== "").map(m => ({
            section: "Modes", kind: "goto_mode", name: m.name + "   " + helpModes[m.key][0],
            sub: helpModes[m.key][1], icon: "", glyph: m.glyph, action: m.key, extra: "" }))
        const more = [
            ["Calculator", "type a sum (2+2, 20% of 80, 10 usd to pln); = in front forces it", "󰪚"],
            ["Power, tools", "type power or tools to list them all; reboot / shut down ask twice", "󰐥"],
            ["Keys", "Tab / ⇧Tab switch mode · Backspace on empty: back to All · Esc closes", "\u{F030C}"],
            ["Shortcuts", "Super+Space Halogen · Super+V clipboard · Super+Tab windows · Super+/ all keys", "\u{F030C}"]
        ]
        return rows.concat(more.map(x => ({ section: "Also", kind: "hint", name: x[0], sub: x[1],
                                            icon: "", glyph: x[2], action: "", extra: "" })))
    }

    // The query as qalc gets it: without a leading "="
    function calcText(t) { return t.trim().replace(/^=\s*/, "") }

    function move(step) {
        if (results.count === 0) return
        selected = Math.max(0, Math.min(results.count - 1, selected + step))
        list.positionViewAtIndex(selected, ListView.Contain)
    }

    // ── RUN ──────────────────────────────────────────────────────────────────
    function activate(i) {
        if (i < 0 || i >= results.count) return
        // Copy out: closing destroys the model
        const r = results.get(i)
        const kind = r.kind, action = r.action, extra = r.extra
        switch (kind) {
        case "app":    apps.launch(action); break
        case "window": wins.focusWindow(action, extra); break
        case "calc":
            Quickshell.execDetached(["wl-copy", "--", action])
            Quickshell.execDetached(["notify-send", "-a", "Halogen", "-t", "1500", "Copied", action])
            break
        case "kcalc":
            Quickshell.execDetached(["wl-copy", "--", action])
            Quickshell.execDetached(["uwsm", "app", "--", "org.kde.kcalc.desktop"])
            break
        case "clip_text":
        case "clip_image": clipLoader.item?.restore(action); break
        case "emoji": emoji.pick(action); break
        case "web":   Quickshell.execDetached(["xdg-open", action]); break
        case "tool":  sys.runTool(action); break
        case "ssh":   ssh.connect(action); break
        case "timer_start":
            if (!Svc.Timers.addText(action)) return
            break
        case "timer_cancel":
            // Stays open: the list shows what is left
            Svc.Timers.cancel(Number(action))
            return
        case "alarm_add":
            if (!Svc.Alarms.addText(action)) return
            break
        case "alarm_stop": Svc.Alarms.stop(Number(action.slice(1))); break
        case "alarm_toggle":
            Svc.Alarms.toggle(Number(action.slice(1)))
            return
        case "stopwatch": Svc.Stopwatch.toggle(); break
        case "hint": return
        case "goto_mode":
            mode = action
            field.text = ""
            return

        case "power":
            // Reboot, shut down, log out, suspend: the first Enter only arms it
            if (extra === "confirm" && armed !== action) {
                armed = action
                disarm.restart()
                refresh(true)
                return
            }
            sys.runPower(action)
            break
        }
        Svc.Halogen.close()
    }

    function removeSelected() {
        if (selected >= results.count) return
        const r = results.get(selected)
        if (r.kind === "alarm_toggle") { Svc.Alarms.remove(Number(r.action.slice(1))); return }
        if (r.kind === "stopwatch") { Svc.Stopwatch.reset(); refresh(true); return }
        if (!r.kind.startsWith("clip_") || !clipLoader.item) return
        clipLoader.item.remove(r.action)
        refresh(true)
    }

    // ── UI ───────────────────────────────────────────────────────────────────
    MouseArea {
        anchors.fill: parent
        onClicked: Svc.Halogen.close()
    }

    HoverHandler {
        onPointChanged: {
            const p = point.position
            if (win.mouseStart.x < 0) win.mouseStart = p
            else if (Math.abs(p.x - win.mouseStart.x) + Math.abs(p.y - win.mouseStart.y) > 4) win.mouseLive = true
        }
    }

    Rectangle {
        id: card
        width: 640
        // Fixed top edge: the card grows downwards instead of jumping around
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.2)
        height: column.implicitHeight + 12
        color: Colors.bg
        radius: Theme.radiusOuter
        border.width: 1                 // like a focused window
        border.color: Theme.accent
        clip: true

        MouseArea { anchors.fill: parent }   // clicks on the card don't close it

        ColumnLayout {
            id: column
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 6 }
            spacing: 4

            // Search field
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                color: Theme.bgItem
                radius: Theme.radiusInner

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 8

                    Text {
                        text: win.modeInfo.glyph
                        font.family: Theme.iconFont
                        font.pixelSize: 14
                        color: win.mode === "" ? Theme.fgMuted : Theme.accent
                    }

                    TextInput {
                        id: field
                        Layout.fillWidth: true
                        focus: true
                        clip: true
                        color: Theme.fgMain
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.fgOnAccent
                        font.family: Theme.textFont
                        font.pixelSize: 13
                        verticalAlignment: TextInput.AlignVCenter

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: field.text === ""
                            text: win.mode === "" ? "Search apps, windows, clipboard, emoji, ? web, or do math"
                                                  : win.modeInfo.name + "…"
                            font: field.font
                            color: Theme.fgMuted
                            opacity: 0.6
                        }

                        onTextChanged: win.textEdited()

                        Keys.onPressed: (e) => {
                            const ctrl = e.modifiers & Qt.ControlModifier
                            if (e.key === Qt.Key_Escape) Svc.Halogen.close()
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.activate(win.selected)
                            else if (e.key === Qt.Key_Down || (ctrl && e.key === Qt.Key_J) || (ctrl && e.key === Qt.Key_N)) win.move(1)
                            else if (e.key === Qt.Key_Up || (ctrl && e.key === Qt.Key_K) || (ctrl && e.key === Qt.Key_P)) win.move(-1)
                            else if (e.key === Qt.Key_PageDown) win.move(6)
                            else if (e.key === Qt.Key_PageUp) win.move(-6)
                            else if (e.key === Qt.Key_Tab) win.cycleMode(1)
                            else if (e.key === Qt.Key_Backtab) win.cycleMode(-1)
                            else if (e.key === Qt.Key_Delete && (e.modifiers & Qt.ShiftModifier)) win.removeSelected()
                            else if (e.key === Qt.Key_Backspace && field.text === "" && win.mode !== "") win.mode = ""
                            else return
                            e.accepted = true
                        }
                    }
                }
            }

            // Mode chips
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 2
                Layout.rightMargin: 4
                spacing: 2

                Repeater {
                    model: win.modes
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool active: win.mode === modelData.key
                        implicitWidth: chip.implicitWidth + 14
                        implicitHeight: 20
                        radius: Theme.radiusInner
                        color: active ? Theme.accent : chipMouse.containsMouse ? Theme.bgItem : "transparent"

                        Row {
                            id: chip
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                text: modelData.glyph
                                font.family: Theme.iconFont
                                font.pixelSize: 11
                                color: active ? Theme.fgOnAccent : Theme.fgMuted
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: modelData.name
                                font.family: Theme.textFont
                                font.pixelSize: 11
                                color: active ? Theme.fgOnAccent : Theme.fgMuted
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: { win.mode = modelData.key; field.forceActiveFocus() }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: (win.mode === "c" ? "⇧Del remove · " : "") + "Tab · /h help"
                    font.family: Theme.textFont
                    font.pixelSize: 11
                    color: Theme.fgMuted
                    opacity: 0.7
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(list.contentHeight, 420)
                visible: results.count > 0

                ListView {
                    id: list
                    anchors.fill: parent
                    model: results
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    spacing: 0
                    section.property: "section"
                    section.delegate: Text {
                        required property string section
                        width: ListView.view.width
                        height: 20
                        leftPadding: 8
                        verticalAlignment: Text.AlignBottom
                        bottomPadding: 3
                        text: section
                        font.family: Theme.textFont
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: Theme.fgMuted
                        opacity: 0.8
                    }

                    delegate: ResultRow {
                        selected: index === win.selected
                        onHovered: if (win.mouseLive) win.selected = index
                        onClicked: win.activate(index)
                    }
                }

                // Wheel layer over the list: Flickable's own wheel scrolling is slow
                // and keeps gliding. Takes no buttons and no hover, so clicks, hover
                // and dragging still reach the rows. A mouse notch moves ~6 rows (28 px),
                // a touchpad scrolls at 4x speed
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: (e) => {
                        const dy = e.pixelDelta.y !== 0 ? e.pixelDelta.y * 4 : e.angleDelta.y / 120 * 168
                        const top = list.originY
                        const bottom = Math.max(top, top + list.contentHeight - list.height)
                        list.contentY = Math.max(top, Math.min(bottom, list.contentY - dy))
                    }
                }
            }

            Text {
                visible: results.count === 0
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: win.mode === "c" && !clipLoader.item?.ready ? "Loading clipboard…"
                    : "No results"
                font.family: Theme.textFont
                font.pixelSize: 12
                color: Theme.fgMuted
            }
        }
    }

    Component.onCompleted: {
        if (Svc.Halogen.startText !== "") field.text = Svc.Halogen.startText
        refresh(false)
        field.forceActiveFocus()
    }
}
