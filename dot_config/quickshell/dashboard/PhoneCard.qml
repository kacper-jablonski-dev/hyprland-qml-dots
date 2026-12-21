import QtQuick
import "../theme.js" as Theme
import "../services" as Svc

// One KDE Connect device in the dashboard: icon, name, state line and actions.
//   paired + reachable: battery, then Ring / Send file / Files
//   reachable, not paired: Pair (then "accept on the phone")
//   paired, offline: dimmed, Forget
Rectangle {
    id: card
    required property var modelData
    readonly property var d: modelData
    readonly property bool ready: d.paired && d.reachable

    width: parent ? parent.width : 340
    height: 44
    radius: Theme.radiusInner
    color: Theme.bgItem
    opacity: d.reachable ? 1 : 0.55

    function stateText() {
        if (ready) {
            if (d.battery < 0) return "Connected"
            return d.battery + "%" + (d.charging ? " · charging" : "")
        }
        if (d.pairRequested) return "Accept the pairing on the device"
        if (d.reachable) return "Found on the network · not paired"
        return "Offline"
    }
    function batteryGlyph() {
        if (d.charging) return "\u{F0084}"
        const steps = ["\u{F007A}", "\u{F007B}", "\u{F007C}", "\u{F007D}", "\u{F007E}", "\u{F007F}", "\u{F0080}", "\u{F0081}", "\u{F0082}", "\u{F0079}"]
        return steps[Math.max(0, Math.min(9, Math.floor(d.battery / 10)))]
    }

    Rectangle {
        id: tile
        x: 12; anchors.verticalCenter: parent.verticalCenter
        width: 28; height: 28; radius: 14
        color: Qt.alpha(Theme.accent, card.ready ? 0.18 : 0.08)
        Text {
            anchors.centerIn: parent
            text: card.d.type === "desktop" || card.d.type === "laptop" ? "\u{F0322}" : "\u{F011C}"
            font.family: Theme.iconFont; font.pixelSize: 15
            color: card.ready ? Theme.accent : Theme.fgMuted
        }
    }

    Column {
        anchors { left: tile.right; leftMargin: 10; right: actions.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 2
        Text {
            width: parent.width
            text: card.d.name
            elide: Text.ElideRight
            font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
            color: Theme.fgMain
        }
        Row {
            spacing: 5
            Text {
                visible: card.ready && card.d.battery >= 0
                anchors.verticalCenter: parent.verticalCenter
                text: card.batteryGlyph()
                font.family: Theme.iconFont; font.pixelSize: 13
                color: card.d.battery >= 0 && card.d.battery <= 15 && !card.d.charging ? Theme.accentRed : Theme.accent
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: card.stateText()
                font.family: Theme.textFont; font.pixelSize: 11
                color: Theme.fgMuted
            }
        }
    }

    Row {
        id: actions
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 6
        PowerButton { visible: card.ready; icon: "\u{F0BA8}"; onActivated: Svc.Phone.ring(card.d.id) }     // ring
        PowerButton { visible: card.ready; icon: "\u{F0552}"; onActivated: { Svc.Dashboard.close(); Svc.Phone.send(card.d.id) } }   // send file
        PowerButton { visible: card.ready; icon: "\u{F024B}"; onActivated: { Svc.Dashboard.close(); Svc.Phone.browse(card.d.id) } } // files
        Rectangle {                                                     // Pair
            visible: card.d.reachable && !card.d.paired && !card.d.pairRequested
            width: pairText.implicitWidth + 24; height: 24; radius: Theme.radiusInner
            color: pairMouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
            Text {
                id: pairText
                anchors.centerIn: parent
                text: "Pair"
                font.family: Theme.textFont; font.pixelSize: 12; font.weight: 800
                color: Theme.fgOnAccent
            }
            MouseArea { id: pairMouse; anchors.fill: parent; hoverEnabled: true; onClicked: Svc.Phone.pair(card.d.id) }
        }
        PowerButton {                                                   // Forget an offline pairing (asks twice)
            visible: card.d.paired && !card.d.reachable
            icon: "\u{F0A7A}"; confirm: true
            onActivated: Svc.Phone.unpair(card.d.id)
        }
    }
}
