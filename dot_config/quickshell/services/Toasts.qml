pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.UPower

// Toasts: one-line state-change messages above the volume OSD (osd/Toast.qml).
// Not notifications: no history, no sound, a new one replaces the shown one.
// Idea from quickshell-dots by Juliuszjk (AGPL-3.0), trimmed and rewritten.
//   Caps / Num Lock   non-consuming Hyprland binds → quickshell:lockKeys
//   USB drives        Drives (plugged in, removed, safe to remove after eject)
//   Game mode         GameMode.active
//   Bluetooth audio   connect / disconnect, battery if known (machines with BT)
//   Charger           plugged / unplugged (machines with a laptop battery)
//   Scripts           qs ipc call toasts post <icon> <title> <detail>
Singleton {
    id: root

    readonly property int duration: 1800
    readonly property int durationKeys: 1200
    readonly property int durationLong: 3000

    property var current: null   // { icon, title, detail, on } or null
    property int serial: 0       // bumps on every show, so the same text twice still restarts

    function show(icon, title, detail, on, ms) {
        current = { icon: icon, title: title, detail: detail || "", on: on !== false }
        serial++
        hideTimer.interval = ms || duration
        hideTimer.restart()
    }

    Timer { id: hideTimer; onTriggered: root.current = null }

    // Services report their state once after startup; that is not a change
    property bool armed: false
    Timer { interval: 3000; running: true; onTriggered: root.armed = true }

    IpcHandler {
        target: "toasts"
        function post(icon: string, title: string, detail: string): void { root.show(icon, title, detail, true) }
    }

    // ── CAPS / NUM LOCK ──────────────────────────────────────────────────────
    // Hyprland updates the LED state a moment after the press, so the main
    // keyboard is read every 40 ms until it differs from the last state (8 tries)
    property var locks: null
    readonly property bool capsLock: locks ? locks.caps : false
    property int tries: 0
    function checkLockKeys() {
        tries = 8
        if (!devices.running) lockRetry.restart()
    }
    Timer { id: lockRetry; interval: 40; onTriggered: devices.running = true }
    Process {
        id: devices
        command: ["hyprctl", "devices", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                let kb = null
                try { kb = JSON.parse(text).keyboards.find(k => k.main) } catch (e) {}
                if (!kb) return
                const prev = root.locks
                root.locks = { caps: kb.capsLock, num: kb.numLock }
                if (prev && prev.caps !== kb.capsLock)
                    root.show("\u{F030E}", "Caps Lock", kb.capsLock ? "On" : "Off", kb.capsLock, root.durationKeys)
                else if (prev && prev.num !== kb.numLock)
                    root.show("\u{F03A4}", "Num Lock", kb.numLock ? "On" : "Off", kb.numLock, root.durationKeys)
                else if (--root.tries > 0) { lockRetry.restart(); return }
                root.tries = 0
            }
        }
    }

    // ── USB DRIVES ───────────────────────────────────────────────────────────
    Connections {
        target: Drives
        function onAdded(name)   { root.show("\u{F129E}", name, "Connected", true) }
        function onRemoved(name) { root.show("\u{F129E}", name, "Removed", false) }
        function onEjected(name) { root.show("\u{F129E}", name, "Safe to remove", true, root.durationLong) }
    }

    // ── GAME MODE ────────────────────────────────────────────────────────────
    readonly property bool gameMode: GameMode.active
    onGameModeChanged: if (armed) show("\u{F0297}", "Game mode", gameMode ? "On" : "Off", gameMode)

    // ── BLUETOOTH AUDIO ──────────────────────────────────────────────────────
    // Only audio devices: mice and keyboards reconnect after every sleep.
    // Never touches BlueZ on machines without a controller.
    readonly property var btAudio: NetMenu.btHardware
        ? Bluetooth.devices.values
            .filter(d => d.connected && String(d.icon || "").startsWith("audio"))
            .map(d => ({ address: d.address, name: d.name || d.deviceName || "Bluetooth device",
                         battery: d.batteryAvailable ? Math.round(d.battery * 100) : -1 }))
        : []
    property var btKnown: ({})
    function btDetail(d) { return "Connected" + (d.battery >= 0 ? " · " + d.battery + "%" : "") }
    onBtAudioChanged: {
        const now = {}
        for (const d of btAudio) now[d.address] = d
        if (armed) {
            for (const a in now) {
                const d = now[a], was = btKnown[a]
                // Battery often arrives just after the connection: update while still shown
                if (!was || (was.battery !== d.battery && current && current.title === d.name))
                    show("\u{F02CB}", d.name, btDetail(d), true, durationLong)
            }
            for (const a in btKnown) if (!(a in now))
                show("\u{F02CB}", btKnown[a].name, "Disconnected", false, durationLong)
        }
        btKnown = now
    }

    // ── CHARGER ──────────────────────────────────────────────────────────────
    readonly property bool hasBattery: UPower.displayDevice?.isLaptopBattery ?? false
    readonly property bool onBattery: UPower.onBattery
    onOnBatteryChanged: {
        if (!armed || !hasBattery) return
        const p = UPower.displayDevice.percentage
        const pct = Math.round(p <= 1 ? p * 100 : p) + "%"
        show(onBattery ? "\u{F06A6}" : "\u{F06A5}", onBattery ? "On battery" : "Charging", pct, !onBattery)
    }
}
