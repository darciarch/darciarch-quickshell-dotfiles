import QtQuick
import qs.common
import qs.services

// Live miniature of the workspace grid. The current row is in the middle with
// its numbers, the rows above and below are dots: lit if a window is there.
// Left click: go there. Right click: open the map. Scroll: next used workspace.
Item {
    id: root

    property int activeId: 1
    signal mapRequested

    readonly property int cellWidth: 20
    readonly property int activeWidth: 32
    readonly property int rowPitch: 11
    readonly property int activeRow: Workspaces.rowOf(activeId)
    readonly property int activeColumn: (activeId - 1) % Workspaces.columns
    readonly property int lastRow: Math.max(activeRow, ...Workspaces.occupiedRows) + 1

    // Follows the swipe: rows slide past while the pill stays on the centre line
    property real position: activeRow
    Behavior on position { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }

    implicitWidth: (Workspaces.columns - 1) * cellWidth + activeWidth
    implicitHeight: Theme.barHeight

    Rectangle {
        id: pill
        x: root.activeColumn * root.cellWidth + 1
        width: root.activeWidth - 2
        height: 16
        anchors.verticalCenter: parent.verticalCenter
        radius: 8
        color: Theme.coral
        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
    }

    Repeater {
        model: root.lastRow + 1

        Row {
            id: row

            required property int index
            readonly property real distance: Math.abs(index - root.position)
            readonly property real clarity: Math.max(0, 1 - distance * 1.6) // 1 = current row, 0 = dots only

            y: (index - root.position) * root.rowPitch
            height: root.height
            opacity: distance >= 2 ? 0 : distance > 1 ? 2 - distance : 1
            visible: opacity > 0

            Repeater {
                model: Workspaces.columns

                Item {
                    id: cell

                    required property int index
                    readonly property int workspaceId: row.index * Workspaces.columns + index + 1
                    readonly property bool active: workspaceId === root.activeId
                    readonly property bool occupied: Workspaces.windows(workspaceId).length > 0
                    readonly property bool urgent: Workspaces.byId[workspaceId]?.urgent ?? false

                    width: index === root.activeColumn ? root.activeWidth : root.cellWidth
                    height: root.height
                    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }

                    Rectangle {
                        anchors.centerIn: parent
                        width: 3
                        height: 3
                        radius: 1.5
                        color: cell.urgent ? Theme.amber : cell.occupied ? Theme.text : Theme.faint
                        opacity: (cell.occupied || cell.active ? 1 - row.clarity : 1) * (cell.occupied || cell.urgent ? 1 : 0.6)
                    }

                    Numeral {
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: cell.workspaceId
                        font.pixelSize: 12
                        color: cell.active ? Theme.ink : cell.urgent ? Theme.amber : Theme.text
                        opacity: cell.occupied || cell.active ? row.clarity : 0
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton)
                return root.mapRequested();
            const x = event.x - (event.x > pill.x + pill.width ? root.activeWidth - root.cellWidth : 0);
            const column = event.x >= pill.x && event.x <= pill.x + pill.width
                ? root.activeColumn : Math.min(Workspaces.columns - 1, Math.floor(x / root.cellWidth));
            Workspaces.go(`${root.activeRow * Workspaces.columns + column + 1}`);
        }
    }

    StepWheel { onStepped: direction => Workspaces.go(direction > 0 ? '"e-1"' : '"e+1"') }
}
