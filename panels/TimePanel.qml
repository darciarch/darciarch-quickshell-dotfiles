import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.services

RowLayout {
    id: root

    property int monthOffset: 0

    readonly property date today: clock.date
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + monthOffset, 1)
    readonly property int leading: (month.getDay() + 6) % 7 // weeks start on Monday
    readonly property int days: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()
    readonly property int weeks: Math.ceil((leading + days) / 7)
    readonly property var english: Qt.locale("en_US")

    // ISO 8601: the week belongs to the year that holds its Thursday
    function weekNumber(date: date): int {
        const thursday = new Date(date.getFullYear(), date.getMonth(), date.getDate() + 3 - (date.getDay() + 6) % 7);
        const firstThursday = new Date(thursday.getFullYear(), 0, 4);
        return 1 + Math.round(((thursday - firstThursday) / 86400000 - 3 + (firstThursday.getDay() + 6) % 7) / 7);
    }

    spacing: 28

    SystemClock { id: clock; precision: SystemClock.Minutes }

    ColumnLayout {
        spacing: 0

        Numeral {
            text: root.today.toLocaleDateString(root.english, "dddd")
            font.pixelSize: 28
        }
        Label {
            text: `${root.today.toLocaleDateString(root.english, "d MMMM yyyy")}, week ${root.weekNumber(root.today)}`
            color: Theme.dim
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 18
            spacing: 0

            Label {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                text: root.month.toLocaleDateString(root.english, "MMMM yyyy")
                font.weight: Font.DemiBold

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.monthOffset = 0
                }
            }
            ActionButton { framed: false; implicitWidth: 30; implicitHeight: 28; icon: "󰅁"; onTriggered: root.monthOffset-- }
            ActionButton { framed: false; implicitWidth: 30; implicitHeight: 28; icon: "󰅂"; onTriggered: root.monthOffset++ }
        }

        Grid {
            Layout.topMargin: 4
            columns: 8

            component Cell: Numeral {
                width: 34
                height: 28
                horizontalAlignment: Text.AlignHCenter
            }

            Repeater {
                model: ["", "Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                Label {
                    required property string modelData
                    width: 34
                    height: 24
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: Theme.faint
                    font.pixelSize: 12
                }
            }

            // Always six weeks, so the panel does not change its height
            Repeater {
                model: 6 * 8
                Cell {
                    id: cell
                    required property int index
                    readonly property int week: Math.floor(index / 8)
                    readonly property int column: index % 8
                    readonly property int day: week * 7 + column - root.leading
                    readonly property bool isWeek: column === 0
                    readonly property bool inMonth: !isWeek && day >= 1 && day <= root.days
                    readonly property bool isToday: inMonth && root.monthOffset === 0 && day === root.today.getDate()

                    text: isWeek ? (week < root.weeks ? root.weekNumber(new Date(root.month.getFullYear(), root.month.getMonth(), week * 7 - root.leading + 1)) : "")
                        : inMonth ? day : ""
                    font.pixelSize: isWeek ? 11 : 13
                    color: isToday ? Theme.ink : isWeek ? Theme.faint : column >= 6 ? Theme.dim : Theme.text

                    Rectangle {
                        z: -1
                        anchors.centerIn: parent
                        width: 30
                        height: 24
                        radius: 12
                        color: Theme.coral
                        visible: cell.isToday
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 8
            Layout.bottomMargin: 12
            implicitHeight: 1
            color: Theme.hairline
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Column {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Stopwatch {
                    font.pixelSize: 22
                    color: Store.stopwatchRunning ? Theme.water : Store.stopwatchActive ? Theme.text : Theme.faint
                }
                Label { text: `Up ${SysInfo.uptime}`; color: Theme.dim; font.pixelSize: 12; font.weight: Font.Normal }
            }
            ActionButton {
                visible: Store.stopwatchActive
                icon: "󰑐"
                onTriggered: Store.resetStopwatch()
            }
            ActionButton {
                icon: Store.stopwatchRunning ? "󰏤" : "󰐊"
                iconSize: 22
                onTriggered: Store.toggleStopwatch()
            }
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            property real pending: 0
            onWheel: event => {
                pending += event.angleDelta.y;
                if (Math.abs(pending) < 120)
                    return;
                root.monthOffset -= Math.sign(pending);
                pending = 0;
            }
        }
    }

    WeatherDial {
        id: dial
        Layout.alignment: Qt.AlignVCenter
        dayIndex: weather.dayIndex
    }
    WeatherColumn {
        id: weather
        Layout.alignment: Qt.AlignTop
        Layout.fillHeight: true
    }
}
