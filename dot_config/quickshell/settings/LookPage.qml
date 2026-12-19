import QtQuick
import QtQuick.Layouts
import "../theme.js" as Theme
import "../services" as Svc
import "controls"

// Windows: gaps, border, rounding, opacity, blur, shadow, animations.
// Every change shows at once and is saved in ~/.config/hypr/settings.lua.
Page {
    id: page
    readonly property var hs: Svc.HyprSettings
    title: "Look"
    subtitle: "Changes apply at once and are kept in ~/.config/hypr/settings.lua (it overrides hyprland.lua)."

    SectionHeader { text: "Windows"; variant: "label"; Layout.topMargin: 6 }
    ValueSlider {
        Layout.fillWidth: true
        icon: "\u{F0570}"; label: "Gaps between windows"; unit: " px"
        valMin: 0; valMax: 30
        currentVal: hs.get("general:gaps_in", 5)
        onMoved: v => hs.set("general:gaps_in", v)
    }
    ValueSlider {
        Layout.fillWidth: true
        icon: "\u{F084E}"; label: "Gaps at the screen edges"; unit: " px"
        valMin: 0; valMax: 60
        currentVal: hs.get("general:gaps_out", 10)
        onMoved: v => hs.set("general:gaps_out", v)
    }
    ValueSlider {
        Layout.fillWidth: true
        icon: "\u{F0607}"; label: "Border width"; unit: " px"
        valMin: 0; valMax: 8
        currentVal: hs.get("general:border_size", 2)
        onMoved: v => hs.set("general:border_size", v)
    }
    ValueSlider {
        Layout.fillWidth: true
        icon: "\u{F050E}"; label: "Rounding"; unit: " px"
        valMin: 0; valMax: 30
        currentVal: hs.get("decoration:rounding", 20)
        onMoved: v => hs.set("decoration:rounding", v)
    }
    ToggleRow {
        Layout.fillWidth: true
        icon: "\u{F004C}"; label: "Resize on border"; desc: "Drag a window's border or the gap next to it to resize"
        checked: hs.get("general:resize_on_border", false)
        onToggled: v => hs.set("general:resize_on_border", v)
    }

    SectionHeader { text: "Opacity"; variant: "label"; Layout.topMargin: 10 }
    ValueSlider {
        Layout.fillWidth: true
        icon: "\u{F05CC}"; label: "Focused window"; unit: " %"
        valMin: 50; valMax: 100
        currentVal: Math.round(hs.get("decoration:active_opacity", 1) * 100)
        onMoved: v => hs.set("decoration:active_opacity", v / 100)
    }
    ValueSlider {
        Layout.fillWidth: true
        icon: "\u{F05CC}"; label: "Other windows"; unit: " %"
        valMin: 50; valMax: 100
        currentVal: Math.round(hs.get("decoration:inactive_opacity", 1) * 100)
        onMoved: v => hs.set("decoration:inactive_opacity", v / 100)
    }

    SectionHeader { text: "Effects"; variant: "label"; Layout.topMargin: 10 }
    ToggleRow {
        Layout.fillWidth: true
        icon: "\u{F00B5}"; label: "Blur"; desc: "Frosted glass behind see-through windows and the bar"
        checked: hs.get("decoration:blur:enabled", true)
        onToggled: v => hs.set("decoration:blur:enabled", v)
    }
    ValueSlider {
        Layout.fillWidth: true
        visible: hs.get("decoration:blur:enabled", true)
        icon: "\u{F00B5}"; label: "Blur size"
        valMin: 1; valMax: 20
        currentVal: hs.get("decoration:blur:size", 3)
        onMoved: v => hs.set("decoration:blur:size", v)
    }
    ValueSlider {
        Layout.fillWidth: true
        visible: hs.get("decoration:blur:enabled", true)
        icon: "\u{F00B5}"; label: "Blur passes"
        valMin: 1; valMax: 6
        currentVal: hs.get("decoration:blur:passes", 1)
        onMoved: v => hs.set("decoration:blur:passes", v)
    }
    ToggleRow {
        Layout.fillWidth: true
        icon: "\u{F0637}"; label: "Shadows"; desc: "A soft shadow under each window"
        checked: hs.get("decoration:shadow:enabled", true)
        onToggled: v => hs.set("decoration:shadow:enabled", v)
    }
    ValueSlider {
        Layout.fillWidth: true
        visible: hs.get("decoration:shadow:enabled", true)
        icon: "\u{F0637}"; label: "Shadow size"; unit: " px"
        valMin: 0; valMax: 30
        currentVal: hs.get("decoration:shadow:range", 4)
        onMoved: v => hs.set("decoration:shadow:range", v)
    }
    ToggleRow {
        Layout.fillWidth: true
        icon: "\u{F05D8}"; label: "Animations"; desc: "Windows and workspaces slide and fade"
        checked: hs.get("animations:enabled", true)
        onToggled: v => hs.set("animations:enabled", v)
    }

    ResetRow { Layout.fillWidth: true; Layout.topMargin: 14 }
}
