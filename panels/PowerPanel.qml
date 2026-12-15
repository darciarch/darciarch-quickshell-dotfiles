import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower as Power
import Quickshell.Widgets
import qs.common
import qs.services

ColumnLayout {
    id: root

    readonly property int contentWidth: 336
    readonly property color level: Battery.critical ? Theme.coral : Battery.low ? Theme.amber : Theme.water

    spacing: 0

    // Time left in the corner, power draw in the other one
    Item {
        Layout.fillWidth: true
        implicitHeight: 46

        component Digits: Rectangle {
            property alias value: digits.text
            property alias unit: unitLabel.text
            width: 44
            height: 46
            radius: 11
            color: Theme.raise
            Numeral { id: digits; anchors.horizontalCenter: parent.horizontalCenter; y: 5; font.pixelSize: 18 }
            Label { id: unitLabel; anchors.horizontalCenter: parent.horizontalCenter; y: 27; font.pixelSize: 10; color: Theme.dim }
        }

        Row {
            visible: Battery.secondsLeft > 0
            spacing: 6
            Digits { value: String(Math.floor(Battery.secondsLeft / 3600)).padStart(2, "0"); unit: "h" }
            Digits { value: String(Math.floor(Battery.secondsLeft / 60) % 60).padStart(2, "0"); unit: "min" }
            Label {
                leftPadding: 4
                height: 46
                text: Battery.charging ? "until full" : "left"
                color: Theme.dim
            }
        }
        Numeral {
            anchors.right: parent.right
            height: 46
            text: Battery.draw
            color: Theme.dim
        }
    }

    Item {
        visible: Battery.present
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 14
        Layout.bottomMargin: 22
        implicitWidth: 196
        implicitHeight: 196

        // Halo, breathes while charging
        Rectangle {
            anchors.centerIn: parent
            width: 196 + 36
            height: width
            radius: width / 2
            color: root.level
            opacity: 0.07
            SequentialAnimation on scale {
                running: Battery.charging
                loops: Animation.Infinite
                NumberAnimation { to: 1.06; duration: 1600; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 1600; easing.type: Easing.InOutSine }
            }
        }

        Ring {
            anchors.fill: parent
            thickness: 11
            track: Theme.raise
            tint: root.level
            value: Battery.percent / 100

            Column {
                anchors.centerIn: parent
                spacing: 2

                Numeral {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: `${Battery.percent}%`
                    font.pixelSize: 46
                    color: Battery.critical ? Theme.coral : Battery.low ? Theme.amber : Theme.text
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 5
                    Glyph { visible: Battery.plugged; anchors.verticalCenter: parent.verticalCenter; text: "󰚥"; color: Theme.dim; font.pixelSize: 13 }
                    Label {
                        text: Battery.full ? "Full" : Battery.charging ? "Charging" : Battery.plugged ? "Not charging" : "On battery"
                        color: Theme.dim
                    }
                }
            }
        }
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
    LevelSlider {
        Layout.preferredWidth: root.contentWidth
        icon: Audio.icon
        percent: Audio.percent
        off: Audio.muted
        onIconClicked: Audio.toggleMute()
        onMoved: value => Audio.setVolume(value, 1)
        onStepped: direction => Audio.step(direction)
    }

    Segments {
        Layout.fillWidth: true
        Layout.topMargin: 14
        options: [
            { value: Power.PowerProfile.PowerSaver, name: "Saver", icon: "󰌪" },
            { value: Power.PowerProfile.Balanced, name: "Balanced", icon: "󰗑" },
            { value: Power.PowerProfile.Performance, name: "Perform", icon: "󰓅" }
        ].filter(o => o.value !== Power.PowerProfile.Performance || Power.PowerProfiles.hasPerformanceProfile)
        value: Power.PowerProfiles.profile
        onPicked: value => Power.PowerProfiles.profile = value
    }

    // The wallpaper in use, opens the picker
    Item {
        id: wallpaper
        Layout.fillWidth: true
        Layout.topMargin: 14
        implicitHeight: 62

        readonly property var current: Wallpapers.list.find(w => w.path === Wallpapers.current) ?? null

        ClippingRectangle {
            anchors.fill: parent
            radius: 14
            color: Theme.raise

            Image {
                anchors.fill: parent
                source: wallpaper.current ? `file://${wallpaper.current.thumb}` : Wallpapers.current ? `file://${Wallpapers.current}` : ""
                sourceSize.width: 720
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                scale: wallpaperMouse.containsMouse ? 1.08 : 1
                Behavior on scale { NumberAnimation { duration: 500; easing.type: Easing.OutQuint } }
            }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.alpha(Theme.ink, 0.88) }
                    GradientStop { position: 0.6; color: Qt.alpha(Theme.ink, 0.45) }
                    GradientStop { position: 1; color: Qt.alpha(Theme.ink, 0.15) }
                }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "transparent"
            border.width: 1
            border.color: wallpaperMouse.containsMouse ? Qt.alpha(Theme.text, 0.5) : Theme.hairline
            Behavior on border.color { ColorAnimation { duration: 140 } }
        }

        Glyph { x: 14; width: 24; height: parent.height; text: "󰸉"; font.pixelSize: 18 }
        Column {
            x: 50
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - 56
            Label { text: "Wallpaper" }
            Label {
                width: parent.width
                text: wallpaper.current?.name ?? "Pick one"
                color: Theme.dim
                font.pixelSize: 12
                font.weight: Font.Normal
                elide: Text.ElideRight
            }
        }
        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 30
            height: 30
            radius: 15
            color: wallpaperMouse.containsMouse ? Theme.text : Qt.alpha(Theme.ink, 0.5)
            Behavior on color { ColorAnimation { duration: 140 } }
            Glyph {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: wallpaperMouse.containsMouse ? 2 : 0
                text: "󰅂"
                font.pixelSize: 16
                color: wallpaperMouse.containsMouse ? Theme.ink : Theme.text
                Behavior on anchors.horizontalCenterOffset { NumberAnimation { duration: 200 } }
            }
        }
        MouseArea {
            id: wallpaperMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Panels.current = "wallpaper"
        }
    }

    Row {
        id: session
        Layout.topMargin: 14
        spacing: (root.contentWidth - 5 * 46) / 4

        readonly property string hoveredName: {
            for (const button of children)
                if (button.hovered)
                    return button.hold ? `Hold to ${button.name}` : button.name;
            return "";
        }

        component SessionButton: ActionButton {
            property var command: []
            implicitWidth: 46
            onTriggered: {
                Panels.close();
                Quickshell.execDetached(command);
            }
        }

        SessionButton { icon: "󰌾"; name: "Lock"; command: ["loginctl", "lock-session"] }
        SessionButton { icon: "󰤄"; name: "Suspend"; command: ["systemctl", "suspend"] }
        SessionButton { icon: "󰍃"; name: "log out"; hold: true; command: ["hyprctl", "dispatch", "hl.dsp.exit()"] }
        SessionButton { icon: "󰜉"; name: "restart"; hold: true; command: ["systemctl", "reboot"] }
        SessionButton { icon: "󰐥"; name: "shut down"; hold: true; command: ["systemctl", "poweroff"] }
    }

    // Says what the hovered button does
    Label {
        Layout.fillWidth: true
        Layout.topMargin: 10
        Layout.preferredHeight: 18
        horizontalAlignment: Text.AlignHCenter
        text: session.hoveredName || Battery.status
        color: session.hoveredName ? Theme.text : Theme.dim
    }
}
