pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// The player that is playing, or else the first one with a track
Singleton {
    readonly property var player: Mpris.players.values.find(p => p.isPlaying)
        ?? Mpris.players.values.find(p => p.trackTitle !== "") ?? null
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
}
