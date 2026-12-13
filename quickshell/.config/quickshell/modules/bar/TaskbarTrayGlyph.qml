import QtQuick
import "../"
import "../dashboard"

Item {
    required property var entry
    required property bool bluetoothEnabled
    readonly property bool bluetooth: entry.id === "blueman"
    ShellText {
        anchors.centerIn: parent
        visible: parent.bluetooth
        symbol: parent.bluetoothEnabled ? "bluetooth" : "bluetooth_disabled"
        font.pixelSize: 20
        color: Colours.onSurface
    }
    Image {
        anchors.fill: parent
        visible: !parent.bluetooth
        source: visible ? parent.entry.icon : ""
        fillMode: Image.PreserveAspectFit
    }
}
