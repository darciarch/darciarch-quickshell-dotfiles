pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property int percent: Math.round((sink?.audio?.volume ?? 0) * 100)
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property bool micMuted: source?.audio?.muted ?? false
    readonly property bool bluetooth: sink?.name.startsWith("bluez") ?? false
    readonly property string output: sink?.description ?? "No output"

    readonly property string icon: bluetooth ? (muted ? "󰟎" : "󰋋")
        : muted ? "󰝟"
        : ["󰕿", "󰖀", "󰕾"][Math.min(2, Math.floor(percent / 34))]

    function setVolume(value: real, limit: real): void {
        if (sink?.audio)
            sink.audio.volume = Math.max(0, Math.min(limit, value));
    }

    function step(direction: int): void {
        setVolume((percent + 5 * direction) / 100, 1.2);
    }

    function toggleMute(): void {
        if (sink?.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    function toggleMic(): void {
        if (source?.audio)
            source.audio.muted = !source.audio.muted;
    }

    // Volume and mute are only reported for tracked nodes
    PwObjectTracker { objects: [root.sink, root.source] }
}
