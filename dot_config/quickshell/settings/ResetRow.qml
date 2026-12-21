import QtQuick
import QtQuick.Layouts
import "../theme.js" as Theme
import "../services" as Svc

// "N options changed here … Reset": drops every Look/Input override
// (settings.lua emptied, Hyprland reloaded). Click twice to confirm.
RowLayout {
    id: row
    readonly property int count: Object.keys(Svc.HyprSettings.overrides).length
    property bool armed: false
    spacing: 10

    Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: row.count === 0 ? "Everything matches hyprland.lua."
            : row.count + (row.count === 1 ? " option is" : " options are") + " changed here (Look and Input)."
        font.family: Theme.textFont; font.pixelSize: 12
        color: Theme.fgMuted
    }
    Rectangle {
        visible: row.count > 0
        implicitWidth: label.implicitWidth + 28
        implicitHeight: 28
        radius: Theme.radiusInner
        color: row.armed ? Qt.alpha(Theme.accentRed, 0.25) : (mouse.containsMouse ? Theme.subtleFillHover : Theme.subtleFill)
        Text {
            id: label
            anchors.centerIn: parent
            text: row.armed ? "Click again to reset" : "Reset to hyprland.lua"
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
            color: row.armed ? Theme.accentRed : Theme.fgMain
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!row.armed) { row.armed = true; disarm.restart(); return }
                row.armed = false
                Svc.HyprSettings.resetAll()
            }
        }
    }
    Timer { id: disarm; interval: 4000; onTriggered: row.armed = false }
}
