import QtQuick
import qs.common

// Clickable piece of the bar. As tall as the bar, so the screen edge works too.
Item {
    id: root

    default property alias content: row.data
    property alias spacing: row.spacing
    property bool open: false
    property int padding: 7
    readonly property alias hovered: mouse.containsMouse

    signal clicked
    signal rightClicked
    signal scrolled(int direction)

    implicitWidth: row.implicitWidth + 2 * padding
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors.centerIn: parent
        width: parent.width
        height: Theme.itemHeight
        radius: 7
        color: root.open ? Theme.raiseMore : Theme.raise
        opacity: root.hovered || root.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    Row {
        id: row
        anchors.horizontalCenter: parent.horizontalCenter
        height: parent.height
        spacing: 6
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton ? root.rightClicked() : root.clicked()
    }

    StepWheel { onStepped: direction => root.scrolled(direction) }
}
