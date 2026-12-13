import QtQuick
import QtQuick.Controls.Basic as Basic
import "../"
import "../bar"
import "../dashboard"

Basic.Button {
    id: control
    property bool selected: false
    property string glyph: ""
    property string label: ""
    text: label
    Accessible.name: label
    hoverEnabled: true
    horizontalPadding: 12
    implicitWidth: contentItem.implicitWidth + horizontalPadding * 2
    implicitHeight: 34
    background: Rectangle {
        radius: AppearanceStyle.controlRadius(height / 2)
        color: AppearanceStyle.pixel ? "transparent"
            : control.selected ? BarRoles.accent : control.hovered || control.down ? BarRoles.capsuleHover : BarRoles.capsule
        border.width: control.visualFocus && !AppearanceStyle.pixel ? 2 : 0
        border.color: BarRoles.notifSurfaceFg

        HomeBevel {
            anchors.fill: parent
            visible: AppearanceStyle.homeComputer
            face: control.selected || control.down ? Colours.secondaryContainer : Colours.surfaceContainerHighest
            inset: control.down || control.selected
            focused: control.visualFocus
        }
        ShellTile {
            anchors.fill: parent
            visible: AppearanceStyle.pixel
            color: control.selected ? AppearanceStyle.questFace(AppearanceStyle.questWell, Colours.primary, 0.24)
                : control.hovered || control.down ? AppearanceStyle.questHeader : AppearanceStyle.questWell
            accent: control.visualFocus || control.selected ? Colours.primary : AppearanceStyle.questSeam
        }
    }
    contentItem: Row {
        spacing: 5
        HomeIcon {
            visible: AppearanceStyle.homeComputer && control.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            glyph: control.glyph
            width: 19
            height: 19
        }
        ShellText {
            visible: !AppearanceStyle.homeComputer && control.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            symbol: control.glyph
            font.pixelSize: 17
            color: AppearanceStyle.pixel ? (control.selected ? Colours.primary : Colours.secondary)
                : control.selected ? BarRoles.fillNotificationFg : BarRoles.capsuleFg
        }
        ShellText {
            anchors.verticalCenter: parent.verticalCenter
            text: control.label
            textFormat: Text.PlainText
            font.pixelSize: 14
            color: AppearanceStyle.pixel || AppearanceStyle.homeComputer ? Colours.onSurface
                : control.selected ? BarRoles.fillNotificationFg : BarRoles.capsuleFg
        }
    }
}
