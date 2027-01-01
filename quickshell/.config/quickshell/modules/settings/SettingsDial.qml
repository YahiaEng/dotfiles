import QtQuick
import QtQuick.Effects
import "../"
import "../dashboard"

Item {
    id: dial
    required property int collection
    signal chosen(int index)

    readonly property var degrees: [-47, -90, -133, 47, 90, 133]
    readonly property real diameter: Math.floor(Math.min(width - 210, height, 950))
    readonly property color gold: SettingsInk.metal
    readonly property int nodeSize: width < 970 ? 42 : 54
    readonly property bool compact: width < 970 || width - diameter < 320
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
        sourceSize.width: 1440
        opacity: 0.55
        layer.enabled: true
        layer.effect: MultiEffect { colorization: 1; colorizationColor: dial.gold }
    }
    Image {
        id: frame
        anchors.centerIn: parent
        width: dial.diameter
        height: width
        source: "../../assets/settings/orrery.svg"
        sourceSize.width: 1280
        layer.enabled: true
        layer.effect: MultiEffect { colorization: 1; colorizationColor: dial.gold }
    }
    Rectangle {
        anchors.centerIn: parent
        width: frame.width * 0.79
        height: width
        radius: width / 2
        color: Colours.surface
    }
    Rectangle {
        readonly property real radians: dial.selectedAngle * Math.PI / 180
        width: Math.round(dial.diameter * 0.03)
        height: width
        x: (dial.width - width) / 2 + Math.sin(radians) * dial.diameter * 0.438
        y: (dial.height - height) / 2 - Math.cos(radians) * dial.diameter * 0.438
        rotation: 45
        color: SettingsInk.desk
        border.width: 2
        border.color: Colours.surface
    }

    Repeater {
        model: PageRegistry.collections
        AtlasButton {
            id: planet
            required property int index
            required property var modelData
            readonly property real angle: dial.degrees[index] * Math.PI / 180
            readonly property bool selected: dial.collection === index
            readonly property bool stacked: index % 3 === 1 || dial.compact
            readonly property bool onLeft: index < 3
            readonly property bool lit: hovered || visualFocus
            readonly property real distance: index % 3 === 1
                ? dial.diameter * 0.47 + width / 2 + 10
                : dial.diameter * (stacked ? 0.535 : 0.515)
            readonly property real labelOffset: dial.compact && index % 3 !== 1 ? (onLeft ? -39 : 39) : 0
            readonly property real cx: dial.width / 2 + Math.sin(angle) * distance + labelOffset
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
