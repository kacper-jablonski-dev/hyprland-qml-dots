pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// The player the bar shows: the one that is playing (the most recently
// started if several), else none. Brave can appear twice (its own MPRIS entry
// and Plasma's browser integration); one of them is enough.
Singleton {
    id: root
    readonly property var players: Mpris.players.values.filter(p => p.trackTitle !== "")
    property var last: null

    readonly property var active: {
        const playing = players.filter(p => p.isPlaying)
        if (playing.length === 0) return null
        if (last && playing.includes(last)) return last
        return playing[0]
    }
    readonly property bool playing: active !== null

    // Remember which one started last
    Instantiator {
        model: Mpris.players
        delegate: Connections {
            required property var modelData
            target: modelData
            function onIsPlayingChanged() { if (modelData.isPlaying) root.last = modelData }
        }
    }
}
