import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme.js" as Theme
import "../services" as Svc

// A ringing alarm (services/Alarms.qml): time, label, Snooze and Stop, below the
// bar of the monitor in use, over fullscreen apps too. Never takes the keyboard.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors.top: true
    margins.top: 10
    exclusiveZone: 0
    implicitWidth: 360
    implicitHeight: cards.implicitHeight
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-alarm"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    component Btn: Rectangle {
        id: btn
        property string text
        property bool main: false
        signal clicked()
        width: 154; height: 30
        radius: Theme.radiusInner
        color: main ? Theme.accent : mouse.containsMouse ? Theme.bgItemHover : Theme.bgItem
        Text {
            anchors.centerIn: parent
            text: btn.text
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
            color: btn.main ? Theme.fgOnAccent : Theme.fgMain
        }
        MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: btn.clicked() }
    }

    Column {
        id: cards
        width: parent.width
        spacing: 6
        Repeater {
            model: Svc.Alarms.ringing
            Rectangle {
                id: card
                required property var modelData
                width: cards.width
                height: 92
                color: Theme.bgCard
                border { width: 1; color: Theme.accent }
                Row {
                    x: 20; y: 12
                    spacing: 10
                    Text { anchors.verticalCenter: parent.verticalCenter; text: "\u{F0020}"; font.family: Theme.iconFont; font.pixelSize: 20; color: Theme.accent }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: Svc.Alarms.timeText(card.modelData); font.family: Theme.textFont; font.pixelSize: 20; font.weight: 700; color: Theme.fgMain }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, 210)
                        text: card.modelData.label || "Alarm"
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.family: Theme.textFont; font.pixelSize: 13
                        color: Theme.fgMain
                    }
                }
                Row {
                    x: 20
                    anchors { bottom: parent.bottom; bottomMargin: 12 }
                    spacing: 12
                    Btn { text: "Snooze " + Svc.Alarms.snoozeMin + " min"; onClicked: Svc.Alarms.snooze(card.modelData.id) }
                    Btn { text: "Stop"; main: true; onClicked: Svc.Alarms.stop(card.modelData.id) }
                }
            }
        }
    }
}
