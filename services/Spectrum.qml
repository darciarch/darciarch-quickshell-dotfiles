pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What is playing right now as a row of band levels from 0 to 1, low to high.
// Only measures while something is showing it.
Singleton {
    id: root

    property bool wanted: false
    readonly property int bars: 40
    property list<real> levels: []

    Process {
        running: root.wanted && Media.playing
        command: ["python3", Quickshell.shellPath("scripts/spectrum.py"), `${root.bars}`]
        stdout: SplitParser {
            onRead: line => root.levels = line.split(" ").map(Number)
        }
        onExited: root.levels = []
    }
}
