import QtQuick

Item {
    id: coil
    property real travel: 0
    property real winding: 0
    readonly property color paper: Colours.surface
    readonly property color core: Qt.tint(Qt.darker(paper, AppearanceStyle.ink ? 1.42 : 1.72),
        Qt.alpha(Colours.primary, 0.20))
    readonly property bool raster: GraphicsInfo.api === GraphicsInfo.Software
    visible: height > 0.5
    opacity: Math.min(1, height / 4)

    Image {
        id: stock
        source: coil.visible && !coil.raster ? Qt.resolvedUrl("../assets/paper/parchment.webp") : ""
        visible: false
    }

    ShaderEffect {
        visible: !coil.raster
        y: -coil.height * 0.54
        width: coil.width
        height: coil.height * 1.72
        property vector2d sizePx: Qt.vector2d(width, height)
        property real diameter: coil.height
        property real travel: coil.travel
        property real winding: coil.winding
        property color paperColor: coil.paper
        property color coreColor: coil.core
        property var stockTexture: stock
        fragmentShader: Qt.resolvedUrl("shaders/paper-coil.frag.qsb")
    }

    Rectangle {
        anchors.fill: parent
        visible: coil.raster
        radius: height / 2
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.darker(coil.paper, 1.32) }
            GradientStop { position: 0.36; color: Qt.lighter(coil.paper, 1.08) }
            GradientStop { position: 0.67; color: coil.paper }
            GradientStop { position: 1; color: coil.core }
        }
    }
}
