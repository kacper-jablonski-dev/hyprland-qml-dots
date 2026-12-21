pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// The notification server (replaces mako). Popups show every tracked
// notification; one leaves when it expires, is dismissed or the app closes it.
//
// Every notification is also copied into `history` (newest first, at most
// 200) for the dashboard, which groups it by day (`groups`). The copies are
// plain objects, so they outlive the notification itself; images are kept
// only when they are files, since the image:// URLs Quickshell hands out die
// with the notification.
//
// Do not disturb: non-critical notifications go to the history only, no popup.
// The history is saved to ~/.local/state/quickshell/notifications.json, so it
// survives a logout; unread count and DND survive shell reloads only.
Singleton {
    id: root
    readonly property var list: server.trackedNotifications.values
    // Plain JS array for the UI; persisted as JSON, since a JS value can't be
    // carried into the new engine on a reload
    property var history: []
    readonly property alias unread: state.unread
    property alias dnd: state.dnd

    readonly property int maxHistory: 200

    PersistentProperties {
        id: state
        reloadableId: "notificationHistory"
        property int unread: 0
        property bool dnd: false
        // Where the history lived before the file (until 2026-12-21): carried
        // over once if the file doesn't exist yet
        property string historyJson: "[]"
        onReloaded: {
            if (!root.history.length && historyJson !== "[]") {
                try { root.history = JSON.parse(historyJson) } catch (e) {}
                root.loaded = true
                saveTimer.restart()
            }
            historyJson = "[]"
        }
    }

    // ── SAVED HISTORY ────────────────────────────────────────────────────────
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell"
    property bool loaded: false
    FileView {
        id: store
        path: root.stateDir + "/notifications.json"
        printErrors: false
        blockLoading: true
        atomicWrites: true
        onLoaded: {
            try { root.history = JSON.parse(text()) } catch (e) { root.history = [] }
            root.loaded = true
        }
        onLoadFailed: root.loaded = true     // first run: no file yet
    }
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", root.stateDir])
    // Bursts (a chat app sending five at once) are written once
    Timer { id: saveTimer; interval: 1000; onTriggered: store.setText(JSON.stringify(root.history)) }
    onHistoryChanged: if (loaded) saveTimer.restart()

    // ── DAYS ─────────────────────────────────────────────────────────────────
    // [{ day: "2026-12-21", label: "Today", items: [...] }], newest day first
    readonly property var groups: {
        const out = []
        for (const h of history) {
            const key = Qt.formatDate(new Date(h.time), "yyyy-MM-dd")
            if (!out.length || out[out.length - 1].day !== key) out.push({ day: key, items: [] })
            out[out.length - 1].items.push(h)
        }
        return out
    }
    function dayLabel(key, now) {
        const today = new Date(now); today.setHours(0, 0, 0, 0)
        const [y, m, d] = key.split("-").map(Number)
        const days = Math.round((today - new Date(y, m - 1, d)) / 86400000)
        if (days === 0) return "Today"
        if (days === 1) return "Yesterday"
        if (days < 7) return Qt.formatDate(new Date(y, m - 1, d), "dddd")
        return Qt.formatDate(new Date(y, m - 1, d), days < 300 ? "d MMMM" : "d MMMM yyyy")
    }

    function remove(id) {
        root.history = root.history.filter(h => h.id !== id)
    }
    function clearDay(key) {
        root.history = root.history.filter(h => Qt.formatDate(new Date(h.time), "yyyy-MM-dd") !== key)
    }
    function clear() {
        root.history = []
        state.unread = 0
    }
    function markRead() { state.unread = 0 }

    // Picture for a notification: its image, else the app icon, else "" (the
    // cards then draw a bell). Icon names (`notify-send -i name` arrives as
    // image://icon/name) are looked up in the icon theme first: a missing one
    // would load as Qt's pink-and-black placeholder instead of failing.
    function themed(name) { return name ? Quickshell.iconPath(name, true) : "" }
    function file(p) { return p.startsWith("/") ? "file://" + p : p }
    function iconFor(n) {
        const img = n.image || ""
        if (img.startsWith("image://icon/")) {
            const found = themed(img.slice("image://icon/".length))
            if (found) return found
        } else if (img) return file(img)
        const icon = n.appIcon || ""
        if (icon.startsWith("/") || icon.startsWith("file:")) return file(icon)
        return themed(icon)
    }

    function record(n) {
        const entry = {
            id: (root.history.length ? Math.max(...root.history.map(h => h.id)) : 0) + 1,
            appName: n.appName || "",
            summary: n.summary || "",
            body: n.body || "",
            icon: iconFor(n),
            critical: n.urgency === NotificationUrgency.Critical,
            time: Date.now()
        }
        root.history = [entry].concat(root.history).slice(0, root.maxHistory)
        state.unread++
    }

    NotificationServer {
        id: server
        keepOnReload: true          // theme reloads must not drop notifications
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            root.record(n)
            // DND: only critical ones still pop up; the rest are dropped
            // (not tracked) after the history copy above
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                n.tracked = true
        }
    }
}
