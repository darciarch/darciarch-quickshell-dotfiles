import QtQuick
import QtQuick.Layouts
import qs.common
import qs.services

// Volume, brightness, the microphone and how hard the machine works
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
        icon: Audio.micMuted ? "󰍭" : "󰍬"
        name: "Microphone"
        status: Audio.micMuted ? "Muted" : Audio.source?.description ?? "No input"
        on: !Audio.micMuted && Audio.source !== null
        available: Audio.source !== null
        onToggled: Audio.toggleMic()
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
