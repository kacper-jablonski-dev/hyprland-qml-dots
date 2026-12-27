import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme.js" as Theme
import "../services" as Svc

// A solid strip along the top edge (utilitarian / Sway restyle): workspaces
// left, window title centre, chips right (media first), each chip in one of the
// wallpaper's colours (Theme.chips, see ~/.local/bin/wp-palette).
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    // Windows sit gaps_out (10 px) below it
    implicitHeight: 34
    exclusiveZone: 34
    color: Theme.bgCard
    WlrLayershell.namespace: "shell-bar"

    Rectangle {      // hairline under the strip
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1
        color: Theme.outline
    }

    // Caffeine: while on, every bar holds an idle inhibitor (hypridle then
    // neither locks nor turns the screens off)
    IdleInhibitor { window: bar; enabled: Svc.Dashboard.caffeine }

    Item {
        anchors { fill: parent; bottomMargin: 1; leftMargin: 6; rightMargin: 6 }

        Workspaces {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            screen: bar.screen
        }

        // Centre: this monitor's window title (media sits on the right)
        WindowTitle {
            anchors.centerIn: parent
            maxWidth: bar.width * 0.35
            screen: bar.screen
        }

        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 6
            RecordingPill {}
            TimerChip {}
            StopwatchChip {}
            HealthChip    { barWindow: bar }
            Tray          { barWindow: bar }
            DrivesChip    { barWindow: bar }
            MediaChip     { barWindow: bar }
            // One wallpaper colour per chip; with fewer colours they repeat
            WeatherPill   { barWindow: bar; tint: Theme.chip3 }
            Connectivity  { barWindow: bar; tint: Theme.chip2 }
            BatteryChip   { barWindow: bar; tint: low ? Theme.accentRed : Theme.chip1 }
            Clock         { barWindow: bar; tint: Theme.chip0 }
            DashboardPill { barWindow: bar; tint: Theme.chip1 }
        }
    }
}
