import QtQuick
import "dashboard"

Item {
    id: heading
    required property string title
    property bool closable: true
    signal closeRequested()
    implicitHeight: 55
    height: implicitHeight

    Rectangle {
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10 }
        height: 1
        color: Qt.alpha(Colours.outline, 0.7)
        Rectangle { width: 27; height: 2; y: -1; color: Colours.primary }
    }
    ShellText {
        anchors { left: parent.left; leftMargin: 10; right: close.visible ? close.left : parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        text: heading.title
        fontRole: "heading"
        font.pixelSize: 34
        color: Colours.onSurface
        elide: Text.ElideRight
    }
    AtlasButton {
        id: close
        visible: heading.closable
        anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter }
        text: "×"
        height: 29
        width: 30
        Accessible.name: "Close " + heading.title
        onClicked: heading.closeRequested()
    }
}
