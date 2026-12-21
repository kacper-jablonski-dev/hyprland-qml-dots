import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Io
import "../theme.js" as Theme
import "../utils"

// Volume/brightness OSD: a small card at the bottom centre of the focused
// monitor that shows the output level, "Microphone muted/on" or the screen
// brightness for 1.5 s after a change. Event-driven, nothing polls: volume
// and mic come from PipeWire; brightness from `qs ipc call osd brightness`,
// which the Hyprland brightness keys run after brightnessctl.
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

    // Screen brightness as brightnessctl -e4 sees it (perceived, not raw)
    property int brightness: 0

    // "volume", "mic" or "brightness": what the card shows
    property string mode: "volume"
    property bool shown: false
    // Ignore the values PipeWire reports at startup and after a device switch
    property bool armed: false

    PwObjectTracker { objects: [win.sink, win.source] }

    Timer { id: arm; interval: 1000; running: true; onTriggered: win.armed = true }
    onSinkChanged: { armed = false; arm.restart() }
    onSourceChanged: { armed = false; arm.restart() }

    function show(what) {
        if (!armed && what !== "brightness") return
        mode = what
        shown = true
        hideTimer.restart()
    }
    // brightnessctl -m: device,class,current,percent,max. Same device the keys
    // just changed; inverse of its -e4 curve so 5% key steps read as 5%.
    Process {
        id: brightRead
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split("\n")[0].split(",")
                const cur = Number(f[2]), max = Number(f[4])
                if (!(max > 0)) return
                win.brightness = Math.round(Math.pow(cur / max, 1 / 4) * 100)
                win.show("brightness")
            }
        }
    }
    IpcHandler {
        target: "osd"
        function brightness(): void { brightRead.running = true }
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
    implicitWidth: 260
    implicitHeight: 30
    color: "transparent"
    mask: Region {}                       // click-through
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-osd"  // blurred like the bar

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.radiusInner
        color: Colors.bg
        border.width: 1
        border.color: Theme.border
        opacity: win.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        readonly property bool micMuted: win.source?.audio?.muted ?? false
        readonly property bool dim: win.mode === "volume" ? win.muted
                                  : win.mode === "mic" ? micMuted : false
        readonly property int level: win.mode === "brightness" ? win.brightness : win.percent

        // Icon
        Text {
            id: icon
            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
            width: 18
            horizontalAlignment: Text.AlignHCenter
            text: win.mode === "mic"
                  ? (card.micMuted ? "\u{F036D}" : "\u{F036C}")
                  : win.mode === "brightness"
                  ? (win.brightness < 34 ? "\u{F00DE}" : win.brightness < 67 ? "\u{F00DF}" : "\u{F00E0}")
                  : (win.muted ? "\u{F0581}" : win.percent < 34 ? "\u{F057F}" : win.percent < 67 ? "\u{F0580}" : "\u{F057E}")
            font.family: Theme.iconFont
            font.pixelSize: 15
            color: card.dim ? Theme.fgMuted : Theme.accent
        }

        // Volume / brightness: level bar + percent
        Item {
            visible: win.mode !== "mic"
            anchors { left: icon.right; leftMargin: 10; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            height: 24

            Rectangle {
                id: track
                anchors { left: parent.left; right: label.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                height: 4; radius: 2
                color: Theme.bgItem
                Rectangle {
                    height: parent.height; radius: parent.radius
                    width: parent.width * Math.min(1, card.level / 100)
                    color: card.dim ? Theme.fgMuted : Theme.accent
                    Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }
            }
            Text {
                id: label
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 36
                horizontalAlignment: Text.AlignRight
                text: win.mode === "volume" && win.muted ? "Muted" : card.level + "%"
                font.family: Theme.textFont
                font.pixelSize: 12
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
            font.pixelSize: 12
            font.weight: 700
            color: card.dim ? Theme.fgMuted : Theme.fgMain
        }
    }
}
