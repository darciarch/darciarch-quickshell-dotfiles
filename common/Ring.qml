import QtQuick
import QtQuick.Shapes

// Round gauge, filled clockwise from the top
Item {
    id: root

    property real value: 0   // 0..1
    property color tint: Theme.water
    property real thickness: 3
    property color track: Theme.raiseMore

    default property alias content: middle.data

    property real shown: Math.max(0, Math.min(1, value || 0))
    Behavior on shown { NumberAnimation { duration: 500; easing.type: Easing.OutQuint } }

    implicitWidth: 58
    implicitHeight: 58

    component Arc: ShapePath {
        property real sweep: 360
        strokeWidth: root.thickness
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        PathAngleArc {
            centerX: root.width / 2
            centerY: root.height / 2
            radiusX: (root.width - root.thickness) / 2
            radiusY: (root.height - root.thickness) / 2
            startAngle: -90
            sweepAngle: sweep
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Arc { strokeColor: root.track }
        Arc { strokeColor: root.shown > 0 ? root.tint : "transparent"; sweep: 360 * root.shown }
    }

    Item { id: middle; anchors.fill: parent }
}
