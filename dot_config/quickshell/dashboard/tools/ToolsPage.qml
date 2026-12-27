import QtQuick
import Quickshell
import "../../theme.js" as Theme
import "../../services" as Svc
import "../system"

// Dashboard → Tools (the idea is from quickshell-dots by Juliuszjk, AGPL-3.0).
// Left: capture buttons (the frozen area picker, ~/.local/bin/capture) and the
// newest screenshots / recordings. Right: output, microphone, volume per app.
Row {
    id: page
    spacing: 14
    readonly property int bodyH: 430

    property string shown: "shots"     // "shots" | "recordings"
    readonly property string home: Quickshell.env("HOME")
    readonly property string folder: home + (shown === "shots" ? "/Pictures/Screenshots" : "/Videos/Recordings")

    // Runs once the dashboard has left the screen, so it isn't in the picture
    function capture(cmd) {
        Svc.Dashboard.run(["bash", "-c", 'sleep 0.3; exec "$@"', "tools", home + "/.local/bin/" + cmd[0]].concat(cmd.slice(1)))
    }

    component Chip: Rectangle {
        id: chip
        property string icon
        property string text
        property bool on: false
        signal clicked()
        readonly property color fg: on ? Theme.fgOnAccent : Theme.fgMain
        implicitWidth: chipRow.implicitWidth + 16
        height: 26
        radius: Theme.radiusInner
        color: on ? Theme.accent : (chipMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem)
        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: 6
            Text { visible: chip.icon !== ""; anchors.verticalCenter: parent.verticalCenter; text: chip.icon; font.family: Theme.iconFont; font.pixelSize: 13; color: chip.fg }
            Text { anchors.verticalCenter: parent.verticalCenter; text: chip.text; font.family: Theme.textFont; font.pixelSize: 11; font.weight: 600; color: chip.fg }
        }
        MouseArea { id: chipMouse; anchors.fill: parent; hoverEnabled: true; onClicked: chip.clicked() }
    }

    Column {
        id: left
        width: page.width - sound.width - page.spacing
        spacing: 10

        Row {
            id: buttons
            width: parent.width
            spacing: 6
            Repeater {
                id: captureButtons
                model: [
                    { icon: "\u{F0E51}", text: "Area",      cmd: ["capture", "shot"] },
                    { icon: "\u{F03EB}", text: "Annotate",  cmd: ["capture", "edit"] },
                    { icon: "\u{F113A}", text: "Text",      cmd: ["capture", "text"] },
                    { icon: "\u{F05CA}", text: "Translate", cmd: ["capture", "translate"] },
                    { icon: "\u{F044B}", text: "Record",    cmd: ["capture", "record"] },
                    { icon: "\u{F020A}", text: "Colour",    cmd: ["colorpick"] }
                ]
                Chip {
                    required property var modelData
                    readonly property bool stops: modelData.text === "Record" && Svc.Recorder.active
                    width: (buttons.width - 5 * buttons.spacing) / 6
                    height: 30
                    icon: stops ? "\u{F04DB}" : modelData.icon
                    text: stops ? "Stop" : modelData.text
                    on: stops
                    onClicked: page.capture(modelData.cmd)
                }
            }
        }

        Item {
            id: listHeader
            width: parent.width
            height: 26
            Row {
                spacing: 6
                Chip { text: "Screenshots"; on: page.shown === "shots";      onClicked: page.shown = "shots" }
                Chip { text: "Recordings";  on: page.shown === "recordings"; onClicked: page.shown = "recordings" }
            }
            Chip {
                anchors.right: parent.right
                icon: "\u{F0770}"
                text: "Open folder"
                onClicked: Svc.Dashboard.run(["xdg-open", page.folder])
            }
        }

        Loader {
            width: parent.width
            height: page.bodyH - buttons.height - listHeader.height - 2 * left.spacing
            source: page.shown === "shots" ? "RecentShots.qml" : "RecentRecordings.qml"
        }
    }

    SoundPanel {
        id: sound
        width: 326
        height: page.bodyH
    }
}
