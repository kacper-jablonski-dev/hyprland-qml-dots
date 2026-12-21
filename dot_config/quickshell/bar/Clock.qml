import QtQuick
import Quickshell
import "../theme.js" as Theme
import "../services" as Svc

// "Sun 20 Dec  12:55" in its chip, the time bold.
// Click: the dashboard's Home tab, with the month calendar.
// Hover: the running or next Google Calendar event (7 days ahead). A dot
// before the date: an event is running or starts within 15 minutes.
Pill {
    id: clockPill
    opensPopup: true
    required property var barWindow
    padding: 10
    clickable: true
    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property var next: Svc.CalendarService.nextEvent
    readonly property bool soon: next !== null && (next.start - clock.date.getTime()) <= 15 * 60000

    Row {
        spacing: 6
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: clockPill.soon
            width: 6; height: 6; radius: 3
            color: clockPill.fg
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "ddd d MMM")
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: 500
            color: clockPill.fg
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: 800
            color: clockPill.fg
        }
    }

    MouseArea {
        anchors.fill: parent
        onPressed: clockPill.pressed = true
        onReleased: clockPill.pressed = false
        onCanceled: clockPill.pressed = false
        // Opens the dashboard's Home tab (month calendar) on this monitor
        onClicked: Svc.Dashboard.openTab("home", clockPill.barWindow.screen?.name ?? "")
    }

    // Hover card, after a short delay, not while the dashboard is open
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
        visible: clockPill.hoverShown && Svc.Dashboard.openOn === ""
        implicitWidth: 300
        implicitHeight: hoverCol.implicitHeight + 28
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusOuter
            color: Theme.bgCard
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


}
