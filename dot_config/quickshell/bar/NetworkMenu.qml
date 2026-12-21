import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import "../theme.js" as Theme
import "../utils"
import "../services" as Svc

// Wi-Fi and Bluetooth menu under the network pill (laptop; the bar only offers
// it where the hardware exists). Wi-Fi goes through NetworkManager, the same
// saved connections nmcli sees; Bluetooth through BlueZ.
//   Wi-Fi: switch, networks (connected, saved, then by signal). Click: connect,
//   or disconnect the connected one; a new secured network asks for its
//   password inline. The bin forgets a saved network.
//   Bluetooth: switch, Scan, devices (connected, paired, then the rest). Click:
//   connect / disconnect, or pair a new one (then trusted and connected).
// Esc or a click outside closes it.
PanelWindow {
    id: menu
    required property Item anchorItem
    required property var barWindow
    property var wifi: null          // WifiDevice or null
    property var adapter: null       // BluetoothAdapter or null
    readonly property bool preview: Svc.NetMenu.preview

    screen: barWindow.screen
    anchors { top: true; right: true }
    margins.top: 8
    margins.right: {
        const _ = [anchorItem.x, anchorItem.width, barWindow.width, visible]
        const p = anchorItem.mapToItem(null, anchorItem.width, 0)
        return Math.max(8, barWindow.width - p.x)
    }
    exclusiveZone: 0
    implicitWidth: 360
    implicitHeight: card.implicitHeight
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-netmenu"
    WlrLayershell.keyboardFocus: passwordFor !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

    // Network whose password field is open, and the last failure to show
    property string passwordFor: ""
    property string message: ""

    // Scan while the menu is open
    Component.onCompleted: if (wifi) wifi.scannerEnabled = true
    Component.onDestruction: if (wifi) wifi.scannerEnabled = false

    PanelWindow {
        screen: menu.screen
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "qs-click-catcher"
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: Svc.NetMenu.close()
        }
    }

    // ── DATA ─────────────────────────────────────────────────────────────────
    readonly property bool wifiOn: preview ? true : Networking.wifiEnabled
    readonly property var networks: {
        const list = preview ? sampleNetworks : (wifi ? wifi.networks.values : [])
        return list.slice().sort((a, b) => (b.connected - a.connected) || (b.known - a.known)
                                        || (b.signalStrength - a.signalStrength))
    }
    readonly property bool btOn: preview ? true : (adapter?.enabled ?? false)
    readonly property var btDevices: {
        const list = preview ? sampleDevices : (adapter ? adapter.devices.values : [])
        // Unnamed devices nearby (the name is just the address) are noise
        return list.filter(d => d.paired || d.connected || (d.name && d.name !== d.address))
                   .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired)
                                || a.name.localeCompare(b.name))
    }

    readonly property var sampleNetworks: [
        { name: "Dom_5G", signalStrength: 0.92, security: WifiSecurityType.Wpa2Psk, connected: true, known: true },
        { name: "Dom", signalStrength: 0.7, security: WifiSecurityType.Wpa2Psk, connected: false, known: true },
        { name: "Biblioteka", signalStrength: 0.45, security: WifiSecurityType.Open, connected: false, known: false },
        { name: "eduroam", signalStrength: 0.38, security: WifiSecurityType.Wpa2Eap, connected: false, known: false },
        { name: "Sąsiad", signalStrength: 0.15, security: WifiSecurityType.Sae, connected: false, known: false }
    ]
    readonly property var sampleDevices: [
        { name: "WH-1000XM4", address: "a", icon: "audio-headset", connected: true, paired: true, pairing: false, batteryAvailable: true, battery: 0.8 },
        { name: "MX Master 3", address: "b", icon: "input-mouse", connected: false, paired: true, pairing: false, batteryAvailable: false, battery: 0 },
        { name: "JBL Flip 5", address: "c", icon: "audio-card", connected: false, paired: false, pairing: false, batteryAvailable: false, battery: 0 }
    ]

    // Signal bars, with a lock for secured networks
    function wifiGlyph(n) {
        const level = n.signalStrength > 0.75 ? 3 : n.signalStrength > 0.5 ? 2 : n.signalStrength > 0.25 ? 1 : 0
        const base = [0xF091F, 0xF0922, 0xF0925, 0xF0928][level]
        return String.fromCodePoint(base + (n.security === WifiSecurityType.Open ? 0 : 2))
    }
    function secured(n) { return n.security !== WifiSecurityType.Open }
    // WPA-Enterprise (eduroam) needs more than a password: nmcli or the settings app
    function enterprise(n) {
        return [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192,
                WifiSecurityType.Leap, WifiSecurityType.DynamicWep].includes(n.security)
    }

    function clickNetwork(n) {
        message = ""
        if (preview) return
        if (n.connected) { n.disconnect(); return }
        if (n.known || !secured(n)) { n.connect(); return }
        if (enterprise(n)) { message = n.name + ": enterprise Wi-Fi, set it up with nmcli"; return }
        passwordFor = passwordFor === n.name ? "" : n.name
    }

    function clickDevice(d) {
        if (preview) return
        if (d.connected) d.disconnect()
        else if (d.paired) d.connect()
        else d.pair()          // connected once pairing finishes (see the delegate)
    }

    // ── UI ───────────────────────────────────────────────────────────────────
    component Switch: Rectangle {
        property bool on: false
        signal toggled()
        width: 40; height: 22; radius: Theme.radiusInner
        color: on ? Theme.accent : Theme.bgItem
        Rectangle {
            width: 16; height: 16; radius: 8
            y: 3; x: parent.on ? parent.width - width - 3 : 3
            color: parent.on ? Theme.fgOnAccent : Theme.fgMuted
            Behavior on x { NumberAnimation { duration: 120 } }
        }
        MouseArea { anchors.fill: parent; onClicked: parent.toggled() }
    }

    component SmallButton: Rectangle {
        property string glyph: ""
        property string label: ""
        property bool active: false
        signal clicked()
        implicitWidth: row.implicitWidth + 16
        implicitHeight: 24
        radius: Theme.radiusInner
        color: active ? Colors.hoverPillStrong : mouse.containsMouse ? Theme.subtleFillHover : Theme.subtleFill
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 4
            Text { text: glyph; visible: glyph !== ""; font.family: Theme.iconFont; font.pixelSize: 13; color: active ? Theme.accent : Theme.fgMuted; anchors.verticalCenter: parent.verticalCenter }
            Text { text: label; visible: label !== ""; font.family: Theme.textFont; font.pixelSize: 11; color: active ? Theme.accent : Theme.fgMuted; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: parent.clicked() }
    }

    component SectionHeader: RowLayout {
        property string title: ""
        property string glyph: ""
        default property alias extra: tail.data
        Layout.fillWidth: true
        spacing: 8
        Text { text: glyph; font.family: Theme.iconFont; font.pixelSize: 16; color: Theme.accent }
        Text { text: title; font.family: Theme.textFont; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.fgMain; Layout.fillWidth: true }
        Row { id: tail; spacing: 8; Layout.alignment: Qt.AlignVCenter }
    }

    Rectangle {
        id: card
        width: parent.width
        implicitHeight: content.implicitHeight + 28
        radius: Theme.radiusOuter
        color: Qt.alpha(Theme.bgCard, 0.97)
        border.width: 1
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: Svc.NetMenu.close()

        ColumnLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 8

            Text {
                visible: menu.preview
                Layout.fillWidth: true
                text: "Preview with sample data: buttons do nothing"
                font.family: Theme.textFont; font.pixelSize: 11; font.italic: true
                color: Theme.fgMuted
            }

            // ── Wi-Fi ──
            SectionHeader {
                visible: menu.preview || menu.wifi !== null
                title: "Wi-Fi"
                glyph: "\u{F05A9}"
                Switch {
                    on: menu.wifiOn
                    onToggled: if (!menu.preview) Networking.wifiEnabled = !Networking.wifiEnabled
                }
            }

            Text {
                visible: (menu.preview || menu.wifi !== null) && !menu.wifiOn
                text: Networking.wifiHardwareEnabled ? "Wi-Fi is off" : "Wi-Fi is blocked (airplane mode or a hardware switch)"
                font.family: Theme.textFont; font.pixelSize: 12; color: Theme.fgMuted
            }

            Flickable {
                visible: (menu.preview || menu.wifi !== null) && menu.wifiOn
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(netCol.implicitHeight, 300)
                contentHeight: netCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: netCol
                    width: parent.width
                    spacing: 2

                    Text {
                        visible: menu.networks.length === 0
                        text: "Scanning…"
                        font.family: Theme.textFont; font.pixelSize: 12; color: Theme.fgMuted
                        topPadding: 4; bottomPadding: 4
                    }

                    Repeater {
                        model: menu.networks
                        delegate: Column {
                            id: netItem
                            required property var modelData
                            readonly property var n: modelData
                            readonly property bool busy: !menu.preview && (n.stateChanging ?? false)
                            width: netCol.width

                            Connections {
                                target: menu.preview ? null : netItem.n
                                ignoreUnknownSignals: true
                                function onConnectionFailed(reason) {
                                    menu.message = netItem.n.name + ": " + ConnectionFailReason.toString(reason)
                                    if (reason === ConnectionFailReason.NoSecrets) menu.passwordFor = netItem.n.name
                                }
                                function onConnectedChanged() {
                                    if (netItem.n.connected && menu.passwordFor === netItem.n.name) menu.passwordFor = ""
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 40
                                radius: Theme.radiusInner
                                color: rowMouse.containsMouse ? Theme.subtleFillHover : netItem.n.connected ? Theme.subtleFill : "transparent"

                                RowLayout {
                                    anchors { fill: parent; leftMargin: 10; rightMargin: 6 }
                                    spacing: 10
                                    Text {
                                        text: menu.wifiGlyph(netItem.n)
                                        font.family: Theme.iconFont; font.pixelSize: 18
                                        color: netItem.n.connected ? Theme.accent : Theme.fgMuted
                                    }
                                    Column {
                                        Layout.fillWidth: true
                                        Text {
                                            width: parent.width
                                            text: netItem.n.name
                                            elide: Text.ElideRight
                                            font.family: Theme.textFont; font.pixelSize: 13
                                            font.weight: netItem.n.connected ? Font.DemiBold : Font.Normal
                                            color: netItem.n.connected ? Theme.accent : Theme.fgMain
                                        }
                                        Text {
                                            visible: text !== ""
                                            text: netItem.busy ? "Connecting…"
                                                : netItem.n.connected ? "Connected"
                                                : netItem.n.known ? "Saved"
                                                : menu.enterprise(netItem.n) ? "Enterprise (nmcli)"
                                                : menu.secured(netItem.n) ? "" : "Open"
                                            font.family: Theme.textFont; font.pixelSize: 10; color: Theme.fgMuted
                                        }
                                    }
                                    SmallButton {
                                        visible: netItem.n.known
                                        glyph: "\u{F0A7A}"            // forget
                                        onClicked: if (!menu.preview) netItem.n.forget()
                                    }
                                }
                                MouseArea {
                                    id: rowMouse
                                    anchors { fill: parent; rightMargin: netItem.n.known ? 40 : 0 }
                                    hoverEnabled: true
                                    onClicked: menu.clickNetwork(netItem.n)
                                }
                            }

                            // Password for a new secured network
                            Rectangle {
                                visible: menu.passwordFor === netItem.n.name
                                width: parent.width
                                height: visible ? 40 : 0
                                radius: Theme.radiusInner
                                color: Theme.bgItem
                                border.width: 1
                                border.color: Theme.accent
                                TextInput {
                                    id: psk
                                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                                    verticalAlignment: TextInput.AlignVCenter
                                    echoMode: TextInput.Password
                                    font.family: Theme.textFont; font.pixelSize: 13
                                    color: Theme.fgMain
                                    onVisibleChanged: if (visible) { text = ""; forceActiveFocus() }
                                    Keys.onReturnPressed: if (text !== "") { netItem.n.connectWithPsk(text); menu.message = "" }
                                    Keys.onEnterPressed: if (text !== "") { netItem.n.connectWithPsk(text); menu.message = "" }
                                    Keys.onEscapePressed: menu.passwordFor = ""
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: psk.text === ""
                                        text: "Password, then Enter"
                                        font: psk.font
                                        color: Theme.fgMuted
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Text {
                visible: menu.message !== ""
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: menu.message
                font.family: Theme.textFont; font.pixelSize: 11
                color: Theme.accentRed
            }

            Rectangle {
                visible: (menu.preview || menu.wifi !== null) && (menu.preview || menu.adapter !== null)
                Layout.fillWidth: true
                Layout.topMargin: 4; Layout.bottomMargin: 4
                height: 1
                color: Theme.outline
            }

            // ── Bluetooth ──
            SectionHeader {
                visible: menu.preview || menu.adapter !== null
                title: "Bluetooth"
                glyph: "\u{F00AF}"
                SmallButton {
                    visible: menu.btOn
                    glyph: "\u{F0450}"
                    label: (menu.preview ? false : menu.adapter?.discovering) ? "Scanning" : "Scan"
                    active: menu.preview ? false : (menu.adapter?.discovering ?? false)
                    onClicked: if (!menu.preview && menu.adapter) menu.adapter.discovering = !menu.adapter.discovering
                }
                Switch {
                    on: menu.btOn
                    onToggled: if (!menu.preview && menu.adapter) menu.adapter.enabled = !menu.adapter.enabled
                }
            }

            Text {
                visible: (menu.preview || menu.adapter !== null) && !menu.btOn
                text: "Bluetooth is off"
                font.family: Theme.textFont; font.pixelSize: 12; color: Theme.fgMuted
            }

            Flickable {
                visible: (menu.preview || menu.adapter !== null) && menu.btOn
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(btCol.implicitHeight, 260)
                contentHeight: btCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: btCol
                    width: parent.width
                    spacing: 2

                    Text {
                        visible: menu.btDevices.length === 0
                        text: "No devices yet: press Scan"
                        font.family: Theme.textFont; font.pixelSize: 12; color: Theme.fgMuted
                        topPadding: 4; bottomPadding: 4
                    }

                    Repeater {
                        model: menu.btDevices
                        delegate: Rectangle {
                            id: devItem
                            required property var modelData
                            readonly property var d: modelData
                            readonly property bool busy: !menu.preview
                                && (d.pairing || d.state === BluetoothDeviceState.Connecting
                                    || d.state === BluetoothDeviceState.Disconnecting)
                            width: btCol.width
                            height: 40
                            radius: Theme.radiusInner
                            color: devMouse.containsMouse ? Theme.subtleFillHover : d.connected ? Theme.subtleFill : "transparent"

                            // A new device: trust it and connect once pairing is done
                            Connections {
                                target: menu.preview ? null : devItem.d
                                ignoreUnknownSignals: true
                                function onPairedChanged() {
                                    if (devItem.d.paired && !devItem.d.connected) {
                                        devItem.d.trusted = true
                                        devItem.d.connect()
                                    }
                                }
                            }

                            RowLayout {
                                anchors { fill: parent; leftMargin: 10; rightMargin: 6 }
                                spacing: 10
                                Item {
                                    Layout.preferredWidth: 20; Layout.preferredHeight: 20
                                    Image {
                                        id: devIcon
                                        anchors.fill: parent
                                        sourceSize: Qt.size(40, 40)
                                        source: devItem.d.icon ? Quickshell.iconPath(devItem.d.icon, true) : ""
                                        visible: status === Image.Ready
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        visible: devIcon.status !== Image.Ready
                                        text: "\u{F00AF}"
                                        font.family: Theme.iconFont; font.pixelSize: 16
                                        color: devItem.d.connected ? Theme.accent : Theme.fgMuted
                                    }
                                }
                                Column {
                                    Layout.fillWidth: true
                                    Text {
                                        width: parent.width
                                        text: devItem.d.name
                                        elide: Text.ElideRight
                                        font.family: Theme.textFont; font.pixelSize: 13
                                        font.weight: devItem.d.connected ? Font.DemiBold : Font.Normal
                                        color: devItem.d.connected ? Theme.accent : Theme.fgMain
                                    }
                                    Text {
                                        text: devItem.busy ? (devItem.d.pairing ? "Pairing…" : "Working…")
                                            : devItem.d.connected ? "Connected" + (devItem.d.batteryAvailable ? " · " + Math.round(devItem.d.battery * 100) + " %" : "")
                                            : devItem.d.paired ? "Paired" : "New: click to pair"
                                        font.family: Theme.textFont; font.pixelSize: 10; color: Theme.fgMuted
                                    }
                                }
                                SmallButton {
                                    visible: devItem.d.paired
                                    glyph: "\u{F0A7A}"            // forget
                                    onClicked: if (!menu.preview) devItem.d.forget()
                                }
                            }
                            MouseArea {
                                id: devMouse
                                anchors { fill: parent; rightMargin: devItem.d.paired ? 40 : 0 }
                                hoverEnabled: true
                                onClicked: menu.clickDevice(devItem.d)
                            }
                        }
                    }
                }
            }
        }
    }
}
