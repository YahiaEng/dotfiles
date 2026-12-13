import QtQuick
import QtQuick.Layouts
import "dashboard"

Rectangle {
    id: strip
    required property string title
    property string glyph: "folder"
    property bool closable: false
    signal closeRequested()
    implicitHeight: 30
    color: Colours.primary

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 9
        anchors.rightMargin: 9
        spacing: 7
        HomeIcon { glyph: strip.glyph; Layout.preferredWidth: 18; Layout.preferredHeight: 18 }
        ShellText {
            Layout.fillWidth: true
            text: strip.title
            elide: Text.ElideRight
            fontRole: "heading"
            font.pixelSize: 17
            color: Colours.onPrimary
        }
        AtlasButton {
            visible: strip.closable
            Layout.preferredWidth: 25
            Layout.preferredHeight: 23
            text: "×"
            Accessible.name: "Close " + strip.title
            onClicked: strip.closeRequested()
        }
    }
}
