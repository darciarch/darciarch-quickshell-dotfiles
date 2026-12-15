pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool present: device.isLaptopBattery
    readonly property int percent: Math.round(device.percentage * 100)
    readonly property bool plugged: !UPower.onBattery
    readonly property bool charging: device.state === UPowerDeviceState.Charging
    readonly property bool full: device.state === UPowerDeviceState.FullyCharged
    readonly property bool critical: device.ready && UPower.onBattery && percent <= 15
    readonly property bool low: device.ready && UPower.onBattery && percent <= 20

    readonly property string status: full ? "Full"
        : charging ? (device.timeToFull > 0 ? `Full in ${Format.duration(device.timeToFull)}` : "Charging")
        : plugged ? "Plugged in, not charging"
        : device.timeToEmpty > 0 ? `${Format.duration(device.timeToEmpty)} left` : "On battery"
    readonly property real secondsLeft: charging ? device.timeToFull : plugged ? 0 : device.timeToEmpty
    readonly property string draw: Math.abs(device.changeRate) >= 0.05 ? `${Math.abs(device.changeRate).toFixed(1)} W` : ""

    onCriticalChanged: if (critical)
        Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Battery", "-i", "battery-caution",
            "Battery critical", "You need to charge"])
}
