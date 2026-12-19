import QtQuick
import Quickshell
import "../theme.js" as Theme

// Month calendar that drops down from the clock. Monday first, today in the
// accent colour. Arrows or the mouse wheel change the month, the title jumps
// back to today. Clicking outside closes it (grabFocus).
PopupWindow {
    id: popup
    required property Item anchorItem

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 8
    grabFocus: true
    implicitWidth: 320
    implicitHeight: card.implicitHeight
    color: "transparent"

    // Shown month (first day) and today
    property date today: new Date()
    property int year: today.getFullYear()
    property int month: today.getMonth()          // 0-11

    function reset() {
        today = new Date()
        year = today.getFullYear()
        month = today.getMonth()
    }
    function shift(delta) {
        const d = new Date(year, month + delta, 1)
        year = d.getFullYear()
        month = d.getMonth()
    }

    // 42 cells (6 weeks) starting on the Monday on or before the 1st
    readonly property var cells: {
        const first = new Date(year, month, 1)
        const offset = (first.getDay() + 6) % 7      // Monday = 0
        const out = []
        for (let i = 0; i < 42; i++) {
            const d = new Date(year, month, 1 - offset + i)
            out.push({
                day: d.getDate(),
                inMonth: d.getMonth() === month,
                isToday: d.toDateString() === today.toDateString(),
                weekend: d.getDay() === 0 || d.getDay() === 6
            })
        }
        return out
    }

    Rectangle {
        id: card
        width: parent.width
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

            // Month header: title (click = today) and arrows
            Item {
                width: parent.width
                height: 32
                Text {
                    anchors.verticalCenter: parent.verticalCenter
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
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 4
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
                        required property var modelData
                        width: content.width / 7
                        height: 36
                        Rectangle {
                            anchors.centerIn: parent
                            width: 32; height: 32; radius: 16
                            color: modelData.isToday ? Theme.accent : (dayMouse.containsMouse ? Theme.bgItem : "transparent")
                        }
                        Text {
                            anchors.centerIn: parent
                            text: modelData.day
                            font.family: Theme.textFont
                            font.pixelSize: 13
                            font.weight: modelData.isToday ? 800 : 500
                            color: modelData.isToday ? Theme.fgOnAccent
                                 : modelData.weekend ? Theme.accentBlue : Theme.fgMain
                            opacity: modelData.inMonth ? 1 : 0.35
                        }
                        MouseArea { id: dayMouse; anchors.fill: parent; hoverEnabled: true }
                    }
                }
            }
        }
    }
}
