pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// Power profiles and the battery, the way KDE does them:
//   profiles: power-profiles-daemon (the same service KDE's slider uses, so both
//   desktops share the setting): Power saver / Balanced / Performance. Any change,
//   from here, KDE or a laptop key, shows a toast.
//   battery: UPower's laptop battery (absent on the desktop): level, charging,
//   time left / to full, health. Warnings at 15 % and 5 % while discharging, once
//   per discharge, like KDE's (5 % is critical: stays until dismissed).
Singleton {
    id: root

    // ── PROFILES ─────────────────────────────────────────────────────────────
    readonly property var profiles: [
        { id: PowerProfile.PowerSaver,  name: "Saver",       long: "Power saver", icon: "\u{F0F86}" },
        { id: PowerProfile.Balanced,    name: "Balanced",    long: "Balanced",    icon: "\u{F0F85}" },
        { id: PowerProfile.Performance, name: "Performance", long: "Performance", icon: "\u{F04C5}", perf: true }
    ]
    readonly property int profile: PowerProfiles.profile
    readonly property bool hasPerformance: PowerProfiles.hasPerformanceProfile
    readonly property var current: profiles.find(p => p.id === profile) ?? profiles[1]
    function setProfile(id) { PowerProfiles.profile = id }

    // qs ipc call power profile saver|balanced|performance
    IpcHandler {
        target: "power"
        function profile(name: string): void {
            const p = root.profiles.find(x => x.name.toLowerCase() === name.toLowerCase()
                                              || x.long.toLowerCase() === name.toLowerCase())
            if (p && (!p.perf || root.hasPerformance)) root.setProfile(p.id)
        }
    }

    // Startup reports the profile once; only later changes are toasts
    property bool armed: false
    Timer { interval: 3000; running: true; onTriggered: root.armed = true }
    onProfileChanged: if (armed) Toasts.show(current.icon, "Power profile", current.long, true)

    // ── BATTERY ──────────────────────────────────────────────────────────────
    readonly property var dev: UPower.displayDevice
    readonly property bool hasBattery: dev?.isLaptopBattery ?? false
    readonly property int percent: hasBattery ? Math.round(dev.percentage <= 1 ? dev.percentage * 100 : dev.percentage) : 0
    readonly property bool charging: hasBattery && dev.state === UPowerDeviceState.Charging
    readonly property bool full: hasBattery && (dev.state === UPowerDeviceState.FullyCharged
                                                || dev.state === UPowerDeviceState.PendingCharge)
    readonly property bool onBattery: UPower.onBattery
    readonly property bool low: hasBattery && onBattery && percent <= 15
    // UPower's health is per battery, not on the display device
    readonly property real health: {
        const b = UPower.devices.values.find(d => d.isLaptopBattery)
        return b && b.healthSupported ? Math.round(b.healthPercentage) : -1
    }

    function icon() {
        if (!hasBattery) return ""
        if (charging || full) {
            const c = ["\u{F089C}", "\u{F0086}", "\u{F0087}", "\u{F0088}", "\u{F089D}", "\u{F0089}", "\u{F089E}", "\u{F008A}", "\u{F008B}", "\u{F0085}"]
            return c[Math.min(9, Math.floor(percent / 10))]
        }
        if (percent <= 5) return "\u{F0083}"
        const d = ["\u{F007A}", "\u{F007A}", "\u{F007B}", "\u{F007C}", "\u{F007D}", "\u{F007E}", "\u{F007F}", "\u{F0080}", "\u{F0081}", "\u{F0082}", "\u{F0079}"]
        return d[Math.min(10, Math.floor(percent / 10))]
    }
    // "2 h 10 min left" / "40 min to full" / "Full"
    function duration(s) {
        const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60)
        return h > 0 ? h + " h " + m + " min" : m + " min"
    }
    function status() {
        if (!hasBattery) return ""
        if (full) return "Full"
        if (charging) return dev.timeToFull > 0 ? duration(dev.timeToFull) + " to full" : "Charging"
        return dev.timeToEmpty > 0 ? duration(dev.timeToEmpty) + " left" : "On battery"
    }

    // ── WARNINGS ─────────────────────────────────────────────────────────────
    property int warned: 100            // lowest level warned about this discharge
    onOnBatteryChanged: if (!onBattery) warned = 100
    onPercentChanged: {
        if (!hasBattery || !onBattery) return
        if (percent <= 5 && warned > 5) {
            warned = 5
            Quickshell.execDetached(["notify-send", "-a", "Battery", "-u", "critical", "-i", "battery-caution",
                                     "Battery at " + percent + " %", "Plug in the charger now"])
        } else if (percent <= 15 && warned > 15) {
            warned = 15
            Quickshell.execDetached(["notify-send", "-a", "Battery", "-i", "battery-low",
                                     "Battery low: " + percent + " %", status()])
        }
    }
}
