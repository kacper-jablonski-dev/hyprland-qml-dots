// Copied from quickshell-dots by Juliuszjk (github.com/Juliuszjk/quickshell-dots), AGPL-3.0.
// Trimmed: only bg and the hover pill colours.
pragma Singleton
import QtQuick
import Quickshell
import "../theme.js" as Theme

Singleton {
    readonly property color bg: Qt.alpha(Theme.bgCard, 0.88)
    readonly property color hoverPill: Qt.alpha(Theme.accent, 0.15)
    readonly property color hoverPillStrong: Qt.alpha(Theme.accent, 0.25)
}
