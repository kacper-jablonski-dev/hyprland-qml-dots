import QtQuick
import QtQuick.Layouts
import Quickshell
import "../theme.js" as Theme
import "../utils"
import "../services" as Svc

// Settings window (Super+I; title `quickshell-settings`, floated by a Hyprland
// window rule). Layout after quickshell-dots by Juliuszjk (AGPL-3.0): a sidebar
// of pages and the page on the right. Exists only while open (shell.qml).
//   qs ipc call settings open look|input|idle|audio|monitors  ·  qs ipc call settings toggle
Window {
    id: win
    width: 1100
    height: 640
    title: "quickshell-settings"
    color: "transparent"
    flags: Qt.Window | Qt.FramelessWindowHint
    visible: false
    transientParent: null

    readonly property var pages: [
        { id: "look",  name: "Look",  icon: "\u{F050E}", src: "LookPage.qml" },
        { id: "input", name: "Input", icon: "\u{F030C}", src: "InputPage.qml" },
        { id: "idle",  name: "Idle",  icon: "\u{F033E}", src: "IdlePage.qml" },
        { id: "audio", name: "Audio", icon: "\u{F057E}", src: "AudioPage.qml" },
        { id: "monitors", name: "Monitors", icon: "\u{F037A}", src: "MonitorsPage.qml" }
    ]
    property int current: 0

    function openPage(id) {
        const i = pages.findIndex(p => p.id === id)
        if (i >= 0) current = i
        visible = true
        requestActivate()
    }

    onVisibleChanged: if (visible) Svc.HyprSettings.refresh()

    // Square fill: Hyprland rounds and blurs the window itself
    Rectangle {
        anchors.fill: parent
        color: Theme.bgCard
        focus: true
        Keys.onEscapePressed: win.visible = false
        Keys.onPressed: e => {
            if (e.modifiers & Qt.ControlModifier && (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab)) {
                const d = e.key === Qt.Key_Backtab ? -1 : 1
                win.current = (win.current + d + win.pages.length) % win.pages.length
                e.accepted = true
            }
        }

        RowLayout {
            anchors { fill: parent; margins: Theme.padCard }
            spacing: 0

            // ── Sidebar ──
            ColumnLayout {
                Layout.preferredWidth: 210
                Layout.maximumWidth: 210
                Layout.fillWidth: false
                Layout.fillHeight: true
                spacing: 4

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    Text {
                        anchors { left: parent.left; leftMargin: Theme.padCard; verticalCenter: parent.verticalCenter }
                        text: "Settings"
                        font.family: Theme.textFont; font.pixelSize: 28; font.bold: true
                        color: Theme.fgMain
                    }
                    // Drag the window by its title
                    DragHandler { target: null; onActiveChanged: if (active) win.startSystemMove() }
                }

                Repeater {
                    model: win.pages
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool on: win.current === index
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        radius: Theme.radiusInner
                        color: on ? Theme.bgItemHover : (navMouse.containsMouse ? Theme.subtleFill : "transparent")
                        RowLayout {
                            anchors { fill: parent; leftMargin: Theme.padCard; rightMargin: Theme.padCard }
                            spacing: 14
                            Text {
                                Layout.preferredWidth: 24
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData.icon
                                font.family: Theme.iconFont; font.pixelSize: 20
                                color: on ? Theme.accent : Theme.fgMuted
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.name
                                font.family: Theme.textFont; font.pixelSize: 15
                                color: on ? Theme.fgMain : Theme.fgMuted
                            }
                        }
                        MouseArea {
                            id: navMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.current = index
                        }
                    }
                }
                Item { Layout.fillHeight: true }
                Text {
                    Layout.leftMargin: Theme.padCard
                    Layout.bottomMargin: 6
                    text: "Ctrl+Tab next page · Esc close"
                    font.family: Theme.textFont; font.pixelSize: 11
                    color: Theme.fgMuted
                }
            }

            Rectangle { Layout.fillHeight: true; Layout.preferredWidth: 1; color: Theme.outline }

            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                source: win.pages[win.current].src
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusInner
        color: "transparent"
        border.width: 1
        border.color: Theme.border
    }
}
