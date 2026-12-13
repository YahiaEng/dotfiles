import QtQuick
import "../../"
import "../../dashboard"

Item {
    id: root

    property alias text: label.text
    property alias wrapMode: label.wrapMode
    property string helpText: ""

    implicitWidth: label.implicitWidth + helpSpace
    implicitHeight: Math.max(label.implicitHeight, help.height)
    readonly property int helpSpace: help.active ? help.width + Design.spacingXs : 0

    ShellText {
        id: label
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, parent.width - root.helpSpace)
        font.pixelSize: Design.settingsFontRow
        color: Colours.onSurface
        elide: wrapMode === Text.NoWrap ? Text.ElideRight : Text.ElideNone
    }

    Loader {
        id: help
        active: root.helpText.length > 0
        anchors.verticalCenter: parent.verticalCenter
        x: Math.min(label.implicitWidth, label.width) + Design.spacingXs
        sourceComponent: AtlasButton {
            id: button

            implicitWidth: 22
            implicitHeight: 22
            padding: 0
            hoverEnabled: true
            activationSound: ""
            text: "?"
            Accessible.name: qsTr("Help for %1").arg(root.text)
            Accessible.description: root.helpText
            Keys.onReturnPressed: click()

            ThemedToolTip {
                text: root.helpText
                visible: button.visible && (button.hovered || button.visualFocus || button.down)
            }
        }
    }
}
