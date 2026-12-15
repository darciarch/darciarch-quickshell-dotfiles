import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.common
import qs.services

// Screen time: one day in numbers, its week and month, and the apps of that day
ColumnLayout {
    id: root

    property date day: new Date()
    property string hint: ""   // what the pointer is on, shown above the month

    readonly property string key: Format.day(day)
    readonly property string todayKey: Format.day(new Date())
    readonly property bool isToday: key === todayKey
    readonly property var english: Qt.locale("en_US")
    readonly property int contentWidth: 600

    readonly property real total: Usage.total(key)
    readonly property var apps: Usage.apps(key)
    readonly property var week: {
        const monday = shifted(day, -((day.getDay() + 6) % 7));
        return Array.from({ length: 7 }, (_, i) => shifted(monday, i));
    }
    readonly property var weekTotals: week.map(d => Usage.total(Format.day(d)))
    readonly property real average: {
        const used = weekTotals.filter(t => t > 0);
        return used.length ? used.reduce((a, b) => a + b, 0) / used.length : 0;
    }
    readonly property real difference: total - Usage.total(Format.day(shifted(day, -1)))

    function shifted(date: date, days: int): date {
        return new Date(date.getFullYear(), date.getMonth(), date.getDate() + days);
    }

    function go(days: int): void {
        const next = shifted(day, days);
        if (Format.day(next) <= todayKey)
            day = next;
    }

    function shortDate(date: date): string {
        return date.toLocaleDateString(english, "d MMM");
    }

    function describe(date: date): string {
        return `${date.toLocaleDateString(english, "ddd d MMM")}, ${Format.duration(Usage.total(Format.day(date)))}`;
    }

    spacing: 12
    Component.onCompleted: Usage.commit()

    component Card: Rectangle {
        radius: 12
        color: Theme.whisper
    }

    RowLayout {
        Layout.preferredWidth: root.contentWidth
        spacing: 0

        ActionButton { framed: false; implicitWidth: 30; implicitHeight: 28; icon: "󰅁"; onTriggered: root.go(-1) }
        Numeral {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.isToday ? "Today" : root.day.toLocaleDateString(root.english, "dddd, d MMMM")
            font.pixelSize: 16
            MouseArea { anchors.fill: parent; onClicked: root.day = new Date() }
        }
        ActionButton {
            framed: false
            implicitWidth: 30
            implicitHeight: 28
            icon: "󰅂"
            enabled: !root.isToday
            opacity: enabled ? 1 : 0.35
            onTriggered: root.go(1)
        }
    }

    RowLayout {
        spacing: 12

        Card {
            implicitWidth: 168
            implicitHeight: 76
            Column {
                anchors.centerIn: parent
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Daily average"; color: Theme.dim; font.pixelSize: 12 }
                Numeral { anchors.horizontalCenter: parent.horizontalCenter; text: Format.duration(root.average); font.pixelSize: 16 }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: `${root.shortDate(root.week[0])} to ${root.shortDate(root.week[6])}`; color: Theme.faint; font.pixelSize: 11 }
            }
        }
        Card {
            Layout.fillWidth: true
            implicitHeight: 76
            Numeral { anchors.centerIn: parent; text: Format.duration(root.total); font.pixelSize: 30 }
        }
        Card {
            implicitWidth: 168
            implicitHeight: 76
            Column {
                anchors.centerIn: parent
                Numeral {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: `${root.difference < 0 ? "↓" : "↑"} ${Format.duration(Math.abs(root.difference))}`
                    font.pixelSize: 16
                }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.isToday ? "vs yesterday" : "vs the day before"; color: Theme.dim; font.pixelSize: 12 }
            }
        }
    }

    RowLayout {
        spacing: 12

        Card {
            Layout.fillWidth: true
            implicitHeight: 164

            Row {
                x: 18
                y: 16
                Repeater {
                    model: root.week

                    Item {
                        id: column
                        required property int index
                        required property var modelData
                        readonly property real seconds: root.weekTotals[index]
                        readonly property bool chosen: Format.day(modelData) === root.key
                        readonly property bool future: Format.day(modelData) > root.todayKey

                        width: 43
                        height: 132

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 108 - height
                            width: 30
                            height: Math.max(3, 108 * column.seconds / Math.max(1, ...root.weekTotals))
                            radius: Math.min(5, height / 2)
                            color: column.seconds > 0 ? Theme.water : Theme.raise
                            opacity: column.chosen || column.seconds === 0 ? 1 : columnMouse.containsMouse ? 0.7 : 0.45
                            Behavior on height { NumberAnimation { duration: 350; easing.type: Easing.OutQuint } }
                            Behavior on opacity { NumberAnimation { duration: 120 } }
                        }
                        Label {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: column.modelData.toLocaleDateString(root.english, "ddd")
                            color: column.chosen ? Theme.text : Theme.dim
                            font.pixelSize: 12
                        }
                        MouseArea {
                            id: columnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !column.future
                            onContainsMouseChanged: root.hint = containsMouse ? root.describe(column.modelData) : ""
                            onClicked: root.day = column.modelData
                        }
                    }
                }
            }
        }

        // Every day of the month, the brighter the longer
        Card {
            id: month
            implicitWidth: 236
            implicitHeight: 164

            readonly property date first: new Date(root.day.getFullYear(), root.day.getMonth(), 1)
            readonly property int leading: (first.getDay() + 6) % 7
            readonly property int count: new Date(root.day.getFullYear(), root.day.getMonth() + 1, 0).getDate()
            readonly property var totals: Array.from({ length: count }, (_, i) => Usage.total(Format.day(root.shifted(first, i))))
            readonly property real longest: Math.max(1, ...totals)

            Label {
                y: 10
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.hint || root.day.toLocaleDateString(root.english, "MMMM")
                color: root.hint ? Theme.text : Theme.dim
                font.pixelSize: 12
            }
            Grid {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 34
                columns: 7
                spacing: 4

                Repeater {
                    model: month.leading + month.count

                    Rectangle {
                        id: square
                        required property int index
                        readonly property date date: root.shifted(month.first, index - month.leading)
                        readonly property real seconds: month.totals[index - month.leading] ?? 0
                        readonly property bool chosen: index >= month.leading && Format.day(date) === root.key

                        width: 20
                        height: 16
                        radius: 4
                        opacity: index < month.leading ? 0 : 1
                        color: seconds > 0 ? Qt.alpha(Theme.water, 0.25 + 0.75 * seconds / month.longest) : Theme.raise
                        border.width: chosen ? 2 : squareMouse.containsMouse ? 1 : 0
                        border.color: Theme.text

                        MouseArea {
                            id: squareMouse
                            anchors.fill: parent
                            anchors.margins: -2
                            hoverEnabled: true
                            enabled: square.index >= month.leading && Format.day(square.date) <= root.todayKey
                            onContainsMouseChanged: root.hint = containsMouse ? root.describe(square.date) : ""
                            onClicked: root.day = square.date
                        }
                    }
                }
            }
        }
    }

    Card {
        Layout.fillWidth: true
        implicitHeight: 5 * 46 + 20

        Label {
            anchors.centerIn: parent
            visible: root.apps.length === 0
            text: "Nothing recorded on this day"
            color: Theme.dim
        }

        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: 10
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.apps

            delegate: Item {
                id: row
                required property var modelData
                readonly property string iconPath: Apps.icon(modelData.appId)

                width: list.width
                height: 46

                IconImage {
                    id: icon
                    visible: row.iconPath !== ""
                    y: 6
                    implicitSize: 18
                    source: row.iconPath
                }
                Glyph { visible: !icon.visible; y: 6; width: 18; height: 18; text: "󰇄"; color: Theme.dim; font.pixelSize: 16 }
                Label {
                    x: 28
                    y: 6
                    height: 18
                    width: parent.width - 140
                    elide: Text.ElideRight
                    text: row.modelData.appId === Usage.desktop ? "Desktop" : Apps.name(row.modelData.appId)
                }
                Numeral {
                    anchors.right: parent.right
                    y: 6
                    height: 18
                    text: row.modelData.seconds < 60 ? "< 1 min" : Format.duration(row.modelData.seconds)
                    color: Theme.dim
                    font.pixelSize: 12
                }
                Rectangle {
                    y: 31
                    width: parent.width
                    height: 5
                    radius: 2.5
                    color: Theme.raise
                    Rectangle {
                        width: Math.max(5, parent.width * row.modelData.seconds / Math.max(1, root.total))
                        height: 5
                        radius: 2.5
                        color: Theme.water
                        Behavior on width { NumberAnimation { duration: 350; easing.type: Easing.OutQuint } }
                    }
                }
            }
        }
    }
}
