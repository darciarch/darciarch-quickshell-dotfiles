import QtQuick
import QtQuick.Shapes
import qs.common
import qs.services

// Ten bands from -12 to +12 dB. A line runs through the handles, and what is playing
// ripples along it. Drag a handle, scroll on it, or double click for zero.
Item {
    id: root

    readonly property int legend: 22                       // height of the labels below
    readonly property int travel: height - legend - 16     // way of a handle, 8 px from the top
    readonly property real pitch: width / Equalizer.bands.length

    // Height of the line at each band, follows the gains smoothly
    property list<real> heights: Equalizer.gains.map(g => yOf(g))

    function yOf(gain: real): real {
        return 8 + travel * (1 - (gain / Equalizer.range + 1) / 2);
    }

    // Height of the line anywhere, with soft bends at the bands
    function lineAt(x: real): real {
        const position = Math.max(0, Math.min(heights.length - 1, x / pitch - 0.5));
        const i = Math.min(heights.length - 2, Math.floor(position));
        const t = (1 - Math.cos((position - i) * Math.PI)) / 2;
        return heights[i] * (1 - t) + heights[i + 1] * t;
    }

    readonly property string line: {
        const step = pitch / 6;
        let path = "";
        for (let x = pitch / 2; x <= width - pitch / 2 + 0.5; x += step)
            path += `${path ? "L" : "M"} ${x.toFixed(1)} ${lineAt(x).toFixed(1)} `;
        return path;
    }

    readonly property string ripple: {
        const levels = Spectrum.levels;
        if (levels.length < 2)
            return "";
        const step = (width - pitch) / (levels.length - 1);
        const points = levels.map((level, i) => [pitch / 2 + i * step, level * 46]);
        const top = points.map(([x, h]) => `${x.toFixed(1)} ${(lineAt(x) - h).toFixed(1)}`);
        const bottom = points.map(([x, h]) => `${x.toFixed(1)} ${(lineAt(x) + h * 0.5).toFixed(1)}`).reverse();
        return `M ${[...top, ...bottom].join(" L ")} Z`;
    }

    // 0 dB
    Rectangle {
        x: root.pitch / 2
        y: root.yOf(0)
        width: parent.width - root.pitch
        height: 1
        color: Theme.hairline
    }

    Shape {
        anchors.fill: parent
        visible: root.ripple !== ""
        ShapePath {
            strokeWidth: -1
            fillColor: Qt.alpha(Theme.water, 0.2)
            PathSvg { path: root.ripple }
        }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        opacity: 0.6
        ShapePath {
            strokeWidth: 1.5
            strokeColor: Theme.water
            fillColor: "transparent"
            PathSvg { path: root.line }
        }
    }

    Repeater {
        model: Equalizer.bands

        Item {
            id: band

            required property int index
            required property string modelData
            readonly property real gain: Equalizer.gains[index]
            readonly property bool held: mouse.containsMouse || mouse.pressed
            property real handleY: root.yOf(gain)
            Behavior on handleY {
                enabled: !mouse.pressed
                NumberAnimation { duration: 260; easing.type: Easing.OutQuint }
            }
            onHandleYChanged: root.heights[index] = handleY

            x: index * root.pitch
            width: root.pitch
            height: root.height

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 8
                width: 3
                height: root.travel
                radius: 1.5
                color: Theme.raiseMore
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: band.handleY
                width: 3
                height: root.travel + 8 - y
                radius: 1.5
                color: Theme.water
                opacity: Equalizer.active ? 1 : 0.45
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: band.handleY - 2
                width: mouse.pressed ? 20 : band.held ? 18 : 14
                height: 4
                radius: 2
                color: Theme.text
                Behavior on width { NumberAnimation { duration: 100 } }
            }

            // The band, or its value while it is touched
            Numeral {
                anchors.bottom: parent.bottom
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: band.held ? `${band.gain > 0 ? "+" : ""}${band.gain}` : band.modelData
                color: band.held ? Theme.text : Theme.dim
                font.pixelSize: 11
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                function send(y: real): void {
                    const gain = (1 - (y - 8) / root.travel) * 2 * Equalizer.range - Equalizer.range;
                    Equalizer.setBand(band.index, Math.abs(gain) < 0.7 ? 0 : gain); // catches at zero
                }
                onPressed: event => send(event.y)
                onPositionChanged: event => { if (pressed) send(event.y); }
                onDoubleClicked: Equalizer.setBand(band.index, 0)
            }
            StepWheel { onStepped: direction => Equalizer.setBand(band.index, band.gain + direction) }
        }
    }
}
