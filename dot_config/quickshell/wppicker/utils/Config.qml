// Copied from quickshell-dots by Juliuszjk (github.com/Juliuszjk/quickshell-dots), AGPL-3.0.
// Adapted: paths for this setup; no awww (Quickshell draws the wallpaper).
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property string indexScript: Quickshell.env("HOME") + "/.local/bin/wp-index"
    readonly property string setScript:   Quickshell.env("HOME") + "/.local/bin/wallpaper"
    readonly property string indexFile:   (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache")
                                          + "/quickshell/wppicker/index.json"
    readonly property string wpNamespace: "wppicker"
}
