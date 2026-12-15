import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

// A panel that is let down from the bar. Closes on Escape or a click elsewhere.
PanelWindow {
    id: root

    required property string name
    required property var bar
    property int side: Qt.AlignHCenter   // AlignLeft, AlignHCenter or AlignRight
    property real at: -1                 // x on the bar to hang under instead, as a small popup
    property int padding: Theme.panelPadding
    property Component content
    property Component backdrop: Component { Orbs {} }   // behind the content, out to the edges

    readonly property bool shown: Panels.current === name && Panels.screenName === bar.modelData.name
    property real reveal: shown ? 1 : 0
    Behavior on reveal {
        NumberAnimation {
            duration: root.shown ? 280 : 150
            easing.type: root.shown ? Easing.OutQuint : Easing.InCubic
        }
    }

    readonly property bool hanging: at >= 0
    readonly property bool joinLeft: hanging || side !== Qt.AlignLeft
    readonly property bool joinRight: hanging || side !== Qt.AlignRight

    screen: bar.screen
    visible: shown || reveal > 0
    color: "transparent"
    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        left: root.hanging || root.side === Qt.AlignLeft
        right: !root.hanging && root.side === Qt.AlignRight
    }
    margins.top: bar.visible ? Theme.barHeight : 0
    margins.left: root.hanging ? Math.max(0, Math.min(bar.width - implicitWidth, root.at - implicitWidth / 2)) : 0
    implicitWidth: Math.max(1, loader.implicitWidth + 2 * padding + (joinLeft ? Theme.joinRadius : 0) + (joinRight ? Theme.joinRadius : 0))
    implicitHeight: Math.max(1, loader.implicitHeight + 2 * padding + 1)

    HyprlandFocusGrab {
        active: root.shown
        windows: [root, root.bar]
        onCleared: Panels.close()
    }

    Curtain {
        width: parent.width
        height: parent.height
        joinLeft: root.joinLeft
        joinRight: root.joinRight
        drop: (parent.height - 1) * root.reveal
    }

    ClippingRectangle {
        x: root.joinLeft ? Theme.joinRadius : 0
        width: parent.width - x - (root.joinRight ? Theme.joinRadius : 0)
        height: (parent.height - 1) * root.reveal
        color: "transparent"
        bottomLeftRadius: root.joinLeft ? Math.min(Theme.panelRadius, height / 2) : 0
        bottomRightRadius: root.joinRight ? Math.min(Theme.panelRadius, height / 2) : 0

        Loader {
            width: parent.width
            height: root.height - 1
            active: root.visible
            opacity: root.reveal
            sourceComponent: root.backdrop
        }
    }

    Item {
        width: parent.width
        height: (parent.height - 1) * root.reveal
        clip: true
        focus: true
        Keys.onEscapePressed: Panels.close()

        Loader {
            id: loader
            active: root.visible
            x: root.padding + (root.joinLeft ? Theme.joinRadius : 0)
            y: root.padding - (1 - root.reveal) * 24
            opacity: root.reveal
            sourceComponent: root.content
        }
    }
}
