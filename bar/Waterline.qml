import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.services

// Volume and brightness feedback: a line across the whole screen that fills like
// a water level, with the value hanging from its tip. Clicks pass through.
PanelWindow {
    id: root

    property int surfaceY: Theme.barHeight   // bottom edge of the bar, 0 without a bar
    property bool suppressed: false
    property string kind: "volume"

    readonly property bool isVolume: kind === "volume"
    readonly property bool muted: isVolume && Audio.muted
    readonly property int percent: isVolume ? Audio.percent : Brightness.percent
    readonly property color tint: muted ? Theme.faint : isVolume ? Theme.water : Theme.amber

    function show(what: string): void {
        if (settling.running || suppressed)
            return;
        kind = what;
        hold.restart();
    }

    visible: line.opacity > 0
    color: "transparent"
    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight + 40
    mask: Region {}

    Timer { id: hold; interval: 1200 }
    // Services report their first values at startup; that is not a change
    Timer { id: settling; interval: 2500; running: true }

    Connections {
        target: Audio
        function onPercentChanged(): void { root.show("volume"); }
        function onMutedChanged(): void { root.show("volume"); }
    }
    Connections {
        target: Brightness
        function onPercentChanged(): void { root.show("brightness"); }
    }

    Item {
        id: line
        anchors.fill: parent
        opacity: hold.running ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: hold.running ? 80 : 350 } }

        Rectangle {
            y: root.surfaceY
            width: parent.width
            height: 3
            color: Theme.ink
            opacity: 0.6
        }
        Rectangle {
            id: fill
            y: root.surfaceY
            width: parent.width * Math.min(100, root.percent) / 100
            height: 3
            color: root.tint
            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }

        Rectangle {
            x: Math.max(8, Math.min(parent.width - width - 8, fill.width - width / 2))
            y: root.surfaceY + 9
            width: tag.implicitWidth + 20
            height: 26
            radius: 9
            color: Theme.ink
            border.width: 1
            border.color: Theme.hairline

            Row {
                id: tag
                anchors.centerIn: parent
                spacing: 7
                Glyph { text: root.isVolume ? Audio.icon : "󰃠"; color: root.tint; anchors.verticalCenter: parent.verticalCenter }
                Numeral { text: root.muted ? "Muted" : root.percent; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
