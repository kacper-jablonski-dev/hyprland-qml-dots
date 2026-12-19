import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../theme.js" as Theme
import "../utils"

// One notification, in the bar's style: round icon tile, app name in accent
// caps, bold summary, dimmed body, action chips, a timeout line at the bottom.
// Click: default action (if any) and dismiss. Hover pauses the timeout.
Item {
    id: root
    required property var modelData
    readonly property var n: modelData
    readonly property bool critical: n.urgency === NotificationUrgency.Critical
    readonly property color tint: critical ? Theme.accentRed : Theme.accent
    // App timeout, else 6 s; critical ones stay until dismissed
    readonly property int timeout: critical ? 0 : (n.expireTimeout > 0 ? n.expireTimeout : 6000)
    property real progress: 1.0
    readonly property var defaultAction: n.actions.find(a => a.identifier === "default") ?? null
    readonly property var otherActions: n.actions.filter(a => a.identifier !== "default")

    width: parent ? parent.width : 340
    height: card.height

    // Slide in from the right
    property real slide: 1
    Component.onCompleted: slide = 0
    Behavior on slide { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    NumberAnimation on progress {
        id: countdown
        running: root.timeout > 0
        from: 1; to: 0
        duration: root.timeout
        onFinished: root.n.expire()
    }

    HoverHandler {
        id: hover
        // Hover pauses the timeout (only touch a running animation)
        onHoveredChanged: {
            if (!countdown.running) return
            if (hovered) countdown.pause(); else countdown.resume()
        }
    }

    // Run an action (or none), then dismiss. A non-resident notification is
    // closed by the action itself and this card is gone by then, so the
    // notification object is held in a local first.
    function run(action) {
        const n = root.n
        if (action) action.invoke()
        if (n && n.tracked) n.dismiss()
    }

    Rectangle {
        id: card
        x: root.slide * (root.width + 20)
        opacity: 1 - root.slide
        width: root.width
        height: body.height + 28
        radius: 26
        color: Colors.bg
        border.width: 1
        border.color: root.critical ? Qt.alpha(Theme.accentRed, 0.55) : Theme.border

        MouseArea {
            anchors.fill: parent
            onClicked: root.run(root.defaultAction)
        }

        // Icon tile: the notification's image, else the app icon, else a bell
        Rectangle {
            id: tile
            x: 14; y: 14
            width: 50; height: 50; radius: 25
            readonly property string picture: root.n.image
                || (root.n.appIcon.startsWith("/") ? "file://" + root.n.appIcon
                    : root.n.appIcon.startsWith("file:") ? root.n.appIcon
                    : (root.n.appIcon ? Quickshell.iconPath(root.n.appIcon, true) : ""))
            color: picture ? "transparent" : Qt.alpha(root.tint, 0.15)

            ClippingRectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "transparent"
                visible: tile.picture !== ""
                IconImage {
                    anchors.fill: parent
                    source: tile.picture
                }
            }
            Text {
                anchors.centerIn: parent
                visible: tile.picture === ""
                text: "\u{F009A}"
                font.family: Theme.iconFont
                font.pixelSize: 22
                color: root.tint
            }
        }

        Column {
            id: body
            x: 78; y: 14
            width: card.width - 78 - 40
            spacing: 3

            Text {
                width: parent.width
                text: (root.n.appName || "Notification").toUpperCase()
                elide: Text.ElideRight
                font.family: Theme.textFont
                font.pixelSize: 10
                font.weight: 700
                font.letterSpacing: 0.6
                color: root.tint
            }
            Text {
                width: parent.width
                visible: text !== ""
                text: root.n.summary
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                textFormat: Text.PlainText
                font.family: Theme.textFont
                font.pixelSize: 13
                font.weight: 700
                color: Theme.fgMain
            }
            Text {
                width: parent.width
                visible: text !== ""
                text: root.n.body
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                textFormat: Text.StyledText
                font.family: Theme.textFont
                font.pixelSize: 12
                color: Qt.alpha(Theme.fgMain, 0.62)
                linkColor: Theme.accent
                onLinkActivated: link => Qt.openUrlExternally(link)
            }
            // Action chips
            Flow {
                width: parent.width
                visible: root.otherActions.length > 0
                spacing: 6
                topPadding: 6
                Repeater {
                    model: root.otherActions
                    Rectangle {
                        required property var modelData
                        height: 26
                        width: Math.min(label.implicitWidth + 24, body.width)
                        radius: height / 2
                        color: chip.containsMouse ? Qt.alpha(Theme.accent, 0.28) : Qt.alpha(Theme.accent, 0.14)
                        Text {
                            id: label
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, parent.width - 24)
                            text: modelData.text
                            elide: Text.ElideRight
                            font.family: Theme.textFont
                            font.pixelSize: 12
                            font.weight: 700
                            color: Theme.accent
                        }
                        MouseArea {
                            id: chip
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.run(modelData)
                        }
                    }
                }
            }
        }

        // Close button
        Rectangle {
            anchors { top: parent.top; right: parent.right; topMargin: 12; rightMargin: 12 }
            width: 24; height: 24; radius: 12
            color: close.containsMouse ? Theme.subtleFillHover : "transparent"
            Text {
                anchors.centerIn: parent
                text: "\u{F0156}"
                font.family: Theme.iconFont
                font.pixelSize: 12
                color: Theme.fgMuted
            }
            MouseArea {
                id: close
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.n.dismiss()
            }
        }

        // Timeout line
        Rectangle {
            visible: root.timeout > 0
            x: card.radius
            anchors { bottom: parent.bottom; bottomMargin: 6 }
            height: 2; radius: 1
            width: (card.width - 2 * card.radius) * root.progress
            color: root.tint
            opacity: 0.7
        }
    }
}
