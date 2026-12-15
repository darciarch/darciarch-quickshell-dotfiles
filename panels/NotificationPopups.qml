import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common
import qs.services

// New notifications as toasts in the top right corner of the focused monitor, below
// the bar. Only the cards take clicks, the rest of the strip lets them through.
PanelWindow {
    id: root

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: Notifications.popups.length > 0
    color: "transparent"
    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    anchors {
        top: true
        right: true
    }
    margins.top: 8
    margins.right: 10
    implicitWidth: 380
    implicitHeight: Math.max(1, Math.min(stack.implicitHeight, (screen?.height ?? 800) - 60))
    mask: Region { item: stack }

    Column {
        id: stack
        width: parent.width
        spacing: 8

        Repeater {
            model: ScriptModel { values: Notifications.popups.slice(0, 4) }
            delegate: NotificationCard {
                width: stack.width
                popup: true
            }
        }

        move: Transition {
            NumberAnimation { property: "y"; duration: 260; easing.type: Easing.OutQuint }
        }
    }
}
