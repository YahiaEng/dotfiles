import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../"
import "../dashboard"

Item {
    id: dial
    clip: true
    required property int collection
    signal chosen(int index)

    readonly property var degrees: [-45, -90, -135, 45, 90, 135]
    readonly property real diameter: Math.floor(Math.min(width - 210, height, 950))
    readonly property color gold: SettingsInk.metal
    readonly property int nodeSize: width < 970 ? 42 : 54
    readonly property bool compact: width < 970 || width - diameter < 320
    // Both horizontal stations need clearance for the wider of their two captions.
    FontMetrics {
        id: stationFont
        font.family: AppearanceStyle.bodyFamily
        font.pixelSize: dial.compact ? 14 : 16
        font.weight: Font.DemiBold
    }
    readonly property real horizontalInset: Math.max(nodeSize / 2 + 18, 16 + Math.max(
        stationFont.advanceWidth(compact ? PageRegistry.shortNames[1] : PageRegistry.collections[1].title),
        stationFont.advanceWidth(compact ? PageRegistry.shortNames[4] : PageRegistry.collections[4].title)) / 2)
    property real selectedAngle: degrees[collection]
    Behavior on selectedAngle {
        enabled: Motion.motionEnabled
        RotationAnimation {
            direction: RotationAnimation.Shortest
            duration: Motion.spatialInDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.spatialInEasing
        }
    }

    Image {
        anchors.fill: parent
        source: "../../assets/settings/sky.svg"
        sourceSize: Qt.size(1800, 1110)
        opacity: 0.55
        mipmap: true
        layer.enabled: true
        layer.smooth: true
        layer.mipmap: true
        layer.textureSize: Qt.size(sourceSize.width, sourceSize.height)
        layer.effect: MultiEffect { colorization: 1; colorizationColor: dial.gold }
    }
    // Let the sky recede before it reaches the brasswork.
    Shape {
        anchors.centerIn: parent
        width: 800
        height: width
        scale: dial.diameter / 680
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: 400
                centerY: 400
                centerRadius: 400
                focalX: centerX
                focalY: centerY
                GradientStop { position: 0; color: Colours.surface }
                GradientStop { position: 0.82; color: Colours.surface }
                GradientStop { position: 1; color: Qt.alpha(Colours.surface, 0) }
            }
            PathSvg { path: "M0 0H800V800H0Z" }
        }
    }
    Image {
        anchors.centerIn: parent
        width: dial.diameter
        height: width
        source: "../../assets/settings/orrery.svg"
        sourceSize: Qt.size(1600, 1600)
        mipmap: true
        layer.enabled: true
        layer.smooth: true
        layer.mipmap: true
        layer.textureSize: Qt.size(sourceSize.width, sourceSize.height)
        layer.effect: MultiEffect { colorization: 1; colorizationColor: dial.gold }
    }
    // Rotate the diamond and its tapered sweep together. The sweep travels
    // in the inner channel, clear of the tick marks and the six gold bezels.
    Item {
        anchors.centerIn: parent
        width: 680
        height: width
        scale: dial.diameter / width
        rotation: dial.selectedAngle
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: SettingsInk.desk
                PathSvg { path: "M247 80.7 Q340 45.3 433 80.7 Q340 53.3 247 80.7Z" }
            }
            ShapePath {
                strokeColor: Colours.surface
                strokeWidth: 2.5
                fillColor: SettingsInk.desk
                PathSvg { path: "M340 33 L349 46 340 59 331 46Z" }
            }
            ShapePath {
                strokeWidth: -1
                fillColor: Qt.tint(SettingsInk.desk, Qt.alpha(Colours.surface, 0.28))
                PathSvg { path: "M340 35 L347.6 46 340 57Z" }
            }
        }
    }

    Repeater {
        model: PageRegistry.collections
        AtlasButton {
            id: planet
            required property int index
            required property var modelData
            readonly property real angle: dial.degrees[index] * Math.PI / 180
            readonly property bool selected: dial.collection === index
            readonly property bool stacked: index % 3 === 1
            readonly property bool onLeft: index < 3
            readonly property bool lit: hovered || visualFocus
            // The icon centres share the same bearings as the six dial marks.
            readonly property real distance: dial.diameter * 324 / 680 + (stacked ? dial.horizontalInset : dial.nodeSize / 2 + 18)
            readonly property real cx: dial.width / 2 + Math.sin(angle) * distance
            readonly property real cy: dial.height / 2 - Math.cos(angle) * distance
            text: modelData.title
            Accessible.description: modelData.hint
            width: stacked ? Math.max(label.implicitWidth + 12, dial.nodeSize) : label.implicitWidth + 18 + dial.nodeSize
            height: stacked ? dial.nodeSize + 31 : dial.nodeSize
            x: Math.round(Math.max(4, Math.min(dial.width - width - 4,
                cx - (stacked ? width / 2 : onLeft ? width - dial.nodeSize / 2 : dial.nodeSize / 2))))
            y: Math.round(cy - dial.nodeSize / 2)
            horizontalPadding: 0
            verticalPadding: 0
            background: Item {}
            onClicked: dial.chosen(index)
            contentItem: Item {
                Rectangle {
                    id: medallion
                    x: planet.stacked ? (parent.width - width) / 2 : planet.onLeft ? parent.width - width : 0
                    width: dial.nodeSize
                    height: width
                    radius: width / 2
                    color: planet.selected ? SettingsInk.desk : planet.lit ? Colours.surfaceContainerHighest : Colours.surface
                    border.color: planet.selected || planet.lit ? SettingsInk.desk : dial.gold
                    Rectangle {
                        anchors { fill: parent; margins: -5 }
                        radius: width / 2
                        color: "transparent"
                        border.width: planet.lit ? 2 : 1
                        border.color: planet.lit ? SettingsInk.desk : Qt.alpha(dial.gold, planet.selected ? 1 : 0.42)
                    }
                    ShellText {
                        anchors.centerIn: parent
                        symbol: planet.modelData.icon
                        font.pixelSize: dial.compact ? 21 : 25
                        color: planet.selected ? Colours.surface : Colours.onSurface
                    }
                }
                ShellText {
                    id: label
                    x: planet.stacked ? (parent.width - width) / 2 : planet.onLeft ? 0 : medallion.width + 18
                    y: planet.stacked ? medallion.height + 10 : (medallion.height - height) / 2
                    text: dial.compact ? PageRegistry.shortNames[planet.index] : planet.text
                    font.pixelSize: dial.compact ? 14 : 16
                    font.weight: planet.selected ? Font.DemiBold : Font.Normal
                    color: planet.selected ? SettingsInk.desk : Colours.onSurface
                }
            }
        }
    }
}
