import QtQuick

// One choice out of a few
Rectangle {
    id: root

    property var options: []   // [{ value, name, icon }], the icon is optional
    property var value
    signal picked(var value)

    readonly property int index: options.findIndex(o => o.value === value)
    readonly property real segment: (width - 4) / Math.max(1, options.length)

    implicitHeight: 32
    radius: 10
    color: Theme.raise

    Rectangle {
        visible: root.index >= 0
        x: 2 + root.index * root.segment
        y: 2
        width: root.segment
        height: parent.height - 4
        radius: 8
        color: Theme.raiseMore
        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }
    }

    Row {
        x: 2
        Repeater {
            model: root.options
            MouseArea {
                id: option
                required property int index
                required property var modelData
                readonly property color ink: index === root.index || containsMouse ? Theme.text : Theme.dim
                width: root.segment
                height: root.height
                hoverEnabled: true
                onClicked: root.picked(modelData.value)

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: parent.height
                    spacing: 7
                    Glyph { height: parent.height; visible: text !== ""; text: option.modelData.icon ?? ""; color: option.ink }
                    Label { height: parent.height; text: option.modelData.name; color: option.ink }
                }
            }
        }
    }
}
