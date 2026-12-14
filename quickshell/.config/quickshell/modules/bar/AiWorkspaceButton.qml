import QtQuick
import "../"
import "../dashboard"

AtlasButton {
    id: button
    required property var output
    property bool bottomBar: false
    property bool showTooltip: true
    text: Compositor.aiWorkspaceGlyph
    font.family: Design.symbolFontFamily
    font.pixelSize: 19
    horizontalPadding: 5
    verticalPadding: 2
    Accessible.name: Compositor.aiWorkspaceLabel
    checked: HomeComputer.active(output) === Compositor.aiWorkspaceNumber
    hoverEnabled: true
    onClicked: HomeComputer.activate(Compositor.aiWorkspaceNumber, output)

    BarTooltipHost {
        anchorItem: button
        bottomBar: button.bottomBar
        active: button.showTooltip && button.hovered
        text: Compositor.aiWorkspaceLabel
        tipId: "ai-workspace"
    }

    Rectangle {
        anchors { bottom: parent.bottom; bottomMargin: 3; horizontalCenter: parent.horizontalCenter }
        visible: button.checked && !AppearanceStyle.paper && !AppearanceStyle.pixel
        width: 9
        height: 2
        radius: 1
        color: Colours.primary
    }
}
