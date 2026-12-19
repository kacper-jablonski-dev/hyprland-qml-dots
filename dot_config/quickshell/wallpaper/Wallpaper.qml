import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services" as Svc

// Wallpaper on the background layer of one screen, cross-fading on change.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "#000000"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "qs-wallpaper"   // not shell-*: no blur needed here

    // Two images: the new one loads underneath, then fades in over the old one
    property bool showA: true
    property string current: Svc.Wallpaper.path
    onCurrentChanged: {
        const next = showA ? imgB : imgA
        next.source = current ? "file://" + current : ""
    }

    Image {
        id: imgA
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(win.width, win.height)   // decode at screen size, not 4500 px
        opacity: win.showA ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.InOutQuad } }
        onStatusChanged: if (status === Image.Ready && source !== "" && !win.showA) win.showA = true
    }
    Image {
        id: imgB
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(win.width, win.height)
        opacity: win.showA ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.InOutQuad } }
        onStatusChanged: if (status === Image.Ready && source !== "" && win.showA) win.showA = false
    }
}
