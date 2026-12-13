import QtQuick

PixelFrame {
    id: frame
    property color accent: Colours.primary
    surface: AppearanceStyle.questCase
    light: AppearanceStyle.questFace(accent, surface, 0.46)
    shade: AppearanceStyle.questWell
    deepRim: true
    stepSize: 3

    Repeater {
        model: 4
        delegate: Rectangle {
            required property int index
            x: index % 2 === 0 ? 11 : frame.width - width - 11
            y: index < 2 ? 6 : frame.height - height - 6
            width: 3
            height: 2
            color: AppearanceStyle.questFace(Colours.secondary, frame.surface, 0.35)
        }
    }
}
