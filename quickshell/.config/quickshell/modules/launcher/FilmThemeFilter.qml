import QtQuick
import QtQuick.Controls.Basic as Basic
import ".."

Basic.ComboBox {
    id: themes
    property bool compact: false
    palette: AtlasPalette {}
    textRole: "name"
    valueRole: "value"
    focusPolicy: Qt.NoFocus
    popup.height: Math.min(304, themes.count * 38, Math.max(38, themes.Window.height - 20))
    background: Rectangle {
        radius: 6
        color: themes.hovered ? Colours.surfaceContainerHighest : Colours.surfaceContainerHigh
        border.color: themes.currentValue ? Colours.primary : Qt.alpha(Colours.onSurface, .12)
    }
    contentItem: Text {
        leftPadding: 8
        text: themes.displayText
        font.family: "Inter"
        font.pixelSize: themes.compact ? 14 : 15
        font.weight: Font.DemiBold
        color: themes.currentValue ? Colours.primary : Colours.onSurface
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    popup.background: Rectangle {
        radius: 7
        color: Colours.surfaceContainer
        border.color: Colours.outlineVariant
    }
    delegate: Basic.ItemDelegate {
        required property int index
        required property var modelData
        width: themes.width
        height: 38
        highlighted: themes.highlightedIndex === index
        background: Rectangle {
            radius: 5
            color: parent.highlighted ? Colours.primary : Colours.surfaceContainer
        }
        contentItem: Text {
            elide: Text.ElideRight
            text: parent.modelData.name
            font.family: "Inter"
            font.pixelSize: 14
            verticalAlignment: Text.AlignVCenter
            color: parent.highlighted ? Colours.onPrimary : Colours.onSurface
        }
    }
}
