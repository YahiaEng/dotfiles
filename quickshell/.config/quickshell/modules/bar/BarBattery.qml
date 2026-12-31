pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    readonly property var device: UPower.displayDevice
    readonly property bool present: device?.isPresent === true
    readonly property int percent: Number.isFinite(device?.percentage)
        ? Math.round(Math.max(0, Math.min(1, device.percentage)) * 100) : -1
    readonly property bool charging: present && device.state === UPowerDeviceState.Charging
    readonly property bool plugged: present && !UPower.onBattery
    readonly property string status: charging ? "Charging" : plugged
        ? (percent === 100 ? "Fully charged" : "Plugged in")
        : percent < 0 ? "On battery" : percent <= 15 ? "Critical" : percent <= 30 ? "Low battery" : "On battery"
    readonly property string label: percent < 0 ? "—" : percent + "%"
}
