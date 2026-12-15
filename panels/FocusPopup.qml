import QtQuick
import Quickshell
import qs.common
import qs.services

// Hangs from the focus icon: start focus mode (hold, since it closes every window)
// or look at the screen time. The two cards rise in one after the other.
Row {
    id: root

    spacing: 10

    component Choice: Item {
        id: choice

        property int order: 0
        property string icon
        property string title
        property string detail
        property color tint: Theme.water
        property bool hold: false
        signal chosen

        readonly property bool hovered: area.containsMouse
        property real rise: 0

        width: 168
        height: 156
        opacity: rise
        transform: Translate { y: 18 * (1 - choice.rise) }
        scale: (0.9 + 0.1 * rise) * (area.pressed && !hold ? 0.97 : 1)
        Behavior on scale { NumberAnimation { duration: 90 } }

        SequentialAnimation {
            running: true
            PauseAnimation { duration: 60 + choice.order * 70 }
            NumberAnimation { target: choice; property: "rise"; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        }

        Rectangle {
            id: plate
            anchors.fill: parent
            radius: 16
            clip: true
            color: choice.hovered ? Theme.raiseMore : Theme.raise
            border.width: 1
            border.color: choice.hovered ? Qt.alpha(choice.tint, 0.6) : Theme.hairline
            Behavior on color { ColorAnimation { duration: 140 } }
            Behavior on border.color { ColorAnimation { duration: 140 } }

            // Fills while it is held
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: parent.height * area.charge
                color: Qt.alpha(choice.tint, 0.85)
            }
        }

        Item {
            id: badge
            anchors.horizontalCenter: parent.horizontalCenter
            y: 20
            width: 52
            height: 52

            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 12
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: choice.tint
                opacity: choice.hovered ? 0.35 : 0
                scale: choice.hovered ? 1 : 0.8
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
            }
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: area.charge > 0.5 ? Theme.ink : Qt.alpha(choice.tint, 0.16)
            }
            Glyph {
                anchors.centerIn: parent
                text: choice.icon
                font.pixelSize: 26
                color: choice.tint
                rotation: choice.hovered ? -8 : 0
                Behavior on rotation { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
            }
        }

        Numeral {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 86
            text: choice.title
            font.pixelSize: 15
            color: area.charge > 0.5 ? Theme.ink : Theme.text
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 108
            width: parent.width - 24
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            maximumLineCount: 2
            text: choice.detail
            color: area.charge > 0.5 ? Theme.ink : Theme.dim
            font.pixelSize: 11
            font.weight: Font.Normal
        }

        HoldArea {
            id: area
            anchors.fill: parent
            hold: choice.hold
            cursorShape: Qt.PointingHandCursor
            onTriggered: choice.chosen()
        }
    }

    Choice {
        order: 0
        icon: "󱅻"
        title: "Focus"
        detail: "Hold to close everything and open your set"
        tint: Theme.coral
        hold: true
        onChosen: {
            Panels.close();
            Quickshell.execDetached([Quickshell.shellPath("scripts/focus.sh")]);
        }
    }

    Choice {
        order: 1
        icon: "󰄨"
        title: "Screen time"
        detail: `${Format.duration(Usage.total(Format.day(new Date())))} today`
        tint: Theme.water
        onChosen: Panels.current = "screentime"
    }
}
