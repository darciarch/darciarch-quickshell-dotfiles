import QtQuick
import QtQuick.Shapes

// Panel background that hangs from the bar: concave joins at the top, round
// corners at the bottom. A side that touches the screen edge has neither.
Shape {
    id: root

    property bool joinLeft: true
    property bool joinRight: true
    property real drop: height

    readonly property string edge: {
        const r = Math.min(Theme.panelRadius, drop / 2);
        const j = Math.min(Theme.joinRadius, drop / 2);
        const l = joinLeft ? Theme.joinRadius : 0;
        const w = width - (joinRight ? Theme.joinRadius : 0);
        const left = joinLeft
            ? `M ${l - j} 0 A ${j} ${j} 0 0 1 ${l} ${j} L ${l} ${drop - r} A ${r} ${r} 0 0 0 ${l + r} ${drop}`
            : `M 0 ${drop}`;
        const right = joinRight
            ? `L ${w - r} ${drop} A ${r} ${r} 0 0 0 ${w} ${drop - r} L ${w} ${j} A ${j} ${j} 0 0 1 ${w + j} 0`
            : `L ${w} ${drop}`;
        return `${left} ${right}`;
    }

    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: -1
        fillColor: Theme.night
        PathSvg { path: `${root.edge}${root.joinRight ? "" : ` L ${root.width} 0`}${root.joinLeft ? "" : " L 0 0"} Z` }
    }

    ShapePath {
        strokeWidth: 1
        strokeColor: Theme.hairline
        fillColor: "transparent"
        PathSvg { path: root.edge }
    }
}
