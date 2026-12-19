pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Audio bars for the media pill: cava (assets/cava.conf) runs only while a
// player is playing and prints one frame per line, "v;v;…;" with 10 values
// 0..8. While the music is silent cava's sleep_timer stops the output, so
// nothing redraws.
Singleton {
    id: root
    readonly property int count: 10
    readonly property int max: 8
    property var bars: new Array(count).fill(0)

    Process {
        command: ["cava", "-p", Quickshell.shellPath("assets/cava.conf")]
        running: Media.playing
        onRunningChanged: if (!running) root.bars = new Array(root.count).fill(0)
        stdout: SplitParser {
            onRead: line => {
                const v = line.split(";", root.count).map(Number)
                if (v.length === root.count) root.bars = v
            }
        }
    }
}
