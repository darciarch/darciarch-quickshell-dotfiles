import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.common
import qs.services

// Right side of the bar. Left click opens the panel that belongs to the item; the
// stopwatch has its own action.
Row {
    id: root

    property string panel: ""   // the open one
    property real maxWidth: 500
    signal requested(string name)

    // Middle of the focus icon, where its popup hangs
    readonly property real focusCenter: fixed.x + focusItem.x + focusItem.width / 2

    // Space left for the track title
    readonly property real fixedWidth: fixed.implicitWidth + (stopwatch.visible ? stopwatch.width : 0) + (load.visible ? load.width : 0)

    // A paused track stays a minute, so it can be resumed from here
    Timer { id: linger; interval: 60000 }
    Connections {
        target: Media
        function onPlayingChanged(): void {
            if (!Media.playing)
                linger.restart();
        }
    }

    // What is playing: the cover turns like a record and the bars move with the music.
    // Right click plays or pauses.
    BarItem {
        id: media

        readonly property bool wanted: Media.title !== "" && (Media.playing || linger.running || root.panel === "media")
        property real amplitude: Media.playing ? 1 : 0
        Behavior on amplitude { NumberAnimation { duration: 350 } }

        width: wanted ? implicitWidth : 0
        visible: width > 0
        opacity: wanted ? 1 : 0
        clip: true
        spacing: 8
        open: root.panel === "media"
        onClicked: root.requested("media")
        onRightClicked: Media.player?.togglePlaying()
        Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: 220 } }

        Item {
            width: 18
            height: parent.height

            ClippingRectangle {
                id: cover
                anchors.centerIn: parent
                width: 18
                height: 18
                radius: 9
                color: Theme.raiseMore

                RotationAnimator on rotation {
                    from: 0
                    to: 360
                    duration: 9000
                    loops: Animation.Infinite
                    running: media.visible
                    paused: running && !Media.playing
                }

                Glyph { anchors.centerIn: parent; text: "󰎇"; font.pixelSize: 11; color: Theme.dim }
                Image {
                    anchors.fill: parent
                    source: Media.player?.trackArtUrl ?? ""
                    sourceSize: Qt.size(40, 40)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            // Spindle hole of the record
            Rectangle {
                anchors.centerIn: parent
                width: 4
                height: 4
                radius: 2
                color: Theme.ink
                visible: (Media.player?.trackArtUrl ?? "") !== ""
            }
            Rectangle {
                anchors.centerIn: parent
                width: 20
                height: 20
                radius: 10
                color: "transparent"
                border.width: 1
                border.color: Media.playing ? Theme.water : Theme.faint
                Behavior on border.color { ColorAnimation { duration: 300 } }
            }
        }

        Label {
            height: parent.height
            width: Math.min(implicitWidth, 170, Math.max(0, root.maxWidth - root.fixedWidth - 70))
            text: Media.artist ? `${Media.title} · ${Media.artist}` : Media.title
            color: Media.playing ? Theme.text : Theme.dim
            elide: Text.ElideRight
            Behavior on color { ColorAnimation { duration: 300 } }
        }

        // Three bars that dance while it plays and lie down when it pauses
        Row {
            height: parent.height
            spacing: 2

            Repeater {
                model: [{ speed: 420, low: 0.25 }, { speed: 300, low: 0.45 }, { speed: 520, low: 0.15 }]

                Item {
                    id: bar
                    required property var modelData
                    property real bounce: modelData.low
                    width: 2.5
                    height: parent.height

                    SequentialAnimation on bounce {
                        running: media.visible && media.amplitude > 0
                        loops: Animation.Infinite
                        NumberAnimation { to: 1; duration: bar.modelData.speed; easing.type: Easing.InOutSine }
                        NumberAnimation { to: bar.modelData.low; duration: bar.modelData.speed * 0.8; easing.type: Easing.InOutSine }
                    }

                    Rectangle {
                        width: parent.width
                        height: 3 + 9 * bar.bounce * media.amplitude
                        y: (parent.height + 12) / 2 - height
                        radius: 1.25
                        color: Media.playing ? Theme.water : Theme.faint
                    }
                }
            }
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

        // Focus mode or screen time, picked in a little popup
        BarItem {
            id: focusItem
            open: ["focus", "screentime"].includes(root.panel)
            onClicked: root.requested("focus")

            Glyph {
                height: parent.height
                text: "󰣉"
                color: focusItem.open ? Theme.coral : Theme.text
                rotation: focusItem.hovered ? 20 : 0
                Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
            }
        }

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

        // Notification centre. Right click: do not disturb. Rings when something comes in.
        BarItem {
            open: root.panel === "notifications"
            onClicked: root.requested("notifications")
            onRightClicked: Notifications.toggleDnd()

            Glyph {
                id: bell
                height: parent.height
                text: Notifications.dnd ? "󰂠" : "󰂚"
                color: Notifications.dnd ? Theme.faint : Theme.text
                transformOrigin: Item.Top

                SequentialAnimation on rotation {
                    id: ring
                    running: false
                    NumberAnimation { to: 18; duration: 90; easing.type: Easing.OutQuad }
                    NumberAnimation { to: -15; duration: 140; easing.type: Easing.InOutQuad }
                    NumberAnimation { to: 10; duration: 120; easing.type: Easing.InOutQuad }
                    NumberAnimation { to: -6; duration: 110; easing.type: Easing.InOutQuad }
                    NumberAnimation { to: 0; duration: 120; easing.type: Easing.OutQuad }
                }
                Connections {
                    target: Notifications
                    function onArrived(): void {
                        if (!Notifications.dnd)
                            ring.restart();
                    }
                }
            }
            Numeral {
                height: parent.height
                visible: Notifications.count > 0
                text: Notifications.count
                color: Theme.coral
            }
        }
    }
}
