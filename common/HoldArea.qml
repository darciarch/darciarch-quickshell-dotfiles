import QtQuick

// Click area. With `hold`, `charge` fills up while it is pressed and only a full
// charge triggers, so a stray click cannot do any harm.
MouseArea {
    id: root

    property bool hold: false
    property real charge: 0

    signal triggered

    hoverEnabled: true
    onClicked: if (!hold) triggered()
    onPressed: if (hold) { drain.stop(); fillUp.restart(); }
    onReleased: if (hold) { fillUp.stop(); drain.restart(); }
    onCanceled: { fillUp.stop(); drain.restart(); }

    NumberAnimation {
        id: fillUp
        target: root
        property: "charge"
        to: 1
        duration: 900
        onFinished: root.triggered()
    }
    NumberAnimation { id: drain; target: root; property: "charge"; to: 0; duration: 150 }
}
