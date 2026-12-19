import QtQuick
import "../theme.js" as Theme
import "../services" as Svc

// Shown while ~/.local/bin/record runs: pulsing red dot and the elapsed time.
// Click: stop and save.
Pill {
    id: pill
    clickable: true
    padding: 12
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
            width: 10; height: 10; radius: 5
            color: Theme.accentRed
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
            font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
            font.features: { "tnum": 1 }
            color: Theme.fgMain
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
