import QtQuick
import Quickshell.Widgets
import qs.common
import qs.services

// One notification, in the centre or as a toast. Click runs its default action (or
// opens the whole text), swipe it sideways or use the cross to get rid of it.
Item {
    id: root

    required property var modelData
    readonly property var n: modelData
    property bool popup: false
    property bool leaving: false        // set from outside to fling it away (clear all)
    property int leaveDelay: 0

    readonly property bool critical: Notifications.isCritical(n)
    readonly property string iconUrl: Notifications.icon(n)
    readonly property string imageUrl: Notifications.url(n?.image ?? "")
    readonly property var buttons: (n?.actions ?? []).filter(a => a.identifier !== "default" && a.text)
    readonly property var defaultAction: (n?.actions ?? []).find(a => a.identifier === "default") ?? null
    property bool expanded: false

    // Fling direction: 1 = right, -1 = left
    property int direction: 1
    property real exit: 0
    property real enter: popup ? 0 : 1
    property var afterExit: null

    // Animates it out of the way, then does what it was asked to
    function leave(action: var): void {
        if (outro.running)
            return;
        afterExit = action;
        outro.restart();
    }

    function dismiss(): void {
        leave(() => root.popup ? Notifications.hidePopup(root.n) : root.n?.dismiss());
    }

    function close(): void {
        leave(() => root.n?.dismiss());
    }

    function activate(): void {
        if (defaultAction)
            leave(() => {
                const n = root.n;
                root.defaultAction?.invoke();
                if (root.popup)
                    Notifications.hidePopup(n);
            });
        else if (root.popup)
            dismiss();
        else
            expanded = !expanded;
    }

    onLeavingChanged: if (leaving) {
        direction = 1;
        delayed.interval = leaveDelay;
        delayed.restart();
    }
    Timer { id: delayed; onTriggered: root.leave(null) }

    Component.onCompleted: if (popup) intro.start()

    NumberAnimation { id: intro; target: root; property: "enter"; to: 1; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 0.8 }
    NumberAnimation {
        id: outro
        target: root
        property: "exit"
        to: 1
        duration: 220
        easing.type: Easing.InCubic
        onFinished: {
            const action = root.afterExit;
            root.afterExit = null;
            if (action)
                action();
        }
    }

    // Toasts time out unless the pointer rests on them
    Timer {
        interval: Notifications.timeout(root.n)
        running: root.popup && interval > 0 && !hover.hovered && !drag.active && root.exit === 0
        onTriggered: root.dismiss()
    }

    implicitWidth: 360
    implicitHeight: card.implicitHeight * Math.min(1, 0.6 + 0.4 * enter)
    opacity: Math.min(enter, 1 - exit)

    HoverHandler { id: hover }

    Item {
        id: card
        width: root.width
        implicitHeight: body.implicitHeight + 24
        height: implicitHeight
        x: dragArea.offset + root.direction * root.exit * (root.width + 30) + (1 - root.enter) * 60
        scale: 0.94 + 0.06 * Math.min(1, root.enter)
        opacity: 1 - Math.min(0.7, Math.abs(dragArea.offset) / root.width)

        Rectangle {
            anchors.fill: parent
            radius: 16
            color: root.popup ? Theme.night : hover.hovered ? Theme.raise : Theme.whisper
            border.width: 1
            border.color: root.critical ? Qt.alpha(Theme.coral, 0.7) : Theme.hairline
            Behavior on color { ColorAnimation { duration: 140 } }
        }

        // Critical ones carry a coral edge
        Rectangle {
            visible: root.critical
            x: 0
            y: 14
            width: 3
            height: parent.height - 28
            radius: 1.5
            color: Theme.coral
        }

        MouseArea {
            id: dragArea
            anchors.fill: parent
            property real offset: 0
            property real startX: 0
            property bool moved: false
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            preventStealing: true

            onPressed: event => {
                startX = mapToItem(root, event.x, 0).x;
                moved = false;
                snap.stop();
            }
            onPositionChanged: event => {
                if (!pressed)
                    return;
                const dx = mapToItem(root, event.x, 0).x - startX;
                if (Math.abs(dx) > 6)
                    moved = true;
                if (moved)
                    offset = dx;
            }
            onReleased: {
                if (Math.abs(offset) > root.width * 0.3) {
                    root.direction = offset > 0 ? 1 : -1;
                    root.dismiss();
                } else {
                    snap.restart();
                }
            }
            onClicked: if (!moved) root.activate()
            readonly property bool active: pressed && moved

            NumberAnimation { id: snap; target: dragArea; property: "offset"; to: 0; duration: 220; easing.type: Easing.OutBack }
        }

        Column {
            id: body
            x: 14
            y: 12
            width: parent.width - 28
            spacing: 6

            // App, time, close
            Item {
                width: parent.width
                height: 18

                IconImage {
                    id: appIcon
                    visible: root.iconUrl !== "" && status !== Image.Error
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 16
                    source: root.iconUrl
                }
                Glyph {
                    id: fallback
                    visible: !appIcon.visible
                    width: 16
                    height: parent.height
                    text: "󰂚"
                    font.pixelSize: 13
                    color: root.critical ? Theme.coral : Theme.dim
                }
                Label {
                    id: appName
                    x: 24
                    height: parent.height
                    width: Math.min(implicitWidth, parent.width - x - when.implicitWidth - 40)
                    text: root.n?.appName || "Notification"
                    color: Theme.dim
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
                Label {
                    id: when
                    anchors.left: appName.right
                    anchors.leftMargin: 6
                    height: parent.height
                    text: Notifications.ago(root.n) ? `· ${Notifications.ago(root.n)}` : ""
                    color: Theme.faint
                    font.pixelSize: 11
                    font.weight: Font.Normal
                }

                Rectangle {
                    id: closeButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    radius: 11
                    color: closeMouse.containsMouse ? Theme.raiseMore : Theme.raise
                    opacity: hover.hovered || root.popup ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 120 } }

                    Glyph { anchors.centerIn: parent; text: "%%F0156%%"; font.pixelSize: 12; color: closeMouse.containsMouse ? Theme.text : Theme.dim }
                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        anchors.margins: -4
                        hoverEnabled: true
                        onClicked: root.close()
                    }
                }
            }

            // Picture, title and text
            Row {
                width: parent.width
                spacing: 12

                ClippingRectangle {
                    id: picture
                    visible: root.imageUrl !== "" && image.status !== Image.Error
                    width: 44
                    height: 44
                    radius: 10
                    color: Theme.raise

                    Image {
                        id: image
                        anchors.fill: parent
                        source: root.imageUrl
                        sourceSize: Qt.size(88, 88)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }

                Column {
                    width: parent.width - (picture.visible ? picture.width + parent.spacing : 0)
                    spacing: 2

                    Label {
                        width: parent.width
                        visible: text !== ""
                        text: root.n?.summary ?? ""
                        font.pixelSize: 14
                        wrapMode: Text.Wrap
                        maximumLineCount: root.expanded ? 6 : 2
                        elide: Text.ElideRight
                    }
                    Text {
                        id: text
                        width: parent.width
                        visible: text !== ""
                        text: (root.n?.body ?? "").replace(/\n/g, "<br>")
                        textFormat: Text.StyledText
                        color: Theme.dim
                        linkColor: Theme.water
                        font.family: Theme.textFont
                        font.pixelSize: 12.5
                        lineHeight: 1.1
                        wrapMode: Text.Wrap
                        maximumLineCount: root.expanded ? 40 : root.popup ? 3 : 4
                        elide: Text.ElideRight
                        onLinkActivated: link => Qt.openUrlExternally(link)

                        HoverHandler { cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : undefined }
                    }
                }
            }

            // Buttons of the app
            Row {
                visible: root.buttons.length > 0
                width: parent.width
                spacing: 6
                topPadding: 4

                Repeater {
                    model: root.buttons

                    Rectangle {
                        id: action
                        required property var modelData
                        width: (body.width - (root.buttons.length - 1) * 6) / root.buttons.length
                        height: 30
                        radius: 10
                        color: actionMouse.containsMouse ? Theme.raiseMore : Theme.raise
                        Behavior on color { ColorAnimation { duration: 120 } }

                        Label {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            horizontalAlignment: Text.AlignHCenter
                            text: action.modelData.text
                            elide: Text.ElideRight
                            font.pixelSize: 12
                        }
                        MouseArea {
                            id: actionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                const n = root.n;
                                action.modelData.invoke();
                                if (root.popup)
                                    Notifications.hidePopup(n);
                            }
                        }
                    }
                }
            }
        }

        // There is more text than fits
        Glyph {
            visible: !root.popup && !root.expanded && text.truncated
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            text: "%%F0140%%"
            font.pixelSize: 14
            color: Theme.faint
        }

        // Time left on a toast
        Rectangle {
            visible: root.popup && Notifications.timeout(root.n) > 0
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottomMargin: 1
            width: (parent.width - 32) * countdown.left
            height: 2
            radius: 1
            color: Theme.water
            opacity: 0.55

            property real dummy: 0
            QtObject {
                id: countdown
                property real left: 1
            }
            NumberAnimation on width { id: unused; running: false }
        }
    }

    // Drains the line at the bottom of a toast; holds while the pointer is on it
    NumberAnimation {
        target: countdown
        property: "left"
        from: 1
        to: 0
        duration: Notifications.timeout(root.n)
        running: root.popup && duration > 0
        paused: running && (hover.hovered || dragArea.active)
    }
}
