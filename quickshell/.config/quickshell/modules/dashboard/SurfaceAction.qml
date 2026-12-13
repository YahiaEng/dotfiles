import QtQuick
import QtQuick.Controls
import "../"

ToolButton {
    id: control
    property string activationSound: "click"
    onClicked: if (activationSound) InterfaceSounds.play(activationSound)
    property string glyph: ""
    property string hint: text
    property bool emphasized: checked
    Accessible.name: hint
    implicitWidth: Math.max(34, content.implicitWidth + (text ? 24 : 10))
    implicitHeight: 34
    padding: 0
    opacity: enabled ? 1 : 0.56
    readonly property color ink: emphasized ? Colours.onPrimary : Colours.onSurface
    background: ShellTile {
        radius: height / 2
        color: control.emphasized ? Colours.primary : control.hovered || control.down
            ? Colours.surfaceContainerHighest : Qt.alpha(Colours.onSurface, 0.08)
        accent: control.emphasized ? Colours.onPrimary : control.visualFocus ? Colours.primary : Colours.outline
        Rectangle {
            anchors.fill: parent
            visible: control.visualFocus && !AppearanceStyle.pixel
            radius: AppearanceStyle.controlRadius(height / 2)
            color: "transparent"
            border.width: 2
            border.color: Colours.primary
        }
    }
    contentItem: Item {
        Row {
            id: content
            anchors.centerIn: parent
            spacing: 5
            ShellText {
                visible: !!text
                anchors.verticalCenter: parent.verticalCenter
                symbol: control.glyph
                font.pixelSize: 18
                color: control.ink
            }
            ShellText {
                visible: !!text
                anchors.verticalCenter: parent.verticalCenter
                text: control.text
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: control.ink
            }
        }
    }
    ThemedToolTip { visible: control.hovered && !control.text; text: control.hint }
}
