import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import "../../theme.js" as Theme
import "../../services" as Svc

// Dashboard → Media: on the left the player picker (when more than one), the
// cover inside a ring of cava bars, title / artist, a seek bar and controls; on
// the right synced lyrics from LRCLIB (click a line to jump there). Lyrics list, lyrics lookup and the
// cover image from quickshell-dots by Juliuszjk (AGPL-3.0).
RowLayout {
    id: page
    spacing: 20

    readonly property var player: Svc.Dashboard.player
    readonly property var players: Svc.Media.players

    // MPRIS doesn't push the position: ask for it while playing
    Timer {
        interval: 250
        repeat: true
        running: page.player?.isPlaying ?? false
        onTriggered: page.player.positionChanged()
    }

    // Look the lyrics up whenever the track changes
    function lookUp() {
        const p = page.player
        if (p && p.trackTitle) Svc.Lyrics.setTrack(p.trackArtist, p.trackTitle, p.trackAlbum, p.lengthSupported ? p.length : 0)
        else Svc.Lyrics.clearTrack()
    }
    Component.onCompleted: lookUp()
    Connections {
        target: page.player
        ignoreUnknownSignals: true
        function onTrackTitleChanged() { page.lookUp() }
        function onTrackArtistChanged() { page.lookUp() }
    }
    onPlayerChanged: lookUp()

    function clock(s) {
        if (!(s >= 0) || !isFinite(s)) return "0:00"
        s = Math.floor(s)
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), sec = s % 60
        return (h > 0 ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(sec).padStart(2, "0")
    }
    function playerName(p) {
        return p.identity || p.desktopEntry || "Player"
    }

    component Ctrl: Rectangle {
        property string glyph: ""
        property bool big: false
        property bool active: false
        property bool usable: true
        signal clicked()
        width: big ? 54 : 40
        height: width
        radius: width / 2
        opacity: usable ? 1 : 0.35
        color: big ? Theme.accent : (active ? Qt.alpha(Theme.accent, 0.18) : (ctrlMouse.containsMouse ? Theme.subtleFillHover : "transparent"))
        Text {
            anchors.centerIn: parent
            text: parent.glyph
            font.family: Theme.iconFont; font.pixelSize: parent.big ? 26 : 19
            color: parent.big ? Theme.fgOnAccent : (parent.active ? Theme.accent : Theme.fgMain)
        }
        MouseArea { id: ctrlMouse; anchors.fill: parent; enabled: parent.usable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }
    ColumnLayout {
        id: left
        Layout.preferredWidth: 400
        Layout.maximumWidth: 400
        Layout.fillWidth: false
        Layout.alignment: Qt.AlignTop
        spacing: 12

        // ── Player picker ──
        Flow {
            visible: page.players.length > 1
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: page.players
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool on: modelData === page.player
                    width: chipText.implicitWidth + 24
                    height: 28
                    radius: 14
                    color: on ? Qt.alpha(Theme.accent, 0.18) : (chipMouse.containsMouse ? Theme.subtleFillHover : Theme.subtleFill)
                    border.width: 1
                    border.color: on ? Qt.alpha(Theme.accent, 0.45) : "transparent"
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: (modelData.isPlaying ? "\u{F040A}  " : "") + page.playerName(modelData)
                        font.family: Theme.textFont; font.pixelSize: 12; font.weight: on ? 700 : 500
                        color: on ? Theme.accent : Theme.fgMain
                    }
                    MouseArea { id: chipMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Svc.Dashboard.chosenPlayer = modelData }
                }
            }
        }

        Text {
            visible: !page.player
            Layout.fillWidth: true
            Layout.topMargin: 30
            Layout.bottomMargin: 30
            horizontalAlignment: Text.AlignHCenter
            text: "Nothing playing"
            font.family: Theme.textFont; font.pixelSize: 15
            color: Theme.fgMuted
        }

        // ── Cover in a ring of audio bars ──
        Item {
            visible: !!page.player
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 220
            Layout.preferredHeight: 220

            // 40 bars round the cover: cava's 10 values mirrored twice
            Repeater {
                model: 40
                delegate: Rectangle {
                    required property int index
                    readonly property int src: { const i = index % 20; return i < 10 ? i : 19 - i }
                    readonly property real level: (Svc.Visualizer.bars[src] ?? 0) / Svc.Visualizer.max
                    width: 4
                    height: 6 + 16 * level
                    radius: 2
                    color: Theme.accent
                    opacity: 0.35 + 0.65 * level
                    x: 110 - width / 2
                    y: 110 - 95 - height
                    transform: Rotation { origin.x: 2; origin.y: 95 + height; angle: index * 9 }
                    Behavior on height { NumberAnimation { duration: 90 } }
                }
            }
            CoverArt {
                anchors.centerIn: parent
                width: 176
                height: 176
                round: true
                source: page.player?.trackArtUrl ?? ""
                // Turns slowly while playing, like a record
                RotationAnimation on rotation {
                    running: page.player?.isPlaying ?? false
                    from: 0; to: 360; duration: 30000; loops: Animation.Infinite
                }
            }
        }

        // ── Title / artist ──
        ColumnLayout {
            visible: !!page.player
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: page.player?.trackTitle ?? ""
                elide: Text.ElideRight
                font.family: Theme.textFont; font.pixelSize: 17; font.weight: 700
                color: Theme.fgMain
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: [page.player?.trackArtist, page.player?.trackAlbum].filter(s => s).join(" · ")
                elide: Text.ElideRight
                font.family: Theme.textFont; font.pixelSize: 12
                color: Theme.fgMuted
            }
        }

        // ── Seek bar ──
        ColumnLayout {
            visible: !!page.player && (page.player?.lengthSupported ?? false) && page.player.length > 0
            Layout.fillWidth: true
            spacing: 4
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 14
                Rectangle {
                    id: track
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: seekMouse.containsMouse || seekMouse.pressed ? 8 : 6
                    radius: height / 2
                    color: Qt.alpha(Theme.accent, 0.18)
                    Rectangle {
                        height: parent.height
                        radius: parent.radius
                        width: Math.max(parent.height, parent.width * Math.min(1, (page.player?.position ?? 0) / Math.max(1, page.player?.length ?? 1)))
                        color: Theme.accent
                    }
                }
                MouseArea {
                    id: seekMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: page.player?.canSeek ?? false
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: m => page.player.position = page.player.length * Math.max(0, Math.min(1, m.x / width))
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: page.clock(page.player?.position ?? 0); font.family: Theme.textFont; font.pixelSize: 11; font.features: { "tnum": 1 }; color: Theme.fgMuted }
                Item { Layout.fillWidth: true }
                Text { text: page.clock(page.player?.length ?? 0); font.family: Theme.textFont; font.pixelSize: 11; font.features: { "tnum": 1 }; color: Theme.fgMuted }
            }
        }

        // ── Controls ──
        Row {
            visible: !!page.player
            Layout.alignment: Qt.AlignHCenter
            spacing: 10
            Ctrl {
                anchors.verticalCenter: parent.verticalCenter
                glyph: "\u{F049D}"
                usable: page.player?.shuffleSupported ?? false
                active: page.player?.shuffle ?? false
                onClicked: page.player.shuffle = !page.player.shuffle
            }
            Ctrl {
                anchors.verticalCenter: parent.verticalCenter
                glyph: "\u{F04AE}"
                usable: page.player?.canGoPrevious ?? false
                onClicked: page.player.previous()
            }
            Ctrl {
                big: true
                glyph: (page.player?.isPlaying ?? false) ? "\u{F03E4}" : "\u{F040A}"
                usable: page.player?.canTogglePlaying ?? false
                onClicked: page.player.togglePlaying()
            }
            Ctrl {
                anchors.verticalCenter: parent.verticalCenter
                glyph: "\u{F04AD}"
                usable: page.player?.canGoNext ?? false
                onClicked: page.player.next()
            }
            Ctrl {
                anchors.verticalCenter: parent.verticalCenter
                readonly property int ls: page.player?.loopState ?? MprisLoopState.None
                glyph: ls === MprisLoopState.Track ? "\u{F0458}" : "\u{F0456}"
                usable: page.player?.loopSupported ?? false
                active: ls !== MprisLoopState.None
                onClicked: page.player.loopState = ls === MprisLoopState.None ? MprisLoopState.Playlist
                                                 : ls === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
            }
        }
    }

    // ── Lyrics ──
    Rectangle {
        visible: !!page.player
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop
        // As tall as the player column
        Layout.preferredHeight: Math.max(left.implicitHeight, 360)
        radius: Theme.radiusOuter
        color: Theme.subtleFill
        LyricList { anchors.fill: parent }
    }
}
