import QtQuick
import QtQuick.Controls.Basic as Basic
import ".."

Basic.Button {
    id: control
    property bool prominent: false
    property string symbol: ""
    property bool compact: false
    property string shortcutHint: ""

    focusPolicy: Qt.NoFocus
    implicitHeight: compact ? 35 : 42
    implicitWidth: Math.max(implicitHeight, label.implicitWidth + (hint.visible ? hint.width + 9 : 0) + (compact ? 20 : 30))
    hoverEnabled: true
    opacity: enabled ? 1 : 0.55
    background: Rectangle {
        radius: 6
        color: control.prominent ? (control.hovered ? Qt.tint(Colours.primary, Qt.alpha(Colours.onPrimary, 0.10)) : Colours.primary)
            : control.down ? Colours.surfaceVariant : control.hovered ? Colours.surfaceContainerHighest : Colours.surfaceContainerHigh
        border.width: 1
        border.color: Qt.alpha(Colours.onSurface, control.hovered ? 0.4 : 0.12)
    }
    contentItem: Item {
        Row {
            anchors.centerIn: parent
            spacing: 9
            Text {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                text: control.symbol || control.text
                font.family: control.symbol ? "Material Symbols Rounded" : "Inter"
                font.pixelSize: control.symbol ? 21 : control.compact ? 14 : 15
                font.weight: control.symbol ? Font.Normal : Font.DemiBold
                color: control.prominent ? Colours.onPrimary : Colours.onSurface
            }
            Rectangle {
                id: hint
                anchors.verticalCenter: parent.verticalCenter
                visible: !!control.shortcutHint
                width: Math.max(24, keyName.implicitWidth + 12)
                height: 24
                radius: 5
                color: control.prominent ? Qt.tint(Colours.primary, Qt.alpha(Colours.highlightWhite, .55)) : Colours.surfaceContainerLowest
                border.color: Qt.alpha(label.color, .3)
                Text {
                    id: keyName
                    anchors.centerIn: parent
                    text: control.shortcutHint
                    font.family: "IBM Plex Mono"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: control.prominent ? Colours.shadeBlack : Colours.onSurface
                }
            }
        }
    }
}
