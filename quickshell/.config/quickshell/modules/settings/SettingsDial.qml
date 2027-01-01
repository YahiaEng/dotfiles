import QtQuick
import "../"
import "../dashboard"

Item {
    id: dial
    required property int collection
    signal chosen(int index)

    readonly property var degrees: [-48, -90, -132, 48, 90, 132]
    readonly property real diameter: Math.min(width * 0.77, height * 1.36)
    readonly property real elevation: Math.min(height, diameter)
    readonly property color gold: Colours.brassGold
    readonly property int nodeSize: width < 1000 ? 43 : 54

    Image {
        anchors.fill: parent
        source: "../../assets/settings/sky.svg"
        sourceSize.width: 1440
        opacity: 0.72
    }
    Item {
        id: frame
        anchors.centerIn: parent
        width: dial.diameter
        height: dial.elevation
        Image {
            anchors.fill: parent
            source: "../../assets/settings/orrery.svg"
            sourceSize.width: 1280
            opacity: 0.82
        }
        // Rotate in a square before mapping to the available ellipse.
        Item {
            width: frame.width
            height: width
            transform: Scale { yScale: frame.height / Math.max(1, frame.width) }
            Item {
                anchors.fill: parent
                rotation: dial.degrees[dial.collection]
                Behavior on rotation {
                    enabled: Motion.motionEnabled
                    RotationAnimation {
                        direction: RotationAnimation.Shortest
                        duration: Motion.spatialInDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.spatialInEasing
                    }
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.06
                    width: 20
                    height: width
                    rotation: 45
                    color: Colours.tertiary
                    border.width: 2
                    border.color: Colours.surface
                }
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
            readonly property bool stacked: index % 3 === 1 || dial.width < 1120
            readonly property bool onLeft: index < 3
            readonly property bool lit: hovered || visualFocus || selected
            readonly property real cx: dial.width / 2 + Math.sin(angle) * dial.diameter * (stacked ? 0.54 : 0.49)
            readonly property real cy: dial.height / 2 - Math.cos(angle) * dial.elevation * 0.55
            text: modelData.title
            Accessible.description: modelData.hint
            width: stacked ? Math.max(label.implicitWidth + 12, dial.nodeSize) : label.implicitWidth + 14 + dial.nodeSize
            height: stacked ? dial.nodeSize + 31 : dial.nodeSize
            x: Math.max(6, Math.min(dial.width - width - 6, cx - (stacked ? width / 2 : onLeft ? width - dial.nodeSize / 2 : dial.nodeSize / 2)))
            y: cy - dial.nodeSize / 2
            padding: 0
            background: Item {}
            onClicked: dial.chosen(index)
            contentItem: Item {
                Rectangle {
                    id: medallion
                    x: planet.stacked ? (parent.width - width) / 2 : planet.onLeft ? parent.width - width : 0
                    width: dial.nodeSize
                    height: width
                    radius: width / 2
                    color: planet.lit ? Colours.tertiary : Colours.surfaceContainer
                    border.color: planet.lit ? Colours.tertiary : dial.gold
                    Rectangle {
                        anchors { fill: parent; margins: -5 }
                        radius: width / 2
                        color: "transparent"
                        border.color: Qt.alpha(dial.gold, planet.lit ? 0.82 : 0.32)
                    }
                    ShellText {
                        anchors.centerIn: parent
                        symbol: planet.modelData.icon
                        font.pixelSize: 25
                        color: planet.lit ? Colours.onTertiary : Colours.onSurface
                    }
                }
                ShellText {
                    id: label
                    x: planet.stacked ? (parent.width - width) / 2 : planet.onLeft ? 0 : medallion.width + 14
                    y: planet.stacked ? medallion.height + 9 : (medallion.height - height) / 2
                    text: planet.text
                    font.pixelSize: dial.width >= 1040 ? 16 : 14
                    font.weight: planet.selected ? Font.DemiBold : Font.Normal
                    color: planet.lit ? Colours.tertiary : Colours.onSurface
                }
            }
        }
    }
}
