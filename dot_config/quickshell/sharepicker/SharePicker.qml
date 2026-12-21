import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../theme.js" as Theme
import "../services" as Svc

// Screen-sharing picker (asked by the portal through ~/.local/bin/share-picker):
// a card on the focused monitor over a dimmed backdrop. Tabs: Screens, Windows
// (live previews) and Area (drawn with slurp after Share). Click selects,
// double-click or Enter shares, Esc or a click outside cancels.
PanelWindow {
    id: win
    screen: {
        const m = Hyprland.focusedMonitor
        return (m && Quickshell.screens.find(s => s.name === m.name)) || Quickshell.screens[0]
    }
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.alpha("#000000", 0.45)
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-sharepicker"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    property int tab: 0                       // 0 screens, 1 windows, 2 area
    property string choice: ""                // "screen:DP-1", "window:123", "region"

    Component.onCompleted: {
        // Start on the focused monitor
        choice = "screen:" + (Hyprland.focusedMonitor?.name ?? (Svc.SharePicker.screens[0]?.name ?? ""))
    }

    function share() { if (choice) Svc.SharePicker.answer(choice) }

    function toplevelFor(address) {
        const a = address.toLowerCase().replace(/^0x/, "")
        const t = Hyprland.toplevels.values.find(t => String(t.address).toLowerCase().replace(/^0x/, "") === a)
        return t?.wayland ?? null
    }
    function appIcon(cls) {
        const e = DesktopEntries.heuristicLookup(cls)
        return e?.icon ? Quickshell.iconPath(e.icon, true) : ""
    }

    MouseArea {                                // click on the backdrop: cancel
        anchors.fill: parent
        onClicked: Svc.SharePicker.cancel()
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 3 * 260 + 2 * 12 + 48)
        height: content.implicitHeight + 48
        radius: Theme.radiusOuter
        color: Qt.alpha(Theme.bgCard, 0.98)
        border.width: 1
        border.color: Theme.border
        focus: true
        Keys.onEscapePressed: Svc.SharePicker.cancel()
        Keys.onReturnPressed: win.share()
        Keys.onEnterPressed: win.share()
        Keys.onTabPressed: win.tab = (win.tab + 1) % 3

        MouseArea { anchors.fill: parent }    // clicks on the card don't cancel

        Column {
            id: content
            x: 16; y: 16
            width: parent.width - 32
            spacing: 12

            // Title
            Row {
                spacing: 10
                Rectangle {
                    width: 32; height: 32; radius: Theme.radiusInner
                    color: Qt.alpha(Theme.accent, 0.16)
                    Text {
                        anchors.centerIn: parent
                        text: "\u{F0379}"
                        font.family: Theme.iconFont; font.pixelSize: 17
                        color: Theme.accent
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: "Share your screen"
                        font.family: Theme.textFont; font.pixelSize: 14; font.weight: 700
                        color: Theme.fgMain
                    }
                    Text {
                        text: "An app wants to see a screen, a window or an area"
                        font.family: Theme.textFont; font.pixelSize: 12
                        color: Theme.fgMuted
                    }
                }
            }

            // Segmented tabs
            Rectangle {
                width: tabs.implicitWidth + 6; height: 32
                radius: Theme.radiusInner
                color: Theme.bgItem
                Row {
                    id: tabs
                    x: 3; y: 3
                    spacing: 3
                    Repeater {
                        model: [
                            { label: "Screens", glyph: "\u{F0379}", count: Svc.SharePicker.screens.length },
                            { label: "Windows", glyph: "\u{F05B6}", count: Svc.SharePicker.windows.length },
                            { label: "Area",    glyph: "\u{F0A31}", count: -1 }
                        ]
                        Rectangle {
                            required property var modelData
                            required property int index
                            readonly property bool active: win.tab === index
                            width: tabRow.implicitWidth + 24; height: 26
                            radius: Theme.radiusInner
                            color: active ? Theme.accent : (tabMouse.containsMouse ? Theme.bgItemHover : "transparent")
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Row {
                                id: tabRow
                                anchors.centerIn: parent
                                spacing: 7
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.glyph
                                    font.family: Theme.iconFont; font.pixelSize: 15
                                    color: active ? Theme.fgOnAccent : Theme.fgMuted
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.label + (modelData.count >= 0 ? "  " + modelData.count : "")
                                    font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                                    color: active ? Theme.fgOnAccent : Theme.fgMain
                                }
                            }
                            MouseArea {
                                id: tabMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    win.tab = index
                                    if (index === 2) win.choice = "region"
                                }
                            }
                        }
                    }
                }
            }

            // Screens
            Flow {
                visible: win.tab === 0
                width: parent.width
                spacing: 12
                Repeater {
                    model: win.tab === 0 ? Svc.SharePicker.screens : []
                    PreviewTile {
                        required property var modelData
                        source: Quickshell.screens.find(s => s.name === modelData.name) ?? null
                        glyph: "\u{F0379}"
                        title: modelData.name + (modelData.name === Hyprland.focusedMonitor?.name ? "  ·  this screen" : "")
                        subtitle: modelData.w + " × " + modelData.h
                        selected: win.choice === "screen:" + modelData.name
                        onPicked: win.choice = "screen:" + modelData.name
                        onConfirmed: win.share()
                    }
                }
            }

            // Windows (scrolls when there are many)
            Flickable {
                visible: win.tab === 1
                width: parent.width
                height: Math.min(winFlow.implicitHeight, 2 * 214 + 12 + 40)
                contentHeight: winFlow.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Flow {
                    id: winFlow
                    width: parent.width
                    spacing: 12
                    Repeater {
                        model: win.tab === 1 ? Svc.SharePicker.windows : []
                        PreviewTile {
                            required property var modelData
                            source: win.toplevelFor(modelData.address)
                            icon: win.appIcon(modelData.cls)
                            glyph: "\u{F05B6}"
                            title: modelData.title || modelData.cls
                            subtitle: modelData.cls
                            selected: win.choice === "window:" + modelData.handle
                            onPicked: win.choice = "window:" + modelData.handle
                            onConfirmed: win.share()
                        }
                    }
                }
            }
            Text {
                visible: win.tab === 1 && Svc.SharePicker.windows.length === 0
                text: "No windows to share"
                font.family: Theme.textFont; font.pixelSize: 13
                color: Theme.fgMuted
            }

            // Area
            Rectangle {
                visible: win.tab === 2
                width: parent.width; height: 150
                radius: Theme.radiusInner
                color: Qt.alpha(Theme.accent, 0.10)
                border.width: 1
                border.color: Theme.accent
                Column {
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "\u{F0A31}"
                        font.family: Theme.iconFont; font.pixelSize: 40
                        color: Theme.accent
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "After Share, drag over the part of a screen to share"
                        font.family: Theme.textFont; font.pixelSize: 13; font.weight: 600
                        color: Theme.fgMain
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Esc while selecting cancels"
                        font.family: Theme.textFont; font.pixelSize: 11
                        color: Theme.fgMuted
                    }
                }
            }

            // Footer: remember switch, Cancel, Share
            Item {
                width: parent.width; height: 30
                // Checkbox and label: the whole line toggles it
                MouseArea {
                    visible: Svc.SharePicker.allowToken
                    anchors.fill: rememberRow
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Svc.SharePicker.remember = !Svc.SharePicker.remember
                }
                Row {
                    id: rememberRow
                    visible: Svc.SharePicker.allowToken
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Rectangle {                         // checkbox
                        id: sw
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16; height: 16; radius: Theme.radiusInner
                        color: Svc.SharePicker.remember ? Theme.accent : "transparent"
                        border.width: 1
                        border.color: Svc.SharePicker.remember ? Theme.accent : Theme.fgMuted
                        Text {
                            anchors.centerIn: parent
                            visible: Svc.SharePicker.remember
                            text: "\u{F012C}"
                            font.family: Theme.iconFont; font.pixelSize: 13
                            color: Theme.fgOnAccent
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Remember for this app (no more asking this session)"
                        font.family: Theme.textFont; font.pixelSize: 12
                        color: Theme.fgMuted
                    }
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 10
                    Rectangle {
                        width: cancelText.implicitWidth + 28; height: Theme.btnH; radius: Theme.radiusInner
                        color: cancelMouse.containsMouse ? Theme.subtleFillHover : "transparent"
                        border.width: 1; border.color: Theme.border
                        Text {
                            id: cancelText
                            anchors.centerIn: parent
                            text: "Cancel"
                            font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                            color: Theme.fgMain
                        }
                        MouseArea { id: cancelMouse; anchors.fill: parent; hoverEnabled: true; onClicked: Svc.SharePicker.cancel() }
                    }
                    Rectangle {
                        width: shareText.implicitWidth + 32; height: Theme.btnH; radius: Theme.radiusInner
                        opacity: win.choice ? 1 : 0.4
                        color: shareMouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
                        Text {
                            id: shareText
                            anchors.centerIn: parent
                            text: "Share"
                            font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                            color: Theme.fgOnAccent
                        }
                        MouseArea { id: shareMouse; anchors.fill: parent; hoverEnabled: true; onClicked: win.share() }
                    }
                }
            }
        }
    }
}
