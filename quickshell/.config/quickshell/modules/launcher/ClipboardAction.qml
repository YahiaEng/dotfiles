import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../dashboard"

Rectangle {
    id: action
    required property string label
    signal triggered()
    height: 30
    implicitWidth: caption.implicitWidth + 16
    radius: 6
    color: Colours.surfaceVariant
    ShellText {
        id: caption
        anchors.centerIn: parent
        text: action.label
        font.pixelSize: 12
        color: Colours.onSurface
    }
    MouseArea { anchors.fill: parent; onClicked: action.triggered() }
}
