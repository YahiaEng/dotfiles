import QtQuick
import QtQuick.Controls.Basic as Basic
import ".."

Basic.Button {
    id: control
    property bool prominent: false
    property string symbol: ""
    property bool compact: false

    focusPolicy: Qt.NoFocus
    implicitHeight: compact ? 35 : 42
    implicitWidth: Math.max(implicitHeight, label.implicitWidth + (compact ? 20 : 30))
    hoverEnabled: true
    opacity: enabled ? 1 : 0.55
    background: Rectangle {
        radius: 6
        color: control.prominent ? (control.hovered ? Qt.tint(Colours.primary, Qt.alpha(Colours.onPrimary, 0.10)) : Colours.primary)
            : control.down ? Colours.surfaceVariant : control.hovered ? Colours.surfaceContainerHighest : Colours.surfaceContainerHigh
        border.width: 1
        border.color: Qt.alpha(Colours.onSurface, control.hovered ? 0.4 : 0.12)
    }
    contentItem: Text {
        id: label
        text: control.symbol || control.text
        font.family: control.symbol ? "Material Symbols Rounded" : "Inter"
        font.pixelSize: control.symbol ? 21 : control.compact ? 14 : 15
        font.weight: control.symbol ? Font.Normal : Font.DemiBold
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: control.prominent ? Colours.onPrimary : Colours.onSurface
    }
}
