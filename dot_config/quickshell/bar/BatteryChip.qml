import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "../theme.js" as Theme

// Battery chip: only on machines with a laptop battery. Level icon (bolt while
// plugged in) and percent; the bar turns it red at 15 % and below on battery.
// Click: time left, power draw, health and power profile (BatteryMenu.qml).
Pill {
    id: pill
    opensPopup: true
    required property var barWindow
    padding: 8
    clickable: true
    visible: hasBattery

    readonly property var dev: UPower.displayDevice
    readonly property bool hasBattery: dev?.isLaptopBattery ?? false
    // 0-1 or 0-100 depending on the Quickshell version (as in services/Toasts.qml)
    readonly property int percent: {
        const p = dev?.percentage ?? 0
        return Math.round(p <= 1 ? p * 100 : p)
    }
    readonly property bool plugged: !UPower.onBattery
    readonly property bool low: hasBattery && !plugged && percent <= 15
    property bool open: false

    function glyph() {
        if (plugged) return "\u{F0084}"
        if (percent >= 95) return "\u{F0079}"
        if (percent < 10) return "\u{F008E}"
        return String.fromCodePoint(0xF007A + Math.floor(percent / 10) - 1)
    }

    Row {
        spacing: 4
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: pill.glyph()
            font.family: Theme.iconFont; font.pixelSize: 13
            color: pill.fg
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: pill.percent + "%"
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: 600
            color: pill.fg
        }
    }
    // Direct child, so Pill moves it onto the whole chip
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: pill.pressed = true
        onReleased: pill.pressed = false
        onCanceled: pill.pressed = false
        onClicked: pill.open = !pill.open
    }

    Loader {
        active: pill.open && pill.hasBattery
        sourceComponent: BatteryMenu {
            anchorItem: pill
            barWindow: pill.barWindow
            percent: pill.percent
            low: pill.low
            onDismissed: pill.open = false
        }
    }
}
