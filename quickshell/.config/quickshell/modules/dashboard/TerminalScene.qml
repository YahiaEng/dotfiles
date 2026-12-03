import QtQuick
import "../"

ShaderEffect {
    id: art
    required property string kind
    required property bool moving
    implicitHeight: 150
    readonly property real scene: kind === "rain" ? 0 : kind === "terrain" ? 1 : 2
    readonly property vector2d extent: Qt.vector2d(width,height)
    readonly property color accent: Colours.primary
    readonly property color highlight: Colours.tertiary
    readonly property color paper: Colours.surface
    readonly property int cycleSeconds: 120
    property real phase: 0
    property var glyphs: Image {
        source: "../../assets/widgets/type.png"
        visible: false
    }
    fragmentShader: "../shaders/desktop-art.frag.qsb"
    UniformAnimator {
        target: art
        uniform: "phase"
        from: 0; to: art.cycleSeconds; duration: art.cycleSeconds * 1000
        loops: Animation.Infinite
        running: art.visible && art.moving
    }
}
