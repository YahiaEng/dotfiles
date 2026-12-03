import QtQuick
import QtQuick.Controls.Basic as Basic

Basic.Button {
    id: control
    required property color accent
    property bool primary: false
    hoverEnabled: true
    implicitHeight: primary ? 46 : 36
    leftPadding: primary ? 18 : 12
    rightPadding: leftPadding
    font.family: "Noto Sans"
    font.pixelSize: primary ? 16 : 14
    font.weight: primary ? Font.DemiBold : Font.Medium
    opacity: enabled ? 1 : 0.65
    background: Rectangle {
        radius: primary ? 8 : 18
        color: primary ? (control.down ? Qt.darker(accent, 1.14) : control.hovered ? Qt.lighter(accent, 1.1) : accent)
                       : control.down || control.hovered ? "#394447" : "#232c30"
        border.color: control.visualFocus ? "white" : primary ? "transparent" : "#465154"
        border.width: control.visualFocus ? 2 : 1
    }
    contentItem: Text {
        text: control.text
        font: control.font
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        color: primary ? (accent.hslLightness > 0.55 ? "#121a1d" : "white") : "#e1e6e3"
    }
}
