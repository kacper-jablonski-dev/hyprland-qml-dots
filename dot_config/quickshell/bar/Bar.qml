import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme.js" as Theme
import "../services" as Svc

// Floating pills over the wallpaper, like Juliuszjk's quickshell-dots:
// workspaces left, window title centre, tray / connectivity / clock right.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    // Pills 10 px from the top edge and (with Hyprland's gaps_out 10) 10 px
    // above the windows: the same spacing as between two windows
    implicitHeight: 44
    exclusiveZone: 44
    color: "transparent"
    WlrLayershell.namespace: "shell-bar"   // Hyprland blurs this layer (hyprland.lua)

    // Caffeine: while on, every bar holds an idle inhibitor (hypridle then
    // neither locks nor turns the screens off)
    IdleInhibitor { window: bar; enabled: Svc.Dashboard.caffeine }

    Item {
        anchors { fill: parent; topMargin: 10; bottomMargin: 0; leftMargin: 12; rightMargin: 12 }

        Workspaces {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            screen: bar.screen
        }

        // Centre: the playing track while something plays, else the window title
        WindowTitle {
            anchors.centerIn: parent
            maxWidth: bar.width * 0.35
            screen: bar.screen
            visible: !Svc.Media.playing
        }
        MediaPill {
            anchors.centerIn: parent
            maxWidth: bar.width * 0.35
            visible: Svc.Media.playing
        }

        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 10
            RecordingPill {}
            Tray {}
            WeatherPill { barWindow: bar }
            Connectivity { barWindow: bar }
            Clock { barWindow: bar }
            DashboardPill { barWindow: bar }
        }
    }
}
