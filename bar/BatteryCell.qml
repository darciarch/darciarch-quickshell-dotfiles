import QtQuick
import qs.common
import qs.services

// Battery drawn to scale: the fill is the real charge level
Item {
    implicitWidth: 25
    implicitHeight: 11

    Rectangle {
        width: 23
        height: 11
        radius: 4
        color: "transparent"
        border.width: 1
        border.color: Theme.faint

        Rectangle {
            x: 2
            y: 2
            width: Math.max(2, 19 * Battery.percent / 100)
            height: 7
            radius: 2
            color: Battery.critical ? Theme.coral : Battery.low ? Theme.amber : Battery.plugged ? Theme.water : Theme.text
            Behavior on width { NumberAnimation { duration: 300 } }
        }
    }
    Rectangle {
        x: 23.5
        y: 4
        width: 1.5
        height: 3
        radius: 0.75
        color: Theme.faint
    }
}
