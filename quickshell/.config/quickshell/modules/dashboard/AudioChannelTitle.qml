import QtQuick
import "../"

Item {
    required property string title
    required property real level
    width: parent.width; height: 32
    ShellText { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; text: parent.title; font.pixelSize: 17; font.weight: Font.DemiBold; color: Colours.onSurface }
    ShellText { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: Math.round(parent.level * 100) + "%"; font.pixelSize: 18; color: Colours.primary }
}
