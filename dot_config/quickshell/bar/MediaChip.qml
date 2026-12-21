import QtQuick
import Quickshell
import "../theme.js" as Theme
import "../services" as Svc

// Media on the right of the bar: play/pause, the track title, next. Shown while
// something plays and for a few minutes after a pause (so it can be resumed).
// Click the title: the media dropdown (MediaMenu.qml) under it.
Pill {
    id: pill
    opensPopup: true
    required property var barWindow
    readonly property var p: Svc.Media.current
    padding: 6
    clickable: true

    // Linger after a pause, then hide
    property bool lingering: false
    Timer { id: linger; interval: 5 * 60000; onTriggered: pill.lingering = false }
    Connections {
        target: Svc.Media
        function onPlayingChanged() {
            if (Svc.Media.playing) { linger.stop(); pill.lingering = false }
            else { pill.lingering = true; linger.restart() }
        }
    }
    visible: p !== null && (Svc.Media.playing || lingering)

    property bool open: false
    onVisibleChanged: if (!visible) open = false

    Row {
        spacing: 2

        component Btn: Item {
            property string glyph
            property bool ok: true
            signal clicked()
            width: 18; height: 22
            opacity: ok ? 1 : 0.35
            Text {
                anchors.centerIn: parent
                text: parent.glyph
                font.family: Theme.iconFont; font.pixelSize: 13
                color: btnMouse.containsMouse && parent.ok ? Theme.accent : pill.fg
            }
            MouseArea {
                id: btnMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: if (parent.ok) parent.clicked()
            }
        }

        Btn {
            glyph: (pill.p?.isPlaying ?? false) ? "\u{F03E4}" : "\u{F040A}"
            ok: pill.p?.canTogglePlaying ?? false
            onClicked: pill.p.togglePlaying()
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 170)
            leftPadding: 3; rightPadding: 3
            text: pill.p?.trackTitle ?? ""
            elide: Text.ElideRight
            font.family: Theme.textFont; font.pixelSize: 12
            color: pill.fg
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: pill.open = !pill.open
            }
        }
        Btn {
            glyph: "\u{F04AD}"
            ok: pill.p?.canGoNext ?? false
            onClicked: pill.p.next()
        }
    }

    Loader {
        active: pill.open
        sourceComponent: MediaMenu {
            anchorItem: pill
            barWindow: pill.barWindow
            player: pill.p
            onDismissed: pill.open = false
        }
    }
}
