import QtQuick

// Touchpads send many small deltas; emits once per full wheel step. With
// orientation: Qt.Horizontal it counts sideways scrolling, as a touchpad swipe sends.
WheelHandler {
    id: root

    property real pending: 0
    signal stepped(int direction) // 1 = up, -1 = down

    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        pending += orientation === Qt.Horizontal ? event.angleDelta.x : event.angleDelta.y;
        const steps = Math.trunc(pending / 120);
        pending -= steps * 120;
        for (let i = 0; i < Math.abs(steps); i++)
            root.stepped(Math.sign(steps));
    }
}
