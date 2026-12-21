import QtQuick
import QtQuick.Controls
import "../"

MenuItem {
    id: item
    implicitHeight: 27
    horizontalPadding: 11
    contentItem: Text {
        text: (item.checked ? "✓  " : "") + item.text
        color: item.highlighted ? Colours.onPrimary : Colours.onSurface
        font.family: AppearanceStyle.bodyFamily
        font.pixelSize: 13
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        color: item.highlighted ? Colours.primary : "transparent"
        radius: 7
    }
}
