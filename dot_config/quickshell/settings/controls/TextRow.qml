import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../theme.js" as Theme

// A text option (keyboard layout…): icon, label, description, a field that
// applies on Enter or when it loses focus. Emits accepted(text).
Rectangle {
    id: row
    property string value: ""
    property string icon: ""
    property string label: ""
    property string desc: ""
    property string placeholder: ""
    signal accepted(string text)

    implicitHeight: 44
    radius: Theme.radiusInner
    color: Theme.subtleFill

    function commit() { if (field.text !== row.value) row.accepted(field.text.trim()) }

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
        spacing: 10
        Label { text: row.icon; font.family: Theme.iconFont; font.pixelSize: 20; color: Theme.accent }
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
        Rectangle {
            Layout.preferredWidth: 220
            Layout.preferredHeight: 28
            radius: Theme.radiusInner
            color: Theme.bgItem
            border.width: 1
            border.color: field.activeFocus ? Theme.accent : "transparent"
            TextInput {
                id: field
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                text: row.value
                font.family: Theme.textFont; font.pixelSize: 13
                color: Theme.fgMain
                selectByMouse: true
                clip: true
                onAccepted: { row.commit(); focus = false }
                onActiveFocusChanged: if (!activeFocus) row.commit()
                Keys.onEscapePressed: { text = row.value; focus = false }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: field.text === "" && !field.activeFocus
                    text: row.placeholder
                    font: field.font
                    color: Theme.fgMuted
                }
            }
        }
    }
}
