import QtQuick
import "../theme.js" as Theme
import "../services" as Svc

// One day of the notification history: a header (day, count, ▾/▸, ×) and its
// notifications. A click on the header folds or unfolds the day; × clears the
// day. Today and Yesterday start unfolded, older days folded.
Column {
    id: day
    required property var modelData       // { day: "yyyy-MM-dd", items: [...] }
    required property real now
    required property var foldState       // day key → true (folded) / false (open), set by the user
    signal toggled(string key, bool folded)

    readonly property string label: Svc.Notifications.dayLabel(modelData.day, now)
    readonly property bool folded: modelData.day in foldState
                                   ? foldState[modelData.day]
                                   : !(label === "Today" || label === "Yesterday")

    width: parent ? parent.width : 340
    spacing: 6

    Rectangle {
        width: parent.width
        height: 26
        radius: Theme.radiusInner
        color: headMouse.containsMouse ? Theme.bgItemHover : "transparent"

        MouseArea {
            id: headMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: day.toggled(day.modelData.day, !day.folded)
        }
        Row {
            anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
            spacing: 6
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: day.folded ? "\u{F0142}" : "\u{F0140}"      // chevron right / down
                font.family: Theme.iconFont; font.pixelSize: 14
                color: Theme.fgMuted
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: day.label
                font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
                color: Theme.fgMain
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: day.modelData.items.length
                font.family: Theme.textFont; font.pixelSize: 12
                color: Theme.fgMuted
            }
        }
        // Clear this day
        Rectangle {
            anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
            width: 22; height: 22; radius: Theme.radiusInner
            color: clearMouse.containsMouse ? Qt.alpha(Theme.accentRed, 0.2) : "transparent"
            Text {
                anchors.centerIn: parent
                text: "\u{F0156}"
                font.family: Theme.iconFont; font.pixelSize: 13
                color: clearMouse.containsMouse ? Theme.accentRed : Theme.fgMuted
            }
            MouseArea {
                id: clearMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Svc.Notifications.clearDay(day.modelData.day)
            }
        }
    }

    Repeater {
        model: day.folded ? [] : day.modelData.items
        delegate: HistoryItem { now: day.now; width: day.width }
    }
}
