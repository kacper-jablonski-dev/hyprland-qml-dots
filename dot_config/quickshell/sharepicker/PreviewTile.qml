import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../theme.js" as Theme

// One choice in the share picker: a live preview (screen or window), an icon
// and two lines of text. Selected: accent outline. Double-click: share.
Rectangle {
    id: tile
    property var source: null            // ShellScreen or Toplevel; null = no preview
    property string icon: ""             // icon path (IconImage)
    property string glyph: "\u{F0379}"   // fallback glyph (monitor)
    property string title
    property string subtitle
    property bool selected: false
    signal picked()
    signal confirmed()

    width: 260; height: 214
    radius: Theme.radiusInner + 4
    color: selected ? Qt.alpha(Theme.accent, 0.16) : (mouse.containsMouse ? Theme.bgItemHover : Theme.bgItem)
    border.width: 2
    border.color: selected ? Theme.accent : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }
    scale: mouse.pressed ? 0.98 : 1
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    ClippingRectangle {
        id: frame
        x: 10; y: 10
        width: parent.width - 20; height: 146
        radius: Theme.radiusInner
        color: Qt.alpha(Theme.bgCard, 0.9)

        ScreencopyView {
            id: view
            anchors.centerIn: parent
            // Keep the aspect ratio inside the frame
            readonly property real ratio: sourceSize.width > 0 ? sourceSize.width / sourceSize.height : 16 / 10
            width: Math.min(frame.width, frame.height * ratio)
            height: width / ratio
            captureSource: tile.source
            live: tile.source !== null && tile.visible
            paintCursor: false
            constraintSize: Qt.size(frame.width * 2, frame.height * 2)
        }
        // No picture (yet): big glyph
        Text {
            anchors.centerIn: parent
            visible: !view.hasContent
            text: tile.glyph
            font.family: Theme.iconFont; font.pixelSize: 44
            color: Qt.alpha(Theme.fgMuted, 0.6)
        }
    }

    Row {
        x: 14; y: frame.y + frame.height + 12
        width: parent.width - 28
        spacing: 10
        Item {
            width: 28; height: 28
            anchors.verticalCenter: parent.verticalCenter
            IconImage {
                anchors.fill: parent
                visible: tile.icon !== ""
                source: tile.icon
                asynchronous: true
            }
            Text {
                anchors.centerIn: parent
                visible: tile.icon === ""
                text: tile.glyph
                font.family: Theme.iconFont; font.pixelSize: 20
                color: tile.selected ? Theme.accent : Theme.fgMuted
            }
        }
        Column {
            width: parent.width - 38
            anchors.verticalCenter: parent.verticalCenter
            Text {
                width: parent.width
                text: tile.title
                elide: Text.ElideRight
                font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                color: Theme.fgMain
            }
            Text {
                width: parent.width
                visible: text !== ""
                text: tile.subtitle
                elide: Text.ElideRight
                font.family: Theme.textFont; font.pixelSize: 11
                color: Theme.fgMuted
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: tile.picked()
        onDoubleClicked: { tile.picked(); tile.confirmed() }
    }
}
