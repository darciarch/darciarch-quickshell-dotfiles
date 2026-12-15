import QtQuick
import Quickshell
import qs.common
import qs.services

// Right side of the bar. Left click opens the panel that belongs to the item; the
// stopwatch and the bell have their own action.
Row {
    id: root

    property string panel: ""   // the open one
    property real maxWidth: 500
    signal requested(string name)

    // Space left for the track title
    readonly property real fixedWidth: fixed.implicitWidth + (stopwatch.visible ? stopwatch.width : 0) + (load.visible ? load.width : 0)

    BarItem {
        visible: Media.title !== "" && (Media.playing || root.panel === "media")
        open: root.panel === "media"
        onClicked: root.requested("media")
        onRightClicked: Media.player?.togglePlaying()

        Glyph { height: parent.height; text: "󰎇"; font.pixelSize: 13; color: Theme.dim }
        Label {
            height: parent.height
            width: Math.min(implicitWidth, 190, Math.max(0, root.maxWidth - root.fixedWidth - 40))
            text: Media.title
            color: Theme.dim
            elide: Text.ElideRight
        }
    }

    BarItem {
        id: stopwatch
        visible: Store.stopwatchActive
        onClicked: Store.toggleStopwatch()
        onRightClicked: Store.resetStopwatch()

        Glyph { height: parent.height; text: Store.stopwatchRunning ? "󱎫" : "󰏤"; color: time.color }
        Stopwatch { id: time; height: parent.height; color: Store.stopwatchRunning ? Theme.water : Theme.dim }
    }

    // Only there when the machine is struggling
    BarItem {
        id: load
        visible: SysInfo.warning
        onClicked: root.requested("control")

        Glyph { height: parent.height; text: "󰓅"; color: SysInfo.critical ? Theme.coral : Theme.amber }
        Numeral {
            height: parent.height
            text: SysInfo.cpu > 70 ? `CPU ${SysInfo.cpu}%` : `RAM ${SysInfo.memory}%`
            color: SysInfo.critical ? Theme.coral : Theme.amber
        }
    }

    Row {
        id: fixed

        BarItem {
            visible: Brightness.device !== ""
            open: root.panel === "control"
            onClicked: root.requested("control")
            onScrolled: direction => Brightness.step(direction)
            Glyph { height: parent.height; text: ["󰃞", "󰃟", "󰃠"][Math.min(2, Math.floor(Brightness.percent / 34))] }
        }

        BarItem {
            open: root.panel === "control"
            onClicked: root.requested("control")
            onRightClicked: Audio.toggleMute()
            onScrolled: direction => Audio.step(direction)
            Glyph { height: parent.height; text: Audio.icon; color: Audio.muted ? Theme.faint : Theme.text }
            Glyph { height: parent.height; visible: Audio.micMuted; text: "󰍭"; color: Theme.faint }
        }

        BarItem {
            open: root.panel === "network"
            onClicked: root.requested("network")
            Glyph { height: parent.height; text: Connectivity.wifiIcon; color: Connectivity.network ? Theme.text : Theme.faint }
            Glyph { height: parent.height; visible: Connectivity.connected.length > 0; text: "󰂱" }
        }

        BarItem {
            visible: Battery.present
            open: root.panel === "power"
            onClicked: root.requested("power")

            Numeral {
                height: parent.height
                text: Battery.percent
                color: Battery.critical ? Theme.coral : Battery.low ? Theme.amber : Theme.text
            }
            BatteryCell { anchors.verticalCenter: parent.verticalCenter }
        }

        BarItem {
            onClicked: Quickshell.execDetached(["swaync-client", "-t", "-sw"])
            onRightClicked: Quickshell.execDetached(["swaync-client", "-d", "-sw"])

            Glyph { height: parent.height; text: Swaync.dnd ? "󰂛" : "󰂚"; color: Swaync.dnd ? Theme.faint : Theme.text }
            Numeral {
                height: parent.height
                visible: Swaync.count > 0
                text: Swaync.count
                color: Theme.coral
            }
        }
    }
}
