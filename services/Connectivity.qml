pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking

// Wi-Fi and Bluetooth state. Only scans while the list in the network panel is open:
// scanning takes the radio off-channel and causes throughput dips.
Singleton {
    id: root

    property string scanning: ""   // "wifi", "bluetooth" or nothing
    property string address: ""    // IPv4 address on the Wi-Fi

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var network: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property bool wifiOn: Networking.wifiEnabled
    readonly property int signalPercent: Math.round((network?.signalStrength ?? 0) * 100)
    readonly property string wifiIcon: !wifiOn ? "󰤮"
        : !network ? "󰤭"
        : signalPercent >= 75 ? "󰤨"
        : signalPercent >= 50 ? "󰤥"
        : signalPercent >= 25 ? "󰤢" : "󰤟"
    readonly property string wifiStatus: !wifiOn ? "Off"
        : !network ? "Not connected"
        : `${network.name}, ${signalPercent}%`

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool bluetoothOn: adapter?.enabled ?? false
    readonly property var connected: Bluetooth.devices.values.filter(d => d.connected)
    readonly property string bluetoothIcon: !bluetoothOn ? "󰂲" : connected.length > 0 ? "󰂱" : "󰂯"
    readonly property string bluetoothStatus: !adapter ? "No adapter"
        : !bluetoothOn ? "Off"
        : connected.length === 0 ? "No devices connected"
        : connected.map(d => d.batteryAvailable ? `${d.name}, ${Math.round(d.battery * 100)}%` : d.name).join(" · ")

    readonly property var networks: (wifi?.networks.values ?? []).filter(n => n.name)
        .sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength)
    // Paired first, then the nearest
    readonly property var devices: Bluetooth.devices.values.filter(d => d.name || d.paired)
        .sort((a, b) => b.connected - a.connected || b.paired - a.paired || a.name.localeCompare(b.name))

    readonly property string securityName: {
        const type = network?.security;
        return type === undefined ? "" : type === WifiSecurityType.Open ? "Open" : type === WifiSecurityType.Sae ? "WPA3"
            : [WifiSecurityType.Wpa2Psk, WifiSecurityType.Wpa2Eap].includes(type) ? "WPA2" : "WPA";
    }

    function refreshAddress(): void {
        if (wifi)
            addressQuery.running = true;
    }

    onNetworkChanged: refreshAddress()

    Binding {
        when: root.wifi !== null
        target: root.wifi
        property: "scannerEnabled"
        value: root.scanning === "wifi"
    }
    Binding {
        when: root.adapter !== null
        target: root.adapter
        property: "discovering"
        value: root.scanning === "bluetooth" && root.bluetoothOn
    }

    Process {
        id: addressQuery
        command: ["ip", "-4", "-o", "address", "show", "dev", root.wifi?.name ?? "lo"]
        stdout: StdioCollector { onStreamFinished: root.address = text.match(/inet ([\d.]+)/)?.[1] ?? "" }
    }

    function toggleWifi(): void {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    function toggleBluetooth(): void {
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }
}
