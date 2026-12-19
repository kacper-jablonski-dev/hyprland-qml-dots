import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Networking
import "../theme.js" as Theme

// Network + volume in one pill.
// Volume: scroll ±5 %, click mute, right click pwvucontrol.
Pill {
    id: root
    clickable: true

    // Network
    readonly property var devices: Networking.devices.values.filter(d => d.nmManaged && d.connected)
    readonly property bool wired: devices.some(d => d.type === DeviceType.Wired)
    readonly property bool wifi:  devices.some(d => d.type === DeviceType.Wifi)
    readonly property bool limited: Networking.connectivity === NetworkConnectivity.Limited
                                 || Networking.connectivity === NetworkConnectivity.Portal
    // Volume
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property int percent: audio ? Math.round(audio.volume * 100) : 0
    readonly property bool muted: audio ? audio.muted : true

    PwObjectTracker { objects: [root.sink] }

    Row {
        spacing: 12
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.wired ? "\u{F0200}" : root.wifi ? "\u{F05A9}" : "\u{F092E}"
            color: (root.wired || root.wifi) ? (root.limited ? Theme.accentRed : Theme.accent) : Theme.fgMuted
            font.family: Theme.iconFont
            font.pixelSize: 16
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.muted ? "\u{F0581}" : (root.percent < 34 ? "\u{F057F}" : root.percent < 67 ? "\u{F0580}" : "\u{F057E}")
                color: root.muted ? Theme.fgMuted : Theme.accent
                font.family: Theme.iconFont
                font.pixelSize: 16
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.percent + "%"
                color: root.muted ? Theme.fgMuted : Theme.fgMain
                font.family: Theme.textFont
                font.pixelSize: 14
                font.weight: 600
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: root.pressed = true
        onReleased: root.pressed = false
        onCanceled: root.pressed = false
        onClicked: event => {
            if (event.button === Qt.RightButton) Quickshell.execDetached(["uwsm", "app", "--", "pwvucontrol"]);
            else if (root.audio) root.audio.muted = !root.audio.muted;
        }
        onWheel: wheel => {
            if (!root.audio) return;
            const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
            root.audio.volume = Math.max(0, Math.min(1.0, root.audio.volume + step));
        }
    }
}
