import QtQuick

// Square icon button. With `hold`, it has to be held until it has filled up, so a
// stray click cannot end the session.
Item {
    id: root

    property string icon
    property string name
    property bool hold: false
    property color tint: Theme.text
    property int iconSize: 18
    property bool framed: true
    property alias hovered: mouse.containsMouse
    readonly property alias charge: mouse.charge

    signal triggered

    implicitWidth: 44
    implicitHeight: 40

    Rectangle {
        id: plate
        anchors.fill: parent
        radius: 11
        color: mouse.containsMouse ? Theme.raiseMore : root.framed ? Theme.raise : "transparent"
        clip: true
        Behavior on color { ColorAnimation { duration: 120 } }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height * root.charge
            radius: 11
            color: Theme.coral
        }
    }
    Glyph {
        anchors.fill: parent
        text: root.icon
        font.pixelSize: root.iconSize
        color: root.charge > 0.5 ? Theme.ink : root.tint
    }

    HoldArea {
        id: mouse
        anchors.fill: parent
        hold: root.hold
        onTriggered: root.triggered()
    }
}
