import QtQuick

Rectangle {
    id: frame
    property var scheme: Colours
    property bool inset: false
    property bool focused: false
    property color face: frame.scheme.surface
    readonly property color light: Qt.tint(face, Qt.alpha(Colours.highlightWhite, 0.35))
    readonly property color shadow: frame.scheme.outline
    color: face

    Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 2; color: frame.inset ? frame.shadow : frame.light }
    Rectangle { anchors { left: parent.left; top: parent.top; bottom: parent.bottom } width: 2; color: frame.inset ? frame.shadow : frame.light }
    Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 2; color: frame.inset ? frame.light : frame.shadow }
    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 2; color: frame.inset ? frame.light : frame.shadow }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        color: "transparent"
        border.width: 2
        border.color: frame.scheme.primary
        visible: frame.focused
    }
}
