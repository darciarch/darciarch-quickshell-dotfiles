import QtQuick
import Quickshell.Wayland
import Quickshell.Widgets
import qs.common
import qs.services

// Icon and name of the app in front. Opens the screen time panel.
BarItem {
    id: root

    property bool empty: false
    property real maxWidth: 400

    readonly property var window: empty ? null : ToplevelManager.activeToplevel
    readonly property string appId: window?.appId ?? ""

    spacing: 7
    padding: 6

    IconImage {
        id: icon
        visible: source != ""
        implicitSize: 16
        anchors.verticalCenter: parent.verticalCenter
        source: Apps.icon(root.appId)
    }
    Label {
        height: parent.height
        width: Math.min(implicitWidth, root.maxWidth - 2 * root.padding - (icon.visible ? icon.width + root.spacing : 0))
        text: root.window ? (Apps.name(root.appId) || "?") : "OH HEEL NA!"
        elide: Text.ElideRight
    }
}
