import QtQuick
import "../theme.js" as Theme
import "../services" as Svc

// Add an event to the selected day: title, start time (empty = all day),
// duration. Enter saves, Esc closes.
Column {
    id: form
    required property date day
    signal done()
    spacing: 8

    property string message: ""
    onVisibleChanged: if (visible) {
        title.text = ""; time.text = ""; message = ""
        // Focus after the bar has been given the keyboard
        Qt.callLater(() => title.forceActiveFocus())
    }

    readonly property bool timeOk: time.text === "" || /^([01]?\d|2[0-3]):[0-5]\d$/.test(time.text)
    readonly property var durations: [30, 60, 90, 120]
    property int duration: 60

    function save() {
        if (title.text.trim() === "" || !timeOk || Svc.Calendar.adding) return
        const t = time.text === "" ? "" : time.text.padStart(5, "0")
        message = "Saving…"
        Svc.Calendar.add(title.text, day, t, duration)
    }

    Connections {
        target: Svc.Calendar
        function onAdded(ok, msg) {
            if (!form.visible) return
            if (ok) { form.message = ""; form.done() }
            else form.message = "Could not save: " + msg
        }
    }

    component Field: Rectangle {
        property alias input: inp
        property string hint: ""
        height: 36
        radius: 18
        color: Theme.bgItem
        border.width: inp.activeFocus ? 1 : 0
        border.color: Theme.accent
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

    Field { id: titleField; width: form.width; hint: "Event title" }
    readonly property var title: titleField.input

    Row {
        spacing: 8
        Field {
            id: timeField
            width: 110
            hint: "HH:MM"
            border.color: form.timeOk ? Theme.accent : Theme.accentRed
            border.width: form.timeOk ? (timeField.input.activeFocus ? 1 : 0) : 1
            Component.onCompleted: timeField.input.maximumLength = 5
        }
        // Duration chips (only with a time)
        Repeater {
            model: form.durations
            Rectangle {
                required property int modelData
                visible: form.time.text !== ""
                height: 36; width: 46; radius: 18
                color: form.duration === modelData ? Theme.accent : (chip.containsMouse ? Theme.bgItemHover : Theme.bgItem)
                Text {
                    anchors.centerIn: parent
                    text: modelData < 60 ? modelData + "m" : (modelData / 60) + "h"
                    font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
                    color: form.duration === modelData ? Theme.fgOnAccent : Theme.fgMain
                }
                MouseArea { id: chip; anchors.fill: parent; hoverEnabled: true; onClicked: form.duration = modelData }
            }
        }
        Text {
            visible: form.time.text === ""
            anchors.verticalCenter: parent.verticalCenter
            text: "No time: all-day event"
            font.family: Theme.textFont; font.pixelSize: 11
            color: Theme.fgMuted
        }
    }
    readonly property var time: timeField.input

    Row {
        spacing: 8
        Rectangle {
            height: 34; width: saveLabel.implicitWidth + 32; radius: 17
            readonly property bool ok: form.title.text.trim() !== "" && form.timeOk && !Svc.Calendar.adding
            color: ok ? (save.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent) : Theme.bgItem
            Text {
                id: saveLabel
                anchors.centerIn: parent
                text: "Add to " + Qt.formatDate(form.day, "d MMM")
                font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
                color: parent.ok ? Theme.fgOnAccent : Theme.fgMuted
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
