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
    height: isImage ? 72 : 50
    radius: Theme.radiusInner - 4
    color: selected ? Theme.hoverSpotlight : "transparent"

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 14 }
        spacing: 14

        Item {
            Layout.preferredWidth: row.isImage ? 88 : 28
            Layout.preferredHeight: row.isImage ? 56 : 28

            Image {
                id: img
                anchors.fill: parent
                asynchronous: true
                sourceSize: row.isImage ? Qt.size(176, 112) : Qt.size(56, 56)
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
                font.pixelSize: row.kind === "emoji" ? 24 : 22
                color: row.selected ? Theme.accent : Theme.fgMuted
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: row.name
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                font.family: Theme.textFont
                font.pixelSize: row.kind === "calc" ? 20 : 15
                font.weight: row.selected ? Font.DemiBold : Font.Normal
                color: row.selected ? Theme.accent : Theme.fgMain
            }
            Text {
                Layout.fillWidth: true
                visible: row.sub !== ""
                text: row.sub
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 1
                font.family: Theme.textFont
                font.pixelSize: 12
                color: Theme.fgMuted
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: row.hovered()
        onClicked: row.clicked()
    }
}
