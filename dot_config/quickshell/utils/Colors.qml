// Copied from quickshell-dots by Juliuszjk (github.com/Juliuszjk/quickshell-dots), AGPL-3.0.
// Trimmed: bg, the hover pill colours and the USOS class colours.
pragma Singleton
import QtQuick
import Quickshell
import "../theme.js" as Theme

Singleton {
    readonly property color bg: Qt.alpha(Theme.bgCard, 0.88)
    readonly property color hoverPill: Qt.alpha(Theme.accent, 0.15)
    readonly property color hoverPillStrong: Qt.alpha(Theme.accent, 0.25)

    // USOS class types in the calendar window
    function classColor(type) {
        return type === "lecture" ? Theme.accent
             : type === "classes" ? Theme.accentBlue
             : type === "lab"     ? Theme.accentRed
             : Theme.fgMuted
    }
}
