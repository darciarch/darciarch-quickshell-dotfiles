pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// CPU, memory, temperature and uptime straight from /proc and /sys
Singleton {
    id: root

    readonly property int samples: 46        // points kept for the ridge chart
    readonly property int sampleSeconds: 2

    property int cpu: 0
    property int memory: 0
    property real memoryGi: 0
    property real memoryTotalGi: 0
    property int temperature: 0
    property int uptimeMinutes: 0
    property list<real> cpuHistory: []
    property list<real> memoryHistory: []

    readonly property bool critical: cpu > 90 || memory > 90
    readonly property bool warning: cpu > 70 || memory > 80

    property real lastTotal: 0
    property real lastIdle: 0
    property string thermalZone: ""

    readonly property string uptime: {
        const d = Math.floor(uptimeMinutes / 1440);
        const h = Math.floor(uptimeMinutes / 60) % 24;
        const m = uptimeMinutes % 60;
        return [d ? `${d} d` : "", h ? `${h} h` : "", `${m} min`].filter(s => s).join(" ");
    }

    function push(history: var, value: real): var {
        return [...history, value].slice(-samples);
    }

    function update(): void {
        stat.reload();
        const t = stat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
        const total = t.reduce((a, b) => a + b, 0);
        const idle = t[3] + t[4];
        const first = lastTotal === 0; // the first reading is the average since boot
        if (total > lastTotal)
            cpu = Math.round(100 * (1 - (idle - lastIdle) / (total - lastTotal)));
        lastTotal = total;
        lastIdle = idle;

        meminfo.reload();
        const mem = meminfo.text();
        const kib = key => Number(mem.match(new RegExp(`^${key}:\\s+(\\d+)`, "m"))?.[1] ?? 0);
        const used = kib("MemTotal") - kib("MemAvailable");
        memory = Math.round(100 * used / (kib("MemTotal") || 1));
        memoryGi = used / 1048576;
        memoryTotalGi = kib("MemTotal") / 1048576;

        if (thermalZone) {
            thermal.reload();
            temperature = Math.round(parseInt(thermal.text()) / 1000) || 0;
        }

        uptimeFile.reload();
        uptimeMinutes = Math.floor(parseFloat(uptimeFile.text()) / 60);

        if (!first) {
            cpuHistory = push(cpuHistory, cpu);
            memoryHistory = push(memoryHistory, memory);
        }
    }

    Process {
        running: true
        command: ["sh", "-c", "grep -l x86_pkg_temp /sys/class/thermal/thermal_zone*/type | head -n1"]
        stdout: StdioCollector { onStreamFinished: root.thermalZone = text.trim().replace(/type$/, "temp") }
    }

    FileView { id: stat; path: "/proc/stat"; blockAllReads: true }
    FileView { id: meminfo; path: "/proc/meminfo"; blockAllReads: true }
    FileView { id: uptimeFile; path: "/proc/uptime"; blockAllReads: true }
    FileView { id: thermal; path: root.thermalZone; blockAllReads: true }

    Timer {
        interval: root.sampleSeconds * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.update()
    }
}
