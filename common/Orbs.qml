import QtQuick

// Large faint moons behind a panel. They glide into place when it opens and then
// rest, so an open panel costs nothing.
Item {
    id: root

    property real arrival: 0
    NumberAnimation on arrival { to: 1; duration: 1500; easing.type: Easing.OutQuint }

    component Orb: Rectangle {
        property real centerX
        property real centerY
        property real drift
        x: root.width * centerX - width / 2 + drift * (1 - root.arrival)
        y: root.height * centerY - height / 2
        width: Math.max(root.width, root.height) * 0.62
        height: width
        radius: width / 2
        color: Theme.tint
        opacity: 0.035
    }

    Orb { centerX: 0.3; centerY: 0.35; drift: -90 }
    Orb { centerX: 0.82; centerY: 0.75; drift: 120 }
}
