import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../theme.js" as Theme
import "../services" as Svc

// Drive menu under the bar's drive chip (like KDE's Disks & Devices popup):
// removable drives first, each with its filesystems (Mount / Unmount, open in
// Dolphin or Yazi) and an eject button that unmounts everything and powers the
// drive off; then the internal disks' mounted filesystems with how full they are.
// A click outside closes it. Opened by a plug-in (`autoClose`), it closes by
// itself after 10 s unless the pointer is on it or something was clicked.
PanelWindow {
    id: menu
    required property Item anchorItem
    required property var barWindow
    property bool autoClose: false
    signal dismissed()

    screen: barWindow.screen
    anchors { top: true; right: true }
    margins.top: 6
    margins.right: {
        const _ = [anchorItem.x, anchorItem.width, barWindow.width, visible]
        const p = anchorItem.mapToItem(null, anchorItem.width, 0)
        return Math.max(6, barWindow.width - p.x)
    }
    exclusiveZone: 0
    implicitWidth: 360
    implicitHeight: card.implicitHeight
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-drivesmenu"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    PanelWindow {
        screen: menu.screen
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "qs-click-catcher"
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: menu.dismissed()
        }
    }

    // Opened by a plug-in: go away on its own unless used
    Timer {
        id: autoTimer
        interval: 10000
        running: menu.autoClose && !hover.hovered
        onTriggered: menu.dismissed()
    }
    HoverHandler { id: hover }
    TapHandler { onTapped: menu.autoClose = false }

    // Close when the last removable drive is pulled while the menu was opened for it
    Connections {
        target: Svc.Drives
        function onRemovableChanged() { if (menu.autoClose && Svc.Drives.removable.length === 0) menu.dismissed() }
    }

    function human(b) {
        if (b <= 0) return ""
        const u = ["B", "KB", "MB", "GB", "TB"]
        let i = 0
        while (b >= 1000 && i < u.length - 1) { b /= 1000; i++ }
        return (b >= 100 || i === 0 ? Math.round(b) : b.toFixed(1)) + " " + u[i]
    }

    // ── PIECES ────────────────────────────────────────────────────────────────
    component IconBtn: Rectangle {
        property string glyph
        property string tip
        property bool ok: true
        signal clicked()
        width: 24; height: 24
        radius: Theme.radiusInner
        color: btnMouse.containsMouse && ok ? Theme.bgItem : "transparent"
        opacity: ok ? 1 : 0.35
        Text {
            anchors.centerIn: parent
            text: parent.glyph
            font.family: Theme.iconFont; font.pixelSize: 14
            color: btnMouse.containsMouse && parent.ok ? Theme.accent : Theme.fgMain
        }
        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: parent.ok ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (parent.ok) parent.clicked()
        }
    }

    component TextBtn: Rectangle {
        property string label
        property bool ok: true
        signal clicked()
        implicitWidth: t.implicitWidth + 16
        height: 22
        radius: Theme.radiusInner
        color: m.containsMouse && ok ? Theme.accent : Theme.bgItem
        opacity: ok ? 1 : 0.5
        Text {
            id: t
            anchors.centerIn: parent
            text: parent.label
            font.family: Theme.textFont; font.pixelSize: 11
            color: m.containsMouse && parent.ok ? Theme.fgOnAccent : Theme.fgMain
        }
        MouseArea {
            id: m
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: parent.ok ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (parent.ok) parent.clicked()
        }
    }

    // How full a filesystem is: thin track, accent fill, red past 90 %
    component Usage: Rectangle {
        property real used
        property real total
        readonly property real frac: total > 0 ? Math.min(1, used / total) : 0
        height: 4
        radius: 2
        color: Theme.bgItem
        Rectangle {
            width: parent.width * parent.frac
            height: parent.height
            radius: parent.radius
            color: parent.frac > 0.9 ? Theme.accentRed : Theme.accent
        }
    }

    // One filesystem: name, details, usage when mounted, buttons
    component PartRow: ColumnLayout {
        id: row
        required property var part
        property bool removable: false
        readonly property string busy: Svc.Drives.busy[part.path] ?? ""
        Layout.fillWidth: true
        spacing: 3

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    text: row.part.name
                    elide: Text.ElideRight
                    font.family: Theme.textFont; font.pixelSize: 12
                    color: Theme.fgMain
                }
                Text {
                    Layout.fillWidth: true
                    text: row.busy === "mount" ? "Mounting…"
                        : row.busy === "unmount" ? "Unmounting…"
                        : row.part.mount
                          ? `${menu.human(row.part.total - row.part.used)} free of ${menu.human(row.part.total)} · ${row.part.mount}`
                          : `${menu.human(row.part.size)} ${row.part.fstype} · not mounted`
                    elide: Text.ElideMiddle
                    font.family: Theme.textFont; font.pixelSize: 10
                    color: Theme.fgMuted
                }
            }
            IconBtn {
                visible: row.part.mount !== ""
                glyph: "\u{F0770}"; tip: "Open in Dolphin"
                onClicked: { Svc.Drives.openIn(row.part.mount, "dolphin"); menu.dismissed() }
            }
            IconBtn {
                visible: row.part.mount !== ""
                glyph: "\u{F018D}"; tip: "Open in Yazi"
                onClicked: { Svc.Drives.openIn(row.part.mount, "yazi"); menu.dismissed() }
            }
            TextBtn {
                visible: row.removable && row.part.mount !== "/"
                label: row.part.mount ? "Unmount" : "Mount"
                ok: row.busy === ""
                onClicked: row.part.mount ? Svc.Drives.unmount(row.part.path) : Svc.Drives.mount(row.part.path)
            }
        }
        Usage {
            Layout.fillWidth: true
            visible: row.part.mount !== "" && row.part.total > 0
            used: row.part.used
            total: row.part.total
        }
    }

    component Header: Text {
        font.family: Theme.textFont; font.pixelSize: 10; font.weight: 700
        font.capitalization: Font.AllUppercase
        color: Theme.fgMuted
    }

    // ── CARD ──────────────────────────────────────────────────────────────────
    Rectangle {
        id: card
        width: parent.width
        implicitHeight: col.implicitHeight + 20
        color: Theme.bgCard
        radius: Theme.radiusOuter
        border.width: 1
        border.color: Theme.accent

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
            spacing: 8

            Header { text: "Removable"; visible: Svc.Drives.removable.length > 0 }
            Text {
                visible: Svc.Drives.removable.length === 0
                text: "No removable drives"
                font.family: Theme.textFont; font.pixelSize: 12
                color: Theme.fgMuted
            }

            Repeater {
                model: Svc.Drives.removable
                delegate: Rectangle {
                    id: driveCard
                    required property var modelData
                    readonly property string busy: Svc.Drives.busy[modelData.path] ?? ""
                    Layout.fillWidth: true
                    implicitHeight: dcol.implicitHeight + 16
                    radius: Theme.radiusInner
                    color: Qt.alpha(Theme.bgItem, 0.5)

                    ColumnLayout {
                        id: dcol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Text {
                                text: "\u{F129E}"
                                font.family: Theme.iconFont; font.pixelSize: 18
                                color: Theme.accent
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    Layout.fillWidth: true
                                    text: driveCard.modelData.name
                                    elide: Text.ElideRight
                                    font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
                                    color: Theme.fgMain
                                }
                                Text {
                                    text: driveCard.busy === "eject" ? "Ejecting…"
                                        : `${menu.human(driveCard.modelData.size)} · ${driveCard.modelData.path}`
                                    font.family: Theme.textFont; font.pixelSize: 10
                                    color: Theme.fgMuted
                                }
                            }
                            TextBtn {
                                label: "\u{F01EA}  Eject"
                                ok: driveCard.busy === ""
                                onClicked: Svc.Drives.eject(driveCard.modelData.path)
                            }
                        }
                        Repeater {
                            model: driveCard.modelData.parts
                            delegate: PartRow {
                                required property var modelData
                                part: modelData
                                removable: true
                            }
                        }
                        Text {
                            visible: driveCard.modelData.parts.length === 0
                            text: "No filesystem to mount"
                            font.family: Theme.textFont; font.pixelSize: 11
                            color: Theme.fgMuted
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.outline; visible: Svc.Drives.internal.length > 0 }
            Header { text: "Disks"; visible: Svc.Drives.internal.length > 0 }

            Repeater {
                model: Svc.Drives.internal
                delegate: ColumnLayout {
                    id: disk
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 6
                    RowLayout {
                        spacing: 6
                        Text {
                            text: "\u{F02CA}"
                            font.family: Theme.iconFont; font.pixelSize: 13
                            color: Theme.fgMuted
                        }
                        Text {
                            text: `${disk.modelData.name} · ${menu.human(disk.modelData.size)}`
                            font.family: Theme.textFont; font.pixelSize: 11
                            color: Theme.fgMuted
                        }
                    }
                    Repeater {
                        model: disk.modelData.parts
                        delegate: PartRow {
                            required property var modelData
                            part: modelData
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: Svc.Drives.error !== ""
                text: Svc.Drives.error
                wrapMode: Text.Wrap
                font.family: Theme.textFont; font.pixelSize: 11
                color: Theme.accentRed
            }
        }
    }
}
