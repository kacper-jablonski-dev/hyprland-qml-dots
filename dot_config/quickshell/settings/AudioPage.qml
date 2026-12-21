import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import "../theme.js" as Theme
import "controls"

// Outputs, inputs and apps: pick the default device, set volumes, mute.
Page {
    id: page
    title: "Audio"

    // By PipeWire media class: apps that play sound, not recorders like the bar's cava
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio)
    function cls(n) { return n.properties["media.class"] ?? "" }
    readonly property var outputs: nodes.filter(n => cls(n) === "Audio/Sink")
    readonly property var inputs: nodes.filter(n => cls(n) === "Audio/Source")
    readonly property var apps: nodes.filter(n => cls(n) === "Stream/Output/Audio")
    PwObjectTracker { objects: page.nodes }

    function nodeName(n) {
        if (n.isStream) {
            const app = n.properties["application.name"] || n.name
            const media = n.properties["media.name"] || ""
            return media && media !== app ? app + " · " + media : app
        }
        return n.description || n.nickname || n.name
    }

    component DeviceRow: Rectangle {
        id: row
        required property var node
        property bool isDefault: false
        property bool pickable: true
        signal picked()

        Layout.fillWidth: true
        implicitHeight: content.implicitHeight + 20   // sized by its content: name row + slider row
        radius: Theme.radiusInner
        color: Theme.subtleFill
        border.width: 1
        border.color: isDefault ? Qt.alpha(Theme.accent, 0.35) : "transparent"

        ColumnLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 12; rightMargin: 12; topMargin: 10 }
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                // Default marker / pick button
                Rectangle {
                    visible: row.pickable
                    width: 18; height: 18; radius: 9
                    color: "transparent"
                    border.width: 2
                    border.color: row.isDefault ? Theme.accent : Theme.fgMuted
                    Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: Theme.accent; visible: row.isDefault }
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: row.picked() }
                }
                Text {
                    Layout.fillWidth: true
                    text: page.nodeName(row.node)
                    elide: Text.ElideRight
                    font.family: Theme.textFont; font.pixelSize: 14
                    font.weight: row.isDefault ? 800 : 500
                    color: row.isDefault ? Theme.accent : Theme.fgMain
                    MouseArea { anchors.fill: parent; enabled: row.pickable; cursorShape: row.pickable ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: row.picked() }
                }
                Text {
                    text: Math.round((row.node.audio?.volume ?? 0) * 100) + " %"
                    font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
                    color: Theme.fgMuted
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    readonly property bool muted: row.node.audio?.muted ?? false
                    text: muted ? "\u{F075F}" : (row.node.isSink || row.node.isStream ? "\u{F057E}" : "\u{F036C}")
                    font.family: Theme.iconFont; font.pixelSize: 18
                    color: muted ? Theme.accentRed : Theme.fgMuted
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (row.node.audio) row.node.audio.muted = !row.node.audio.muted
                    }
                }
                TrackSlider {
                    Layout.fillWidth: true
                    from: 0; to: 150; stepSize: 1
                    value: Math.round((row.node.audio?.volume ?? 0) * 100)
                    fillColor: (row.node.audio?.muted ?? false) ? Theme.fgMuted : Theme.accent
                    onMoved: v => { if (row.node.audio) row.node.audio.volume = v / 100 }
                }
            }
        }
    }

    SectionHeader { text: "Output"; variant: "label"; Layout.topMargin: 6 }
    Repeater {
        model: page.outputs
        delegate: DeviceRow {
            required property var modelData
            node: modelData
            isDefault: Pipewire.defaultAudioSink === modelData
            onPicked: Pipewire.preferredDefaultAudioSink = modelData
        }
    }

    SectionHeader { text: "Input"; variant: "label"; Layout.topMargin: 10 }
    Repeater {
        model: page.inputs
        delegate: DeviceRow {
            required property var modelData
            node: modelData
            isDefault: Pipewire.defaultAudioSource === modelData
            onPicked: Pipewire.preferredDefaultAudioSource = modelData
        }
    }

    SectionHeader { text: "Apps"; variant: "label"; Layout.topMargin: 10 }
    Text {
        visible: page.apps.length === 0
        text: "No app is playing sound."
        font.family: Theme.textFont; font.pixelSize: 12; color: Theme.fgMuted
    }
    Repeater {
        model: page.apps
        delegate: DeviceRow {
            required property var modelData
            node: modelData
            pickable: false
        }
    }
}
