import QtQuick
import Quickshell.Services.Pipewire
import "../theme.js" as Theme

// One PipeWire node's volume: mute button, a draggable bar (click, drag or
// scroll), the percentage. Capped at 100 %.
Item {
    id: root
    required property var node          // PwNode (sink, source or an app's stream)
    signal rightClicked()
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
        width: 24; height: 24; radius: 12
        color: muteMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem
        Text {
            anchors.centerIn: parent
            text: root.muted ? root.mutedIcon : root.icon
            font.family: Theme.iconFont
            font.pixelSize: 13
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
        anchors { left: muteBtn.right; right: pct.left; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
        height: 20
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 4; radius: 2
            color: Theme.bgItem
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(4, parent.width * root.volume); height: 4; radius: 2
            color: root.muted ? Theme.fgMuted : Theme.accent
        }
        Rectangle {    // knob
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - width, parent.width * root.volume - width / 2))
            width: 12; height: 12; radius: 6
            color: root.muted ? Theme.fgMuted : Theme.accent
            Behavior on scale { NumberAnimation { duration: 100 } }
        }
        MouseArea {
            id: drag
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: e => { if (e.button === Qt.RightButton) root.rightClicked(); else root.set(e.x / width) }
            onPositionChanged: e => { if (e.buttons & Qt.LeftButton) root.set(e.x / width) }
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
