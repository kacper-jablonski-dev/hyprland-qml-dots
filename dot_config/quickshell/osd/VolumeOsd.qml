import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "../theme.js" as Theme
import "../utils"

// Volume OSD: a small card at the bottom centre of the focused monitor that
// shows the output level (or "Microphone muted/on") for 1.5 s after a change.
// Event-driven: it listens to PipeWire, nothing polls.
PanelWindow {
    id: win
    screen: {
        const m = Hyprland.focusedMonitor
        return (m && Quickshell.screens.find(s => s.name === m.name)) || Quickshell.screens[0]
    }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property int percent: sink?.audio ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool muted: sink?.audio?.muted ?? false

    // "volume" or "mic": what the card shows
    property string mode: "volume"
    property bool shown: false
    // Ignore the values PipeWire reports at startup and after a device switch
    property bool armed: false

    PwObjectTracker { objects: [win.sink, win.source] }

    Timer { id: arm; interval: 1000; running: true; onTriggered: win.armed = true }
    onSinkChanged: { armed = false; arm.restart() }
    onSourceChanged: { armed = false; arm.restart() }

    function show(what) {
        if (!armed) return
        mode = what
        shown = true
        hideTimer.restart()
    }
    Timer { id: hideTimer; interval: 1500; onTriggered: win.shown = false }

    Connections {
        target: win.sink?.audio ?? null
        function onVolumesChanged() { win.show("volume") }
        function onMutedChanged()   { win.show("volume") }
    }
    Connections {
        target: win.source?.audio ?? null
        function onMutedChanged()   { win.show("mic") }
    }

    visible: shown || card.opacity > 0
    anchors.bottom: true
    margins.bottom: 90
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 300
    implicitHeight: 56
    color: "transparent"
    mask: Region {}                       // click-through
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-osd"  // blurred like the bar

    Rectangle {
        id: card
        anchors.fill: parent
        radius: height / 2
        color: Colors.bg
        border.width: 1
        border.color: Theme.border
        opacity: win.shown ? 1 : 0
        scale: win.shown ? 1 : 0.92
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

        readonly property bool micMuted: win.source?.audio?.muted ?? false
        readonly property bool dim: win.mode === "volume" ? win.muted : micMuted

        // Icon
        Text {
            id: icon
            anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
            width: 24
            horizontalAlignment: Text.AlignHCenter
            text: win.mode === "mic"
                  ? (card.micMuted ? "\u{F036D}" : "\u{F036C}")
                  : (win.muted ? "\u{F0581}" : win.percent < 34 ? "\u{F057F}" : win.percent < 67 ? "\u{F0580}" : "\u{F057E}")
            font.family: Theme.iconFont
            font.pixelSize: 20
            color: card.dim ? Theme.fgMuted : Theme.accent
        }

        // Volume: level bar + percent
        Item {
            visible: win.mode === "volume"
            anchors { left: icon.right; leftMargin: 14; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
            height: 24

            Rectangle {
                id: track
                anchors { left: parent.left; right: label.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                height: 8; radius: 4
                color: Theme.bgItem
                Rectangle {
                    height: parent.height; radius: parent.radius
                    width: parent.width * Math.min(1, win.percent / 100)
                    color: card.dim ? Theme.fgMuted : Theme.accent
                    Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }
            }
            Text {
                id: label
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 40
                horizontalAlignment: Text.AlignRight
                text: win.muted ? "Muted" : win.percent + "%"
                font.family: Theme.textFont
                font.pixelSize: 14
                font.weight: 700
                color: card.dim ? Theme.fgMuted : Theme.fgMain
            }
        }

        // Microphone: one line of text
        Text {
            visible: win.mode === "mic"
            anchors { left: icon.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
            text: card.micMuted ? "Microphone muted" : "Microphone on"
            font.family: Theme.textFont
            font.pixelSize: 14
            font.weight: 700
            color: card.dim ? Theme.fgMuted : Theme.fgMain
        }
    }
}
