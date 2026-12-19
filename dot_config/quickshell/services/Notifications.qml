pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// The notification server (replaces mako). Popups show every tracked
// notification; one leaves when it expires, is dismissed or the app closes it.
Singleton {
    id: root
    readonly property var list: server.trackedNotifications.values

    NotificationServer {
        id: server
        keepOnReload: true          // theme reloads must not drop notifications
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => n.tracked = true
    }
}
