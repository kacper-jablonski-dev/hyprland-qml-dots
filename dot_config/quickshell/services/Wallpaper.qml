pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The current wallpaper: one path in ~/.local/state/wallpaper, written by
// ~/.local/bin/wallpaper. Watched, so a change shows up at once.
Singleton {
    readonly property string path: file.text().trim()

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/wallpaper"
        watchChanges: true
        printErrors: false   // missing until the first `wallpaper <file>`
        onFileChanged: reload()
    }
}
