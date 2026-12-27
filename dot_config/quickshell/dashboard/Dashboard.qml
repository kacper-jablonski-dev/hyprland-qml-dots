import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "../theme.js" as Theme
import "../services" as Svc
import "system"
import "media"
import "tools"
import "weather"
import "../calendar"

// The dashboard: a wide drawer hanging from the top edge of the screen, centred
// (outline from quickshell-dots by Juliuszjk), opened by the bell pill or Super+N.
//   header:  date and uptime · tabs · pin / lock / log out / restart / power off (the last
//            three ask twice)
//   tabs:    Home (left: toggles, sliders, devices, notifications; right: month
//            calendar with the day's events) · Media
//            (player left, lyrics right) · Tools (captures, recent screenshots and
//            recordings, sound devices and app volumes) · System (CPU, GPU, memory, disk, network) ·
//            Weather (now, next 24 h, 5-day curve);
//            Tab / Shift+Tab switch
//   toggles: do not disturb, caffeine (no lock or screen-off), game mode, night light, mic
//   power:   Saver / Balanced / Performance (power-profiles-daemon, like KDE);
//            laptop: battery %, time left / to full, health
//   sliders: output and microphone volume
//   devices: KDE Connect phone/laptop (battery, ring, send file, files, pair)
//   history: notifications grouped by day (Today / Yesterday open, older folded;
//            click a day to fold it), × on a day clears it, × on one removes it,
//            "Clear" all; saved across logouts (services/Notifications.qml)
// Clicking outside or Esc closes it, unless pinned. Opening it marks notifications as read.
PanelWindow {
    id: win
    required property var barWindow

    screen: barWindow.screen
    visible: Svc.Dashboard.openOn !== "" && Svc.Dashboard.openOn === barWindow.screen?.name
    // Top centre, from the very top edge (only the top edge anchored, over the bar)
    anchors { top: true }
    exclusionMode: ExclusionMode.Ignore
    readonly property int bodyW: 900
    readonly property int pad: 18
    readonly property real flare: Theme.radiusOuter
    implicitWidth: bodyW + 2 * pad + 2 * flare
    implicitHeight: content.implicitHeight + 2 * pad + 6
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-dashboard"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    readonly property var tabs: ["home", "media", "tools", "system", "weather"]
    // Notification days the user folded / unfolded (day key → folded), this session
    property var foldState: ({})
    function cycleTab(d) {
        const i = tabs.indexOf(Svc.Dashboard.tab)
        Svc.Dashboard.tab = tabs[((i < 0 ? 0 : i) + d + tabs.length) % tabs.length]
    }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [win.source] }

    // Ages in the history and the uptime: refreshed on open and every
    // minute while open, nothing runs while closed
    property real now: Date.now()
    property real uptimeSec: 0
    FileView { id: uptimeFile; path: "/proc/uptime"; blockLoading: true }
    function tick() {
        now = Date.now()
        uptimeFile.reload()
        uptimeSec = parseFloat(uptimeFile.text()) || 0
    }
    Timer { interval: 60000; repeat: true; running: win.visible; onTriggered: win.tick() }
    onVisibleChanged: if (visible) { unfold.restart(); tick(); Svc.Notifications.markRead(); Svc.Phone.refresh() }
    // Arriving while open: already seen
    Connections {
        target: Svc.Notifications
        function onUnreadChanged() { if (win.visible && Svc.Notifications.unread > 0) Svc.Notifications.markRead() }
        function onHistoryChanged() { if (win.visible) win.now = Date.now() }
    }

    function uptimeText() {
        const m = Math.floor(uptimeSec / 60), d = Math.floor(m / 1440), h = Math.floor(m / 60) % 24
        return "up " + (d > 0 ? d + " d " : "") + (d > 0 || h > 0 ? h + " h " : "") + (m % 60) + " min"
    }

    // A click outside closes it and still reaches what's under it
    // (services/OutsideClick.qml); not while the calendar's add-event form is open
    HoverHandler { id: dashHover }
    Connections {
        target: Svc.OutsideClick
        function onPressed() {
            if (win.visible && !dashHover.hovered && !Svc.OutsideClick.overOpener && !calendarCol.formOpen)
                Svc.Dashboard.close()
        }
    }

    // Unfolds from the top edge on open (the content is clipped to the shape)
    property real reveal: 0
    NumberAnimation { id: unfold; target: win; property: "reveal"; from: 0; to: 1; duration: 320; easing.type: Easing.OutCubic }

    Item {
        id: card
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Svc.Dashboard.close()
        Keys.onTabPressed: win.cycleTab(1)
        Keys.onBacktabPressed: win.cycleTab(-1)

        DrawerBackground {
            width: parent.width
            height: parent.height * win.reveal
            flare: win.flare
        }

        Item {
            id: clipper
            x: win.flare
            width: parent.width - 2 * win.flare
            height: parent.height * win.reveal
            clip: true

        Column {
            id: content
            x: win.pad; y: win.pad
            width: win.bodyW
            spacing: 10
            opacity: win.reveal

            // Header: date and uptime · tabs · power buttons
            Item {
                width: parent.width
                height: 28
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: Qt.formatDateTime(new Date(win.now), "dddd, d MMMM")
                        font.family: Theme.textFont; font.pixelSize: 14; font.weight: 700
                        color: Theme.fgMain
                    }
                    Text {
                        text: win.uptimeText()
                        font.family: Theme.textFont; font.pixelSize: 11
                        color: Theme.fgMuted
                    }
                }
                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    Repeater {
                        model: [{ id: "home", name: "Home", icon: "\u{F02DC}" }, { id: "media", name: "Media", icon: "\u{F075A}" }, { id: "tools", name: "Tools", icon: "\u{F0493}" }, { id: "system", name: "System", icon: "\u{F0EE0}" }, { id: "weather", name: "Weather", icon: "\u{F0590}" }]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool on: Svc.Dashboard.tab === modelData.id
                            width: 88
                            height: 26
                            radius: Theme.radiusInner
                            color: on ? Theme.accent : (tabMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem)
                            Row {
                                anchors.centerIn: parent
                                spacing: 6
                                Text { text: modelData.icon; font.family: Theme.iconFont; font.pixelSize: 13; color: on ? Theme.fgOnAccent : Theme.fgMuted; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: modelData.name; font.family: Theme.textFont; font.pixelSize: 12; font.weight: on ? 700 : 500; color: on ? Theme.fgOnAccent : Theme.fgMain; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea { id: tabMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Svc.Dashboard.tab = modelData.id }
                        }
                    }
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    // Pin: stays open while you click elsewhere
                    PowerButton {
                        icon: Svc.Dashboard.pinned ? "\u{F0403}" : "\u{F0931}"
                        on: Svc.Dashboard.pinned
                        onActivated: Svc.Dashboard.pinned = !Svc.Dashboard.pinned
                    }
                    PowerButton { icon: "\u{F033E}"; onActivated: Svc.Dashboard.lock() }
                    PowerButton { icon: "\u{F0343}"; confirm: true; onActivated: Svc.Dashboard.logout() }
                    PowerButton { icon: "\u{F0709}"; confirm: true; onActivated: Svc.Dashboard.reboot() }
                    PowerButton { icon: "\u{F0425}"; confirm: true; onActivated: Svc.Dashboard.poweroff() }
                }
            }

            // Media tab: exists only while shown
            Loader {
                width: parent.width
                active: win.visible && Svc.Dashboard.tab === "media"
                visible: active
                sourceComponent: MediaPage { width: parent?.width ?? 0 }
            }

            // Tools tab: exists only while shown
            Loader {
                width: parent.width
                active: win.visible && Svc.Dashboard.tab === "tools"
                visible: active
                sourceComponent: ToolsPage { width: parent?.width ?? 0 }
            }

            // System tab: exists (and polls) only while shown
            Loader {
                width: parent.width
                active: win.visible && Svc.Dashboard.tab === "system"
                visible: active
                sourceComponent: SystemPage { width: parent?.width ?? 0 }
            }

            // Weather tab: exists only while shown
            Loader {
                width: parent.width
                active: win.visible && Svc.Dashboard.tab === "weather"
                visible: active
                sourceComponent: WeatherPage { width: parent?.width ?? 0 }
            }

            // Home tab: controls and notifications left, calendar right
            Row {
                visible: Svc.Dashboard.tab === "home"
                width: parent.width
                spacing: 14

                Column {
                    id: homeLeft
                    width: parent.width - calendarCol.width - parent.spacing
                    spacing: 10

                    // Quick toggles
                    Row {
                        id: toggles
                        width: parent.width
                        spacing: 6
                        readonly property real cell: (width - 4 * spacing) / 5
                        Toggle {
                            width: toggles.cell
                            icon: Svc.Notifications.dnd ? "\u{F009B}" : "\u{F009A}"
                            label: "Silent"
                            on: Svc.Notifications.dnd
                            onClicked: Svc.Notifications.dnd = !Svc.Notifications.dnd
                        }
                        Toggle {
                            width: toggles.cell
                            icon: "\u{F0176}"
                            label: "Caffeine"
                            on: Svc.Dashboard.caffeine
                            onClicked: Svc.Dashboard.caffeine = !Svc.Dashboard.caffeine
                        }
                        Toggle {
                            width: toggles.cell
                            icon: "\u{F0297}"
                            label: "Game"
                            on: Svc.GameMode.active
                            onClicked: Svc.GameMode.toggle()
                        }
                        Toggle {
                            width: toggles.cell
                            icon: "\u{F0594}"
                            label: "Night"
                            on: Svc.Dashboard.nightLight
                            onClicked: Svc.Dashboard.nightLight = !Svc.Dashboard.nightLight
                        }
                        Toggle {
                            width: toggles.cell
                            readonly property bool micMuted: win.source?.audio?.muted ?? true
                            icon: micMuted ? "\u{F036D}" : "\u{F036C}"
                            label: micMuted ? "Mic off" : "Mic on"
                            on: !micMuted
                            onClicked: if (win.source?.audio) win.source.audio.muted = !micMuted
                        }
                    }

                    // Power profile (power-profiles-daemon, as in KDE) and, on a laptop,
                    // the battery: level, time left / to full, health
                    Row {
                        id: powerRow
                        width: parent.width
                        spacing: 6
                        readonly property var shown: Svc.Power.profiles.filter(p => !p.perf || Svc.Power.hasPerformance)
                        readonly property real cell: (width - (shown.length - 1) * spacing) / shown.length
                        Repeater {
                            model: powerRow.shown
                            Rectangle {
                                required property var modelData
                                readonly property bool on: Svc.Power.profile === modelData.id
                                width: powerRow.cell; height: 28
                                radius: Theme.radiusInner
                                color: on ? Theme.accent : (pMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem)
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.icon; font.family: Theme.iconFont; font.pixelSize: 14; color: on ? Theme.fgOnAccent : Theme.fgMuted }
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.name; font.family: Theme.textFont; font.pixelSize: 12; font.weight: on ? 700 : 500; color: on ? Theme.fgOnAccent : Theme.fgMain }
                                }
                                MouseArea { id: pMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Svc.Power.setProfile(modelData.id) }
                            }
                        }
                    }
                    Text {
                        visible: Svc.Power.hasBattery
                        width: parent.width
                        text: Svc.Power.icon() + "  " + Svc.Power.percent + " %  ·  " + Svc.Power.status()
                              + (Svc.Power.health >= 0 ? "  ·  health " + Svc.Power.health + " %" : "")
                        font.family: Theme.textFont; font.pixelSize: 12
                        color: Svc.Power.low ? Theme.accentRed : Theme.fgMuted
                    }

                    // Volume
                    Column {
                        width: parent.width
                        spacing: 6
                        // Right click: volume per app and device choice (Tools tab)
                        VolumeSlider { node: win.sink; icon: "\u{F057E}"; mutedIcon: "\u{F0581}"; onRightClicked: Svc.Dashboard.tab = "tools" }
                        VolumeSlider { node: win.source; icon: "\u{F036C}"; mutedIcon: "\u{F036D}"; onRightClicked: Svc.Dashboard.tab = "tools" }
                    }

                    // KDE Connect devices (only when there are any)
                    Column {
                        visible: Svc.Phone.devices.length > 0
                        width: parent.width
                        spacing: 6
                        Repeater {
                            model: Svc.Phone.devices
                            PhoneCard {}
                        }
                    }

                    Rectangle { width: parent.width; height: 1; color: Theme.outline }

                    // Notification history
                    Column {
                    id: homeRight
                    width: parent.width
                    spacing: 10

                    Item {
                        width: parent.width
                        height: 24
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Notifications" + (Svc.Notifications.history.length ? "  " + Svc.Notifications.history.length : "")
                            font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                            color: Theme.fgMain
                        }
                        Rectangle {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            visible: Svc.Notifications.history.length > 0
                            width: clearLabel.implicitWidth + 20; height: 24; radius: Theme.radiusInner
                            color: clearMouse.containsMouse ? Qt.alpha(Theme.accent, 0.28) : Qt.alpha(Theme.accent, 0.14)
                            Text {
                                id: clearLabel
                                anchors.centerIn: parent
                                text: "Clear all"
                                font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
                                color: Theme.accent
                            }
                            MouseArea {
                                id: clearMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: Svc.Notifications.clear()
                            }
                        }
                    }

                    Text {
                        visible: Svc.Notifications.history.length === 0
                        width: parent.width
                        topPadding: 40; bottomPadding: 40
                        horizontalAlignment: Text.AlignHCenter
                        text: Svc.Notifications.dnd ? "Nothing yet. Silent mode is on." : "No notifications"
                        font.family: Theme.textFont; font.pixelSize: 12
                        color: Theme.fgMuted
                    }

                    // Grouped by day, newest first; grows up to the calendar's height, then scrolls
                    Flickable {
                        id: list
                        visible: Svc.Notifications.history.length > 0
                        width: parent.width
                        height: Math.min(contentHeight, Math.max(220, calendarCol.height - homeRight.y - 34))
                        contentHeight: days.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        Column {
                            id: days
                            width: list.width
                            spacing: 8
                            Repeater {
                                model: Svc.Notifications.groups
                                delegate: HistoryDay {
                                    now: win.now
                                    foldState: win.foldState
                                    onToggled: (key, folded) => {
                                        const f = Object.assign({}, win.foldState)
                                        f[key] = folded
                                        win.foldState = f
                                    }
                                }
                            }
                        }
                    }
                }
                }

                CalendarCard {
                    id: calendarCol
                    width: 356
                }
            }
        }
        }
    }
}
