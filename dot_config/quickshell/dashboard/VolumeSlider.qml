import QtQuick
import Quickshell.Services.Pipewire
import "../theme.js" as Theme

// One PipeWire node's volume: mute button, a draggable bar (click, drag or
// scroll), the percentage. Capped at 100 %.
Item {
    id: root
    required property var node          // PwNode (sink or source)
    property string icon
    property string mutedIcon
    readonly property var audio: node?.audio ?? null
    readonly property real volume: audio ? Math.min(1, audio.volume) : 0
    readonly property bool muted: audio?.muted ?? true

    PwObjectTracker { objects: [root.node] }

    width: parent ? parent.width : 340
    height: 36

    function set(v) { if (audio) audio.volume = Math.max(0, Math.min(1, v)) }

    // Mute button
    Rectangle {
        id: muteBtn
        anchors.verticalCenter: parent.verticalCenter
        width: 36; height: 36; radius: 18
        color: muteMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem
        Text {
            anchors.centerIn: parent
            text: root.muted ? root.mutedIcon : root.icon
            font.family: Theme.iconFont
            font.pixelSize: 17
            color: root.muted ? Theme.fgMuted : Theme.accent
        }
        MouseArea {
            id: muteMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: if (root.audio) root.audio.muted = !root.audio.muted
        }
    }

    // Track
    Item {
        id: track
        anchors { left: muteBtn.right; right: pct.left; leftMargin: 12; rightMargin: 10; verticalCenter: parent.verticalCenter }
        height: 20
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 8; radius: 4
            color: Theme.bgItem
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(8, parent.width * root.volume); height: 8; radius: 4
            color: root.muted ? Theme.fgMuted : Theme.accent
        }
        Rectangle {    // knob
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - width, parent.width * root.volume - width / 2))
            width: 16; height: 16; radius: 8
            color: root.muted ? Theme.fgMuted : Theme.accent
            scale: drag.pressed || drag.containsMouse ? 1.15 : 1
            Behavior on scale { NumberAnimation { duration: 100 } }
        }
        MouseArea {
            id: drag
            anchors.fill: parent
            hoverEnabled: true
            onPressed: e => root.set(e.x / width)
            onPositionChanged: e => { if (pressed) root.set(e.x / width) }
            onWheel: w => root.set(root.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }

    Text {
        id: pct
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 40
        horizontalAlignment: Text.AlignRight
        text: Math.round(root.volume * 100) + "%"
        font.family: Theme.textFont
        font.pixelSize: 13
        font.weight: 600
        color: root.muted ? Theme.fgMuted : Theme.fgMain
    }
}
