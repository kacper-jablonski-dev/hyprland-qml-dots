import QtQuick
import QtQuick.Layouts
import "../theme.js" as Theme
import "../services" as Svc
import "controls"

// hypridle: when the screen locks and when the monitors turn off.
Page {
    id: page
    readonly property var hs: Svc.HyprSettings
    title: "Idle"
    subtitle: "What happens when you leave the PC alone. Saved in ~/.config/hypr/hypridle.conf (hypridle restarts). Videos and fullscreen windows keep the screens on."

    ValueSlider {
        Layout.fillWidth: true
        icon: "\u{F033E}"; label: "Lock after"; unit: " min"
        valMin: 1; valMax: 60
        currentVal: Math.round(hs.idleLock / 60)
        onMoved: v => hs.setIdle(v * 60, v * 60 + (hs.idleOff - hs.idleLock))
    }
    ValueSlider {
        Layout.fillWidth: true
        icon: "\u{F0379}"; label: "Screens off, after locking"
        valMin: 0; valMax: 60          // half-minute steps
        displayOverride: currentVal === 0 ? "at once" : "+" + hs.minutes(currentVal * 30) + " min"
        currentVal: Math.round((hs.idleOff - hs.idleLock) / 30)
        onMoved: v => hs.setIdle(hs.idleLock, hs.idleLock + v * 30)
    }
}
