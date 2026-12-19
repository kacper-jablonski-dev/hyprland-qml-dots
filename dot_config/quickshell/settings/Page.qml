import QtQuick
import QtQuick.Layouts
import "../theme.js" as Theme
import "controls"

// A settings page: title, optional subtitle, then the rows (default content)
// in a scrolling column.
Flickable {
    id: page
    property string title: ""
    property string subtitle: ""
    default property alias rows: col.data

    contentHeight: col.implicitHeight + 40
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // Faster wheel than Flickable's default
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => {
            const dy = e.pixelDelta.y ? e.pixelDelta.y * 2 : e.angleDelta.y / 120 * 120
            page.contentY = Math.max(0, Math.min(page.contentHeight - page.height, page.contentY - dy))
        }
    }

    ColumnLayout {
        id: col
        width: Math.min(page.width - 48, 760)
        x: (page.width - width) / 2
        y: 24
        spacing: 8

        SectionHeader { text: page.title; variant: "page"; Layout.fillWidth: true }
        Text {
            visible: page.subtitle !== ""
            text: page.subtitle
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            wrapMode: Text.Wrap
            font.family: Theme.textFont; font.pixelSize: 12
            color: Theme.fgMuted
        }
    }
}
