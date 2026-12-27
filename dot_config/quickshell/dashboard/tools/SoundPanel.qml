import QtQuick
import Quickshell.Services.Pipewire
import "../../theme.js" as Theme
import ".."

// Quick sound settings: click an output or microphone to use it, volume and
// mute per app that plays sound. More (150 %, device volumes) in Settings → Audio.
Flickable {
    id: root
    contentHeight: col.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio)
    function ofClass(c) { return nodes.filter(n => n.properties["media.class"] === c) }
    PwObjectTracker { objects: root.nodes }

    component Header: Text {
        font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
        color: Theme.fgMuted
    }
    component Device: Rectangle {
        id: dev
        required property var modelData
        property bool on: false
        property string icon
        signal picked()
        width: col.width
        height: 28
        radius: Theme.radiusInner
        color: on ? Theme.accent : (devMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem)
        Text {
            id: devIcon
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            text: dev.icon
            font.family: Theme.iconFont; font.pixelSize: 13
            color: dev.on ? Theme.fgOnAccent : Theme.fgMuted
        }
        Text {
            anchors { left: devIcon.right; leftMargin: 8; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            text: dev.modelData.description || dev.modelData.nickname || dev.modelData.name
            elide: Text.ElideRight
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: dev.on ? 700 : 500
            color: dev.on ? Theme.fgOnAccent : Theme.fgMain
        }
        MouseArea { id: devMouse; anchors.fill: parent; hoverEnabled: true; onClicked: dev.picked() }
    }

    Column {
        id: col
        width: root.width
        spacing: 6

        Header { text: "Output" }
        Repeater {
            model: root.ofClass("Audio/Sink")
            Device {
                icon: "\u{F04C3}"
                on: Pipewire.defaultAudioSink === modelData
                onPicked: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
        Header { text: "Microphone"; topPadding: 6 }
        Repeater {
            model: root.ofClass("Audio/Source")
            Device {
                icon: "\u{F036C}"
                on: Pipewire.defaultAudioSource === modelData
                onPicked: Pipewire.preferredDefaultAudioSource = modelData
            }
        }
        Header { text: "Apps"; topPadding: 6 }
        Text {
            visible: apps.count === 0
            text: "No app is playing sound"
            font.family: Theme.textFont; font.pixelSize: 12
            color: Theme.fgMuted
        }
        Repeater {
            id: apps
            model: root.ofClass("Stream/Output/Audio")
            Column {
                id: app
                required property var modelData
                readonly property string name: modelData.properties["application.name"] || modelData.name
                readonly property string media: modelData.properties["media.name"] || ""
                width: col.width
                Text {
                    width: parent.width
                    text: app.name + (app.media && app.media !== app.name ? "  " + app.media : "")
                    elide: Text.ElideRight
                    font.family: Theme.textFont; font.pixelSize: 12; font.weight: 500
                    color: Theme.fgMain
                }
                VolumeSlider { node: app.modelData; height: 28; icon: "\u{F057E}"; mutedIcon: "\u{F0581}" }
            }
        }
    }
}
