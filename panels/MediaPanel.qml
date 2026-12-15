import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.common
import qs.services

// The record that is playing, and the equalizer for everything that plays
ColumnLayout {
    id: root

    readonly property var player: Media.player
    readonly property bool timed: (player?.lengthSupported ?? false) && player.length > 0 && player.length < 86400

    spacing: 0

    Component.onCompleted: Spectrum.wanted = true
    Component.onDestruction: Spectrum.wanted = false

    RowLayout {
        spacing: 24

        // Turns while the music plays
        Item {
            implicitWidth: 156
            implicitHeight: 156

            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    anchors.centerIn: parent
                    width: 156 + 6 * (index + 1)
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 3
                    border.color: Theme.water
                    opacity: Media.playing ? 0.2 - 0.06 * index : 0
                    Behavior on opacity { NumberAnimation { duration: 400 } }
                }
            }
            ClippingRectangle {
                id: disc
                anchors.fill: parent
                radius: width / 2
                color: Theme.raise

                RotationAnimator on rotation {
                    from: 0
                    to: 360
                    duration: 24000
                    loops: Animation.Infinite
                    running: true
                    paused: running && !Media.playing
                }

                Glyph { anchors.centerIn: parent; text: "󰎇"; color: Theme.faint; font.pixelSize: 52 }
                Image {
                    anchors.fill: parent
                    source: root.player?.trackArtUrl ?? ""
                    sourceSize: Qt.size(320, 320)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: 2
                border.color: Media.playing ? Theme.water : Theme.faint
            }
            Rectangle {
                anchors.centerIn: parent
                width: 28
                height: 28
                radius: 14
                color: Theme.ink
            }
        }

        ColumnLayout {
            spacing: 0

            Numeral {
                Layout.fillWidth: true
                text: Media.title || "Nothing is playing"
                font.pixelSize: 20
                elide: Text.ElideRight
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: Media.artist
                color: Theme.dim
                elide: Text.ElideRight
            }
            RowLayout {
                Layout.topMargin: 8
                spacing: 10

                Rectangle {
                    implicitWidth: Math.min(220, outputRow.implicitWidth + 18)
                    implicitHeight: 24
                    radius: 8
                    color: Theme.raise

                    Row {
                        id: outputRow
                        x: 9
                        height: parent.height
                        spacing: 7
                        Glyph { height: parent.height; text: Audio.icon; font.pixelSize: 13 }
                        Label { height: parent.height; width: Math.min(implicitWidth, 180); text: Audio.output; font.pixelSize: 12; elide: Text.ElideRight }
                    }
                }
                Label {
                    Layout.fillWidth: true
                    text: root.player ? `via ${root.player.identity}` : ""
                    color: Theme.dim
                    font.pixelSize: 12
                    font.weight: Font.Normal
                    elide: Text.ElideRight
                }
            }

            // Position, click or drag to seek
            Item {
                id: seek
                Layout.fillWidth: true
                Layout.topMargin: 10
                implicitHeight: 20
                opacity: root.timed ? 1 : 0.4

                property real dragged: -1
                readonly property real level: !root.timed ? 0 : dragged >= 0 ? dragged : Math.min(1, root.player.position / root.player.length)

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 3
                    radius: 1.5
                    color: Theme.raiseMore
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * seek.level
                    height: 3
                    radius: 1.5
                    color: Theme.water
                }
                Rectangle {
                    visible: root.timed && root.player.canSeek
                    x: (parent.width - width) * seek.level
                    anchors.verticalCenter: parent.verticalCenter
                    width: 4
                    height: seekMouse.pressed ? 20 : seekMouse.containsMouse ? 18 : 14
                    radius: 2
                    color: Theme.text
                    Behavior on height { NumberAnimation { duration: 100 } }
                }
                MouseArea {
                    id: seekMouse
                    anchors.fill: parent
                    enabled: root.timed && root.player.canSeek
                    hoverEnabled: true
                    preventStealing: true
                    function at(x: real): real { return Math.max(0, Math.min(1, x / width)); }
                    onPressed: event => seek.dragged = at(event.x)
                    onPositionChanged: event => { if (pressed) seek.dragged = at(event.x); }
                    onReleased: event => {
                        root.player.position = at(event.x) * root.player.length;
                        seek.dragged = -1;
                    }
                    onCanceled: seek.dragged = -1
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.topMargin: 2
                implicitHeight: 44

                Numeral {
                    text: root.timed ? Format.clock(seek.level * root.player.length) : ""
                    color: Theme.dim
                    font.pixelSize: 12
                }
                Numeral {
                    anchors.right: parent.right
                    text: root.timed ? Format.clock(root.player.length) : ""
                    color: Theme.dim
                    font.pixelSize: 12
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 4
                    spacing: 12

                    ActionButton {
                        framed: false
                        iconSize: 22
                        icon: "󰒮"
                        enabled: root.player?.canGoPrevious ?? false
                        opacity: enabled ? 1 : 0.35
                        onTriggered: root.player.previous()
                    }
                    ActionButton {
                        framed: false
                        iconSize: 34
                        tint: Theme.water
                        icon: Media.playing ? "󰏤" : "󰐊"
                        enabled: root.player !== null
                        opacity: enabled ? 1 : 0.35
                        onTriggered: root.player.togglePlaying()
                    }
                    ActionButton {
                        framed: false
                        iconSize: 22
                        icon: "󰒭"
                        enabled: root.player?.canGoNext ?? false
                        opacity: enabled ? 1 : 0.35
                        onTriggered: root.player.next()
                    }
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: 18
        Layout.bottomMargin: 14
        implicitHeight: 1
        color: Theme.hairline
    }

    RowLayout {
        Layout.fillWidth: true
        Numeral { Layout.fillWidth: true; text: "Equalizer"; font.pixelSize: 15 }
        Label { text: Equalizer.preset; color: Equalizer.active ? Theme.water : Theme.dim }
    }

    Faders {
        Layout.topMargin: 8
        Layout.fillWidth: true
        implicitWidth: 500
        implicitHeight: 178
    }

    Grid {
        id: presets
        Layout.topMargin: 12
        columns: 4
        spacing: 8

        Repeater {
            model: Equalizer.presets

            Rectangle {
                id: preset
                required property var modelData
                readonly property bool chosen: modelData.name === Equalizer.preset

                width: (root.width - 3 * presets.spacing) / 4
                height: 32
                radius: 10
                color: chosen ? Theme.water : presetMouse.containsMouse ? Theme.raiseMore : Theme.raise
                Behavior on color { ColorAnimation { duration: 140 } }

                Label {
                    anchors.centerIn: parent
                    text: preset.modelData.name
                    color: preset.chosen ? Theme.ink : Theme.text
                }
                MouseArea {
                    id: presetMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Equalizer.choose(preset.modelData.name)
                }
            }
        }
    }

    // The position does not notify by itself
    Timer {
        interval: 1000
        running: Media.playing && root.timed
        repeat: true
        onTriggered: root.player.positionChanged()
    }
}
