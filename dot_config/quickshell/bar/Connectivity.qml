import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Networking
import Quickshell.Bluetooth
import "../theme.js" as Theme
import "../services" as Svc

// Network + volume in one pill.
// Volume: scroll ±5 %, click mute, right click pwvucontrol.
// With Wi-Fi or a Bluetooth adapter (laptop): a Bluetooth icon joins the network
// icon, and a click on them opens the Wi-Fi / Bluetooth menu (NetworkMenu.qml).
// Without either (desktop) nothing changes and the menu is never loaded.
Pill {
    id: root
    required property var barWindow
    clickable: true

    // Network
    readonly property var devices: Networking.devices.values.filter(d => d.nmManaged && d.connected)
    readonly property bool wired: devices.some(d => d.type === DeviceType.Wired)
    readonly property bool wifi:  devices.some(d => d.type === DeviceType.Wifi)
    readonly property bool limited: Networking.connectivity === NetworkConnectivity.Limited
                                 || Networking.connectivity === NetworkConnectivity.Portal
    // Wi-Fi / Bluetooth hardware
    readonly property var wifiDev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var adapter: Svc.NetMenu.btHardware ? Bluetooth.defaultAdapter : null
    readonly property bool hasMenu: wifiDev !== null || adapter !== null
    readonly property var wifiNet: wifiDev ? (wifiDev.networks.values.find(n => n.connected) ?? null) : null
    readonly property bool btConnected: adapter ? adapter.devices.values.some(d => d.connected) : false
    // Signal bars of the connected Wi-Fi network
    function wifiGlyph(n) {
        if (!n) return "\u{F05A9}"
        const level = n.signalStrength > 0.75 ? 3 : n.signalStrength > 0.5 ? 2 : n.signalStrength > 0.25 ? 1 : 0
        return String.fromCodePoint([0xF091F, 0xF0922, 0xF0925, 0xF0928][level])
    }
    // Volume
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property int percent: audio ? Math.round(audio.volume * 100) : 0
    readonly property bool muted: audio ? audio.muted : true

    PwObjectTracker { objects: [root.sink] }

    Row {
        spacing: 12
        Row {
            id: netPart
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.wired ? "\u{F0200}" : root.wifi ? root.wifiGlyph(root.wifiNet) : "\u{F092E}"
                color: (root.wired || root.wifi) ? (root.limited ? Theme.accentRed : Theme.accent) : Theme.fgMuted
                font.family: Theme.iconFont
                font.pixelSize: 16
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.adapter !== null
                text: !root.adapter?.enabled ? "\u{F00B2}" : root.btConnected ? "\u{F00B1}" : "\u{F00AF}"
                color: root.btConnected ? Theme.accent : Theme.fgMuted
                font.family: Theme.iconFont
                font.pixelSize: 16
            }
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

    // Network / Bluetooth icons: open the menu (on top of the mute click)
    MouseArea {
        visible: root.hasMenu
        x: 0; y: 0
        width: netPart.x + netPart.width + root.padding + 6
        height: parent.height
        onPressed: root.pressed = true
        onReleased: root.pressed = false
        onCanceled: root.pressed = false
        onClicked: Svc.NetMenu.toggle(root.barWindow.screen.name)
    }

    Loader {
        active: Svc.NetMenu.openOn === root.barWindow.screen.name && (root.hasMenu || Svc.NetMenu.preview)
        sourceComponent: NetworkMenu {
            anchorItem: root
            barWindow: root.barWindow
            wifi: root.wifiDev
            adapter: root.adapter
        }
    }
}
