import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.services

// Notification centre: do not disturb, everything that came in (newest on top),
// and a sweep that clears it all
ColumnLayout {
    id: root

    readonly property int contentWidth: 380
    property bool clearing: false

    function clearAll(): void {
        if (clearing || Notifications.count === 0)
            return;
        clearing = true;
        sweep.interval = 220 + Math.min(list.count, 8) * 45;
        sweep.restart();
    }

    spacing: 0

    Component.onCompleted: {
        Notifications.centreOpen = true;
        Notifications.popups = [];
    }
    Component.onDestruction: Notifications.centreOpen = false

    // The cards fly out one after the other, then they are gone for real
    Timer {
        id: sweep
        onTriggered: {
            Notifications.clear();
            root.clearing = false;
        }
    }

    RowLayout {
        Layout.preferredWidth: root.contentWidth
        spacing: 10

        Column {
            Layout.fillWidth: true
            Numeral { text: "Notifications"; font.pixelSize: 18 }
            Label {
                text: Notifications.count === 0 ? "Nothing new"
                    : `${Notifications.count} ${Notifications.count === 1 ? "notification" : "notifications"}`
                color: Theme.dim
                font.pixelSize: 12
                font.weight: Font.Normal
            }
        }

        // Clear all
        Rectangle {
            implicitWidth: clearRow.implicitWidth + 22
            implicitHeight: 32
            radius: 10
            color: clearMouse.containsMouse ? Theme.raiseMore : Theme.raise
            opacity: Notifications.count > 0 ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Behavior on color { ColorAnimation { duration: 120 } }

            Row {
                id: clearRow
                anchors.centerIn: parent
                spacing: 7
                Glyph { anchors.verticalCenter: parent.verticalCenter; text: "󰗩"; font.pixelSize: 15 }
                Label { anchors.verticalCenter: parent.verticalCenter; text: "Clear all" }
            }
            MouseArea {
                id: clearMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.clearAll()
            }
        }
    }

    ToggleRow {
        Layout.fillWidth: true
        Layout.topMargin: 10
        icon: Notifications.dnd ? "󰂠" : "󰂚"
        name: "Do not disturb"
        status: Notifications.dnd ? "Quiet, only critical ones pop up" : "New notifications pop up"
        on: Notifications.dnd
        onToggled: Notifications.toggleDnd()
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: 10
        Layout.bottomMargin: 12
        implicitHeight: 1
        color: Theme.hairline
    }

    // All caught up
    Item {
        Layout.fillWidth: true
        visible: Notifications.count === 0
        implicitHeight: 190

        Item {
            id: emptyArt
            anchors.horizontalCenter: parent.horizontalCenter
            y: 18
            width: 84
            height: 84

            Repeater {
                model: 2
                Rectangle {
                    required property int index
                    anchors.centerIn: parent
                    width: 64 + 22 * index
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.hairline
                    opacity: 1 - 0.45 * index
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 56
                height: 56
                radius: 28
                color: Theme.raise
            }
            Glyph {
                anchors.centerIn: parent
                text: Notifications.dnd ? "󰂠" : "󰂜"
                font.pixelSize: 26
                color: Theme.dim

                SequentialAnimation on rotation {
                    loops: 1
                    running: true
                    PauseAnimation { duration: 250 }
                    NumberAnimation { to: 16; duration: 120; easing.type: Easing.OutQuad }
                    NumberAnimation { to: -12; duration: 160; easing.type: Easing.InOutQuad }
                    NumberAnimation { to: 6; duration: 140; easing.type: Easing.InOutQuad }
                    NumberAnimation { to: 0; duration: 160; easing.type: Easing.OutQuad }
                }
            }
        }
        Numeral {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: emptyArt.bottom
            anchors.topMargin: 16
            text: "All caught up"
            font.pixelSize: 16
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: emptyArt.bottom
            anchors.topMargin: 40
            text: Notifications.dnd ? "Do not disturb is on, they will wait here" : "New notifications will land here"
            color: Theme.dim
            font.pixelSize: 12
            font.weight: Font.Normal
        }
    }

    ListView {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 520)
        visible: Notifications.count > 0
        clip: true
        spacing: 8
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Notifications.list }

        delegate: NotificationCard {
            required property int index
            width: list.width
            leaving: root.clearing
            leaveDelay: Math.min(index, 8) * 45
        }

        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260 }
            NumberAnimation { property: "x"; from: 50; to: 0; duration: 340; easing.type: Easing.OutQuint }
        }
        displaced: Transition {
            NumberAnimation { properties: "x,y"; duration: 280; easing.type: Easing.OutQuint }
        }
    }
}
