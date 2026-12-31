import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../"

AbstractButton {
    id: journalRow
    property var scheme: Colours
    required property string glyph
    required property string title
    required property string detail
    required property color accent
    width: parent.width
    height: 65
    Accessible.name: title
    background: ShellTile {
        scheme: journalRow.scheme
        color: AppearanceStyle.questFace(AppearanceStyle.questWellFor(journalRow.scheme), journalRow.accent,
            journalRow.hovered || journalRow.visualFocus ? 0.20 : 0.09)
        accent: journalRow.visualFocus ? journalRow.scheme.primary : AppearanceStyle.questSeamFor(journalRow.scheme)
        Rectangle {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
            anchors.leftMargin: 5
            anchors.topMargin: 9
            anchors.bottomMargin: 9
            width: 2
            color: journalRow.accent
        }
    }
    contentItem: RowLayout {
        spacing: 8
        ShellTile {
            scheme: journalRow.scheme
            Layout.leftMargin: 14
            Layout.preferredWidth: 34
            Layout.preferredHeight: 34
            color: AppearanceStyle.questWellFor(journalRow.scheme)
            accent: AppearanceStyle.questSeamFor(journalRow.scheme)

            ShellText {
                anchors.centerIn: parent
                symbol: journalRow.glyph
                font.pixelSize: 20
                color: journalRow.accent
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            ShellText {
                Layout.fillWidth: true
                text: journalRow.title
                font.pixelSize: Design.fontBody
                font.bold: true
                elide: Text.ElideRight
                color: journalRow.scheme.onSurface
            }
            ShellText {
                Layout.fillWidth: true
                text: journalRow.detail
                font.pixelSize: Design.fontLabel
                elide: Text.ElideRight
                color: journalRow.scheme.onSurfaceVariant
            }
        }
        ShellText {
            Layout.rightMargin: 8
            symbol: "chevron_right"
            font.pixelSize: 18
            color: journalRow.accent
        }
    }
}
