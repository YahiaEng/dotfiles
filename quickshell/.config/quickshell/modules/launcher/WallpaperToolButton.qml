import QtQuick
import ".."
import "../dashboard"

Rectangle {
    id: button

    required property string glyph
    required property string label
    property bool selected: false
    signal invoked()

    height: 30
    radius: 7
    color: selected ? Colours.primaryContainer : hover.hovered ? Colours.surfaceContainerHighest : Colours.surfaceContainerHigh

    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: invoked()

    ShellText {
        anchors.centerIn: parent
        font.family: Design.symbolFontFamily
        font.pixelSize: 18
        color: Colours.onSurface
        text: button.glyph
    }

    HoverHandler { id: hover }
    ThemedToolTip { visible: hover.hovered; text: button.label }
    TapHandler { onTapped: button.invoked() }
}
