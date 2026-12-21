import QtQuick
import "../theme.js" as Theme
import "../services" as Svc

// Shown while ~/.local/bin/record runs: pulsing red dot and the elapsed time.
// Click: stop and save.
Pill {
    id: pill
    clickable: true
    padding: 9
    tint: Theme.accentRed
    visible: Svc.Recorder.active

    property real now: Date.now()
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: Svc.Recorder.active
        onTriggered: pill.now = Date.now()
    }
    function elapsed() {
        const s = Math.max(0, Math.floor((now - Svc.Recorder.startedAt) / 1000))
        const two = n => String(n).padStart(2, "0")
        return (s >= 3600 ? Math.floor(s / 3600) + ":" : "") + two(Math.floor(s / 60) % 60) + ":" + two(s % 60)
    }

    Row {
        spacing: 8
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 8; height: 8; radius: 4
            color: pill.fg
            SequentialAnimation on opacity {
                running: Svc.Recorder.active
                loops: Animation.Infinite
                NumberAnimation { to: 0.35; duration: 700; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: pill.elapsed()
            font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700
            color: pill.fg
        }
    }

    MouseArea {
        anchors.fill: parent
        onPressed: pill.pressed = true
        onReleased: pill.pressed = false
        onCanceled: pill.pressed = false
        onClicked: Svc.Recorder.stop()
    }
}
