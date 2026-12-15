import QtQuick

Text {
    textFormat: Text.PlainText
    color: Theme.text
    font.family: Theme.iconFont
    font.pixelSize: 15
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    Behavior on color { ColorAnimation { duration: 160 } }
}
