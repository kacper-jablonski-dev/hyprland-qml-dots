import QtQuick
import "../theme.js" as Theme
import "../services" as Svc

// Something needs attention (services/Health.qml): hidden while all is fine,
// grey for things that can wait, red for a full drive or a failed service.
// Click: the list (HealthMenu.qml).
Pill {
    id: pill
    opensPopup: true
    required property var barWindow
    padding: 8
    clickable: true
    visible: Svc.Health.items.length > 0
    tint: Svc.Health.serious ? Theme.accentRed : "transparent"
    property bool open: false
    onVisibleChanged: if (!visible) open = false

    Row {
        spacing: 4
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "\u{F0026}"
            font.family: Theme.iconFont; font.pixelSize: 13
            color: pill.tinted ? pill.fg : Theme.accent
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Svc.Health.items.length
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: 600
            color: pill.fg
        }
    }
    // Direct child, so Pill moves it onto the whole chip
    MouseArea {
        anchors.fill: parent
        onPressed: pill.pressed = true
        onReleased: pill.pressed = false
        onCanceled: pill.pressed = false
        onClicked: { pill.open = !pill.open; if (pill.open) Svc.Health.refresh() }
    }

    Loader {
        active: pill.open
        sourceComponent: HealthMenu {
            anchorItem: pill
            barWindow: pill.barWindow
            onDismissed: pill.open = false
        }
    }
}
