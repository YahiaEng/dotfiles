import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../"

AtlasButton {
    scheme: journalAction.scheme
    id: journalAction
    required property string glyph
    implicitHeight: 37
    contentItem: Row {
        spacing: 5
        ShellText {
            anchors.verticalCenter: parent.verticalCenter
            symbol: journalAction.glyph
            font.pixelSize: 19
            color: journalAction.scheme.secondary
        }
        ShellText {
            anchors.verticalCenter: parent.verticalCenter
            text: journalAction.text
            font.pixelSize: Design.fontLabel
            color: journalAction.scheme.onSurface
        }
    }
}
