import QtQuick
import Quickshell
import Quickshell.Widgets
import "../theme.js" as Theme

// The entries of one tray menu level (TrayMenu.qml), as 26 px rows. A submenu
// unfolds in place under its row, indented, through another TrayMenuList.
Column {
    id: list
    required property var handle        // QsMenuHandle: the tray item's menu, or a submenu's entry
    property int depth: 0
    property bool parentIcons: false    // keep a submenu's text right of its parent's
    signal triggered()

    // Without leading, trailing or doubled separators
    readonly property var entries: {
        const out = []
        for (const e of opener.children.values)
            if (!e.isSeparator || (out.length > 0 && !out[out.length - 1].isSeparator)) out.push(e)
        if (out.length > 0 && out[out.length - 1].isSeparator) out.pop()
        return out
    }
    // The icon column only exists when some entry uses it
    readonly property bool iconColumn: parentIcons || entries.some(e => e.icon !== "" || e.buttonType !== QsMenuButtonType.None)
    // Widest row; the rows themselves follow the width the parent sets
    readonly property real wanted: {
        let w = 0
        for (let i = 0; i < rows.count; i++) w = Math.max(w, rows.itemAt(i)?.wanted ?? 0)
        return w
    }

    QsMenuOpener { id: opener; menu: list.handle }

    Repeater {
        id: rows
        model: list.entries

        Column {
            id: row
            required property var modelData
            property bool unfolded: false
            readonly property real wanted: modelData.isSeparator ? 0
                : Math.max(label.x + label.implicitWidth + (modelData.hasChildren ? 28 : 10), sub.item?.wanted ?? 0)
            width: list.width

            Item {
                visible: row.modelData.isSeparator
                width: parent.width; height: 7
                Rectangle {
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                    height: 1
                    color: Theme.outline
                }
            }

            Rectangle {
                visible: !row.modelData.isSeparator
                width: parent.width; height: Theme.itemH
                radius: Theme.radiusInner
                color: mouse.containsMouse && row.modelData.enabled ? Theme.bgItemHover : "transparent"
                opacity: row.modelData.enabled ? 1 : 0.45

                Item {
                    id: mark
                    readonly property int button: row.modelData.buttonType
                    readonly property bool on: row.modelData.checkState !== Qt.Unchecked
                    visible: list.iconColumn
                    x: 8 + list.depth * 14
                    width: 16; height: parent.height
                    Text {
                        anchors.centerIn: parent
                        visible: mark.button !== QsMenuButtonType.None
                        text: mark.button === QsMenuButtonType.RadioButton
                            ? (mark.on ? "\u{F043E}" : "\u{F043D}")
                            : (mark.on ? "\u{F0132}" : "\u{F0131}")
                        font.family: Theme.iconFont; font.pixelSize: 15
                        color: mark.on ? Theme.accent : Theme.fgMuted
                    }
                    IconImage {
                        anchors.centerIn: parent
                        visible: mark.button === QsMenuButtonType.None && row.modelData.icon !== ""
                        implicitSize: 16
                        source: row.modelData.icon
                    }
                }
                Text {
                    id: label
                    x: 8 + list.depth * 14 + (list.iconColumn ? 24 : 0)
                    width: parent.width - x - (row.modelData.hasChildren ? 28 : 10)
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.text
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: Theme.textFont; font.pixelSize: 12
                    color: Theme.fgMain
                }
                Text {
                    visible: row.modelData.hasChildren
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: row.unfolded ? "\u{F0140}" : "\u{F0142}"
                    font.family: Theme.iconFont; font.pixelSize: 14
                    color: Theme.fgMuted
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: row.modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (!row.modelData.enabled) return
                        if (row.modelData.hasChildren) { row.unfolded = !row.unfolded; return }
                        row.modelData.triggered()
                        list.triggered()
                    }
                }
            }

            // By URL: a component can't contain itself directly
            Loader {
                id: sub
                width: parent.width
                active: row.unfolded && row.modelData.hasChildren
                visible: active
                Component.onCompleted: setSource("TrayMenuList.qml", { handle: row.modelData, depth: list.depth + 1, parentIcons: list.iconColumn })
                Connections {
                    target: sub.item
                    function onTriggered() { list.triggered() }
                }
            }
        }
    }
}
