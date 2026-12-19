import QtQuick
import Quickshell.Networking
import ".."

// Icon only: wired, Wi-Fi or offline. Menus come later.
Text {
    readonly property var devices: Networking.devices.values.filter(d => d.nmManaged && d.connected)
    readonly property bool wired: devices.some(d => d.type === DeviceType.Wired)
    readonly property bool wifi:  devices.some(d => d.type === DeviceType.Wifi)
    readonly property bool limited: Networking.connectivity === NetworkConnectivity.Limited
                                 || Networking.connectivity === NetworkConnectivity.Portal

    text: wired ? "\u{F0200}" : wifi ? "\u{F05A9}" : "\u{F092E}"
    color: (wired || wifi) ? (limited ? Theme.urgent : Theme.text) : Theme.dim
    font.family: Theme.iconFont
    font.pixelSize: Theme.iconSize + 2
}
