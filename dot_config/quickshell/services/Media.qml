pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// The player the bar shows: the one that is playing (the most recently
// started if several), else none. Brave can appear twice (its own MPRIS entry
// and Plasma's browser integration); one of them is enough.
Singleton {
    id: root
    // One per track: Brave's second entry (Plasma's browser integration) shows the
    // same video, named a little differently (Brave adds " - YouTube" and leaves
    // the artist out). A title that starts with one already kept counts as the
    // same; the entry with an artist wins.
    readonly property var players: {
        const kept = []
        const all = Mpris.players.values.slice().sort((a, b) => (b.trackArtist !== "") - (a.trackArtist !== ""))
        for (const p of all) {
            const t = p.trackTitle
            if (t === "") continue
            if (kept.some(k => t.startsWith(k.trackTitle) || k.trackTitle.startsWith(t))) continue
            kept.push(p)
        }
        return kept
    }
    property var last: null

    readonly property var active: {
        const playing = players.filter(p => p.isPlaying)
        if (playing.length === 0) return null
        if (last && playing.includes(last)) return last
        return playing[0]
    }
    readonly property bool playing: active !== null
    // For the bar's media chip: the playing player, else the one that played
    // last, else any with a track (so a paused one can be resumed)
    readonly property var current: active ?? ((last && players.includes(last)) ? last : (players[0] ?? null))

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
