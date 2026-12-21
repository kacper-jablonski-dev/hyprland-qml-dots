import QtQuick
import "../theme.js" as Theme
import "../services" as Svc
import "../utils"

// Add an event to the selected day: title, start – end ("HH:MM").
// No start = all-day event; start without end = 1 hour.
// Tab moves between fields, Enter saves, Esc closes.
Column {
    id: form
    required property date day
    signal done()
    spacing: 8

    property string message: ""
    onVisibleChanged: if (visible) {
        titleField.input.text = ""; startField.input.text = ""; endField.input.text = ""
        message = ""
        Qt.callLater(() => titleField.input.forceActiveFocus())
    }

    function valid(t) { return t === "" || /^([01]?\d|2[0-3]):[0-5]\d$/.test(t) }
    function norm(t) { return t === "" ? "" : t.padStart(5, "0") }
    readonly property string start: startField.input.text
    readonly property string end: endField.input.text
    readonly property bool startOk: valid(start)
    // End needs a start and must come after it
    readonly property bool endOk: valid(end) && (end === "" || (start !== "" && norm(end) > norm(start)))
    readonly property bool canSave: titleField.input.text.trim() !== "" && startOk && endOk

    // Queued in the calendar service; the event shows after its refetch, a
    // failure shows as the calendar error under the day
    function save() {
        if (!canSave) return
        const d = Dates.cellDate(day.getFullYear(), day.getMonth(), day.getDate())
        const s = norm(start)
        // No end = 1 hour (capped at 23:59)
        const e = norm(end) || (s ? String(Math.min(23, +s.slice(0, 2) + 1)).padStart(2, "0") + (+s.slice(0, 2) >= 23 ? ":59" : s.slice(2)) : "")
        if (s) Svc.CalendarService.createEvent(titleField.input.text, d + " " + s, d + " " + e, false, "", "", "")
        else   Svc.CalendarService.createEvent(titleField.input.text, d, d, true, "", "", "")
        form.done()
    }

    component Field: Rectangle {
        property alias input: inp
        property string hint: ""
        property bool ok: true
        height: 36
        radius: Theme.radiusInner
        color: Theme.bgItem
        border.width: !ok || inp.activeFocus ? 1 : 0
        border.color: ok ? Theme.accent : Theme.accentRed
        TextInput {
            id: inp
            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
            verticalAlignment: TextInput.AlignVCenter
            font.family: Theme.textFont; font.pixelSize: 13
            color: Theme.fgMain
            selectionColor: Theme.accent
            selectedTextColor: Theme.fgOnAccent
            clip: true
            Keys.onReturnPressed: form.save()
            Keys.onEnterPressed: form.save()
            Keys.onEscapePressed: form.done()
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: parent.text === ""
                text: parent.parent.hint
                font: parent.font
                color: Theme.fgMuted
            }
        }
    }

    Field {
        id: titleField
        width: form.width
        hint: "Event title"
        input.KeyNavigation.tab: startField.input
    }

    // Start – end, side by side
    Row {
        spacing: 8
        Field {
            id: startField
            width: 96
            hint: "Start"
            ok: form.startOk
            input.maximumLength: 5
            input.KeyNavigation.tab: endField.input
            input.KeyNavigation.backtab: titleField.input
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "–"
            font.family: Theme.textFont; font.pixelSize: 14; font.weight: 700
            color: Theme.fgMuted
        }
        Field {
            id: endField
            width: 96
            hint: "End"
            ok: form.endOk
            input.maximumLength: 5
            input.KeyNavigation.tab: titleField.input
            input.KeyNavigation.backtab: startField.input
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: form.width - 96 * 2 - 30
            wrapMode: Text.Wrap
            text: form.start === "" ? "Empty: all day"
                : !form.endOk ? "End after start"
                : form.end === "" ? "No end: 1 hour" : ""
            font.family: Theme.textFont; font.pixelSize: 11
            color: form.endOk ? Theme.fgMuted : Theme.accentRed
        }
    }

    Row {
        spacing: 8
        Rectangle {
            height: 34; width: saveLabel.implicitWidth + 32; radius: Theme.radiusInner
            color: form.canSave ? (save.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent) : Theme.bgItem
            Text {
                id: saveLabel
                anchors.centerIn: parent
                text: "Add to " + Qt.formatDate(form.day, "d MMM")
                font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
                color: form.canSave ? Theme.fgOnAccent : Theme.fgMuted
            }
            MouseArea { id: save; anchors.fill: parent; hoverEnabled: true; onClicked: form.save() }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: form.width - 150
            text: form.message
            elide: Text.ElideRight
            font.family: Theme.textFont; font.pixelSize: 11
            color: form.message.startsWith("Could") ? Theme.accentRed : Theme.fgMuted
        }
    }
}
