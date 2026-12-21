// Adapted from quickshell-dots by Juliuszjk (github.com/Juliuszjk/quickshell-dots),
// AGPL-3.0: modules/bar/components/Workspaces.qml. Removed the hover preview, the
// voice slot and BarStyle; flat chips since the utilitarian restyle (2026-12-20).
// Nine workspaces in one block per monitor, a thin separator between blocks:
// 3 monitors 1-3 | 4-6 | 7-9 (hosts/desktop.lua pins them), 2 monitors 1-5 | 6-9,
// 1 monitor no separators. Workspaces of another monitor's block are dimmed.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../theme.js" as Theme
import "../services" as Svc
import "../utils"

Item {
    id: wsRoot
    required property var screen
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property int activeWsId: monitor?.activeWorkspace?.id ?? 0

    implicitWidth:  wsContainer.width
    implicitHeight: wsContainer.height

    // First workspace of each block after the first, by monitor count
    readonly property var blockStarts: {
        const n = Quickshell.screens.length
        return n >= 3 ? [4, 7] : n === 2 ? [6] : []
    }
    // Which block a workspace is in (0-based), and which block is this monitor's
    // (screens counted left to right)
    function blockOf(id) { return blockStarts.filter(b => id >= b).length }
    readonly property int myBlock: {
        const xs = Quickshell.screens.slice().sort((a, b) => a.x - b.x)
        return Math.max(0, xs.indexOf(screen))
    }

    // No container: the bar strip is the background. Each workspace is a 22 px
    // chip: its number, then the icons of its windows. Active = accent fill.
    Row {
        id: wsContainer
        anchors.left:           parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Repeater {
            id: wsRepeater
            model: 9

            Item {
                id: wsDelegate
                required property int index
                property int  wsId:       index + 1
                property bool isActive:   wsRoot.activeWsId === wsId
                property var  wsWindows:  Svc.Hypr.wsMap[wsId] ?? []
                property bool hasWindows: wsWindows.length > 0
                // In another monitor's block: dimmed
                property bool elsewhere: wsRoot.blockStarts.length > 0 && wsRoot.blockOf(wsId) !== wsRoot.myBlock
                // Room on the left for the block separator (0 when none)
                readonly property int gap: wsRoot.blockStarts.includes(wsId) ? 9 : 0
                readonly property color fg: isActive ? Theme.fgOnChip : Theme.fgMain

                width:  gap + chip.width
                height: 22
                opacity: elsewhere && !wsPress.containsMouse ? 0.4 : 1.0

                Rectangle {                     // block separator
                    visible: wsDelegate.gap > 0
                    x: (wsDelegate.gap - width) / 2 - 1
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1; height: 14
                    color: Theme.border
                }

                Rectangle {
                    id: chip
                    x: wsDelegate.gap
                    height: 22
                    width: Math.max(22, content.implicitWidth + 14)
                    radius: Theme.radiusInner
                    color: wsDelegate.isActive ? Theme.accent
                         : wsPress.pressed      ? Theme.bgItemHover
                         : wsPress.containsMouse ? Theme.bgItem : "transparent"

                    Row {
                        id: content
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: wsDelegate.wsId
                            font.family: Theme.textFont; font.pixelSize: 12
                            font.weight: wsDelegate.isActive ? 800 : 600
                            color: wsDelegate.isActive || wsDelegate.hasWindows ? wsDelegate.fg : Theme.fgMuted
                        }

                        Repeater {
                            model: wsDelegate.wsWindows
                            Text {
                                required property var modelData
                                property string safeClass: Svc.Hypr.classOf(modelData)
                                                           || String(modelData?.lastIpcObject?.initialClass ?? modelData?.title ?? "")
                                anchors.verticalCenter: parent.verticalCenter
                                text:           Svc.Hypr.getIcon(safeClass, String(modelData?.title ?? ""))
                                font.family:    Icons.fontFor(text)
                                font.pixelSize: 14
                                font.hintingPreference: Font.PreferNoHinting
                                color: modelData.urgent ? (urgentBlink.on ? Theme.accentRed : wsDelegate.fg) : wsDelegate.fg
                                Timer {
                                    id: urgentBlink
                                    property bool on: false
                                    interval: 400; repeat: true
                                    running: modelData.urgent
                                    onTriggered: on = !on
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    id: wsPress
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked:  Hyprland.dispatch(`hl.dsp.focus({ workspace = ${wsDelegate.wsId} })`)
                }
            }
        }
    }
}
