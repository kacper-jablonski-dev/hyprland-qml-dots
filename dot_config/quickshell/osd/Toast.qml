import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../theme.js" as Theme
import "../utils"
import "../services" as Svc

// Toast: one short state message (Svc.Toasts.current) on the focused monitor,
// just above the volume OSD so both can show at once. Accent chip for "on"
// states, grey for "off". Click-through; a new toast replaces the text in place.
PanelWindow {
    id: win
    screen: {
        const m = Hyprland.focusedMonitor
        return (m && Quickshell.screens.find(s => s.name === m.name)) || Quickshell.screens[0]
    }

    readonly property bool open: Svc.Toasts.current !== null
    // Last shown toast, kept while it fades out
    property var shown: ({ icon: "", title: "", detail: "", on: true })
    Connections {
        target: Svc.Toasts
        function onSerialChanged() { if (Svc.Toasts.current) win.shown = Svc.Toasts.current }
    }

    visible: open || card.opacity > 0
    anchors.bottom: true
    margins.bottom: 90 + 36 + 8           // volume OSD: 90 from the bottom, 36 tall
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: Math.min(row.implicitWidth + 16, 480)
    implicitHeight: 30
    color: "transparent"
    mask: Region {}                       // click-through
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-toast"

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.radiusInner
        color: Colors.bg
        border.width: 1
        border.color: win.shown.on ? Theme.accent : Theme.border
        opacity: win.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }

        Row {
            id: row
            x: 5
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 20; height: 20
                radius: Theme.radiusInner
                color: win.shown.on ? Theme.accent : Theme.bgItem
                Text {
                    anchors.centerIn: parent
                    text: win.shown.icon
                    font.family: Theme.iconFont
                    font.pixelSize: 13
                    color: win.shown.on ? Theme.fgOnAccent : Theme.fgMuted
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 260)
                text: win.shown.title
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: Theme.textFont
                font.pixelSize: 12
                font.weight: 700
                color: Theme.fgMain
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: text !== ""
                width: Math.min(implicitWidth, 160)
                text: win.shown.detail
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: Theme.textFont
                font.pixelSize: 12
                color: Theme.fgMuted
            }
        }
    }
}
