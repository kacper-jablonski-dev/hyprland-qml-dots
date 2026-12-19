import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import ".."

// Scroll: volume ±5 %, click: mute, right click: open pwvucontrol
MouseArea {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property int percent: audio ? Math.round(audio.volume * 100) : 0
    readonly property bool muted: audio ? audio.muted : true

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    // Pipewire only fills in volume/mute for nodes that something tracks
    PwObjectTracker { objects: [root.sink] }

    Row {
        id: row
        spacing: 5
        Text {
            text: root.muted ? "\u{F0581}" : (root.percent < 34 ? "\u{F057F}" : root.percent < 67 ? "\u{F0580}" : "\u{F057E}")
            font.family: Theme.iconFont
            font.pixelSize: Theme.iconSize + 2
            color: root.muted ? Theme.dim : Theme.text
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: root.percent + "%"
            font.family: Theme.font
            font.pointSize: Theme.fontSize
            color: root.muted ? Theme.dim : Theme.text
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    onClicked: event => {
        if (event.button === Qt.RightButton) Quickshell.execDetached(["uwsm", "app", "--", "pwvucontrol"]);
        else if (audio) audio.muted = !audio.muted;
    }
    onWheel: wheel => {
        if (!audio) return;
        const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
        audio.volume = Math.max(0, Math.min(1.0, audio.volume + step));
    }
}
