import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.common
import qs.services

// The clock inside a 24 hour dial that is tilted away from the viewer: midday is at the
// bottom front, night at the back. Every third hour carries its forecast, and the coral
// sun stands where the day is right now.
Item {
    id: root

    property int dayIndex: 0

    readonly property var hours: Weather.days[dayIndex]?.hours.filter(h => h.hour % 3 === 2) ?? []
    readonly property real radiusX: 206
    readonly property real radiusY: 118
    property real turn: 0   // degrees the dial is turned away from its place

    implicitWidth: 2 * radiusX + 64
    implicitHeight: 2 * radiusY + 108

    // 9:30 is at the very bottom, so that the hours stand evenly on both sides
    function angle(hour: real): real {
        return ((hour - 3.5) * 15 + turn) * Math.PI / 180;
    }

    NumberAnimation {
        id: arrive
        target: root
        property: "turn"
        to: 0
        duration: 900
        easing.type: Easing.OutQuint
    }
    Component.onCompleted: { turn = -50; arrive.start(); }
    onDayIndexChanged: { turn = -24; arrive.restart(); }

    SystemClock { id: clock; precision: SystemClock.Seconds }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 1
            strokeColor: Theme.faint
            strokeStyle: ShapePath.DashLine
            dashPattern: [6, 7]
            fillColor: "transparent"
            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.radiusX
                radiusY: root.radiusY
                startAngle: root.turn
                sweepAngle: 360
            }
        }
    }

    // Now
    Rectangle {
        readonly property real at: root.angle(clock.hours + clock.minutes / 60)
        visible: root.dayIndex === 0
        x: root.width / 2 + root.radiusX * Math.cos(at) - width / 2
        y: root.height / 2 + root.radiusY * Math.sin(at) - height / 2
        width: 10
        height: 10
        radius: 5
        color: Theme.coral
        Rectangle { anchors.centerIn: parent; width: 22; height: 22; radius: 11; color: Theme.coral; opacity: 0.25 }
    }

    Repeater {
        model: root.hours

        Rectangle {
            id: stop

            required property var modelData
            readonly property real at: root.angle(modelData.hour)
            readonly property real nearness: (Math.sin(at) + 1) / 2 // 0 = back, 1 = front

            x: root.width / 2 + root.radiusX * Math.cos(at) - width / 2
            y: root.height / 2 + root.radiusY * Math.sin(at) - height / 2
            width: 50
            height: 78
            radius: 18
            scale: 0.74 + 0.34 * nearness
            // Opaque, so the dial runs behind it
            color: Qt.tint(Theme.ink, Qt.alpha(Theme.tint, 0.06 + 0.08 * nearness))

            Column {
                anchors.centerIn: parent
                opacity: 0.6 + 0.4 * stop.nearness
                spacing: 3
                Numeral { anchors.horizontalCenter: parent.horizontalCenter; text: `${String(stop.modelData.hour).padStart(2, "0")}:00`; font.pixelSize: 11; color: Theme.dim }
                Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.icon(stop.modelData.code, stop.modelData.isDay); font.pixelSize: 20 }
                Numeral { anchors.horizontalCenter: parent.horizontalCenter; text: `${Math.round(stop.modelData.temperature)}°`; font.pixelSize: 13 }
            }
        }
    }

    Numeral {
        id: time
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: -12
                text: Qt.formatDateTime(clock.date, "HH:mm")
        font.pixelSize: 64
    }
    Numeral {
        anchors.left: time.right
        anchors.leftMargin: 6
        anchors.baseline: time.baseline
        text: Qt.formatDateTime(clock.date, "ss")
        font.pixelSize: 20
        color: Theme.coral
    }
}
