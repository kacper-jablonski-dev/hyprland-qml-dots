import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../theme.js" as Theme

// One on/off option: icon, label, description, switch (look of FlagRow in
// quickshell-dots by Juliuszjk). Controlled: emits toggled(newValue).
Rectangle {
    id: row
    property bool checked: false
    property string icon: ""
    property string label: ""
    property string desc: ""
    signal toggled(bool value)

    implicitHeight: 44
    radius: Theme.radiusInner
    color: Theme.subtleFill
    border.width: 1
    border.color: checked ? Qt.alpha(Theme.accent, 0.25) : "transparent"

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
        spacing: 10
        Label {
            text: row.icon
            font.family: Theme.iconFont; font.pixelSize: 20
            color: row.checked ? Theme.accent : Theme.fgMuted
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Label { Layout.fillWidth: true; text: row.label; font.family: Theme.textFont; font.pixelSize: 14; font.weight: 800; color: Theme.fgMain }
            Label {
                visible: row.desc !== ""
                text: row.desc
                font.family: Theme.textFont; font.pixelSize: 11; color: Theme.fgMuted
                Layout.fillWidth: true; elide: Text.ElideRight
            }
        }
        Toggle {
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            checked: row.checked
            onToggled: row.toggled(!row.checked)
        }
    }
}
