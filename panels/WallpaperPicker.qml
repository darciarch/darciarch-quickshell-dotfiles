import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.common
import qs.services

// Wallpapers as a row of slanted cards across the screen. Scroll, swipe, the arrow keys
// or a click on a card slide through them; Enter or a click on the middle one takes it.
// Home/End and Page Up/Down jump. Up/Down or the dots keep only one colour, typing
// searches the names, and Escape clears the search before it closes.
PanelWindow {
    id: root

    readonly property bool shown: Panels.current === "wallpaper"
    property real reveal: shown ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: root.shown ? 420 : 180; easing.type: root.shown ? Easing.OutQuint : Easing.InCubic } }

    property string colour: ""
    property string search: ""
    readonly property var shownList: Wallpapers.list.filter(w => (!colour || w.colours?.includes(colour))
        && w.name.toLowerCase().includes(search.toLowerCase()))
    readonly property var presentColours: colours.filter(c => Wallpapers.list.some(w => w.colours?.includes(c.name)))

    // index is the card in the middle and chosen its path, so the same wallpaper stays
    // in the middle while the list is filtered. The cards are laid out by position,
    // which slides after index; it is only ever set here, never bound.
    property int index: 0
    property string chosen: ""
    property real position: 0
    Behavior on position { id: slide; NumberAnimation { duration: 420; easing.type: Easing.OutQuint } }
    onIndexChanged: position = index

    property real nudge: 0   // pixels; the row gives a little when pushed past either end

    readonly property real cardHeight: Math.min(height * 0.5, 520)
    readonly property real wide: cardHeight * 1.3
    readonly property real narrow: cardHeight * 0.42
    readonly property real gap: 12
    readonly property real slant: 0.22   // the cards lean right by this much of their height
    readonly property real drift: 0.3    // how far a picture moves against its card, of wide - narrow

    readonly property var colours: [
        { name: "red", value: "#ef4136" }, { name: "orange", value: "#f7931e" }, { name: "yellow", value: "#f2d43a" },
        { name: "green", value: "#4cc94c" }, { name: "blue", value: "#3a8ef0" }, { name: "purple", value: "#8e44e0" },
        { name: "pink", value: "#f06bb5" }, { name: "gray", value: "#9c9ca4" }
    ]

    function clamp(i: int): int {
        return Math.max(0, Math.min(shownList.length - 1, i));
    }

    function select(i: int): void {
        const to = clamp(i);
        if (to === index && i !== index)
            push(i - index);
        index = to;
        chosen = shownList[to]?.path ?? chosen;
    }

    function move(step: int): void {
        select(index + step);
    }

    // Without the slide: on opening, and when a filter changes the whole row
    function jump(i: int): void {
        slide.enabled = false;
        index = clamp(i);
        position = index;
        slide.enabled = true;
    }

    function push(direction: int): void {
        give.to = -Math.sign(direction) * 36;
        bump.restart();
    }

    function cycleColour(step: int): void {
        const names = [""].concat(presentColours.map(c => c.name));
        const at = Math.max(0, names.indexOf(colour));
        colour = names[(at + step + names.length) % names.length];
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
        chosen = Wallpapers.current;
        jump(shownList.findIndex(w => w.path === chosen));
        keys.forceActiveFocus();
    }
    onShownListChanged: {
        const kept = shownList.findIndex(w => w.path === chosen);
        jump(kept >= 0 ? kept : index);
    }

    SequentialAnimation {
        id: bump
        NumberAnimation { id: give; target: root; property: "nudge"; duration: 90; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "nudge"; to: 0; duration: 420; easing.type: Easing.OutBack }
    }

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
            const key = event.key;
            if (key === Qt.Key_Escape) {
                if (root.search)
                    root.search = "";
                else
                    Panels.close();
            } else if (key === Qt.Key_Left)
                root.move(-1);
            else if (key === Qt.Key_Right)
                root.move(1);
            else if (key === Qt.Key_PageUp)
                root.move(-5);
            else if (key === Qt.Key_PageDown)
                root.move(5);
            else if (key === Qt.Key_Home)
                root.select(0);
            else if (key === Qt.Key_End)
                root.select(root.shownList.length - 1);
            else if (key === Qt.Key_Up)
                root.cycleColour(-1);
            else if (key === Qt.Key_Down)
                root.cycleColour(1);
            else if (key === Qt.Key_Return || key === Qt.Key_Enter)
                root.take();
            else if (key === Qt.Key_Backspace)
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
                    readonly property bool present: Wallpapers.list.some(w => w.colours?.includes(modelData.name))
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
        // Keeps the cards that stay when a filter changes, so their pictures need not load again
        model: ScriptModel { values: root.shownList }

        Item {
            id: card

            required property int index
            required property var modelData
            readonly property real lean: Math.max(-1, Math.min(1, index - root.position))   // -1 left of the middle, 1 right
            readonly property real distance: Math.abs(index - root.position)
            readonly property real openness: Math.max(0, 1 - distance)   // 1 = the middle one
            readonly property bool current: modelData.path === Wallpapers.current
            property real lit: pointer.containsMouse && index !== root.index ? 1 : 0
            Behavior on lit { NumberAnimation { duration: 160 } }

            visible: distance < 9
            width: root.narrow + (root.wide - root.narrow) * openness
            height: root.cardHeight * (0.92 + 0.08 * openness)
            x: root.centreOf(index) - width / 2 + root.nudge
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
                    // Wide enough to fill the card once it is slanted back, with room for
                    // the picture to drift against the slide, as if it sat behind the card
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: -card.lean * (root.wide - root.narrow) * root.drift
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
                    opacity: 0.45 * (1 - card.openness) * (1 - 0.65 * card.lit)
                }
            }
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                antialiasing: true
                border.width: card.current ? 3 : 1
                border.color: card.current ? Theme.coral : Qt.alpha(Theme.text, 0.25 + 0.35 * Math.max(card.openness, card.lit))
            }

            MouseArea {
                id: pointer
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: card.index === root.index ? root.take() : root.select(card.index)
            }
        }
    }

    // Name of the middle one, and the keys
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height / 2 + root.cardHeight / 2 + 22
        opacity: root.reveal
        spacing: 8

        Row {
            id: caption
            readonly property var middle: root.shownList[root.index]
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10

            Label {
                height: 20
                text: caption.middle?.name ?? (Wallpapers.loaded ? "No wallpaper matches" : "Looking at the wallpapers")
                font.pixelSize: 14
            }
            Label {
                height: 20
                visible: !!caption.middle && caption.middle.path === Wallpapers.current
                text: "in use"
                color: Theme.coral
                font.pixelSize: 12
            }
            Label {
                height: 20
                visible: !!caption.middle
                text: `${root.index + 1} / ${root.shownList.length}`
                color: Theme.dim
                font.pixelSize: 12
            }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            height: 18
            text: "←  →  browse      ↑  ↓  colour      type to search      ⏎  set      esc  close"
            color: Theme.faint
            font.pixelSize: 11
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        StepWheel { onStepped: direction => root.move(-direction) }
        StepWheel { orientation: Qt.Horizontal; onStepped: direction => root.move(-direction) }
    }
}
