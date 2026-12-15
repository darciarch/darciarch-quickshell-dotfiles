import QtQuick

// Single line of text input. Escape cancels it instead of closing the panel.
Rectangle {
    id: root

    property alias text: input.text
    property alias echoMode: input.echoMode
    property string placeholder

    signal accepted
    signal cancelled

    function forceActiveFocus(): void {
        input.forceActiveFocus();
    }

    implicitWidth: 160
    implicitHeight: 28
    radius: 8
    color: Theme.raise
    border.width: 1
    border.color: input.activeFocus ? Theme.water : Theme.hairline

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Theme.text
        selectionColor: Theme.violet
        font.family: Theme.textFont
        font.pixelSize: 13
        onAccepted: root.accepted()
        Keys.onEscapePressed: root.cancelled()

        Label {
            anchors.fill: parent
            visible: input.text === ""
            text: root.placeholder
            color: Theme.faint
        }
    }
}
