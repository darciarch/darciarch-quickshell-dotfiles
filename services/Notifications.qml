pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// The notification server of the shell (it took over from swaync). Everything stays
// in the centre until it is dismissed; new ones also pop up for a few seconds, unless
// do not disturb is on. Critical ones always pop up.
Singleton {
    id: root

    readonly property var list: [...server.trackedNotifications.values].reverse()   // newest first
    readonly property int count: list.length
    readonly property bool dnd: Store.dnd
    property var popups: []          // shown as toasts right now, newest first
    property bool centreOpen: false  // nothing pops up while the centre is open
    property real now: Date.now()    // for "5 min ago", ticks while there is something to show

    signal arrived

    function toggleDnd(): void {
        Store.dnd = !Store.dnd;
    }

    function clear(): void {
        popups = [];
        for (const n of [...server.trackedNotifications.values])
            n.dismiss();
    }

    // Takes it off the screen, it stays in the centre. Transient ones are not kept.
    function hidePopup(n: var): void {
        popups = popups.filter(p => p !== n);
        if (n && n.transient)
            n.expire();
    }

    function isCritical(n: var): bool {
        return (n?.urgency ?? NotificationUrgency.Normal) === NotificationUrgency.Critical;
    }

    // Milliseconds a toast stays up; critical ones stay until they are closed
    function timeout(n: var): int {
        if (isCritical(n))
            return 0;
        const asked = (n?.expireTimeout ?? 0) * 1000;
        return asked > 0 ? Math.max(4000, Math.min(20000, asked)) : 6500;
    }

    function received(n: var): real {
        return stamps.times[n?.id] ?? 0;
    }

    function ago(n: var): string {
        const at = received(n);
        if (!at)
            return "";
        const minutes = Math.floor((now - at) / 60000);
        return minutes < 1 ? "now"
            : minutes < 60 ? `${minutes} min ago`
            : minutes < 1440 ? `${Math.floor(minutes / 60)} h ago`
            : new Date(at).toLocaleDateString(Qt.locale("en_US"), "d MMM");
    }

    // An icon name, a path or an image url, whatever the app sent
    function url(source: string): string {
        if (!source)
            return "";
        if (source.startsWith("/"))
            return `file://${source}`;
        if (source.includes("://"))
            return source;
        return Quickshell.iconPath(source, true);
    }

    function icon(n: var): string {
        if (!n)
            return "";
        return url(n.appIcon) || url(n.desktopEntry) || Apps.icon(n.desktopEntry || n.appName);
    }

    // Arrival times survive a reload of the shell, like the notifications themselves
    PersistentProperties {
        id: stamps
        reloadableId: "notificationTimes"
        property var times: ({})
    }

    Timer {
        interval: 30000
        running: root.count > 0
        repeat: true
        onTriggered: root.now = Date.now()
    }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        actionsSupported: true
        imageSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true

        onNotification: n => {
            n.tracked = true;
            root.now = Date.now();
            stamps.times = Object.assign({}, stamps.times, { [n.id]: root.now });
            n.closed.connect(() => {
                root.popups = root.popups.filter(p => p !== n);
                const times = Object.assign({}, stamps.times);
                delete times[n.id];
                stamps.times = times;
            });
            root.arrived();
            if (root.centreOpen || (root.dnd && !root.isCritical(n)))
                return;
            root.popups = [n, ...root.popups.filter(p => p !== n)];
        }
    }
}
