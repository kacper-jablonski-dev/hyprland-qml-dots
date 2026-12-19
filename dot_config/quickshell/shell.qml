//@ pragma UseQApplication
import QtQuick
import Quickshell
import "bar"

ShellRoot {
    // One bar per connected screen (3 on the desktop, 1 on the laptop)
    Variants {
        model: Quickshell.screens
        Bar {}
    }
}
