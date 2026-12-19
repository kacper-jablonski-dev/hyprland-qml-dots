import QtQuick
import Quickshell
import Quickshell.Widgets
import "../theme.js" as Theme
import "../services" as Svc

// Now playing, in the bar's centre: round cover, audio bars (cava),
// "title • artist" and previous / play-pause / next. Click the text to bring the player forward.
Pill {
    id: pill
    property real maxWidth: 500
    readonly property var p: Svc.Media.active
    padding: 6

    Row {
        spacing: 10

        // Cover (or a note glyph)
        Item {
            width: 24; height: 24
            anchors.verticalCenter: parent.verticalCenter
            ClippingRectangle {
                anchors.fill: parent
                radius: 12
                color: Theme.bgItem
                visible: (pill.p?.trackArtUrl ?? "") !== ""
                Image {
                    anchors.fill: parent
                    source: pill.p?.trackArtUrl ?? ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(48, 48)
                    asynchronous: true
                }
            }
            Text {
                anchors.centerIn: parent
                visible: (pill.p?.trackArtUrl ?? "") === ""
                text: "\u{F075A}"
                font.family: Theme.iconFont; font.pixelSize: 16
                color: Theme.accent
            }
        }

        // Audio bars, growing from the middle
        Row {
            anchors.verticalCenter: parent.verticalCenter
            height: 18
            spacing: 2
            Repeater {
                model: Svc.Visualizer.count
                Rectangle {
                    required property int index
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3; radius: 1.5
                    height: 3 + 15 * (Svc.Visualizer.bars[index] ?? 0) / Svc.Visualizer.max
                    color: Theme.accent
                    opacity: 0.85
                    Behavior on height { NumberAnimation { duration: 60 } }
                }
            }
        }

        Text {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, pill.maxWidth - 24 - 48 - 3 * 26 - 60)
            elide: Text.ElideRight
            textFormat: Text.StyledText
            text: {
                const t = pill.p?.trackTitle ?? ""
                const a = pill.p?.trackArtist ?? ""
                const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;")
                return "<b>" + esc(t) + "</b>" + (a ? "<font color='" + Theme.fgMuted + "'>  •  " + esc(a) + "</font>" : "")
            }
            font.family: Theme.textFont; font.pixelSize: 13
            color: Theme.fgMain
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (pill.p?.canRaise) pill.p.raise()
            }
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Repeater {
                model: [
                    { glyph: "\u{F04AE}", act: "previous", ok: pill.p?.canGoPrevious ?? false },
                    { glyph: pill.p?.isPlaying ? "\u{F03E4}" : "\u{F040A}", act: "toggle", ok: pill.p?.canTogglePlaying ?? false },
                    { glyph: "\u{F04AD}", act: "next", ok: pill.p?.canGoNext ?? false }
                ]
                Rectangle {
                    required property var modelData
                    width: 26; height: 26; radius: 13
                    opacity: modelData.ok ? 1 : 0.35
                    color: btn.containsMouse && modelData.ok ? Qt.alpha(Theme.accent, 0.2) : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: modelData.glyph
                        font.family: Theme.iconFont; font.pixelSize: 16
                        color: modelData.act === "toggle" ? Theme.accent : Theme.fgMain
                    }
                    MouseArea {
                        id: btn
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (!modelData.ok || !pill.p) return
                            if (modelData.act === "previous") pill.p.previous()
                            else if (modelData.act === "next") pill.p.next()
                            else pill.p.togglePlaying()
                        }
                    }
                }
            }
        }
    }
}
