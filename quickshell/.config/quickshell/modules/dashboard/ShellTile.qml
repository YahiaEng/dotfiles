import QtQuick
import "../"

Item {
    id: tile
    property var scheme: Colours
    property color color: tile.scheme.surfaceVariant
    property real radius: 8
    property color accent: tile.scheme.outline

    Rectangle {
        anchors.fill: parent
        visible: !AppearanceStyle.pixel
        color: AppearanceStyle.desktop === "macos" ? Qt.alpha(tile.color, tile.color.a * 0.82) : tile.color
        radius: AppearanceStyle.controlRadius(tile.radius)
        border.width: tile.color.a > 0 && (AppearanceStyle.desktop === "windows" || AppearanceStyle.desktop === "macos") ? 1 : 0
        border.color: AppearanceStyle.desktop === "windows" ? tile.scheme.outlineVariant : Qt.alpha(tile.scheme.onSurface, 0.12)
    }

    PixelFrame {
        anchors.fill: parent
        visible: AppearanceStyle.pixel && tile.color.a > 0
        surface: tile.color
        light: tile.accent
        shade: Qt.tint(tile.color, Qt.alpha(Colours.shadeBlack, 0.28))
        deepRim: tile.width >= 70 && tile.height >= 36
        stepSize: 2
    }
}
