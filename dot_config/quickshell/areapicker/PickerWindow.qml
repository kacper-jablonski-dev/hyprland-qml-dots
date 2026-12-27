// Based on modules/areapicker/PickerWindow.qml from quickshell-dots by Juliuszjk
// (github.com/Juliuszjk/quickshell-dots), AGPL-3.0. Changed: one window per
// monitor with one selection across all of them, no window picking, letting go
// of the mouse acts at once, flat look, no animations.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../theme.js" as Theme
import "../services" as Svc

// The frozen picture of one monitor with the picker on top. Drag = area
// (it may cross monitors), Enter = the whole monitor.
// Tab or 1–5 change what happens with it, Esc or right click cancels.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "black"
    WlrLayershell.layer: WlrLayer.Overlay
    // slurp's namespace: hyprland.lua keeps popups open on clicks while it exists
    WlrLayershell.namespace: "selection"
    WlrLayershell.keyboardFocus: Svc.AreaPicker.keyScreen === screen.name
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // This monitor's view of the selection (may lie partly or fully outside)
    readonly property bool selecting: Svc.AreaPicker.selecting
    readonly property real left:   Math.max(0, Math.min(width,  Svc.AreaPicker.sx - screen.x))
    readonly property real top:    Math.max(0, Math.min(height, Svc.AreaPicker.sy - screen.y))
    readonly property real right:  Math.max(0, Math.min(width,  Svc.AreaPicker.sx + Svc.AreaPicker.sw - screen.x))
    readonly property real bottom: Math.max(0, Math.min(height, Svc.AreaPicker.sy + Svc.AreaPicker.sh - screen.y))
    readonly property bool hasHole: selecting && right > left && bottom > top

    Image {
        anchors.fill: parent
        source: "file://" + Svc.AreaPicker.frames + win.screen.name + ".ppm"
        cache: false
        smooth: false
    }

    // Dimmed everywhere but the selection: four strips around it
    component Dim: Rectangle { color: Qt.rgba(0, 0, 0, win.selecting ? 0.45 : 0.3) }
    Dim { x: 0; y: 0; width: parent.width; height: win.hasHole ? win.top : parent.height }
    Dim { visible: win.hasHole; x: 0; y: win.bottom; width: parent.width; height: parent.height - win.bottom }
    Dim { visible: win.hasHole; x: 0; y: win.top; width: win.left; height: win.bottom - win.top }
    Dim { visible: win.hasHole; x: win.right; y: win.top; width: parent.width - win.right; height: win.bottom - win.top }

    Rectangle {          // outline just outside the area; runs on over the monitor edges
        visible: win.hasHole
        x: Svc.AreaPicker.sx - win.screen.x - 1
        y: Svc.AreaPicker.sy - win.screen.y - 1
        width: Svc.AreaPicker.sw + 2
        height: Svc.AreaPicker.sh + 2
        color: "transparent"
        border { width: 1; color: Theme.accent }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        // While the button is held the coordinates go on past this monitor's edges
        onPressed: e => {
            if (e.button === Qt.RightButton) Svc.AreaPicker.cancel()
            else Svc.AreaPicker.begin(win.screen.x + e.x, win.screen.y + e.y)
        }
        onPositionChanged: e => {
            if (Svc.AreaPicker.selecting) Svc.AreaPicker.moveTo(win.screen.x + e.x, win.screen.y + e.y)
        }
        onReleased: e => { if (e.button === Qt.LeftButton) Svc.AreaPicker.finish() }
        onCanceled: Svc.AreaPicker.selecting = false
    }

    // Size, by the pointer, on the monitor the pointer is on
    Rectangle {
        readonly property real cx: Svc.AreaPicker.bx - win.screen.x
        readonly property real cy: Svc.AreaPicker.by - win.screen.y
        visible: win.selecting && Svc.AreaPicker.sw > 2 && Svc.AreaPicker.sh > 2
                 && cx >= 0 && cx < win.width && cy >= 0 && cy < win.height
        x: Math.max(0, Math.min(cx + 12, win.width - width))
        y: cy + 12 + height <= win.height ? cy + 12 : cy - 12 - height
        width: label.implicitWidth + 12
        height: 22
        radius: Theme.radiusInner
        color: Theme.accent
        Text {
            id: label
            anchors.centerIn: parent
            text: Math.round(Svc.AreaPicker.sw) + " × " + Math.round(Svc.AreaPicker.sh)
            font { family: Theme.textFont; pixelSize: 12; weight: 600 }
            color: Theme.fgOnAccent
        }
    }

    // Actions, bottom centre of every monitor; gone while dragging
    Rectangle {
        visible: !win.selecting
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 }
        width: bar.implicitWidth + 12
        height: 64
        color: Theme.bgCard
        border { width: 1; color: Theme.accent }

        MouseArea { anchors.fill: parent; hoverEnabled: true }   // no selection from here

        Column {
            id: bar
            anchors.centerIn: parent
            spacing: 6
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4
                Repeater {
                    model: Svc.AreaPicker.actions
                    Rectangle {
                        id: chip
                        required property var modelData
                        required property int index
                        readonly property bool on: Svc.AreaPicker.action === modelData.id
                        readonly property color fg: on ? Theme.fgOnAccent : Theme.fgMain
                        width: chipRow.implicitWidth + 16
                        height: 28
                        radius: Theme.radiusInner
                        color: on ? Theme.accent : chipMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem
                        Row {
                            id: chipRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: chip.modelData.icon
                                font { family: Theme.iconFont; pixelSize: 14 }
                                color: chip.fg
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: (chip.index + 1) + " " + chip.modelData.label
                                font { family: Theme.textFont; pixelSize: 12; weight: 600 }
                                color: chip.fg
                            }
                        }
                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: Svc.AreaPicker.action = chip.modelData.id
                        }
                    }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Drag an area, also across monitors · Enter this monitor · Esc cancel"
                font { family: Theme.textFont; pixelSize: 11 }
                color: Theme.fgMuted
            }
        }
    }

    Item {
        focus: true
        Keys.onPressed: e => {
            const n = e.key - Qt.Key_1
            e.accepted = true
            if (e.key === Qt.Key_Escape) Svc.AreaPicker.cancel()
            else if (e.key === Qt.Key_Tab) Svc.AreaPicker.cycle(1)
            else if (e.key === Qt.Key_Backtab) Svc.AreaPicker.cycle(-1)
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                // The monitor the pointer is on now, else the one with the keyboard
                const name = Hyprland.focusedMonitor?.name ?? win.screen.name
                const s = Quickshell.screens.find(x => x.name === name) ?? win.screen
                Svc.AreaPicker.take(s.x, s.y, s.width, s.height)
            }
            else if (n >= 0 && n < Svc.AreaPicker.actions.length) Svc.AreaPicker.action = Svc.AreaPicker.actions[n].id
            else e.accepted = false
        }
    }
}
