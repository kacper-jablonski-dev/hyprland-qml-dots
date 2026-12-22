import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import "../theme.js" as Theme
import "../services" as Svc

// Battery menu under the bar's battery chip: level, state, time left, power
// draw, health, and the power profile (power-profiles-daemon). A click outside
// closes it. Values come from UPower's signals, nothing polls.
PanelWindow {
    id: menu
    required property Item anchorItem
    required property var barWindow
    required property int percent
    required property bool low
    signal dismissed()

    readonly property var dev: UPower.displayDevice
    // The battery itself: the display device doesn't report health
    readonly property var cell: UPower.devices.values.find(d => d.isLaptopBattery && d.healthSupported) ?? null

    screen: barWindow.screen
    anchors { top: true; right: true }
    margins.top: 6
    margins.right: {
        const _ = [anchorItem.x, anchorItem.width, barWindow.width, visible]
        const p = anchorItem.mapToItem(null, anchorItem.width, 0)
        return Math.max(6, barWindow.width - p.x)
    }
    exclusiveZone: 0
    implicitWidth: 280
    implicitHeight: card.implicitHeight
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-batterymenu"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // A click outside closes it and still reaches what's under it (services/OutsideClick.qml)
    HoverHandler { id: menuHover }
    Connections {
        target: Svc.OutsideClick
        function onPressed() { if (!menuHover.hovered && !Svc.OutsideClick.overOpener) menu.dismissed() }
    }

    function duration(s) {
        const m = Math.round(s / 60), h = Math.floor(m / 60)
        return h > 0 ? `${h} h ${m % 60} min` : `${m} min`
    }
    function stateText() {
        switch (dev.state) {
        case UPowerDeviceState.Charging:     return "Charging"
        case UPowerDeviceState.FullyCharged: return "Fully charged"
        case UPowerDeviceState.Discharging:  return "On battery"
        default: return UPower.onBattery ? "On battery" : "Plugged in, not charging"
        }
    }

    component Info: RowLayout {
        property string label
        property string value
        Layout.fillWidth: true
        visible: value !== ""
        Text {
            Layout.fillWidth: true
            text: parent.label
            font.family: Theme.textFont; font.pixelSize: 11
            color: Theme.fgMuted
        }
        Text {
            text: parent.value
            font.family: Theme.textFont; font.pixelSize: 11
            color: Theme.fgMain
        }
    }

    component ProfileBtn: Rectangle {
        id: btn
        property string label
        property int profile
        readonly property bool active: PowerProfiles.profile === profile
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 24
        radius: Theme.radiusInner
        color: active ? Theme.accent : m.containsMouse ? Theme.bgItemHover : Theme.bgItem
        Text {
            anchors.centerIn: parent
            text: btn.label
            font.family: Theme.textFont; font.pixelSize: 11
            color: btn.active ? Theme.fgOnAccent : Theme.fgMain
        }
        MouseArea {
            id: m
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: PowerProfiles.profile = btn.profile
        }
    }

    Rectangle {
        id: card
        width: parent.width
        implicitHeight: col.implicitHeight + 20
        color: Theme.bgCard
        radius: Theme.radiusOuter
        border.width: 1
        border.color: Theme.accent

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: menu.stateText()
                    elide: Text.ElideRight
                    font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
                    color: Theme.fgMain
                }
                Text {
                    text: menu.percent + "%"
                    font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
                    color: menu.low ? Theme.accentRed : Theme.accent
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 4
                radius: 2
                color: Theme.bgItem
                Rectangle {
                    width: parent.width * Math.min(1, menu.percent / 100)
                    height: parent.height
                    radius: parent.radius
                    color: menu.low ? Theme.accentRed : Theme.accent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Info { label: "Time left";  value: UPower.onBattery && menu.dev.timeToEmpty > 0 ? menu.duration(menu.dev.timeToEmpty) : "" }
                Info { label: "Full in";    value: !UPower.onBattery && menu.dev.timeToFull > 0 ? menu.duration(menu.dev.timeToFull) : "" }
                Info { label: "Power";      value: Math.abs(menu.dev.changeRate) > 0.05 ? Math.abs(menu.dev.changeRate).toFixed(1) + " W" : "" }
                Info { label: "Health";     value: menu.cell ? Math.round(menu.cell.healthPercentage) + "%" : "" }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.outline }
            Text {
                text: "Power profile"
                font.family: Theme.textFont; font.pixelSize: 10; font.weight: 700
                font.capitalization: Font.AllUppercase
                color: Theme.fgMuted
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                ProfileBtn { label: "Saver";    profile: PowerProfile.PowerSaver }
                ProfileBtn { label: "Balanced"; profile: PowerProfile.Balanced }
                ProfileBtn { label: "Perf";     profile: PowerProfile.Performance; visible: PowerProfiles.hasPerformanceProfile }
            }
        }
    }
}
