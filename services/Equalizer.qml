pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Ten band equalizer for everything that plays. The filter only runs while a band is
// off zero, so "Flat" leaves the sound completely untouched.
Singleton {
    id: root

    readonly property var bands: ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    readonly property int range: 12 // dB up and down
    readonly property var presets: [
        { name: "Flat",    gains: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] },
        { name: "Bass",    gains: [6, 5, 4, 2.5, 1, 0, 0, 0, 0, 0] },
        { name: "Treble",  gains: [0, 0, 0, 0, 0, 1, 2.5, 4, 5, 6] },
        { name: "Vocal",   gains: [-3, -2, -0.5, 1.5, 3.5, 3.5, 2.5, 1, 0, -1] },
        { name: "Pop",     gains: [-1, 0, 1.5, 3, 3.5, 2.5, 0.5, -0.5, -1, -1] },
        { name: "Rock",    gains: [4.5, 3.5, 2, 0.5, -1, -0.5, 1.5, 3, 4, 4] },
        { name: "Jazz",    gains: [3, 2, 1, 1.5, -1, -1, 0, 1.5, 2.5, 3] },
        { name: "Classic", gains: [4, 3, 2, 1, -0.5, -0.5, 0, 1.5, 2.5, 3] }
    ]

    readonly property var gains: Store.equalizer
    readonly property bool active: gains.some(g => g !== 0)
    readonly property string preset: presets.find(p => p.gains.every((g, i) => g === gains[i]))?.name ?? "Custom"
    readonly property var node: Pipewire.nodes.values.find(n => n.name === "qs-equalizer") ?? null

    function choose(name: string): void {
        Store.equalizer = presets.find(p => p.name === name).gains;
    }

    function setBand(index: int, gain: real): void {
        const next = [...gains];
        next[index] = Math.round(Math.max(-range, Math.min(range, gain)) * 2) / 2;
        Store.equalizer = next;
    }

    onGainsChanged: throttle.start()
    onNodeChanged: throttle.start()
    onActiveChanged: if (!active) linger.restart()

    // Also limits how often a dragged slider gets through
    Timer {
        id: throttle
        interval: 50
        onTriggered: {
            if (!root.node)
                return;
            const params = root.gains.map((g, i) => `"band${i}:Gain" ${g.toFixed(1)}`);
            // Boosted bands would clip, so everything goes down by the highest boost
            params.push(`"preamp:Gain" ${(-Math.max(0, ...root.gains)).toFixed(1)}`);
            Quickshell.execDetached(["pw-cli", "set-param", `${root.node.id}`, "Props", `{ params = [ ${params.join(" ")} ] }`]);
        }
    }

    // Passing through zero while dragging must not stop and start the filter
    Timer { id: linger; interval: 3000 }

    Process {
        id: filter
        running: root.active || linger.running
        command: ["pipewire", "-c", Quickshell.shellPath("scripts/equalizer.conf")]
    }
}
