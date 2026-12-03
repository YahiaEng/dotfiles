import QtQuick
import QtQuick.Controls

ToolButton {
    id: button
    property string activationSound: "click"
    onClicked: if (activationSound) InterfaceSounds.play(activationSound)
    palette: AtlasPalette {}
    horizontalPadding: 8
    verticalPadding: 4
    contentItem: Text {
        text: button.text
        font: button.font
        color: button.checked ? Colours.onPrimaryContainer : Colours.onSurface
        opacity: button.enabled ? 1 : 0.65
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    background: Rectangle {
        radius: 7
        color: button.checked || button.down ? Colours.primaryContainer : button.hovered ? Colours.surfaceContainerHighest : Colours.surfaceContainerHigh
        border.width: button.visualFocus ? 2 : 0
        border.color: Colours.primary
    }
}
