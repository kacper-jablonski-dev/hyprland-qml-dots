import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import "../theme.js" as Theme
import "../services" as Svc

// Media dropdown under the bar's media chip: cover, title / artist, seek bar,
// shuffle · previous · play · next · repeat, and a button for the dashboard's
// full Media tab (lyrics). A click outside closes it.
PanelWindow {
    id: menu
    required property Item anchorItem
    required property var barWindow
    property var player: null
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
    implicitWidth: 320
    implicitHeight: card.implicitHeight
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-mediamenu"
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

    // MPRIS only reports the position on request
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: menu.player?.isPlaying ?? false
        onTriggered: menu.player.positionChanged()
    }
    function time(s) {
        s = Math.max(0, Math.floor(s))
        const two = n => String(n).padStart(2, "0")
        return (s >= 3600 ? Math.floor(s / 3600) + ":" + two(Math.floor(s / 60) % 60) : Math.floor(s / 60)) + ":" + two(s % 60)
    }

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

            // Cover and text
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                ClippingRectangle {
                    Layout.preferredWidth: 56; Layout.preferredHeight: 56
                    radius: Theme.radiusInner
                    color: Theme.bgItem
                    Image {
                        anchors.fill: parent
                        source: menu.player?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(112, 112)
                        asynchronous: true
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: (menu.player?.trackArtUrl ?? "") === ""
                        text: "\u{F075A}"
                        font.family: Theme.iconFont; font.pixelSize: 20
                        color: Theme.fgMuted
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        Layout.fillWidth: true
                        text: menu.player?.trackTitle ?? ""
                        wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                        font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                        color: Theme.fgMain
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: [menu.player?.trackArtist, menu.player?.trackAlbum].filter(s => s).join(" · ")
                        elide: Text.ElideRight
                        font.family: Theme.textFont; font.pixelSize: 11
                        color: Theme.fgMuted
                    }
                    Text {
                        Layout.fillWidth: true
                        text: menu.player?.identity ?? ""
                        elide: Text.ElideRight
                        font.family: Theme.textFont; font.pixelSize: 10
                        color: Qt.alpha(Theme.fgMuted, 0.7)
                    }
                }
            }

            // Seek bar (click to jump)
            ColumnLayout {
                readonly property bool known: (menu.player?.lengthSupported ?? false) && menu.player.length > 0
                visible: known
                Layout.fillWidth: true
                spacing: 2
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 10
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width; height: 4; radius: 2
                        color: Theme.bgItem
                        Rectangle {
                            height: parent.height; radius: parent.radius
                            width: parent.width * Math.min(1, (menu.player?.position ?? 0) / Math.max(1, menu.player?.length ?? 1))
                            color: Theme.accent
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: menu.player?.canSeek ?? false
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: e => menu.player.position = menu.player.length * e.x / width
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: menu.time(menu.player?.position ?? 0); font.family: Theme.textFont; font.pixelSize: 10; color: Theme.fgMuted }
                    Item { Layout.fillWidth: true }
                    Text { text: menu.time(menu.player?.length ?? 0); font.family: Theme.textFont; font.pixelSize: 10; color: Theme.fgMuted }
                }
            }

            // Controls, and the full player
            RowLayout {
                Layout.fillWidth: true
                spacing: 2

                component Ctrl: Rectangle {
                    property string glyph
                    property bool ok: true
                    property bool on: false
                    property bool main: false
                    signal clicked()
                    Layout.preferredWidth: 28; Layout.preferredHeight: 26
                    radius: Theme.radiusInner
                    opacity: ok ? 1 : 0.35
                    color: main ? Theme.accent : (ctrlMouse.containsMouse && ok ? Theme.bgItemHover : "transparent")
                    Text {
                        anchors.centerIn: parent
                        text: parent.glyph
                        font.family: Theme.iconFont; font.pixelSize: 14
                        color: parent.main ? Theme.fgOnAccent : (parent.on ? Theme.accent : Theme.fgMain)
                    }
                    MouseArea {
                        id: ctrlMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: if (parent.ok) parent.clicked()
                    }
                }

                Ctrl {
                    glyph: "\u{F049D}"
                    ok: menu.player?.shuffleSupported ?? false
                    on: menu.player?.shuffle ?? false
                    onClicked: menu.player.shuffle = !menu.player.shuffle
                }
                Ctrl {
                    glyph: "\u{F04AE}"
                    ok: menu.player?.canGoPrevious ?? false
                    onClicked: menu.player.previous()
                }
                Ctrl {
                    main: true
                    glyph: (menu.player?.isPlaying ?? false) ? "\u{F03E4}" : "\u{F040A}"
                    ok: menu.player?.canTogglePlaying ?? false
                    onClicked: menu.player.togglePlaying()
                }
                Ctrl {
                    glyph: "\u{F04AD}"
                    ok: menu.player?.canGoNext ?? false
                    onClicked: menu.player.next()
                }
                Ctrl {
                    readonly property int ls: menu.player?.loopState ?? MprisLoopState.None
                    glyph: ls === MprisLoopState.Track ? "\u{F0458}" : "\u{F0456}"
                    ok: menu.player?.loopSupported ?? false
                    on: ls !== MprisLoopState.None
                    onClicked: menu.player.loopState = ls === MprisLoopState.None ? MprisLoopState.Playlist
                                                     : ls === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                }

                Item { Layout.fillWidth: true }

                // Full player: the dashboard's Media tab (lyrics) on this monitor
                Rectangle {
                    Layout.preferredHeight: 26
                    Layout.preferredWidth: fullRow.implicitWidth + 16
                    radius: Theme.radiusInner
                    color: fullMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem
                    Row {
                        id: fullRow
                        anchors.centerIn: parent
                        spacing: 5
                        Text { text: "\u{F0C3A}"; font.family: Theme.iconFont; font.pixelSize: 12; color: Theme.fgMuted; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: "Lyrics"; font.family: Theme.textFont; font.pixelSize: 11; color: Theme.fgMain; anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea {
                        id: fullMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            menu.dismissed()
                            Svc.Dashboard.openTab("media", menu.barWindow.screen?.name ?? "")
                        }
                    }
                }
            }
        }
    }
}
