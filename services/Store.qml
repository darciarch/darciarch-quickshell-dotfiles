pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Small state that survives restarts: bar-less workspaces, the stopwatch, equalizer
// bands, the place for the weather, the colours taken from the wallpaper and do not disturb
Singleton {
    id: root

    readonly property bool stopwatchRunning: saved.stopwatchStart > 0
    readonly property bool stopwatchActive: stopwatchRunning || saved.stopwatchElapsed > 0

    property alias equalizer: saved.equalizer
    property alias weatherPlace: saved.weatherPlace
    property alias palette: saved.palette
    property alias dnd: saved.dnd

    function isHidden(id: int): bool {
        return saved.hiddenWorkspaces.includes(id);
    }

    function toggleWorkspaceBar(): void {
        const id = Hyprland.focusedWorkspace?.id;
        if (id === undefined)
            return;
        saved.hiddenWorkspaces = isHidden(id)
            ? saved.hiddenWorkspaces.filter(w => w !== id)
            : [...saved.hiddenWorkspaces, id];
    }

    // Elapsed milliseconds at the given time
    function stopwatchElapsed(now: real): real {
        return saved.stopwatchElapsed + (stopwatchRunning ? Math.max(0, now - saved.stopwatchStart) : 0);
    }

    function toggleStopwatch(): void {
        const now = Date.now();
        if (stopwatchRunning) {
            saved.stopwatchElapsed = stopwatchElapsed(now);
            saved.stopwatchStart = 0;
        } else {
            saved.stopwatchStart = now;
        }
    }

    function resetStopwatch(): void {
        saved.stopwatchStart = 0;
        saved.stopwatchElapsed = 0;
    }

    FileView {
        path: Quickshell.statePath("state.json")
        blockLoading: true
        printErrors: false // the file does not exist on the first run
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: saved
            property list<int> hiddenWorkspaces: []
            property real stopwatchStart: 0
            property real stopwatchElapsed: 0
            property list<real> equalizer: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] // dB per band
            property var weatherPlace: ({})   // { name, latitude, longitude }, empty = time zone
            property var palette: ({})        // empty = the colours in Theme.qml
            property bool dnd: false          // notifications do not pop up
        }
    }
}
