import QtQuick

// Icon, name, current state and a switch. The whole row is the target.
Item {
    id: root

    property string icon
    property string name
    property string status
    property bool on: false
    property bool available: true

    signal toggled

    implicitHeight: 42
    opacity: available ? 1 : 0.5

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -8
        anchors.rightMargin: -8
        radius: 10
        color: Theme.raise
        opacity: mouse.containsMouse && root.available ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    Glyph {
        id: glyph
        width: 30
        height: parent.height
        text: root.icon
        font.pixelSize: 18
        color: root.on ? Theme.text : Theme.faint
    }
    Column {
        anchors.left: glyph.right
        anchors.leftMargin: 12
        anchors.right: track.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter

        Label { text: root.name }
        Label {
            width: parent.width
            text: root.status
            color: Theme.dim
            font.pixelSize: 12
            font.weight: Font.Normal
            elide: Text.ElideRight
        }
    }
    Rectangle {
        id: track
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 32
        height: 18
        radius: 9
        color: root.on ? Theme.water : "transparent"
        border.width: root.on ? 0 : 1.5
        border.color: Theme.faint
        Behavior on color { ColorAnimation { duration: 140 } }

        Rectangle {
            x: root.on ? parent.width - width - 3 : 4
            anchors.verticalCenter: parent.verticalCenter
            width: root.on ? 12 : 10
            height: width
            radius: width / 2
            color: root.on ? Theme.ink : Theme.dim
            Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.available
        hoverEnabled: true
        onClicked: root.toggled()
    }
}
