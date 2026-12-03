import QtQuick

// Only the optical boundary is painted here. The compositor supplies the
// transmitted scene for windows and layers, including other moving windows.
ShaderEffect {
    id: lens
    property real cornerRadius: 16
    property real intensity: 1
    property vector2d sizePx: Qt.vector2d(Math.max(1, width), Math.max(1, height))
    readonly property point light: hover.hovered ? hover.point.position : Qt.point(width * 0.22, -height * 0.2)
    property vector2d lightPx: Qt.vector2d(light.x, light.y)
    HoverHandler { id: hover; blocking: false }
    fragmentShader: Qt.resolvedUrl("shaders/glass-rim.frag.qsb")
}
