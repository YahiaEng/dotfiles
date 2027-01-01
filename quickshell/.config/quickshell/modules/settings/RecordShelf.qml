import QtQuick
import QtQuick.Effects
import "../"
import "../dashboard"

Item {
    id: shelf
    required property int collection
    signal chosen(int index)

    readonly property int size: Math.floor(Math.min((width - 54) / 6, (height - (captions ? 59 : 34)) / 1.25, 152))
    readonly property bool captions: height >= 166 && width >= 988 && !AppearanceStyle.pixel
    readonly property bool tiny: width < 896
    readonly property var colors: [Colours.primary, Colours.brassGold, Colours.secondary,
        Colours.tertiary, Colours.primary, Colours.secondary]

    Row {
        anchors.fill: parent

        Repeater {
            model: PageRegistry.collections

            AtlasButton {
                id: slot
                required property int index
                required property var modelData
                readonly property bool selected: shelf.collection === index
                readonly property color accent: shelf.colors[index]

                width: shelf.width / 6
                height: shelf.height
                horizontalPadding: 0
                verticalPadding: 0
                text: modelData.title
                Accessible.description: modelData.hint
                onClicked: shelf.chosen(index)
                background: Rectangle {
                    color: "transparent"
                    border.width: slot.visualFocus ? 2 : 0
                    border.color: slot.accent
                    radius: 9
                }

                contentItem: Item {
                    Item {
                        id: sleeve
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: shelf.size
                        height: width
                        y: Math.max(0, slot.height - height - (shelf.captions ? 59 : 34))

                        Image {
                            width: parent.width
                            height: width
                            source: "../../assets/settings/vinyl.svg"
                            sourceSize.width: 320
                            x: slot.selected ? width * 0.05 : 0
                            y: slot.selected ? -width * 0.25 : 0
                            rotation: slot.selected ? 125 : 0
                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width * 0.32
                                height: width
                                radius: width / 2
                                color: slot.accent
                            }
                            Behavior on y { enabled: Motion.motionEnabled; NumberAnimation { duration: Motion.spatialInDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatialInEasing } }
                            Behavior on rotation { enabled: Motion.motionEnabled; NumberAnimation { duration: Motion.leafLong2Duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatialInEasing } }
                        }
                        Image {
                            anchors.fill: parent
                            source: "../../assets/settings/sleeve-" + slot.index + ".webp"
                            mipmap: true
                            layer.enabled: true
                            layer.textureSize: Qt.size(320, 320)
                            layer.effect: MultiEffect {
                                colorization: slot.selected || slot.hovered ? 0.1 : 0.32
                                colorizationColor: slot.accent
                            }
                            rotation: slot.selected ? 4 : slot.hovered ? -1 : -4
                            scale: slot.hovered ? 1.035 : 1
                            Behavior on rotation { enabled: Motion.motionEnabled; NumberAnimation { duration: Motion.spatialInDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatialInEasing } }
                            Behavior on scale { enabled: Motion.motionEnabled; NumberAnimation { duration: Motion.standardDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standardEasing } }
                        }
                    }
                    ShellText {
                        id: name
                        anchors { top: sleeve.bottom; topMargin: shelf.captions ? 12 : 8; horizontalCenter: parent.horizontalCenter }
                        width: parent.width - 4
                        horizontalAlignment: Text.AlignHCenter
                        text: slot.width < 64 && slot.index === 2 ? "Input" : shelf.tiny ? PageRegistry.shortNames[slot.index] : slot.text
                        color: slot.selected ? SettingsInk.accent : Colours.onSurface
                        font.underline: slot.hovered || slot.visualFocus
                        font.pixelSize: slot.width > 165 ? 17 : slot.width > 131 ? 15 : slot.width < 78 ? 11 : 13
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    ShellText {
                        visible: shelf.captions
                        anchors { top: name.bottom; topMargin: 3; horizontalCenter: parent.horizontalCenter }
                        width: parent.width - 4
                        horizontalAlignment: Text.AlignHCenter
                        text: slot.modelData.hint
                        font.pixelSize: slot.width > 160 ? 13 : 11
                        color: Colours.onSurfaceVariant
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
