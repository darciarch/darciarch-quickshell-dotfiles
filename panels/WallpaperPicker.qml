import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.common
import qs.services

// Wallpapers as a row of slanted cards across the screen. Scroll, arrow keys or a
// click on a card to look through them; Enter or a click on the middle one takes it.
// Typing searches the names, the dots keep only one colour.
PanelWindow {
    id: root

    readonly property bool shown: Panels.current === "wallpaper"
    property real reveal: shown ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: root.shown ? 420 : 180; easing.type: root.shown ? Easing.OutQuint : Easing.InCubic } }

    property string colour: ""
    property string search: ""
    readonly property var shownList: Wallpapers.list.filter(w => (!colour || w.colour === colour)
        && w.name.toLowerCase().includes(search.toLowerCase()))
    property int index: 0
    property real position: index
    Behavior on position { NumberAnimation { duration: 380; easing.type: Easing.OutQuint } }

    readonly property real cardHeight: Math.min(height * 0.5, 520)
    readonly property real wide: cardHeight * 1.3
    readonly property real narrow: cardHeight * 0.42
    readonly property real gap: 12
    readonly property real slant: 0.22   // the cards lean right by this much of their height

    readonly property var colours: [
        { name: "red", value: "#ef4136" }, { name: "orange", value: "#f7931e" }, { name: "yellow", value: "#f2d43a" },
        { name: "green", value: "#4cc94c" }, { name: "blue", value: "#3a8ef0" }, { name: "purple", value: "#8e44e0" },
        { name: "pink", value: "#f06bb5" }, { name: "gray", value: "#9c9ca4" }
    ]

    function move(step: int): void {
        index = Math.max(0, Math.min(shownList.length - 1, index + step));
    }

    function take(): void {
        const wallpaper = shownList[index];
        if (wallpaper)
            Wallpapers.apply(wallpaper);
        Panels.close();
    }

    // Centre of card i, with the one in the middle wide and the others narrow
    function centreOf(i: int): real {
        const d = i - position;
        const near = Math.max(-1, Math.min(1, d));
        return width / 2 + d * (narrow + gap) + near * (wide - narrow) / 2;
    }

    onShownChanged: {
        if (!shown)
            return;
        Wallpapers.refresh();
        colour = "";
        search = "";
        index = Math.max(0, Wallpapers.list.findIndex(w => w.path === Wallpapers.current));
        position = index;
        keys.forceActiveFocus();
    }
    onShownListChanged: index = Math.max(0, Math.min(index, shownList.length - 1))

    screen: Quickshell.screens.find(s => s.name === Panels.screenName) ?? Quickshell.screens[0]
    visible: shown || reveal > 0
    color: "transparent"
    WlrLayershell.namespace: "quickshell-wallpaper"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.ink
        opacity: 0.45 * root.reveal
    }
    MouseArea {
        anchors.fill: parent
        onClicked: Panels.close()
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape)
                Panels.close();
            else if (event.key === Qt.Key_Left)
                root.move(-1);
            else if (event.key === Qt.Key_Right)
                root.move(1);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                root.take();
            else if (event.key === Qt.Key_Backspace)
                root.search = root.search.slice(0, -1);
            else if (event.text && event.text.trim() && !(event.modifiers & Qt.ControlModifier))
                root.search += event.text;
            else
                return;
            event.accepted = true;
        }
    }

    // Colour dots and search
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height / 2 - root.cardHeight / 2 - height - 44 - 30 * (1 - root.reveal)
        opacity: root.reveal
        width: bar.implicitWidth + 16
        height: 48
        radius: 16
        color: Theme.night
        border.width: 1
        border.color: Theme.hairline

        Row {
            id: bar
            anchors.centerIn: parent
            spacing: 8

            Rectangle {
                width: 34
                height: 34
                radius: 10
                color: root.colour === "" ? Theme.raiseMore : allMouse.containsMouse ? Theme.raise : "transparent"
                border.width: root.colour === "" ? 1 : 0
                border.color: Theme.text
                Glyph { anchors.centerIn: parent; text: "󰕰"; font.pixelSize: 17 }
                MouseArea { id: allMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.colour = "" }
            }
            Repeater {
                model: root.colours
                Rectangle {
                    id: dot
                    required property var modelData
                    readonly property bool chosen: root.colour === modelData.name
                    readonly property bool present: Wallpapers.list.some(w => w.colour === modelData.name)
                    width: 34
                    height: 34
                    radius: 10
                    color: "transparent"
                    border.width: chosen ? 2 : 0
                    border.color: Theme.text
                    opacity: present ? 1 : 0.3
                    Rectangle {
                        anchors.centerIn: parent
                        width: dotMouse.containsMouse || dot.chosen ? 26 : 22
                        height: width
                        radius: 7
                        color: dot.modelData.value
                        Behavior on width { NumberAnimation { duration: 100 } }
                    }
                    MouseArea {
                        id: dotMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: dot.present
                        onClicked: root.colour = dot.chosen ? "" : dot.modelData.name
                    }
                }
            }
            Item {
                width: root.search ? searchRow.implicitWidth + 12 : 34
                height: 34
                Row {
                    id: searchRow
                    x: 6
                    height: parent.height
                    spacing: 6
                    Glyph { height: parent.height; text: "󰍉"; font.pixelSize: 17; color: root.search ? Theme.water : Theme.text }
                    Label { height: parent.height; visible: root.search !== ""; text: root.search }
                }
            }
        }
    }

    Repeater {
        model: root.shownList

        Item {
            id: card

            required property int index
            required property var modelData
            readonly property real distance: Math.abs(index - root.position)
            readonly property real openness: Math.max(0, 1 - distance)   // 1 = the middle one
            readonly property bool current: modelData.path === Wallpapers.current

            visible: distance < 9
            width: root.narrow + (root.wide - root.narrow) * openness
            height: root.cardHeight * (0.92 + 0.08 * openness)
            x: root.centreOf(index) - width / 2
            y: root.height / 2 - height / 2 + 40 * (1 - root.reveal) * (1 + distance * 0.3)
            z: 10 - distance
            opacity: root.reveal * Math.max(0, 1 - Math.max(0, distance - 5) / 4)

            // Slants the card without slanting its picture
            transform: Matrix4x4 {
                matrix: Qt.matrix4x4(1, -root.slant, 0, root.slant * card.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
            }

            Rectangle {
                anchors.fill: parent
                clip: true
                color: Theme.ink
                antialiasing: true

                Image {
                    // Wide enough to fill the card once it is slanted back
                    anchors.centerIn: parent
                    width: root.wide + root.slant * root.cardHeight
                    height: parent.height
                    source: card.visible ? `file://${card.modelData.thumb}` : ""
                    sourceSize.width: 1120
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    transform: Matrix4x4 {
                        matrix: Qt.matrix4x4(1, root.slant, 0, -root.slant * card.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    color: Theme.ink
                    opacity: 0.45 * (1 - card.openness)
                }
            }
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                antialiasing: true
                border.width: card.current ? 3 : 1
                border.color: card.current ? Theme.coral : Qt.alpha(Theme.text, 0.25 + 0.35 * card.openness)
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: card.index === root.index ? root.take() : root.index = card.index
            }
        }
    }

    // Name of the middle one
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height / 2 + root.cardHeight / 2 + 22
        opacity: root.reveal
        text: root.shownList.length === 0 ? (Wallpapers.loaded ? "No wallpaper matches" : "Looking at the wallpapers")
            : `${root.shownList[root.index]?.name ?? ""}   ${root.index + 1} of ${root.shownList.length}`
        color: Theme.text
        font.pixelSize: 14
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        StepWheel { onStepped: direction => root.move(-direction) }
    }
}
