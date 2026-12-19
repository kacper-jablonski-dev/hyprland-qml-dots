//@ pragma UseQApplication
import QtQuick
import Quickshell
import "bar"
import "wallpaper"

ShellRoot {
    // One wallpaper and one bar per connected screen
    Variants {
        model: Quickshell.screens
        Wallpaper {}
    }
    Variants {
        model: Quickshell.screens
        Bar {}
    }
}
