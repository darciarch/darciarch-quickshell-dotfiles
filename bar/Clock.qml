import QtQuick
import Quickshell
import qs.common

BarItem {
    spacing: 8

    Numeral {
        anchors.baseline: date.baseline
        text: Qt.formatDateTime(clock.date, "HH:mm")
        font.pixelSize: 15
    }
    Label {
        id: date
        height: parent.height
        text: clock.date.toLocaleDateString(Qt.locale("en_US"), "ddd d MMM")
        color: Theme.dim
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
}
