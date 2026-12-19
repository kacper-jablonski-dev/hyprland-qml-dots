pragma Singleton
import QtQuick
import Quickshell

// Temporary colours. matugen will generate these from the wallpaper later.
Singleton {
    readonly property color bg:      "#15171c"
    readonly property color surface: "#252932"
    readonly property color text:    "#e4e6eb"
    readonly property color dim:     "#878d98"
    readonly property color accent:  "#8fb4ff"
    readonly property color urgent:  "#ff7a7a"

    readonly property string font:     "Inter"
    readonly property string iconFont: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 11
    readonly property int iconSize: 14
    readonly property int barHeight: 30
}
