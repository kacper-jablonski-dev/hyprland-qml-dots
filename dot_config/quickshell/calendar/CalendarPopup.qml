import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme.js" as Theme
import "../services" as Svc
import "../utils"

// Month calendar that drops down from the clock, with Google Calendar events
// (Svc.CalendarService). The window button and a click on an event open the
// full calendar window on that day. Monday first, today in the accent colour, dots under days with
// events. Click a day to list its events; "+" adds one to that day.
// Arrows or the mouse wheel change the month, the title jumps back to today.
// Clicking outside (or Esc) closes it.
// Its own layer window, not a popup of the bar, so it can take the keyboard
// for the add-event form without the popup grab closing it.
PanelWindow {
    id: popup
    required property Item anchorItem
    required property var barWindow

    screen: barWindow.screen
    anchors { top: true; right: true }
    // Under the bar (its exclusive zone), right edge lined up with the clock
    margins.top: 8
    margins.right: {
        const _ = [anchorItem.x, anchorItem.width, barWindow.width, visible]
        const p = anchorItem.mapToItem(null, anchorItem.width, 0)
        return Math.max(8, barWindow.width - p.x)
    }
    exclusiveZone: 0
    implicitWidth: 340
    implicitHeight: card.implicitHeight
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-calendar"
    // Focusable while open (the focus grab needs it), exclusive while typing
    WlrLayershell.keyboardFocus: formOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

    // Invisible full-screen layer behind the calendar on this monitor: a click
    // anywhere outside the calendar lands on it and closes the calendar.
    PanelWindow {
        screen: popup.screen
        visible: popup.visible
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "qs-click-catcher"
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: popup.visible = false
        }
    }

    property date today: new Date()
    property int year: today.getFullYear()
    property int month: today.getMonth()          // 0-11
    property date selected: today
    property bool formOpen: false

    function reset() {
        today = new Date()
        year = today.getFullYear()
        month = today.getMonth()
        selected = today
        formOpen = false
        Svc.CalendarService.ensureFresh()
    }
    function shift(delta) {
        const d = new Date(year, month + delta, 1)
        year = d.getFullYear()
        month = d.getMonth()
    }
    function sameDay(a, b) { return a.toDateString() === b.toDateString() }
    function iso(d) { return Dates.cellDate(d.getFullYear(), d.getMonth(), d.getDate()) }

    // The full calendar window (Super+K) on a day; this popup closes
    function openWindow(d) {
        popup.visible = false
        Svc.CalendarService.windowRequested(iso(d))
    }

    // 42 cells (6 weeks) starting on the Monday on or before the 1st
    readonly property var cells: {
        const _ = Svc.CalendarService.events     // re-run when events arrive
        const first = new Date(year, month, 1)
        const offset = (first.getDay() + 6) % 7
        const out = []
        for (let i = 0; i < 42; i++) {
            const d = new Date(year, month, 1 - offset + i)
            out.push({
                date: d,
                day: d.getDate(),
                inMonth: d.getMonth() === month,
                isToday: sameDay(d, today),
                weekend: d.getDay() === 0 || d.getDay() === 6,
                count: d.getMonth() === month ? Svc.CalendarService.eventsForDate(popup.iso(d)).length : 0
            })
        }
        return out
    }
    readonly property var dayEvents: {
        const _ = Svc.CalendarService.events
        return Svc.CalendarService.eventsForDate(iso(selected))
            .slice().sort((a, b) => a.allDay !== b.allDay ? (a.allDay ? -1 : 1) : a.start - b.start)
    }

    Rectangle {
        id: card
        width: parent.width
        focus: true
        Keys.onEscapePressed: popup.visible = false
        implicitHeight: content.implicitHeight + 32
        radius: Theme.radiusOuter
        color: Qt.alpha(Theme.bgCard, 0.97)
        border.width: 1
        border.color: Theme.border

        WheelHandler {
            onWheel: event => popup.shift(event.angleDelta.y > 0 ? -1 : 1)
        }

        Column {
            id: content
            x: 16; y: 16
            width: parent.width - 32
            spacing: 12

            // Today, large
            Column {
                spacing: 2
                Text {
                    text: Qt.formatDate(popup.today, "dddd")
                    font.family: Theme.textFont; font.pixelSize: 13; font.weight: 600
                    color: Theme.accent
                }
                Text {
                    text: Qt.formatDate(popup.today, "d MMMM yyyy")
                    font.family: Theme.textFont; font.pixelSize: 22; font.weight: 800
                    color: Theme.fgMain
                }
            }

            // Month header: title (click = today), loading mark, arrows
            Item {
                width: parent.width
                height: 32
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Text {
                        text: Qt.formatDate(new Date(popup.year, popup.month, 1), "MMMM yyyy")
                        font.family: Theme.textFont; font.pixelSize: 15; font.weight: 700
                        color: titleMouse.containsMouse ? Theme.accent : Theme.fgMain
                        MouseArea {
                            id: titleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: popup.reset()
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Svc.CalendarService.loading
                        text: "\u{F0450}"                      // sync
                        font.family: Theme.iconFont; font.pixelSize: 13
                        color: Theme.fgMuted
                        RotationAnimation on rotation { running: Svc.CalendarService.loading; from: 0; to: 360; duration: 1000; loops: Animation.Infinite }
                    }
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 4
                    // Open the full calendar window on the selected day
                    Rectangle {
                        width: 30; height: 30; radius: 15
                        color: expand.containsMouse ? Theme.bgItemHover : Theme.bgItem
                        Text {
                            anchors.centerIn: parent
                            text: "\u{F03CC}"                  // open in new
                            font.family: Theme.iconFont; font.pixelSize: 14
                            color: Theme.fgMain
                        }
                        MouseArea {
                            id: expand
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: popup.openWindow(popup.selected)
                        }
                    }
                    Repeater {
                        model: [{ glyph: "\u{F0141}", delta: -1 }, { glyph: "\u{F0142}", delta: 1 }]
                        Rectangle {
                            required property var modelData
                            width: 30; height: 30; radius: 15
                            color: arrow.containsMouse ? Theme.bgItemHover : Theme.bgItem
                            Text {
                                anchors.centerIn: parent
                                text: modelData.glyph
                                font.family: Theme.iconFont; font.pixelSize: 16
                                color: Theme.fgMain
                            }
                            MouseArea {
                                id: arrow
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: popup.shift(modelData.delta)
                            }
                        }
                    }
                }
            }

            // Weekday names
            Row {
                Repeater {
                    model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                    Text {
                        required property var modelData
                        required property int index
                        width: content.width / 7
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        font.family: Theme.textFont; font.pixelSize: 11; font.weight: 700
                        color: index >= 5 ? Theme.accentBlue : Theme.fgMuted
                    }
                }
            }

            // Days
            Grid {
                columns: 7
                Repeater {
                    model: popup.cells
                    Item {
                        id: cell
                        required property var modelData
                        readonly property bool isSelected: popup.sameDay(modelData.date, popup.selected)
                        width: content.width / 7
                        height: 38
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 1
                            width: 32; height: 32; radius: 16
                            color: cell.modelData.isToday ? Theme.accent
                                 : cell.isSelected ? Theme.bgItemHover
                                 : (dayMouse.containsMouse ? Theme.bgItem : "transparent")
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 1; height: 32
                            verticalAlignment: Text.AlignVCenter
                            text: cell.modelData.day
                            font.family: Theme.textFont
                            font.pixelSize: 13
                            font.weight: cell.modelData.isToday ? 800 : 500
                            color: cell.modelData.isToday ? Theme.fgOnAccent
                                 : cell.modelData.weekend ? Theme.accentBlue : Theme.fgMain
                            opacity: cell.modelData.inMonth ? 1 : 0.35
                        }
                        // Up to three event dots
                        Row {
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 }
                            spacing: 2
                            Repeater {
                                model: Math.min(3, cell.modelData.count)
                                Rectangle { width: 4; height: 4; radius: 2; color: Theme.accent }
                            }
                        }
                        MouseArea {
                            id: dayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                popup.selected = cell.modelData.date
                                popup.formOpen = false
                                if (!cell.modelData.inMonth)
                                    popup.shift(cell.modelData.date < new Date(popup.year, popup.month, 1) ? -1 : 1)
                            }
                        }
                    }
                }
            }

            // Selected day: heading and "+"
            Item {
                width: parent.width
                height: 28
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: popup.sameDay(popup.selected, popup.today) ? "Today" : Qt.formatDate(popup.selected, "dddd, d MMMM")
                    font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                    color: Theme.fgMain
                }
                Rectangle {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    width: 28; height: 28; radius: 14
                    color: plus.containsMouse ? Qt.alpha(Theme.accent, 0.28) : Qt.alpha(Theme.accent, 0.14)
                    Text {
                        anchors.centerIn: parent
                        text: popup.formOpen ? "\u{F0156}" : "\u{F0415}"   // close / plus
                        font.family: Theme.iconFont; font.pixelSize: 14
                        color: Theme.accent
                    }
                    MouseArea {
                        id: plus
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: popup.formOpen = !popup.formOpen
                    }
                }
            }

            AddEventForm {
                width: parent.width
                visible: popup.formOpen
                day: popup.selected
                onDone: popup.formOpen = false
            }

            // Events of the selected day
            Column {
                width: parent.width
                spacing: 6
                visible: !popup.formOpen

                Text {
                    visible: popup.dayEvents.length === 0
                    text: Svc.CalendarService.errorMsg !== "" ? "Calendar error: " + Svc.CalendarService.errorMsg
                         : Svc.CalendarService.loading ? "Loading…" : "No events"
                    width: parent.width
                    wrapMode: Text.Wrap
                    font.family: Theme.textFont; font.pixelSize: 12
                    color: Svc.CalendarService.errorMsg !== "" ? Theme.accentRed : Theme.fgMuted
                }

                Repeater {
                    model: popup.dayEvents.slice(0, 6)
                    Rectangle {
                        required property var modelData
                        width: parent.width
                        height: ev.implicitHeight + 16
                        radius: Theme.radiusInner
                        color: evMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem
                        Rectangle { x: 10; y: 10; width: 3; height: parent.height - 20; radius: 1.5; color: Theme.accent }
                        MouseArea {
                            id: evMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: popup.openWindow(popup.selected)
                        }
                        Column {
                            id: ev
                            x: 22; y: 8
                            width: parent.width - 32
                            spacing: 1
                            Text {
                                text: modelData.allDay ? "All day" : modelData.startTime + " – " + modelData.endTime
                                font.family: Theme.textFont; font.pixelSize: 11; font.weight: 600
                                color: Theme.accent
                            }
                            Text {
                                width: parent.width
                                text: modelData.title
                                elide: Text.ElideRight
                                font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                                color: Theme.fgMain
                            }
                            Text {
                                width: parent.width
                                visible: modelData.location !== ""
                                text: modelData.location
                                elide: Text.ElideRight
                                font.family: Theme.textFont; font.pixelSize: 11
                                color: Theme.fgMuted
                            }
                        }
                    }
                }
                Text {
                    visible: popup.dayEvents.length > 6
                    text: "+" + (popup.dayEvents.length - 6) + " more"
                    font.family: Theme.textFont; font.pixelSize: 11
                    color: Theme.fgMuted
                }
            }
        }
    }
}
