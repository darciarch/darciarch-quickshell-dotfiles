import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common
import qs.panels
import qs.services

PanelWindow {
    id: bar

    required property var modelData
    readonly property var workspace: Hyprland.monitorFor(screen)?.activeWorkspace ?? null
    readonly property bool emptyWorkspace: !workspace || workspace.toplevels.values.length === 0
    readonly property bool panelOpen: Panels.current !== "" && Panels.current !== "wallpaper" && Panels.screenName === screen.name
    readonly property string panel: panelOpen ? Panels.current : ""

    function toggle(panel: string): void {
        Panels.toggle(panel, screen.name);
    }

    screen: modelData
    visible: !workspace || !Store.isHidden(workspace.id)

    WlrLayershell.namespace: "quickshell-bar"
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: "transparent"

    // The strip disappears on an empty workspace, so only the sky is left
    Rectangle {
        anchors.fill: parent
        color: Theme.night
        opacity: bar.emptyWorkspace && !bar.panelOpen ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: bar.panelOpen ? 0 : 400 } }
    }

    Row {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: 6
        spacing: 6

        Clock {
            open: bar.panel === "time"
            onClicked: bar.toggle("time")
        }
        ActiveWindow {
            empty: bar.emptyWorkspace
            maxWidth: strip.x - x - left.x - 24
            open: bar.panel === "usage"
            onClicked: bar.toggle("usage")
        }
    }

    WorkspaceStrip {
        id: strip
        anchors.horizontalCenter: parent.horizontalCenter
        activeId: bar.workspace?.id ?? 1
        onMapRequested: bar.toggle("map")
    }

    Status {
        id: status
        anchors.right: parent.right
        anchors.rightMargin: 6
        maxWidth: parent.width - strip.x - strip.width - 30
        panel: bar.panel
        onRequested: name => bar.toggle(name)
    }

    Drop {
        name: "time"
        bar: bar
        side: Qt.AlignLeft
        content: Component { TimePanel {} }
    }
    Drop {
        name: "usage"
        bar: bar
        side: Qt.AlignLeft
        content: Component { UsagePanel {} }
    }
    Drop {
        name: "map"
        bar: bar
        content: Component { MapPanel { activeId: bar.workspace?.id ?? 1; monitor: Hyprland.monitorFor(bar.screen) } }
    }
    Drop {
        name: "control"
        bar: bar
        side: Qt.AlignRight
        content: Component { ControlPanel {} }
    }
    Drop {
        name: "media"
        bar: bar
        side: Qt.AlignRight
        content: Component { MediaPanel {} }
        backdrop: Component { ArtGlow {} }
    }
    Drop {
        name: "network"
        bar: bar
        side: Qt.AlignRight
        content: Component { NetworkPanel {} }
    }
    Drop {
        name: "power"
        bar: bar
        side: Qt.AlignRight
        content: Component { PowerPanel {} }
    }
    Drop {
        name: "notifications"
        bar: bar
        side: Qt.AlignRight
        content: Component { NotificationPanel {} }
    }
    // Hangs right under the focus icon
    Drop {
        name: "focus"
        bar: bar
        at: status.x + status.focusCenter
        padding: 14
        content: Component { FocusPopup {} }
    }
    // Screen time picked in the focus popup drops on this side, under the icon
    Drop {
        name: "screentime"
        bar: bar
        side: Qt.AlignRight
        content: Component { UsagePanel {} }
    }

    Waterline {
        screen: bar.screen
        surfaceY: bar.visible && !(bar.workspace?.hasFullscreen ?? false) ? Theme.barHeight : 0
        suppressed: ["control", "power"].includes(bar.panel)
    }
}
