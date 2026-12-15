import QtQuick
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.common
import qs.services

// The whole workspace grid, with every window drawn where it is. Rows without
// windows are left out, except the first, the current and the one below it.
Column {
    id: root

    required property int activeId
    required property var monitor

    readonly property int cellWidth: 96
    readonly property real aspect: monitor ? monitor.height / monitor.width : 0.5625
    readonly property real logicalWidth: monitor ? monitor.width / monitor.scale : 1440
    readonly property int activeRow: Workspaces.rowOf(activeId)
    readonly property var rows: Array.from(new Set([0, ...Workspaces.occupiedRows, activeRow, activeRow + 1])).sort((a, b) => a - b)

    spacing: 6

    Component.onCompleted: Hyprland.refreshToplevels()

    // Window positions are not pushed, so ask again after every change
    Connections {
        target: Hyprland
        function onRawEvent(event: var): void {
            if (["openwindow", "closewindow", "movewindowv2", "changefloatingmode", "workspacev2"].includes(event.name))
                Hyprland.refreshToplevels();
        }
    }

    Repeater {
        model: root.rows

        Row {
            id: row
            required property int modelData
            spacing: 6

            Repeater {
                model: Workspaces.columns

                ClippingRectangle {
                    id: cell

                    required property int index
                    readonly property int workspaceId: row.modelData * Workspaces.columns + index + 1
                    readonly property bool active: workspaceId === root.activeId
                    readonly property var windows: Workspaces.windows(workspaceId)

                    width: root.cellWidth
                    height: Math.round(root.cellWidth * root.aspect)
                    radius: 8
                    color: mouse.containsMouse ? Theme.raiseMore : windows.length > 0 || active ? Theme.raise : Theme.whisper

                    Numeral {
                        anchors.centerIn: parent
                        visible: cell.windows.length === 0
                        text: cell.workspaceId
                        color: cell.active ? Theme.coral : Theme.faint
                    }

                    Repeater {
                        model: cell.windows

                        Rectangle {
                            id: miniature

                            required property var modelData
                            readonly property var info: modelData.lastIpcObject
                            readonly property string appId: modelData.wayland?.appId ?? info.class ?? ""
                            readonly property real factor: cell.width / root.logicalWidth

                            visible: info.at !== undefined
                            x: visible ? (info.at[0] - (root.monitor?.x ?? 0)) * factor + 1 : 0
                            y: visible ? (info.at[1] - (root.monitor?.y ?? 0)) * factor + 1 : 0
                            z: info.floating ? 1 : 0
                            width: visible ? Math.max(6, info.size[0] * factor - 2) : 0
                            height: visible ? Math.max(6, info.size[1] * factor - 2) : 0
                            radius: 4
                            color: Qt.tint(Theme.ink, Qt.alpha(Theme.tint, 0.27))
                            border.width: 1
                            border.color: modelData.urgent ? Theme.amber : modelData.activated ? Theme.dim : Theme.hairline

                            IconImage {
                                id: icon
                                anchors.centerIn: parent
                                width: Math.min(20, parent.width - 4, parent.height - 4)
                                height: width
                                source: Apps.icon(miniature.appId)
                            }
                            Glyph {
                                anchors.centerIn: parent
                                visible: icon.source == ""
                                text: "󰖯"
                                color: Theme.dim
                            }
                        }
                    }

                    Rectangle {
                        z: 2
                        anchors.fill: parent
                        radius: cell.radius
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.coral
                        visible: cell.active
                    }

                    // Number over the windows
                    Rectangle {
                        visible: cell.windows.length > 0
                        z: 2
                        x: 4
                        y: 4
                        width: Math.max(16, badge.implicitWidth + 8)
                        height: 16
                        radius: 5
                        color: cell.active ? Theme.coral : Theme.ink

                        Numeral {
                            id: badge
                            anchors.centerIn: parent
                            text: cell.workspaceId
                            font.pixelSize: 11
                            color: cell.active ? Theme.ink : Theme.text
                        }
                    }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            Workspaces.go(`${cell.workspaceId}`);
                            Panels.close();
                        }
                    }
                }
            }
        }
    }
}
