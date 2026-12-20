import QtQuick
import "../theme.js" as Theme
import "../utils"

// A bar pill: 34 px tall, fully rounded, translucent background with a hover /
// press tint and a small press bounce (sizes and feel from Juliuszjk's
// quickshell-dots). Put the content inside; `clickable` turns on the effects.
Item {
    id: pill
    default property alias content: inner.data
    property bool clickable: false
    property real padding: 15
    readonly property bool hovered: hover.hovered
    property bool pressed: false

    implicitHeight: 34
    implicitWidth: inner.childrenRect.width + padding * 2

    scale: pressed ? 0.98 : (clickable && hovered ? 1.02 : 1.0)
    y: pressed ? 1 : 0
    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
    Behavior on y { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    Rectangle { anchors.fill: parent; radius: height / 2; color: Colors.bg }
    Rectangle {
        anchors.fill: parent; radius: height / 2
        color: Theme.fgMain
        opacity: !pill.clickable ? 0 : pill.pressed ? 0.18 : (pill.hovered ? 0.12 : 0)
        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    }
    HoverHandler { id: hover }

    Item {
        id: inner
        anchors.centerIn: parent
        width: childrenRect.width
        height: childrenRect.height
    }

    // A pill's MouseAreas are declared with its content, so they land in `inner`
    // (only as big as the text and icon) while the hover tint covers the whole
    // pill: move them onto the pill itself, so the padding clicks too.
    // `anchors.fill: parent` then follows the new parent.
    Component.onCompleted: {
        for (const c of inner.children.slice())
            if (c.hasOwnProperty("acceptedButtons") && c.hasOwnProperty("containsMouse"))
                c.parent = pill
    }
}
