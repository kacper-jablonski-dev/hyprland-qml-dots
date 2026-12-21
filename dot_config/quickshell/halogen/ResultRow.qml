import QtQuick
import QtQuick.Layouts
import Quickshell
import "../theme.js" as Theme
import "../utils"

// One Halogen result: icon (theme icon, image thumbnail or glyph), name, subtitle.
Rectangle {
    id: row

    required property int index
    required property string kind
    required property string name
    required property string sub
    required property string icon
    required property string glyph

    property bool selected: false
    signal hovered()
    signal clicked()

    readonly property bool isImage: kind === "clip_image"

    width: ListView.view.width
    height: isImage ? 52 : (kind === "calc" ? 34 : 28)
    radius: Theme.radiusInner
    color: selected ? Theme.accent : "transparent"
    readonly property color fg:    selected ? Theme.fgOnAccent : Theme.fgMain
    readonly property color fgDim: selected ? Qt.alpha(Theme.fgOnAccent, 0.65) : Theme.fgMuted

    // One line (utilitarian restyle): icon, name, then the subtitle dimmed
    RowLayout {
        anchors { fill: parent; leftMargin: 8; rightMargin: 10 }
        spacing: 8

        Item {
            Layout.preferredWidth: row.isImage ? 64 : 18
            Layout.preferredHeight: row.isImage ? 40 : 18

            Image {
                id: img
                anchors.fill: parent
                asynchronous: true
                sourceSize: row.isImage ? Qt.size(128, 80) : Qt.size(36, 36)
                fillMode: row.isImage ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                visible: status === Image.Ready
                // iconPath(name, true) gives "" for unknown names instead of the
                // magenta placeholder, so the glyph below shows
                source: row.icon === "" ? ""
                      : row.icon.startsWith("/") ? "file://" + row.icon
                      : Quickshell.iconPath(row.icon, true)
            }

            Text {
                anchors.centerIn: parent
                visible: img.status !== Image.Ready
                text: row.glyph
                font.family: row.kind === "window" ? Icons.fontFor(row.glyph)
                           : row.kind === "emoji" ? Theme.textFont : Theme.iconFont
                font.pixelSize: row.kind === "emoji" ? 16 : 14
                color: row.fgDim
            }
        }

        Text {
            id: nameText
            Layout.maximumWidth: row.sub === "" ? -1 : row.width * 0.6
            Layout.fillWidth: row.sub === ""
            text: row.name
            textFormat: Text.PlainText
            elide: Text.ElideRight
            maximumLineCount: 1
            font.family: Theme.textFont
            font.pixelSize: row.kind === "calc" ? 16 : 13
            font.weight: row.selected ? Font.DemiBold : Font.Normal
            color: row.fg
        }
        Text {
            Layout.fillWidth: true
            visible: row.sub !== ""
            text: row.sub
            textFormat: Text.PlainText
            elide: Text.ElideRight
            maximumLineCount: 1
            font.family: Theme.textFont
            font.pixelSize: 11
            color: row.fgDim
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: row.hovered()
        onClicked: row.clicked()
    }
}
