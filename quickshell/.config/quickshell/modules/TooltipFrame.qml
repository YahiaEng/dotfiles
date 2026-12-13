import QtQuick

Rectangle {
    id: frame

    readonly property color face: AppearanceStyle.pixel ? AppearanceStyle.questWell
        : AppearanceStyle.paper ? Colours.surface
        : AppearanceStyle.homeComputer ? "#ffffe1"
        : AppearanceStyle.mac ? Colours.surfaceContainerHighest
        : Colours.surfaceContainerHigh
    readonly property color foreground: AppearanceStyle.homeComputer ? "#000000" : Colours.onSurface
    readonly property bool usesDesktopFrame: AppearanceStyle.pixel || AppearanceStyle.paper

    color: usesDesktopFrame ? "transparent" : face
    radius: usesDesktopFrame || AppearanceStyle.homeComputer ? 0
        : AppearanceStyle.mac ? height / 2 : AppearanceStyle.windows ? 4 : 8
    border.width: usesDesktopFrame ? 0 : 1
    border.color: AppearanceStyle.homeComputer ? foreground : AppearanceStyle.mac ? Colours.outlineVariant
        : AppearanceStyle.windows ? Colours.outline : Colours.primary

    PixelFrame {
        anchors.fill: parent
        visible: AppearanceStyle.pixel
        stepSize: 2
        surface: frame.face
        light: AppearanceStyle.questBronze
        shade: AppearanceStyle.questSeam
    }
    PaperFrame {
        anchors.fill: parent
        visible: AppearanceStyle.paper
        face: frame.face
    }
}
