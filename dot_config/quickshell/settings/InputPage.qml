import QtQuick
import QtQuick.Layouts
import "../theme.js" as Theme
import "../services" as Svc
import "controls"

// Keyboard, mouse and (where there is one) touchpad. Saved like Look.
Page {
    id: page
    readonly property var hs: Svc.HyprSettings
    title: "Input"
    subtitle: "Changes apply at once and are kept in ~/.config/hypr/settings.lua."

    SectionHeader { text: "Keyboard"; variant: "label"; Layout.topMargin: 6 }
    TextRow {
        Layout.fillWidth: true
        icon: "\u{F030C}"; label: "Layouts"
        desc: "Comma-separated, e.g. pl,us"
        placeholder: "pl"
        value: hs.get("input:kb_layout", "")
        onAccepted: t => hs.set("input:kb_layout", t)
    }
    TextRow {
        Layout.fillWidth: true
        icon: "\u{F030C}"; label: "Layout options"
        desc: "XKB options, e.g. grp:alt_shift_toggle to switch layouts, caps:escape"
        placeholder: "none"
        value: hs.get("input:kb_options", "")
        onAccepted: t => hs.set("input:kb_options", t)
    }
    ValueSlider {
        Layout.fillWidth: true
        icon: "\u{F030C}"; label: "Key repeat rate"; unit: "/s"
        valMin: 10; valMax: 80
        currentVal: hs.get("input:repeat_rate", 25)
        onMoved: v => hs.set("input:repeat_rate", v)
    }
    ValueSlider {
        Layout.fillWidth: true
        icon: "\u{F051B}"; label: "Key repeat delay"; unit: " ms"
        valMin: 150; valMax: 1000; valStep: 25
        currentVal: hs.get("input:repeat_delay", 600)
        onMoved: v => hs.set("input:repeat_delay", v)
    }
    ToggleRow {
        Layout.fillWidth: true
        icon: "\u{F03A0}"; label: "Num Lock on at login"
        checked: hs.get("input:numlock_by_default", false)
        onToggled: v => hs.set("input:numlock_by_default", v)
    }

    SectionHeader { text: "Mouse"; variant: "label"; Layout.topMargin: 10 }
    ValueSlider {
        Layout.fillWidth: true
        icon: "\u{F037D}"; label: "Pointer speed"
        valMin: -100; valMax: 100; valStep: 5
        displayOverride: currentVal === 0 ? "Default" : (currentVal > 0 ? "+" : "") + currentVal
        currentVal: Math.round(hs.get("input:sensitivity", 0) * 100)
        onMoved: v => hs.set("input:sensitivity", v / 100)
    }
    PillSelector {
        Layout.fillWidth: true
        readonly property var names: ["", "flat", "adaptive"]
        model: [
            { l: "Default", i: "\u{F037D}", v: 0 },
            { l: "Flat (no acceleration)", i: "\u{F037D}", v: 1 },
            { l: "Adaptive", i: "\u{F037D}", v: 2 }
        ]
        currentValue: Math.max(0, names.indexOf(hs.get("input:accel_profile", "")))
        onSelected: v => hs.set("input:accel_profile", names[v])
    }

    SectionHeader { visible: hs.hasTouchpad; text: "Touchpad"; variant: "label"; Layout.topMargin: 10 }
    ToggleRow {
        visible: hs.hasTouchpad
        Layout.fillWidth: true
        icon: "\u{F1571}"; label: "Natural scrolling"; desc: "Content follows your fingers"
        checked: hs.get("input:touchpad:natural_scroll", false)
        onToggled: v => hs.set("input:touchpad:natural_scroll", v)
    }
    ToggleRow {
        visible: hs.hasTouchpad
        Layout.fillWidth: true
        icon: "\u{F1571}"; label: "Off while typing"
        checked: hs.get("input:touchpad:disable_while_typing", true)
        onToggled: v => hs.set("input:touchpad:disable_while_typing", v)
    }
    ValueSlider {
        visible: hs.hasTouchpad
        Layout.fillWidth: true
        icon: "\u{F1571}"; label: "Scroll speed"; unit: " %"
        valMin: 20; valMax: 300; valStep: 10
        currentVal: Math.round(hs.get("input:touchpad:scroll_factor", 1) * 100)
        onMoved: v => hs.set("input:touchpad:scroll_factor", v / 100)
    }

    ResetRow { Layout.fillWidth: true; Layout.topMargin: 14 }
}
