pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Screen time: seconds in front per day and app. Nothing is counted after two minutes
// without input, unless something such as a video keeps the screen awake.
Singleton {
    id: root

    readonly property string desktop: "desktop" // no window in front
    readonly property string current: idle.isIdle ? "" : ToplevelManager.activeToplevel?.appId || desktop
    property var days: ({})                     // "2026-12-15" -> { appId: seconds }

    property string counting: ""
    property real since: 0

    function total(day: string): real {
        return Object.values(days[day] ?? {}).reduce((a, b) => a + b, 0);
    }

    // [{ appId, seconds }], most used first
    function apps(day: string): var {
        return Object.entries(days[day] ?? {})
            .map(([appId, seconds]) => ({ appId, seconds }))
            .sort((a, b) => b.seconds - a.seconds);
    }

    // Books the time since the last call on the app that was in front
    function commit(): void {
        const now = Date.now();
        const seconds = (now - since) / 1000;
        // A longer gap than the timer allows means that the machine was asleep
        if (counting && seconds > 0 && seconds < 2 * tick.interval / 1000) {
            const day = Format.day(new Date(since));
            const apps = Object.assign({}, days[day]);
            apps[counting] = Math.round(((apps[counting] ?? 0) + seconds) * 10) / 10;
            days = Object.assign({}, days, { [day]: apps });
        }
        since = now;
        counting = current;
    }

    onCurrentChanged: commit()

    Timer {
        id: tick
        interval: 20000
        running: true
        repeat: true
        onTriggered: {
            root.commit();
            file.setText(JSON.stringify(root.days));
        }
    }

    IdleMonitor { id: idle; timeout: 120 }

    FileView {
        id: file
        path: Quickshell.statePath("usage.json")
        blockLoading: true
        printErrors: false // the file does not exist on the first run
    }

    Component.onCompleted: {
        try {
            days = JSON.parse(file.text() || "{}");
        } catch (e) {
            console.warn("Screen time could not be read, starting over:", e);
        }
        commit();
    }
}
