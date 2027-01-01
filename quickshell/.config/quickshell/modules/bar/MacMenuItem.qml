import QtQuick
import QtQuick.Controls
import "../"

MenuItem {
    id: item
    implicitHeight: 30
    horizontalPadding: 11
    contentItem: Text {
        text: (item.checked ? "✓  " : "") + item.text
        color: item.highlighted ? BarRoles.onAccent : BarRoles.ink
        font.family: AppearanceStyle.bodyFamily
        font.pixelSize: 14
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        color: item.highlighted ? BarRoles.accent : "transparent"
        radius: 7
    }
}
