import QtQuick
import qs.common
import qs.services

// Backdrop of the media panel: the cover, so small that scaling it up blurs it
Item {
    Orbs { anchors.fill: parent }

    Image {
        anchors.fill: parent
        source: Media.player?.trackArtUrl ?? ""
        sourceSize: Qt.size(12, 12)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        opacity: status === Image.Ready ? 0.22 : 0
        Behavior on opacity { NumberAnimation { duration: 600 } }
    }
}
