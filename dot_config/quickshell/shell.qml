//@ pragma UseQApplication
//@ pragma IconTheme breeze-dark
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "bar"
import "wallpaper"
import "notifications"
import "osd"
import "sharepicker"
import "areapicker"
import "halogen"
import "calendar/menu" as CalendarWindow
import "settings" as Settings
import "wppicker" as WpPicker
import "services" as Svc

ShellRoot {
    // Services start on first use: this starts Power with the shell, for its
    // battery warnings, profile toasts and `qs ipc call power`
    readonly property bool powerStarted: Svc.Power.hasBattery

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
    Toast {}
    // Ringing alarms; also starts the Alarms service with the shell
    LazyLoader {
        active: Svc.Alarms.ringing.length > 0
        AlarmCard {}
    }

    // Non-consuming Hyprland binds on Caps_Lock / Num_Lock; the toast reads the LEDs
    GlobalShortcut {
        name: "lockKeys"
        description: "Caps / Num Lock pressed (toast)"
        onPressed: Svc.Toasts.checkLockKeys()
    }

    // Screen-sharing picker: only exists while the portal is asking
    LazyLoader {
        active: Svc.SharePicker.open
        SharePicker {}
    }

    // Frozen-screen area picker (~/.local/bin/capture): one window per monitor,
    // only while open
    Variants {
        model: Svc.AreaPicker.open ? Quickshell.screens : []
        PickerWindow {}
    }

    // Calendar window (Super+K): exists only while shown. Based on quickshell-dots
    // by Juliuszjk (AGPL-3.0). qs ipc call calendar toggle | open <yyyy-MM-dd>
    Loader {
        id: calendarWindow
        active: false
        sourceComponent: CalendarWindow.CalendarMenu {
            visible: false
            onVisibleChanged: if (!visible) Qt.callLater(calendarWindow.unloadIfHidden)
        }

        function unloadIfHidden() { if (item && !item.visible) active = false }
        function openAt(dateStr)  { active = true; item.openAt(dateStr) }
        function toggle() {
            if (active && item.visible) { item.visible = false; return }
            active = true
            item.visible = true
        }
    }

    Connections {
        target: Svc.CalendarService
        function onWindowRequested(dateStr) { calendarWindow.openAt(dateStr) }
    }

    GlobalShortcut {
        name: "calendar"
        description: "Open or close the calendar window"
        onPressed: calendarWindow.toggle()
    }

    IpcHandler {
        target: "calendar"
        function toggle(): void { calendarWindow.toggle() }
        function open(date: string): void { calendarWindow.openAt(date) }
    }

    // Settings window (Super+I): exists only while shown.
    // qs ipc call settings toggle | open look|input|idle|audio|monitors
    Loader {
        id: settingsWindow
        active: false
        sourceComponent: Settings.SettingsWindow {
            onVisibleChanged: if (!visible) Qt.callLater(settingsWindow.unloadIfHidden)
        }
        function unloadIfHidden() { if (item && !item.visible) active = false }
        function open(page) { active = true; item.openPage(page) }
        function toggle() {
            if (active && item.visible) { item.visible = false; return }
            open("")
        }
    }

    GlobalShortcut {
        name: "settings"
        description: "Open or close the settings window"
        onPressed: settingsWindow.toggle()
    }

    IpcHandler {
        target: "settings"
        function toggle(): void { settingsWindow.toggle() }
        function open(page: string): void { settingsWindow.open(page) }
    }

    // Wallpaper picker (Super+W): only exists while open
    LazyLoader {
        active: Svc.WallpaperPicker.open
        WpPicker.Picker { onDismissed: Svc.WallpaperPicker.close() }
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
