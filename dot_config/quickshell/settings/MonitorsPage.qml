import QtQuick
import QtQuick.Layouts
import "../theme.js" as Theme
import "../services" as Svc
import "controls"

// Monitors: a to-scale sketch of the layout, then one card per monitor
// (on/off, mode, scale, rotation, adaptive sync, ◀ ▶ order). Every change applies
// at once and asks "Keep?" for 15 s, else it goes back (services/Monitors.qml).
Page {
    id: page
    title: "Monitors"
    subtitle: "Changes apply at once and go back after 15 s unless you keep them"

    Component.onCompleted: Svc.Monitors.refresh()

    readonly property var scales: [1, 1.25, 1.5, 1.75, 2]
    readonly property var rotations: ["0°", "90°", "180°", "270°"]

    // ── Keep / revert ──
    Rectangle {
        visible: Svc.Monitors.pending
        Layout.fillWidth: true
        implicitHeight: 44
        radius: Theme.radiusInner
        color: Qt.alpha(Theme.accent, 0.14)
        border.width: 1
        border.color: Theme.accent
        RowLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 8 }
            spacing: 8
            Text {
                Layout.fillWidth: true
                text: "Keep these settings? Going back in " + Svc.Monitors.countdown + " s"
                font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                color: Theme.fgMain
            }
            SmallButton { label: "Revert"; onClicked: Svc.Monitors.revert() }
            SmallButton { label: "Keep"; accent: true; onClicked: Svc.Monitors.keep() }
        }
    }

    // ── Layout sketch ──
    Item {
        id: sketch
        Layout.fillWidth: true
        implicitHeight: 90
        readonly property var on: Svc.Monitors.list.filter(m => m.enabled)
        readonly property real total: on.reduce((a, m) => a + Svc.Monitors.logicalWidth(m), 0)
        readonly property real k: total > 0 ? Math.min(width / total, 0.06) : 0
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4
            Repeater {
                model: sketch.on
                Rectangle {
                    required property var modelData
                    required property int index
                    readonly property var size: modelData.mode.split("@")[0].split("x").map(Number)
                    width: Svc.Monitors.logicalWidth(modelData) * sketch.k
                    height: (modelData.transform % 2 ? size[0] : size[1]) / modelData.scale * sketch.k
                    radius: Theme.radiusInner
                    color: Theme.bgItem
                    border.width: 1
                    border.color: Theme.border
                    Column {
                        anchors.centerIn: parent
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: index + 1; font.family: Theme.textFont; font.pixelSize: 16; font.weight: 700; color: Theme.accent }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; font.family: Theme.textFont; font.pixelSize: 11; color: Theme.fgMuted }
                    }
                }
            }
        }
    }

    // ── One card per monitor ──
    Repeater {
        model: Svc.Monitors.list
        delegate: Rectangle {
            id: card
            required property var modelData
            required property int index
            readonly property var m: modelData
            readonly property int enabledCount: Svc.Monitors.list.filter(x => x.enabled).length

            Layout.fillWidth: true
            implicitHeight: body.implicitHeight + 20
            radius: Theme.radiusInner
            color: Theme.subtleFill

            ColumnLayout {
                id: body
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                spacing: 8

                // Header: number, name, model, order, on/off
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text {
                        text: card.m.enabled ? (card.index + 1) + "" : "–"
                        font.family: Theme.textFont; font.pixelSize: 16; font.weight: 700
                        color: card.m.enabled ? Theme.accent : Theme.fgMuted
                    }
                    Text {
                        text: card.m.name
                        font.family: Theme.textFont; font.pixelSize: 14; font.weight: 700
                        color: Theme.fgMain
                    }
                    Text {
                        Layout.fillWidth: true
                        text: card.m.desc
                        elide: Text.ElideRight
                        font.family: Theme.textFont; font.pixelSize: 12
                        color: Theme.fgMuted
                    }
                    SmallButton {
                        visible: card.m.enabled && card.enabledCount > 1
                        label: "◀"; enabled: card.index > 0
                        onClicked: Svc.Monitors.move(card.m.name, -1)
                    }
                    SmallButton {
                        visible: card.m.enabled && card.enabledCount > 1
                        label: "▶"; enabled: card.index < card.enabledCount - 1
                        onClicked: Svc.Monitors.move(card.m.name, 1)
                    }
                    SmallButton {
                        // The last screen that is on can't be turned off
                        label: card.m.enabled ? "On" : "Off"
                        accent: card.m.enabled
                        enabled: !card.m.enabled || card.enabledCount > 1
                        onClicked: Svc.Monitors.change(card.m.name, { enabled: !card.m.enabled })
                    }
                }

                // Mode: every one the monitor offers
                Flow {
                    visible: card.m.enabled
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: card.m.modes
                        SmallButton {
                            required property string modelData
                            readonly property var parts: modelData.split("@")
                            label: parts[0].replace("x", "×") + " " + Math.round(Number(parts[1])) + " Hz"
                            accent: Math.abs(Number(parts[1]) - Number(card.m.mode.split("@")[1])) < 0.05
                                    && parts[0] === card.m.mode.split("@")[0]
                            onClicked: if (!accent) Svc.Monitors.change(card.m.name, { mode: modelData })
                        }
                    }
                }

                RowLayout {
                    visible: card.m.enabled
                    Layout.fillWidth: true
                    spacing: 12
                    Text { text: "Scale"; font.family: Theme.textFont; font.pixelSize: 12; color: Theme.fgMuted }
                    Repeater {
                        model: page.scales
                        SmallButton {
                            required property real modelData
                            label: modelData + "×"
                            accent: Math.abs(card.m.scale - modelData) < 0.01
                            onClicked: if (!accent) Svc.Monitors.change(card.m.name, { scale: modelData })
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Text { text: "Rotation"; font.family: Theme.textFont; font.pixelSize: 12; color: Theme.fgMuted }
                    Repeater {
                        model: page.rotations
                        SmallButton {
                            required property string modelData
                            required property int index
                            label: modelData
                            accent: card.m.transform === index
                            onClicked: if (!accent) Svc.Monitors.change(card.m.name, { transform: index })
                        }
                    }
                }

                RowLayout {
                    visible: card.m.enabled
                    Layout.fillWidth: true
                    spacing: 8
                    SmallButton {
                        label: card.m.vrr ? "Adaptive sync: on" : "Adaptive sync: off"
                        accent: card.m.vrr
                        onClicked: Svc.Monitors.change(card.m.name, { vrr: !card.m.vrr })
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "(FreeSync / VRR; only if the monitor supports it)"
                        font.family: Theme.textFont; font.pixelSize: 11
                        color: Theme.fgMuted
                    }
                }
            }
        }
    }

    // ── Reset ──
    RowLayout {
        visible: Svc.Monitors.saved && !Svc.Monitors.pending
        Layout.fillWidth: true
        Text {
            Layout.fillWidth: true
            text: "Saved in ~/.config/hypr/monitors.lua"
            font.family: Theme.textFont; font.pixelSize: 11
            color: Theme.fgMuted
        }
        SmallButton { label: "Reset to the host file"; onClicked: Svc.Monitors.resetAll() }
    }

    // A compact flat button: grey, or accent-filled when `accent`
    component SmallButton: Rectangle {
        id: btn
        property string label
        property bool accent: false
        signal clicked()
        implicitWidth: txt.implicitWidth + 16
        implicitHeight: 26
        radius: Theme.radiusInner
        opacity: enabled ? 1 : 0.35
        color: accent ? Theme.accent : (mouse.containsMouse && enabled ? Theme.bgItemHover : Theme.bgItem)
        Text {
            id: txt
            anchors.centerIn: parent
            text: btn.label
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: btn.accent ? 700 : 500
            color: btn.accent ? Theme.fgOnAccent : Theme.fgMain
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (btn.enabled) btn.clicked()
        }
    }
}
