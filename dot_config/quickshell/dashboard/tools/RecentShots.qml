// Based on RecentShots.qml from quickshell-dots by Juliuszjk
// (github.com/Juliuszjk/quickshell-dots), AGPL-3.0. Changed: a click copies, flat look.
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import "../../theme.js" as Theme
import "../../services" as Svc

// Newest screenshots first. Click = copy; on hover: annotate, open, delete (to the trash).
GridView {
    id: root
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    cellWidth: Math.floor(width / 4)
    cellHeight: Math.round(cellWidth * 0.625)

    model: FolderListModel {
        folder: "file://" + Quickshell.env("HOME") + "/Pictures/Screenshots"
        nameFilters: ["*.png", "*.jpg"]
        showDirs: false
        sortField: FolderListModel.Time
    }

    Text {
        anchors.centerIn: parent
        visible: root.count === 0
        text: "No screenshots yet"
        font.family: Theme.textFont; font.pixelSize: 12
        color: Theme.fgMuted
    }

    delegate: Item {
        id: cell
        required property string filePath
        required property date fileModified
        width: root.cellWidth
        height: root.cellHeight

        function copy() {
            const type = /\.jpg$/i.test(filePath) ? "image/jpeg" : "image/png"
            Quickshell.execDetached(["bash", "-c", 'wl-copy --type "$1" < "$2"', "copy", type, filePath])
            Svc.Toasts.show("\u{F018F}", "Screenshot", "copied", true)
        }

        Rectangle {
            anchors { fill: parent; rightMargin: 6; bottomMargin: 6 }
            color: Theme.bgItem
            Image {
                anchors { fill: parent; margins: 1 }
                source: "file://" + cell.filePath.split("/").map(encodeURIComponent).join("/")
                sourceSize.width: 320
                fillMode: Image.PreserveAspectCrop
                clip: true
                asynchronous: true
            }
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border { width: 1; color: hover.hovered ? Theme.accent : Theme.outline }
            }
            HoverHandler { id: hover }
            MouseArea { anchors.fill: parent; onClicked: cell.copy() }

            Rectangle {          // when it was taken
                visible: hover.hovered
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
                height: 18
                color: Qt.alpha(Theme.bgCard, 0.9)
                Text {
                    anchors.centerIn: parent
                    text: Qt.formatDateTime(cell.fileModified, "d MMM HH:mm")
                    font.family: Theme.textFont; font.pixelSize: 11
                    color: Theme.fgMain
                }
            }
            Row {
                visible: hover.hovered
                anchors { right: parent.right; top: parent.top; margins: 4 }
                spacing: 3
                ItemButton { icon: "\u{F03EB}"; onClicked: Svc.Dashboard.run(["satty", "--filename", cell.filePath, "--output-filename", cell.filePath, "--copy-command", "wl-copy"]) }
                ItemButton { icon: "\u{F03CC}"; onClicked: Svc.Dashboard.run(["xdg-open", cell.filePath]) }
                ItemButton { icon: "\u{F01B4}"; danger: true; onClicked: Quickshell.execDetached(["gio", "trash", cell.filePath]) }
            }
        }
    }
}
