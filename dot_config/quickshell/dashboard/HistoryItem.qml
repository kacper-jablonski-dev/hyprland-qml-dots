import QtQuick
import Quickshell.Widgets
import "../theme.js" as Theme
import "../services" as Svc

// One entry of the notification history: icon, app · age, summary, body.
// The × (shown on hover) removes it.
Rectangle {
    id: item
    required property var modelData
    required property real now
    readonly property var h: modelData

    width: ListView.view ? ListView.view.width : 340
    height: Math.max(56, text.implicitHeight + 20)
    radius: Theme.radiusInner
    color: hover.hovered ? Theme.bgItemHover : Theme.bgItem
    border.width: h.critical ? 1 : 0
    border.color: Qt.alpha(Theme.accentRed, 0.55)
    HoverHandler { id: hover }

    function age(t) {
        const min = Math.floor((item.now - t) / 60000)
        if (min < 1) return "now"
        if (min < 60) return min + " min"
        const d = new Date(t)
        if (d.toDateString() === new Date(item.now).toDateString()) return Qt.formatTime(d, "HH:mm")
        return Qt.formatDateTime(d, "d MMM, HH:mm")
    }

    ClippingRectangle {
        id: tile
        x: 10; y: 10
        width: 36; height: 36; radius: 18
        color: Qt.alpha(h.critical ? Theme.accentRed : Theme.accent, 0.15)
        IconImage {
            anchors.fill: parent
            visible: item.h.icon !== ""
            source: item.h.icon
        }
        Text {
            anchors.centerIn: parent
            visible: item.h.icon === ""
            text: "\u{F009A}"
            font.family: Theme.iconFont
            font.pixelSize: 16
            color: Theme.accent
        }
    }

    Column {
        id: text
        anchors { left: tile.right; right: parent.right; leftMargin: 10; rightMargin: 34; top: parent.top; topMargin: 10 }
        spacing: 2
        Text {
            width: parent.width
            text: (item.h.appName || "Notification").toUpperCase() + "  ·  " + item.age(item.h.time)
            elide: Text.ElideRight
            font.family: Theme.textFont; font.pixelSize: 10; font.weight: 700; font.letterSpacing: 0.5
            color: item.h.critical ? Theme.accentRed : Theme.accent
        }
        Text {
            width: parent.width
            visible: text !== ""
            text: item.h.summary
            wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
            textFormat: Text.PlainText
            font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
            color: Theme.fgMain
        }
        Text {
            width: parent.width
            visible: text !== ""
            text: item.h.body
            wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
            textFormat: Text.StyledText
            font.family: Theme.textFont; font.pixelSize: 12
            color: Qt.alpha(Theme.fgMain, 0.62)
            linkColor: Theme.accent
            onLinkActivated: link => Qt.openUrlExternally(link)
        }
    }

    Rectangle {
        anchors { top: parent.top; right: parent.right; topMargin: 8; rightMargin: 8 }
        width: 22; height: 22; radius: 11
        visible: hover.hovered
        color: close.containsMouse ? Theme.subtleFillHover : "transparent"
        Text {
            anchors.centerIn: parent
            text: "\u{F0156}"
            font.family: Theme.iconFont; font.pixelSize: 11
            color: Theme.fgMuted
        }
        MouseArea {
            id: close
            anchors.fill: parent
            hoverEnabled: true
            onClicked: Svc.Notifications.remove(item.h.id)
        }
    }
}
