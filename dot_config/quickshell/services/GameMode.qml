pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Game mode: the plainest, fastest Hyprland look while playing. Values from
// quickshell-dots by Juliuszjk: no animations, blur, shadows, rounding or gaps,
// a 1 px border. Applied live (hyprctl eval), never written to a file; turning
// it off reloads Hyprland, which reads hyprland.lua and settings.lua again, so
// the normal look (with the Settings window's changes) comes back exactly.
// After a shell restart the state is read back from Hyprland.
//   Dashboard toggle · Halogen "game mode" · qs ipc call gamemode toggle
Singleton {
    id: root

    property bool active: false

    readonly property string gameLua: "hl.config({ animations = { enabled = false },"
        + " decoration = { rounding = 0, shadow = { enabled = false }, blur = { enabled = false } },"
        + " general = { gaps_in = 0, gaps_out = 0, border_size = 1 } })"

    function set(on) {
        if (on === active) return
        active = on
        if (on) Quickshell.execDetached(["hyprctl", "eval", gameLua])
        else Quickshell.execDetached(["hyprctl", "reload"])
        Quickshell.execDetached(["notify-send", "-a", "Game mode", "-i", "input-gaming",
            on ? "Game mode on" : "Game mode off",
            on ? "No animations, blur, shadows or gaps" : "Normal look restored"])
    }
    function toggle() { set(!active) }

    // On start: it is on when Hyprland still has the game look
    Process {
        running: true
        command: ["bash", "-c", "for o in animations:enabled decoration:blur:enabled general:gaps_out; do hyprctl getoption $o -j | tr -d '\\n'; echo; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const v = String(text).trim().split("\n").map(l => JSON.parse(l))
                    root.active = v[0].bool === false && v[1].bool === false
                                  && String(v[2].css ?? "").trim() === "0 0 0 0"
                } catch (e) {}
            }
        }
    }

    IpcHandler {
        target: "gamemode"
        function toggle(): void { root.toggle() }
        function on(): void { root.set(true) }
        function off(): void { root.set(false) }
    }
}
