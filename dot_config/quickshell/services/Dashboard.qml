pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Dashboard state: which monitor it's open on, the quick toggles, power actions.
// Toggles survive shell reloads (not a logout, so the night stays a choice).
//   caffeine:   every bar holds an idle inhibitor, so hypridle doesn't lock or
//               turn the screens off
//   nightLight: hyprsunset runs while it's on (killed when switched off)
Singleton {
    id: root
    property string tab: "home"     // dashboard tab: "home" | "media" | "tools" | "system" | "weather"; kept between openings
    // Media tab: the player picked there, else the playing one, else the first
    property var chosenPlayer: null
    readonly property var player: (chosenPlayer && Media.players.includes(chosenPlayer)) ? chosenPlayer
                                  : (Media.active ?? Media.players[0] ?? null)

    // Screen name the dashboard is open on, "" when closed
    property string openOn: ""
    // Pinned (header button): close() does nothing, so clicks elsewhere, Esc and
    // actions inside leave it open. The bell and Super+N still close it, which unpins
    property bool pinned: false
    onOpenOnChanged: if (openOn === "") pinned = false
    property alias caffeine: state.caffeine
    property alias nightLight: state.nightLight
    readonly property int nightTemp: 4500

    PersistentProperties {
        id: state
        reloadableId: "dashboard"
        property bool caffeine: false
        property bool nightLight: false
    }

    function toggle(screenName) {
        openOn = openOn === screenName ? "" : screenName
    }
    function close() { if (!pinned) openOn = "" }
    // Open on a tab (the weather pill, IPC); on that tab already: close
    function openTab(name, screenName) {
        if (openOn === screenName && tab === name) { openOn = ""; return }
        tab = name
        openOn = screenName
    }

    // Super+N: open on the focused monitor (or close)
    GlobalShortcut {
        name: "dashboard"
        description: "Open or close the dashboard"
        onPressed: root.toggle(Hyprland.focusedMonitor?.name ?? "")
    }

    // From scripts and binds: qs ipc call dashboard <function>
    IpcHandler {
        target: "dashboard"
        function toggle(): void { root.toggle(Hyprland.focusedMonitor?.name ?? "") }
        // Open on the System tab (or switch to it)
        function media(): void { root.tab = "media"; if (root.openOn === "") root.toggle(Hyprland.focusedMonitor?.name ?? "") }
        function tools(): void { root.tab = "tools"; if (root.openOn === "") root.toggle(Hyprland.focusedMonitor?.name ?? "") }
        function system(): void { root.tab = "system"; if (root.openOn === "") root.toggle(Hyprland.focusedMonitor?.name ?? "") }
        function weather(): void { root.tab = "weather"; if (root.openOn === "") root.toggle(Hyprland.focusedMonitor?.name ?? "") }
        function silent(): void { Notifications.dnd = !Notifications.dnd }
        function caffeine(): void { root.caffeine = !root.caffeine }
        function night(): void { root.nightLight = !root.nightLight }
    }

    Process {
        command: ["hyprsunset", "-t", String(root.nightTemp)]
        running: root.nightLight
    }

    function run(cmd) {
        close()
        Quickshell.execDetached(cmd)
    }
    function lock()     { run(["loginctl", "lock-session"]) }
    function logout()   { run(["uwsm", "stop"]) }
    function reboot()   { run(["systemctl", "reboot"]) }
    function poweroff() { run(["systemctl", "poweroff"]) }
}
