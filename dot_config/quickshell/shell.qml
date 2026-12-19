//@ pragma UseQApplication
//@ pragma IconTheme breeze-dark
import QtQuick
import Quickshell
import Quickshell.Io
import "bar"
import "wallpaper"
import "notifications"
import "osd"
import "sharepicker"
import "halogen"
import "services" as Svc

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
    Popups {}
    VolumeOsd {}

    // Screen-sharing picker: only exists while the portal is asking
    LazyLoader {
        active: Svc.SharePicker.open
        SharePicker {}
    }

    // Halogen launcher: only exists while open
    LazyLoader {
        active: Svc.Halogen.open
        Halogen {}
    }

    // No "Config reloaded" popup after a successful reload (it piles up while
    // editing and on every wallpaper change); the error popup stays.
    Connections {
        target: Quickshell
        function onReloadCompleted() { Quickshell.inhibitReloadPopup() }
    }

    // matugen rewrites theme.js on a wallpaper change. Quickshell doesn't watch
    // JS imports, so reload the shell when it changes.
    FileView {
        path: Quickshell.shellPath("theme.js")
        watchChanges: true
        onFileChanged: {
            Quickshell.inhibitReloadPopup()
            Quickshell.reload(false)
        }
    }
}
