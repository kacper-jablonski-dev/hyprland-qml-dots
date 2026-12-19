// Copied from quickshell-dots by Juliuszjk (github.com/Juliuszjk/quickshell-dots), AGPL-3.0.
// Adapted: one bar per drive (System, Games…) instead of a single root gauge.
import QtQuick
import QtQuick.Layouts
import "../../services" as Svc
import "../../theme.js" as Theme

// StorageCard — every mounted drive with a usage bar and used / total
// (SystemStats.disks, df every 30 s). Over 90 % the bar turns red.
Tile {
    id: root

    implicitHeight: layout.implicitHeight + Theme.padCard * 2 + 8

    ColumnLayout {
        id: layout
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Theme.padCard + 4 }
        spacing: 14

        RowLayout {
            spacing: 8
            Text { text: "\u{F02CA}"; font.family: Theme.iconFont; font.pixelSize: 18; color: Theme.accent }
            Text { text: "Storage"; font.family: Theme.textFont; font.pixelSize: 15; font.weight: 600; color: Theme.fgMain }
        }

        Text {
            visible: Svc.SystemStats.disks.length === 0
            text: "…"
            font.family: Theme.textFont; font.pixelSize: 13; color: Theme.fgMuted
        }

        Repeater {
            model: Svc.SystemStats.disks
            delegate: ColumnLayout {
                required property var modelData
                readonly property real perc: modelData.total > 0 ? modelData.used / modelData.total : 0
                readonly property color barColour: perc > 0.9 ? Theme.accentRed : Theme.accent
                Layout.fillWidth: true
                spacing: 5

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: modelData.name
                        elide: Text.ElideRight
                        font.family: Theme.textFont; font.pixelSize: 13; font.weight: 600
                        color: Theme.fgMain
                    }
                    Text {
                        text: Math.round(perc * 100) + "%"
                        font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                        color: barColour
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 8
                    radius: 4
                    color: Qt.alpha(barColour, 0.18)
                    Rectangle {
                        height: parent.height
                        radius: parent.radius
                        width: Math.max(parent.height, parent.width * perc)
                        color: barColour
                    }
                }
                Text {
                    text: Svc.SystemStats.formatBytes(modelData.used) + " / " + Svc.SystemStats.formatBytes(modelData.total)
                    font.family: Theme.textFont; font.pixelSize: 11
                    color: Theme.fgMuted
                }
            }
        }
    }
}
