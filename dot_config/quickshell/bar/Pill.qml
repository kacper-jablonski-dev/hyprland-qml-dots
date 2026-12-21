import QtQuick
import "../theme.js" as Theme
import "../utils"
import "../services" as Svc

// A bar chip (utilitarian / Sway restyle): 22 px tall, fully round. With a
// `tint` (one of Theme.chips, from the wallpaper) it is a pastel fill with dark
// text; without one it is a plain grey chip. Content should colour itself with
// `fg` / `fgDim` so it reads on either. `clickable` turns on the hover shade.
// (Started from Juliuszjk's quickshell-dots pill, AGPL-3.0.)
Item {
    id: pill
    default property alias content: inner.data
    property bool clickable: false
    property real padding: 10
    property color tint: "transparent"
    readonly property bool tinted: tint.a > 0
    readonly property color fg:    tinted ? Theme.fgOnChip : Theme.fgMain
    readonly property color fgDim: tinted ? Qt.alpha(Theme.fgOnChip, 0.55) : Theme.fgMuted
    readonly property bool hovered: hover.hovered
    property bool pressed: false
    // Opens a popup: a click on it doesn't count as "outside" for popups
    // (services/OutsideClick.qml), the chip's own click toggles instead
    property bool opensPopup: false
    onHoveredChanged: if (opensPopup) Svc.OutsideClick.openerHovers += hovered ? 1 : -1
    Component.onDestruction: if (opensPopup && hovered) Svc.OutsideClick.openerHovers -= 1

    implicitHeight: 22
    implicitWidth: inner.childrenRect.width + padding * 2

    Rectangle { anchors.fill: parent; radius: height / 2; color: pill.tinted ? pill.tint : Theme.bgItem }
    Rectangle {
        anchors.fill: parent; radius: height / 2
        color: pill.tinted ? "#000000" : Theme.fgMain
        opacity: !pill.clickable ? 0 : pill.pressed ? 0.18 : (pill.hovered ? 0.10 : 0)
    }
    HoverHandler { id: hover }

    Item {
        id: inner
        anchors.centerIn: parent
        width: childrenRect.width
        height: childrenRect.height
    }

    // A pill's MouseAreas are declared with its content, so they land in `inner`
    // (only as big as the text and icon) while the hover shade covers the whole
    // pill: move them onto the pill itself, so the padding clicks too.
    // `anchors.fill: parent` then follows the new parent.
    Component.onCompleted: {
        for (const c of inner.children.slice())
            if (c.hasOwnProperty("acceptedButtons") && c.hasOwnProperty("containsMouse"))
                c.parent = pill
    }
}
