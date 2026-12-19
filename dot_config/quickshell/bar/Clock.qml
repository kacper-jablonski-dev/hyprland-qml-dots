import QtQuick
import Quickshell
import "../theme.js" as Theme
import "../calendar"
import "../services" as Svc

// "Sat, Dec 19 • 19:05": date in the accent colour, bold time.
// Click: month calendar below the clock.
// Hover: the running or next Google Calendar event (7 days ahead). A dot
// before the date: an event is running or starts within 15 minutes.
Pill {
    id: clockPill
    required property var barWindow
    padding: 15
    clickable: true
    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property var next: Svc.CalendarService.nextEvent
    readonly property bool soon: next !== null && (next.start - clock.date.getTime()) <= 15 * 60000

    Row {
        spacing: 8
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: clockPill.soon
            width: 7; height: 7; radius: 3.5
            color: Theme.accent
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "ddd, MMM d")
            font.family: Theme.textFont; font.pixelSize: 14; font.weight: 600
            color: Theme.accent
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "•"; font.pixelSize: 12; color: Theme.fgMuted
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            font.family: Theme.textFont; font.pixelSize: 15; font.weight: 800
            color: Theme.fgMain
        }
    }

    MouseArea {
        anchors.fill: parent
        onPressed: clockPill.pressed = true
        onReleased: clockPill.pressed = false
        onCanceled: clockPill.pressed = false
        onClicked: {
            if (!calendar.visible) calendar.reset()
            calendar.visible = !calendar.visible
        }
    }

    // Hover card, after a short delay, not while the calendar is open
    property bool hoverShown: false
    Timer { id: hoverDelay; interval: 400; onTriggered: clockPill.hoverShown = true }
    onHoveredChanged: {
        if (hovered) hoverDelay.restart()
        else { hoverDelay.stop(); hoverShown = false }
    }

    PopupWindow {
        anchor.window: clockPill.barWindow
        anchor.item: clockPill
        anchor.rect { x: clockPill.width; y: clockPill.height + 8; width: 1; height: 1 }
        anchor.edges: Edges.Top | Edges.Left
        anchor.gravity: Edges.Bottom | Edges.Left
        visible: clockPill.hoverShown && !calendar.visible
        implicitWidth: 300
        implicitHeight: hoverCol.implicitHeight + 28
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusInner + 4
            color: Qt.alpha(Theme.bgCard, 0.97)
            border.width: 1
            border.color: Theme.border

            Column {
                id: hoverCol
                x: 16; y: 14
                width: parent.width - 32
                spacing: 3
                readonly property var e: clockPill.next

                Text {
                    text: !hoverCol.e ? "NEXT 7 DAYS" : hoverCol.e.start <= clock.date.getTime() ? "NOW" : "NEXT"
                    font.family: Theme.textFont; font.pixelSize: 10; font.weight: 700; font.letterSpacing: 0.6
                    color: Theme.accent
                }
                Text {
                    width: parent.width
                    text: hoverCol.e ? hoverCol.e.title : (Svc.CalendarService.errorMsg ? "Calendar: " + Svc.CalendarService.errorMsg : "Nothing planned")
                    wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                    font.family: Theme.textFont; font.pixelSize: 14; font.weight: 700
                    color: Theme.fgMain
                }
                Text {
                    visible: hoverCol.e !== null
                    text: hoverCol.e ? hoverCol.e.startTime + "–" + hoverCol.e.endTime + "  ·  " + Svc.CalendarService.relative(hoverCol.e) : ""
                    font.family: Theme.textFont; font.pixelSize: 12; font.weight: 600
                    color: Theme.fgMuted
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    text: hoverCol.e?.location ?? ""
                    elide: Text.ElideRight
                    font.family: Theme.textFont; font.pixelSize: 12
                    color: Qt.alpha(Theme.fgMain, 0.62)
                }
                Text {
                    visible: Svc.CalendarService.leftToday > 1
                    topPadding: 4
                    text: "+" + (Svc.CalendarService.leftToday - 1) + " more today"
                    font.family: Theme.textFont; font.pixelSize: 11; font.weight: 600
                    color: Theme.accent
                }
            }
        }
    }

    CalendarPopup {
        id: calendar
        anchorItem: clockPill
        barWindow: clockPill.barWindow
        visible: false
    }

}
