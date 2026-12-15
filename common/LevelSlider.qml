import QtQuick

// Thin level line, same look as the on-screen volume line. Click or drag anywhere on it.
Item {
    id: root

    property string icon
    property int percent: 0
    property color tint: Theme.water
    property bool off: false

    signal moved(real value)  // 0..1
    signal stepped(int direction)
    signal iconClicked

    implicitHeight: 32

    Rectangle {
        width: 30
        height: 30
        anchors.verticalCenter: parent.verticalCenter
        radius: 8
        color: Theme.raise
        opacity: iconMouse.containsMouse ? 1 : 0
    }
    Glyph {
        width: 30
        height: parent.height
        text: root.icon
        font.pixelSize: 18
        color: root.off ? Theme.faint : Theme.text
    }
    MouseArea {
        id: iconMouse
        width: 30
        height: parent.height
        hoverEnabled: true
        onClicked: root.iconClicked()
    }

    Item {
        id: track
        anchors.left: parent.left
        anchors.leftMargin: 42
        anchors.right: value.left
        anchors.rightMargin: 10
        height: parent.height

        readonly property real level: Math.min(100, root.percent) / 100

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 3
            radius: 1.5
            color: Theme.raiseMore
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * track.level
            height: 3
            radius: 1.5
            color: root.off ? Theme.faint : root.tint
        }
        Rectangle {
            x: (parent.width - width) * track.level
            anchors.verticalCenter: parent.verticalCenter
            width: 4
            height: drag.pressed ? 20 : drag.containsMouse ? 18 : 14
            radius: 2
            color: root.off ? Theme.faint : Theme.text
            Behavior on height { NumberAnimation { duration: 100 } }
        }

        MouseArea {
            id: drag
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            function send(x: real): void { root.moved(Math.max(0, Math.min(1, x / width))); }
            onPressed: event => send(event.x)
            onPositionChanged: event => { if (pressed) send(event.x); }
        }
    }

    Numeral {
        id: value
        anchors.right: parent.right
        width: 30
        height: parent.height
        horizontalAlignment: Text.AlignRight
        text: root.percent
        color: root.off ? Theme.faint : Theme.text
    }

    StepWheel { onStepped: direction => root.stepped(direction) }
}
