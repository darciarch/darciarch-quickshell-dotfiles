import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.services

ColumnLayout {
    id: root

    readonly property int contentWidth: 336
    spacing: 0

    component Gap: Item { implicitHeight: 14; implicitWidth: 1 }

    LevelSlider {
        Layout.preferredWidth: root.contentWidth
        icon: Audio.icon
        percent: Audio.percent
        off: Audio.muted
        onIconClicked: Audio.toggleMute()
        onMoved: value => Audio.setVolume(value, 1)
        onStepped: direction => Audio.step(direction)
    }
    LevelSlider {
        Layout.preferredWidth: root.contentWidth
        visible: Brightness.device !== ""
        icon: "󰃠"
        tint: Theme.amber
        percent: Brightness.percent
        onMoved: value => Brightness.set(value)
        onStepped: direction => Brightness.step(direction)
    }

    Gap { implicitHeight: 8 }

    ToggleRow {
        Layout.fillWidth: true
        icon: Connectivity.wifiIcon
        name: "Wi-Fi"
        status: Connectivity.wifiStatus
        on: Connectivity.wifiOn
        available: Connectivity.wifi !== null || !Connectivity.wifiOn
        onToggled: Connectivity.toggleWifi()
    }
    ToggleRow {
        Layout.fillWidth: true
        icon: Connectivity.bluetoothIcon
        name: "Bluetooth"
        status: Connectivity.bluetoothStatus
        on: Connectivity.bluetoothOn
        available: Connectivity.adapter !== null
        onToggled: Connectivity.toggleBluetooth()
    }
    ToggleRow {
        Layout.fillWidth: true
        icon: Audio.micMuted ? "󰍭" : "󰍬"
        name: "Microphone"
        status: Audio.micMuted ? "Muted" : Audio.source?.description ?? "No input"
        on: !Audio.micMuted && Audio.source !== null
        available: Audio.source !== null
        onToggled: Audio.toggleMic()
    }
    ToggleRow {
        Layout.fillWidth: true
        icon: Swaync.dnd ? "󰂛" : "󰂚"
        name: "Notifications"
        status: Swaync.dnd ? "Do not disturb" : Swaync.count > 0 ? `${Swaync.count} unread` : "None unread"
        on: !Swaync.dnd
        onToggled: Quickshell.execDetached(["swaync-client", "-d", "-sw"])
    }

    // Not a switch, so it has an arrow instead
    Item {
        Layout.fillWidth: true
        implicitHeight: 42

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: -8
            anchors.rightMargin: -8
            radius: 10
            color: Theme.raise
            opacity: wallpaperMouse.containsMouse ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Glyph { width: 30; height: parent.height; text: "󰸉"; font.pixelSize: 18 }
        Label { x: 42; height: parent.height; text: "Wallpaper" }
        Glyph { anchors.right: parent.right; width: 32; height: parent.height; text: "󰅂"; color: Theme.dim; font.pixelSize: 18 }
        MouseArea {
            id: wallpaperMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: Panels.current = "wallpaper"
        }
    }

    Gap { visible: media.visible }

    MediaCard {
        id: media
        Layout.fillWidth: true
        visible: Media.player !== null && Media.title !== ""
    }

    Gap {}

    Item {
        Layout.fillWidth: true
        implicitHeight: 18

        Row {
            spacing: 6
            Label { id: cpuLabel; text: "CPU"; color: Theme.dim }
            Numeral { anchors.baseline: cpuLabel.baseline; text: `${SysInfo.cpu}%`; color: Theme.coral }
            Numeral { anchors.baseline: cpuLabel.baseline; text: `${SysInfo.temperature}°C`; color: Theme.dim; visible: SysInfo.temperature > 0 }
        }
        Row {
            anchors.right: parent.right
            spacing: 6
            Label { id: ramLabel; text: "RAM"; color: Theme.dim }
            Numeral { anchors.baseline: ramLabel.baseline; text: `${SysInfo.memoryGi.toFixed(1)} of ${Math.round(SysInfo.memoryTotalGi)} GiB` }
        }
    }

    // The ground of the panel, so it runs out to the edges
    Ridge {
        Layout.topMargin: 6
        Layout.leftMargin: -Theme.panelPadding
        Layout.rightMargin: -Theme.panelPadding
        Layout.bottomMargin: -Theme.panelPadding
        implicitWidth: root.contentWidth + 2 * Theme.panelPadding
        implicitHeight: 60
    }
}
