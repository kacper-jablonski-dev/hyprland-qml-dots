// Based on RecentRecordings.qml from quickshell-dots by Juliuszjk
// (github.com/Juliuszjk/quickshell-dots), AGPL-3.0. Changed: flat look, a click plays.
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import "../../theme.js" as Theme
import "../../services" as Svc

// Newest recordings first. Click = play; copy puts the file itself on the
// clipboard (paste into a chat or file manager); delete goes to the trash.
// Thumbnails are made once, into ~/.cache/quickshell/rec-thumbs.
ListView {
    id: root
    readonly property string thumbs: Quickshell.env("HOME") + "/.cache/quickshell/rec-thumbs/"
    clip: true
    spacing: 4
    boundsBehavior: Flickable.StopAtBounds

    model: FolderListModel {
        folder: "file://" + Quickshell.env("HOME") + "/Videos/Recordings"
        nameFilters: ["*.mp4", "*.mkv"]
        showDirs: false
        sortField: FolderListModel.Time
    }

    Text {
        anchors.centerIn: parent
        visible: root.count === 0
        text: "No recordings yet"
        font.family: Theme.textFont; font.pixelSize: 12
        color: Theme.fgMuted
    }

    delegate: Rectangle {
        id: row
        required property string filePath
        required property string fileName
        required property string fileBaseName
        required property real fileSize
        required property date fileModified
        readonly property string thumb: root.thumbs + fileBaseName + ".png"
        function url(p) { return "file://" + p.split("/").map(encodeURIComponent).join("/") }

        width: root.width
        height: 52
        color: hover.hovered ? Theme.bgItemHover : Theme.subtleFill
        HoverHandler { id: hover }
        MouseArea { anchors.fill: parent; onClicked: Svc.Dashboard.run(["mpv", row.filePath]) }

        Image {
            id: img
            x: 4; y: 4
            width: 78; height: 44
            fillMode: Image.PreserveAspectCrop
            clip: true
            asynchronous: true
        }
        Process {
            running: true
            command: ["bash", "-c", '[[ -s "$2" ]] || { mkdir -p "$(dirname "$2")" && ffmpegthumbnailer -i "$1" -o "$2" -s 160 -t 10%; }',
                      "thumb", row.filePath, row.thumb]
            onExited: code => { if (code === 0) img.source = row.url(row.thumb) }
        }

        Column {
            anchors { left: img.right; leftMargin: 10; right: tools.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            spacing: 2
            Text {
                width: parent.width
                text: Qt.formatDateTime(row.fileModified, "ddd d MMM, HH:mm")
                elide: Text.ElideRight
                font.family: Theme.textFont; font.pixelSize: 12; font.weight: 600
                color: Theme.fgMain
            }
            Text {
                width: parent.width
                text: (row.fileSize / 1048576).toFixed(row.fileSize < 10485760 ? 1 : 0) + " MB  " + row.fileName
                elide: Text.ElideRight
                font.family: Theme.textFont; font.pixelSize: 11
                color: Theme.fgMuted
            }
        }
        Row {
            id: tools
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            spacing: 4
            ItemButton {
                icon: "\u{F018F}"
                onClicked: {
                    Quickshell.execDetached(["wl-copy", "--type", "text/uri-list", row.url(row.filePath)])
                    Svc.Toasts.show("\u{F018F}", "Recording", "file copied", true)
                }
            }
            ItemButton {
                icon: "\u{F01B4}"; danger: true
                onClicked: Quickshell.execDetached(["bash", "-c", 'gio trash "$1" && rm -f "$2"', "trash", row.filePath, row.thumb])
            }
        }
    }
}
