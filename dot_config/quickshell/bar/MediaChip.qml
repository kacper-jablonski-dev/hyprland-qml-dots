import QtQuick
import Quickshell
import "../theme.js" as Theme
import "../services" as Svc

// Media on the right of the bar: just a note icon, shown while something plays
// and for a few minutes after a pause (so it can be resumed).
// Click: the small player (MediaMenu.qml) under it.
Pill {
    id: pill
    opensPopup: true
    required property var barWindow
    readonly property var p: Svc.Media.current
    padding: 7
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

    // Accent while playing, dim while paused
    Text {
        text: "\u{F075A}"
        font.family: Theme.iconFont; font.pixelSize: 14
        color: Svc.Media.playing ? Theme.accent : pill.fgDim
    }
    // Direct child, so Pill moves it onto the whole chip
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: pill.pressed = true
        onReleased: pill.pressed = false
        onCanceled: pill.pressed = false
        onClicked: pill.open = !pill.open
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
