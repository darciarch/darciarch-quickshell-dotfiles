pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string device: ""
    readonly property int max: parseInt(maxFile.text()) || 0
    readonly property int percent: max > 0 ? Math.round(100 * (parseInt(current.text()) || 0) / max) : 0

    // logind-based script, shared with the brightness keys in hyprland.lua
    function step(direction: int): void {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/brightness.sh", direction > 0 ? "up" : "down"]);
    }

    // Raw value for a slider position (0..1); logind lets the active session do this without root
    function set(value: real): void {
        if (max <= 0)
            return;
        const raw = Math.max(Math.ceil(max * 0.01), Math.round(max * value)); // never off
        Quickshell.execDetached(["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto",
            "org.freedesktop.login1.Session", "SetBrightness", "ssu", "backlight", device, `${raw}`]);
    }

    Process {
        running: true
        command: ["sh", "-c", "ls /sys/class/backlight | head -n1"]
        stdout: StdioCollector { onStreamFinished: root.device = text.trim() }
    }

    FileView {
        id: maxFile
        path: root.device ? `/sys/class/backlight/${root.device}/max_brightness` : ""
    }

    FileView {
        id: current
        path: root.device ? `/sys/class/backlight/${root.device}/brightness` : ""
        watchChanges: true
        onFileChanged: reload()
    }
}
