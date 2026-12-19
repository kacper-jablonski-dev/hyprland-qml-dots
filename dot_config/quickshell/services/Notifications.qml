pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// The notification server (replaces mako). Popups show every tracked
// notification; one leaves when it expires, is dismissed or the app closes it.
//
// Every notification is also copied into `history` (newest first, at most
// 50) for the dashboard. The copies are plain objects, so they outlive the
// notification itself; images are kept only when they are files, since the
// image:// URLs Quickshell hands out die with the notification.
//
// Do not disturb: non-critical notifications go to the history only, no popup.
// History, unread count and DND survive shell reloads (wallpaper changes
// reload the shell), not a logout.
Singleton {
    id: root
    readonly property var list: server.trackedNotifications.values
    // Plain JS array for the UI; persisted as JSON, since a JS value can't be
    // carried into the new engine on a reload
    property var history: []
    readonly property alias unread: state.unread
    property alias dnd: state.dnd

    readonly property int maxHistory: 50

    PersistentProperties {
        id: state
        reloadableId: "notificationHistory"
        property string historyJson: "[]"
        property int unread: 0
        property bool dnd: false
        property int nextId: 1
        onReloaded: root.history = JSON.parse(historyJson)
    }
    onHistoryChanged: state.historyJson = JSON.stringify(history)

    function remove(id) {
        root.history = root.history.filter(h => h.id !== id)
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
            id: state.nextId++,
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
