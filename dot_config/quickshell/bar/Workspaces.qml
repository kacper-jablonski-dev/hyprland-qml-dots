// Adapted from quickshell-dots by Juliuszjk (github.com/Juliuszjk/quickshell-dots),
// AGPL-3.0: modules/bar/components/Workspaces.qml. Removed the hover preview, the
// voice slot and BarStyle; the active pill follows THIS monitor's workspace.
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

    Rectangle {
        id: wsContainer
        height: 34
        width:  wsRow.width + 22
        anchors.left:           parent.left
        anchors.verticalCenter: parent.verticalCenter
        radius: 17
        color:  Colors.bg
        clip:   true

        property int hoveredId:   0
        property int pressedId:   0
        property var hoveredItem: hoveredId > 0 ? wsRepeater.itemAt(hoveredId - 1) : null
        property var pressedItem: pressedId > 0 ? wsRepeater.itemAt(pressedId - 1) : null

        Rectangle {
            id: activePill
            property bool ready: false
            property var targetItem: {
                const _dep = wsRepeater.count
                return wsRoot.activeWsId > 0 ? wsRepeater.itemAt(wsRoot.activeWsId - 1) : null
            }
            x:      targetItem ? wsRow.x + targetItem.x + targetItem.gap : 0
            width:  targetItem ? targetItem.width - targetItem.gap : 0
            height: 22
            anchors.verticalCenter: parent.verticalCenter
            radius: 13
            color:  Theme.accent
            visible: targetItem !== null

            onTargetItemChanged: if (!ready && targetItem) ready = true

            Behavior on x     { enabled: activePill.ready; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            Behavior on width { enabled: activePill.ready; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }

        Item {
            anchors.fill: parent
            visible: wsContainer.hoveredId > 0 && wsContainer.hoveredId !== wsRoot.activeWsId
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Rectangle {
                property var t: wsContainer.hoveredItem
                x:      t ? wsRow.x + t.x + t.gap : 0
                width:  t ? t.width - t.gap : 0
                height: 25
                anchors.verticalCenter: parent.verticalCenter
                radius: 13
                gradient: Gradient {
                    GradientStop { position: 0.0;  color: Colors.hoverPill }
                    GradientStop { position: 0.45; color: Colors.hoverPillStrong }
                    GradientStop { position: 1.0;  color: Colors.hoverPill }
                }
                Behavior on x     { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.10 } }
                Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }
            }
        }

        Item {
            anchors.fill: parent
            visible: wsContainer.pressedId > 0
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
            Rectangle {
                property var t: wsContainer.pressedItem
                x:      t ? wsRow.x + t.x + t.gap : 0
                width:  t ? t.width - t.gap : 0
                height: 25
                anchors.verticalCenter: parent.verticalCenter
                radius: 13
                color:  Theme.fgMain
                opacity: 0.10
                Behavior on x     { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
        }

        Row {
            id: wsRow
            anchors.centerIn: parent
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
                    property int  winCount:   wsWindows.length
                    property bool hasWindows: winCount > 0
                    // In another monitor's block: dimmed
                    property bool elsewhere: wsRoot.blockStarts.length > 0 && wsRoot.blockOf(wsId) !== wsRoot.myBlock
                    // Room on the left for the block separator (0 when none)
                    readonly property int gap: wsRoot.blockStarts.includes(wsId) ? 13 : 0

                    width:  gap + (hasWindows ? (winCount * 22 + 12) : 26)
                    height: 34
                    opacity: elsewhere && !wsHover.hovered ? 0.4 : 1.0
                    Behavior on opacity { NumberAnimation { duration: 140 } }

                    HoverHandler {
                        id: wsHover
                        onHoveredChanged: {
                            if (hovered) wsContainer.hoveredId = wsDelegate.wsId
                            else if (wsContainer.hoveredId === wsDelegate.wsId) wsContainer.hoveredId = 0
                        }
                    }

                    y:     wsPress.pressed ? 1 : ((!isActive && wsHover.hovered) ? -2 : 0)
                    scale: (wsPress.pressed ? 0.96 : 1.0) * ((!isActive && wsHover.hovered) ? 1.10 : 1.0)
                    Behavior on y     { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }

                    Rectangle {                     // block separator
                        visible: wsDelegate.gap > 0
                        x: (wsDelegate.gap - width) / 2 - 1
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2; height: 14; radius: 1
                        color: Theme.fgMuted
                        opacity: 0.35
                    }

                    Text {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: wsDelegate.gap / 2
                        visible:        !wsDelegate.hasWindows
                        text:           "•"
                        font.family:    Theme.iconFont
                        font.pixelSize: 16
                        lineHeight:     0.8
                        verticalAlignment: Text.AlignVCenter
                        color: wsDelegate.isActive ? Theme.bgItem : (wsHover.hovered ? Theme.fgMain : Theme.fgMuted)
                        Behavior on color { ColorAnimation { duration: 140 } }
                    }

                    Row {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: wsDelegate.gap / 2
                        spacing: 0
                        visible: wsDelegate.hasWindows

                        Repeater {
                            model: wsDelegate.wsWindows
                            Item {
                                required property var modelData
                                width:  22
                                height: 22

                                property string safeClass: Svc.Hypr.classOf(modelData)
                                                           || String(modelData?.lastIpcObject?.initialClass ?? modelData?.title ?? "")
                                property string safeTitle: String(modelData?.title ?? "")

                                QtObject {
                                    id: flashColor
                                    property color val: Theme.fgMain
                                    SequentialAnimation on val {
                                        running: modelData.urgent; loops: Animation.Infinite
                                        ColorAnimation { to: Theme.accentRed; duration: 200 }
                                        ColorAnimation { to: Theme.fgMain;    duration: 200 }
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text:           Svc.Hypr.getIcon(parent.safeClass, parent.safeTitle)
                                    font.family:    Icons.fontFor(text)
                                    font.pixelSize: 20
                                    lineHeight:     0.8
                                    verticalAlignment: Text.AlignVCenter
                                    font.hintingPreference: Font.PreferNoHinting
                                    color: wsDelegate.isActive ? Theme.bgItem
                                          : (modelData.urgent  ? flashColor.val
                                          : (wsHover.hovered   ? Theme.fgMain : Theme.fgMuted))
                                    scale: (wsDelegate.isActive && wsHover.hovered) ? 1.25 : 1.0
                                    Behavior on color { enabled: !modelData.urgent; ColorAnimation { duration: 140 } }
                                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: wsPress
                        anchors.fill: parent
                        hoverEnabled: true
                        onPressed:  wsContainer.pressedId = wsDelegate.wsId
                        onReleased: if (wsContainer.pressedId === wsDelegate.wsId) wsContainer.pressedId = 0
                        onCanceled: if (wsContainer.pressedId === wsDelegate.wsId) wsContainer.pressedId = 0
                        onClicked:  Hyprland.dispatch(`hl.dsp.focus({ workspace = ${wsDelegate.wsId} })`)
                    }
                }
            }
        }
    }
}
