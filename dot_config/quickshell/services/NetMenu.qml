pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Wi-Fi / Bluetooth menu state: the screen it is open on ("" = closed).
// The menu only exists on machines with Wi-Fi or a Bluetooth adapter; on others
// the bar never offers it.
//   qs ipc call netmenu preview   sample networks and devices, for checking the
//                                 layout on a machine without the hardware
//                                 (buttons do nothing there)
Singleton {
    id: root

    property string openOn: ""
    property bool preview: false

    // A Bluetooth controller exists (checked once at start); without one the
    // Bluetooth module is never touched, so nothing talks to BlueZ
    property bool btHardware: false
    Process {
        running: true
        command: ["sh", "-c", "ls /sys/class/bluetooth 2>/dev/null | grep -q ."]
        onExited: code => root.btHardware = code === 0
    }

    function toggle(screenName) { openOn = openOn === screenName ? "" : screenName }
    function close() { openOn = ""; preview = false }

    IpcHandler {
        target: "netmenu"
        function preview(): void {
            if (root.preview) { root.close(); return }
            root.preview = true
            root.openOn = Quickshell.screens[0]?.name ?? ""
        }
        function close(): void { root.close() }
    }
}
