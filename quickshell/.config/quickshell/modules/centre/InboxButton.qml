import QtQuick
import QtQuick.Controls.Basic as Basic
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
        radius: height / 2
        color: control.selected ? BarRoles.accent : control.hovered || control.down ? BarRoles.capsuleHover : BarRoles.capsule
        border.width: control.visualFocus ? 2 : 0
        border.color: BarRoles.notifSurfaceFg
    }
    contentItem: Row {
        spacing: 5
        Text {
            visible: control.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: control.glyph
            font.family: Design.symbolFontFamily
            font.pixelSize: 17
            color: control.selected ? BarRoles.fillNotificationFg : BarRoles.capsuleFg
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: control.label
            textFormat: Text.PlainText
            font.pixelSize: 14
            color: control.selected ? BarRoles.fillNotificationFg : BarRoles.capsuleFg
        }
    }
}
