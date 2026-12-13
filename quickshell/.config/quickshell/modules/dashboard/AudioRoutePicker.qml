import QtQuick
import QtQuick.Controls
import "../"

ComboBox {
    id: picker
    required property string fieldLabel
    font.family: AppearanceStyle.bodyFamily
    palette: AtlasPalette {}
    height: 35; leftPadding: 10; rightPadding: 24
    Accessible.name: fieldLabel
    background: ShellTile {
        radius: 7
        color: Colours.surfaceContainerHigh
        accent: picker.visualFocus ? Colours.primary : Colours.outline
        Rectangle {
            anchors.fill: parent
            visible: !AppearanceStyle.pixel
            radius: parent.radius
            color: "transparent"
            border.color: picker.visualFocus ? Colours.primary : Qt.alpha(Colours.onSurface, 0.16)
        }
    }
    contentItem: ShellText {
        verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
        color: Colours.onSurface; font.pixelSize: 13; text: picker.displayText
    }
    indicator: ShellText {
        x: picker.width - 23; anchors.verticalCenter: parent.verticalCenter
        text: "expand_more"; font.family: Design.symbolFontFamily; color: Colours.onSurfaceVariant
    }
    delegate: ItemDelegate {
        required property var modelData
        width: ListView.view.width
        contentItem: ShellText { text: parent.modelData[picker.textRole]; color: Colours.onSurface; elide: Text.ElideRight }
        background: Rectangle { color: parent.hovered ? Colours.surfaceContainerHighest : Colours.surface }
    }
}
