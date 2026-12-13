import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../"

Rectangle {
    id: root
    required property string title
    required property string glyph
    property string subtitle: ""
    property color accent: Colours.primary
    signal closeRequested()

    implicitHeight: 62
    color: AppearanceStyle.questHeader

    Rectangle {
        width: parent.width
        height: 1
        anchors.bottom: parent.bottom
        color: AppearanceStyle.questSeam
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10

        ShellTile {
            Layout.preferredWidth: 38
            Layout.preferredHeight: 38
            color: AppearanceStyle.questFace(AppearanceStyle.questWell, root.accent, 0.13)
            accent: AppearanceStyle.questSeam

            ShellText {
                anchors.centerIn: parent
                symbol: root.glyph
                font.pixelSize: 20
                color: root.accent
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            ShellText {
                Layout.fillWidth: true
                visible: root.subtitle.length > 0
                text: root.subtitle
                font.pixelSize: Design.fontLabel
                elide: Text.ElideRight
                color: Colours.onSurfaceVariant
            }
            ShellText {
                Layout.fillWidth: true
                text: root.title
                font.pixelSize: 22
                font.bold: true
                elide: Text.ElideRight
                color: Colours.onSurface
            }
        }

        AbstractButton {
            id: closeButton
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            Accessible.name: "Close " + root.title
            onClicked: root.closeRequested()
            background: ShellTile {
                color: closeButton.hovered || closeButton.visualFocus ? Colours.primaryContainer : AppearanceStyle.questCase
                accent: closeButton.hovered || closeButton.visualFocus ? Colours.primary : AppearanceStyle.questSeam
            }
            contentItem: ShellText {
                symbol: "close"
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: 20
                color: Colours.onSurface
            }
        }
    }
}
