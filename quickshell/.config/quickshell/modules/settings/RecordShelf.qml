import QtQuick
import "../"
import "../dashboard"

Item {
    id: shelf
    required property int collection
    signal chosen(int index)

    readonly property int bottomInset: height < 100 ? 12 : captions ? 24 : 19
    readonly property int titleGap: captions ? 12 : 8
    readonly property int titleSize: width / 6 > 165 ? 17 : width / 6 > 131 ? 15 : width / 6 < 78 ? 11 : 13
    readonly property int captionSize: width / 6 > 160 ? 13 : 11
    FontMetrics { id: titleMetrics; font.family: AppearanceStyle.bodyFamily; font.pixelSize: shelf.titleSize; font.weight: Font.DemiBold }
    FontMetrics { id: captionMetrics; font.family: AppearanceStyle.bodyFamily; font.pixelSize: shelf.captionSize }
    readonly property int footer: bottomInset + titleGap + Math.ceil(titleMetrics.height)
        + (captions ? 3 + Math.ceil(captionMetrics.height) : 0)
    readonly property int size: Math.floor(Math.min((width - 54) / 6, (height - footer) / 1.25, 152))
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
                        y: Math.max(0, slot.height - height - shelf.footer)

                        Image {
                            width: parent.width
                            height: width
                            source: "../../assets/settings/vinyl.svg"
                            sourceSize.width: 384
                            mipmap: true
                            antialiasing: true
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
                        RecordCover {
                            anchors.fill: parent
                            number: slot.index
                            ink: slot.accent
                            tint: slot.selected || slot.hovered ? 0.1 : 0.32
                            rotation: slot.selected ? 4 : slot.hovered ? -1 : -4
                            scale: slot.hovered ? 1.035 : 1
                            Behavior on rotation { enabled: Motion.motionEnabled; NumberAnimation { duration: Motion.spatialInDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatialInEasing } }
                            Behavior on scale { enabled: Motion.motionEnabled; NumberAnimation { duration: Motion.standardDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standardEasing } }
                        }
                    }
                    ShellText {
                        id: name
                        anchors { top: sleeve.bottom; topMargin: shelf.titleGap; horizontalCenter: parent.horizontalCenter }
                        width: parent.width - 4
                        horizontalAlignment: Text.AlignHCenter
                        text: slot.width < 64 && slot.index === 2 ? "Input" : shelf.tiny ? PageRegistry.shortNames[slot.index] : slot.text
                        color: slot.selected ? SettingsInk.accent : Colours.onSurface
                        font.underline: slot.hovered || slot.visualFocus
                        font.pixelSize: shelf.titleSize
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    ShellText {
                        visible: shelf.captions
                        anchors { top: name.bottom; topMargin: 3; horizontalCenter: parent.horizontalCenter }
                        width: parent.width - 4
                        horizontalAlignment: Text.AlignHCenter
                        text: slot.modelData.hint
                        font.pixelSize: shelf.captionSize
                        color: Colours.onSurfaceVariant
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
