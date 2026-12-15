import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell.Bluetooth
import Quickshell.Networking
import qs.common
import qs.services

// What the Wi-Fi or Bluetooth is connected to, with its details around it. "Scan"
// turns it into a list of what is in reach.
ColumnLayout {
    id: root

    property string kind: Connectivity.bluetoothOn && Connectivity.connected.length > 0 && !Connectivity.network ? "bluetooth" : "wifi"
    property bool listing: false
    property int deviceIndex: 0

    readonly property bool wifi: kind === "wifi"
    readonly property bool on: wifi ? Connectivity.wifiOn : Connectivity.bluetoothOn
    readonly property var device: Connectivity.connected[deviceIndex % Math.max(1, Connectivity.connected.length)] ?? null
    readonly property bool linked: wifi ? Connectivity.network !== null : device !== null
    readonly property int contentWidth: 560

    spacing: 14

    Component.onCompleted: Connectivity.refreshAddress()
    Component.onDestruction: Connectivity.scanning = ""
    onKindChanged: listing = false
    onListingChanged: Connectivity.scanning = listing ? kind : ""

    Item {
        Layout.preferredWidth: root.contentWidth
        Layout.preferredHeight: 380

        // Hub and satellites
        Item {
            id: hub
            anchors.fill: parent
            visible: opacity > 0
            opacity: root.listing ? 0 : 1
            scale: root.listing ? 0.92 : 1
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }

            readonly property point center: Qt.point(width / 2, height / 2)
            readonly property var satellites: root.wifi ? [
                { icon: "󰍉", value: "Scan", name: "Networks in reach", action: true },
                { icon: "󰩟", value: Connectivity.address || "–", name: "IP address" },
                { icon: Connectivity.wifiIcon, value: Connectivity.network ? `${Connectivity.signalPercent}%` : "–", name: "Signal" },
                { icon: "󰌾", value: Connectivity.securityName || "–", name: "Security" }
            ] : [
                { icon: "󰍉", value: "Scan", name: "Devices in reach", action: true },
                { icon: "󰒋", value: root.device?.address ?? "–", name: "Address" },
                { icon: "󰁹", value: root.device?.batteryAvailable ? `${Math.round(root.device.battery * 100)}%` : "–", name: "Battery" },
                { icon: "󰋋", value: Audio.bluetooth ? (Audio.sink.properties["api.bluez5.codec"] ?? "Audio").toUpperCase() : "None", name: "Audio codec" }
            ]
            // Top, left, right, bottom
            readonly property var places: [Qt.point(0, -150), Qt.point(-196, 0), Qt.point(196, 0), Qt.point(0, 150)]

            // Wavy links between the hub and its satellites, alive while it is connected
            Shape {
                id: wires
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                property int frame: 0

                Timer {
                    interval: 110
                    running: root.linked && hub.visible
                    repeat: true
                    onTriggered: wires.frame++
                }

                // A Repeater cannot make paths, so there are four of them
                component Wire: ShapePath {
                    id: wire
                    property int index
                    readonly property point to: hub.places[index]
                    strokeWidth: 1.5
                    strokeColor: root.linked ? Theme.water : Theme.faint
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathSvg {
                        path: {
                            wires.frame;
                            const c = hub.center, d = wire.to, length = Math.hypot(d.x, d.y);
                            const from = 78 / length, until = 1 - (Math.abs(d.x) > 0 ? 96 : 30) / length;
                            const nx = -d.y / length, ny = d.x / length;
                            let path = "";
                            for (let i = 0; i <= 8; i++) {
                                const t = from + (until - from) * i / 8;
                                const jitter = root.linked && i > 0 && i < 8 ? (Math.random() - 0.5) * 9 : 0;
                                path += `${i ? "L" : "M"} ${c.x + d.x * t + nx * jitter} ${c.y + d.y * t + ny * jitter} `;
                            }
                            return path;
                        }
                    }
                }

                Wire { index: 0 }
                Wire { index: 1 }
                Wire { index: 2 }
                Wire { index: 3 }
            }

            Repeater {
                model: 4

                Rectangle {
                    id: satellite
                    required property int index
                    readonly property var info: hub.satellites[index]
                    readonly property point at: hub.places[index]

                    x: hub.center.x + at.x - width / 2
                    y: hub.center.y + at.y - height / 2
                    width: 176
                    height: 52
                    radius: 14
                    color: satelliteMouse.containsMouse ? Theme.raiseMore : Qt.tint(Theme.ink, Theme.raise)
                    border.width: 1
                    border.color: Theme.hairline
                    opacity: root.linked || info.action ? 1 : 0.4

                    Glyph {
                        x: 14
                        height: parent.height
                        text: satellite.info.icon
                        font.pixelSize: 18
                        color: satellite.info.action ? Theme.water : Theme.dim
                    }
                    Column {
                        x: 44
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 54
                        Numeral { width: parent.width; text: satellite.info.value; elide: Text.ElideRight }
                        Label { width: parent.width; text: satellite.info.name; color: Theme.dim; font.pixelSize: 11; font.weight: Font.Normal; elide: Text.ElideRight }
                    }
                    MouseArea {
                        id: satelliteMouse
                        anchors.fill: parent
                        enabled: satellite.info.action === true && root.on
                        hoverEnabled: true
                        onClicked: root.listing = true
                    }
                }
            }

            // Click to go through several Bluetooth devices, hold to disconnect
            Item {
                x: hub.center.x - width / 2
                y: hub.center.y - height / 2
                width: 156
                height: 156

                Rectangle {
                    anchors.centerIn: parent
                    width: 186
                    height: 186
                    radius: 93
                    color: root.linked ? Theme.water : Theme.tint
                    opacity: 0.12
                }
                Rectangle {
                    id: core
                    anchors.fill: parent
                    radius: width / 2
                    clip: true
                    color: root.linked ? Theme.water : Theme.raise

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: parent.height * hold.charge
                        color: Theme.coral
                    }
                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 28
                        spacing: 2

                        Glyph {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.wifi ? Connectivity.wifiIcon : Connectivity.bluetoothIcon
                            font.pixelSize: 34
                            color: root.linked ? Theme.ink : Theme.dim
                        }
                        Numeral {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: !root.on ? "Off" : root.wifi ? (Connectivity.network?.name ?? "Not connected") : (root.device?.name ?? "No device")
                            color: root.linked ? Theme.ink : Theme.text
                            font.pixelSize: 15
                            elide: Text.ElideRight
                        }
                        Label {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: hold.containsMouse && root.linked ? "Hold to disconnect"
                                : root.linked ? (Connectivity.connected.length > 1 && !root.wifi ? `${root.deviceIndex % Connectivity.connected.length + 1} of ${Connectivity.connected.length}` : "Connected")
                                : root.on ? "Scan to connect" : "Turned off"
                            color: root.linked ? Qt.alpha(Theme.ink, 0.7) : Theme.dim
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }
                }
                HoldArea {
                    id: hold
                    anchors.fill: parent
                    enabled: root.linked
                    hold: true
                    onClicked: root.deviceIndex++
                    onTriggered: root.wifi ? Connectivity.network.disconnect() : root.device.disconnect()
                }
            }
        }

        // What is in reach
        ColumnLayout {
            anchors.fill: parent
            visible: opacity > 0
            opacity: root.listing ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                ActionButton { framed: false; implicitWidth: 30; implicitHeight: 28; icon: "󰁍"; onTriggered: root.listing = false }
                Numeral { Layout.fillWidth: true; text: root.wifi ? "Networks" : "Devices"; font.pixelSize: 15 }
                Label { text: "Scanning"; color: Theme.dim; font.pixelSize: 12 }
                Rectangle {
                    implicitWidth: 8
                    implicitHeight: 8
                    radius: 4
                    color: Theme.water
                    SequentialAnimation on opacity {
                        running: root.listing
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.2; duration: 700 }
                        NumberAnimation { to: 1; duration: 700 }
                    }
                }
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: root.listing ? (root.wifi ? Connectivity.networks : Connectivity.devices) : []

                delegate: Rectangle {
                    id: entry

                    required property var modelData
                    readonly property bool connected: modelData.connected
                    readonly property bool busy: root.wifi ? modelData.stateChanging : modelData.pairing || modelData.state === BluetoothDeviceState.Connecting
                    readonly property bool secured: root.wifi && modelData.security !== WifiSecurityType.Open && !modelData.known
                    property bool asking: false
                    property string failure: ""

                    width: list.width
                    height: asking ? 92 : 52
                    radius: 12
                    color: entryMouse.containsMouse || asking ? Theme.raise : Theme.whisper
                    Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutQuint } }

                    Connections {
                        target: root.wifi ? entry.modelData : null
                        ignoreUnknownSignals: true
                        function onConnectionFailed(reason: var): void {
                            entry.failure = reason === ConnectionFailReason.NoSecrets ? "Wrong password" : ConnectionFailReason.toString(reason);
                            if (reason === ConnectionFailReason.NoSecrets) entry.asking = true;
                        }
                    }

                    function act(): void {
                        failure = "";
                        if (connected)
                            return modelData.disconnect();
                        if (root.wifi && secured && !asking) {
                            asking = true;
                            password.forceActiveFocus();
                        } else if (!root.wifi && !modelData.paired) {
                            modelData.pair();
                        } else {
                            modelData.connect();
                        }
                    }

                    MouseArea {
                        id: entryMouse
                        width: parent.width
                        height: 52
                        hoverEnabled: true
                        onClicked: entry.act()
                    }
                    Glyph {
                        x: 14
                        height: 52
                        text: root.wifi ? ["󰤟", "󰤢", "󰤥", "󰤨"][Math.min(3, Math.floor(entry.modelData.signalStrength * 4))]
                            : entry.modelData.icon.includes("audio") || entry.modelData.icon.includes("headset") ? "󰋋"
                            : entry.modelData.icon.includes("phone") ? "󰏲" : entry.modelData.icon.includes("input") ? "󰌌" : "󰂯"
                        font.pixelSize: 18
                        color: entry.connected ? Theme.water : Theme.text
                    }
                    Column {
                        x: 46
                        y: 9
                        width: parent.width - 170
                        Label { width: parent.width; text: entry.modelData.name || entry.modelData.address; elide: Text.ElideRight }
                        Label {
                            width: parent.width
                            text: entry.failure || (entry.busy ? "Connecting" : entry.connected ? "Connected"
                                : root.wifi ? (entry.modelData.known ? "Saved" : entry.secured ? "Secured" : "Open")
                                : entry.modelData.paired ? "Paired" : "New")
                            color: entry.failure ? Theme.coral : Theme.dim
                            font.pixelSize: 11
                            font.weight: Font.Normal
                        }
                    }
                    Label {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        height: 52
                        text: entry.busy ? "…" : entry.connected ? "Disconnect" : "Connect"
                        color: entryMouse.containsMouse ? Theme.text : Theme.dim
                    }
                    RowLayout {
                        visible: entry.asking
                        x: 46
                        y: 54
                        width: parent.width - 60
                        Field {
                            id: password
                            Layout.fillWidth: true
                            placeholder: "Password"
                            echoMode: TextInput.Password
                            onAccepted: { entry.modelData.connectWithPsk(text); entry.asking = false; text = ""; }
                            onCancelled: { entry.asking = false; text = ""; }
                        }
                    }
                    // Forget a saved network or paired device
                    ActionButton {
                        visible: entryMouse.containsMouse && (root.wifi ? entry.modelData.known : entry.modelData.paired) && !entry.connected
                        anchors.right: parent.right
                        anchors.rightMargin: 96
                        y: 10
                        implicitWidth: 32
                        implicitHeight: 32
                        framed: false
                        icon: "󰆴"
                        name: "Forget"
                        onTriggered: entry.modelData.forget()
                    }
                }

                Label {
                    anchors.centerIn: parent
                    visible: list.count === 0
                    text: root.on ? "Looking around" : "Turned off"
                    color: Theme.dim
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true

        Item { Layout.preferredWidth: 46 }
        Item { Layout.fillWidth: true }
        Segments {
            implicitWidth: 300
            implicitHeight: 40
            radius: 12
            options: [{ value: "wifi", name: "Wi-Fi", icon: "󰤨" }, { value: "bluetooth", name: "Bluetooth", icon: "󰂯" }]
            value: root.kind
            onPicked: value => root.kind = value
        }
        Item { Layout.fillWidth: true }
        ActionButton {
            implicitWidth: 46
            implicitHeight: 40
            icon: "󰐥"
            tint: root.on ? Theme.water : Theme.dim
            name: root.on ? "Turn off" : "Turn on"
            onTriggered: root.wifi ? Connectivity.toggleWifi() : Connectivity.toggleBluetooth()
        }
    }
}
