import QtQuick
import Quickshell
import "../"
import "../bar"
import "../dashboard"

Item {
    id: art
    required property string slug
    required property string label
    readonly property bool monitors: ["bar", "display", "window-manager"].includes(slug)
    readonly property url wallpaper: "file://" + Quickshell.env("HOME") + "/.local/state/theme/current.jpg"
    readonly property var outputs: Quickshell.screens.filter(screen => screen.name && screen.name !== "FALLBACK")

    Loader {
        active: !art.monitors && art.slug !== "appearance"
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.6, height * 1.44)
        height: Math.min(140, parent.height - 12)
        sourceComponent: Item {
            readonly property int page: PageRegistry.indexOfSlug(art.slug)
            Image {
                height: parent.height * 0.94
                width: height
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                source: "../../assets/settings/vinyl.svg"
                sourceSize.width: 300
                Rectangle {
                    anchors.centerIn: parent
                    height: parent.height * 0.32
                    width: height
                    radius: width / 2
                    color: Colours.primary
                }
            }
            Image {
                height: parent.height
                width: height
                source: "../../assets/settings/sleeve-" + PageRegistry.collectionFor(parent.page) + ".webp"
                rotation: -5
                mipmap: true
            }
        }
    }

    Row {
        visible: art.monitors
        anchors.centerIn: parent
        spacing: 15

        Repeater {
            model: art.monitors ? art.outputs : []
            Column {
                id: display
                required property var modelData
                readonly property string orientation: BarEntryModel.orientationFor(modelData)
                readonly property bool vertical: orientation !== "horizontal"
                width: Math.min(art.height * 1.36, (art.width + 15) / Math.max(1, art.outputs.length) - 15)
                spacing: 5

                Rectangle {
                    width: display.width
                    height: width * 0.58
                    color: Colours.surfaceContainerHighest
                    radius: 8
                    border.width: 2
                    border.color: art.label === display.modelData.name ? Colours.primary : Colours.outline
                    Image {
                        anchors { fill: parent; margins: 5 }
                        source: art.wallpaper
                        sourceSize.width: 400
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        Rectangle {
                            x: display.orientation === "vertical-right" ? parent.width - width : 0
                            width: display.vertical ? 11 : parent.width
                            height: display.vertical ? parent.height : 11
                            color: Colours.surface
                            Repeater {
                                model: 5
                                Rectangle {
                                    required property int index
                                    x: 3 + (display.vertical ? 0 : index * 8)
                                    y: 3 + (display.vertical ? index * 8 : 0)
                                    width: 5; height: 5; radius: 3
                                    color: index === 1 ? Colours.primary : Colours.outline
                                }
                            }
                        }
                    }
                }
                ShellText {
                    text: display.modelData.name
                    color: Colours.onSurface
                    font.pixelSize: 13
                    width: display.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }
            }
        }
    }

    Item {
        visible: art.slug === "appearance"
        anchors.centerIn: parent
        width: height * 2.55
        height: Math.min(parent.height - 18, 146, parent.width / 2.55)
        Rectangle {
            width: parent.height
            height: width
            radius: 4
            rotation: -7
            color: Colours.onSurface
            Image {
                anchors { fill: parent; margins: 6 }
                source: art.wallpaper
                sourceSize.width: 340
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
            }
        }
        Rectangle {
            x: parent.height * 0.77
            width: parent.height * 0.84
            height: parent.height * 0.94
            rotation: 6
            radius: 6
            color: Colours.surfaceContainerHighest
            Column {
                anchors { fill: parent; margins: 7 }
                Repeater {
                    model: [Colours.primary, Colours.secondary, Colours.tertiary]
                    Rectangle {
                        required property color modelData
                        width: parent.width
                        height: parent.height / 3
                        color: modelData
                    }
                }
            }
        }
        Item {
            width: parent.height
            height: width
            anchors.right: parent.right
            Repeater {
                model: 8
                Rectangle {
                    required property int index
                    width: parent.width * 0.215
                    height: width
                    radius: height / 2
                    x: (parent.width - width) / 2 + Math.cos(index * Math.PI / 4) * parent.width * 0.37
                    y: (parent.height - height) / 2 + Math.sin(index * Math.PI / 4) * parent.height * 0.37
                    color: index === 7 ? Colours.primary : index % 2 ? Colours.secondary : Colours.tertiary
                    Rectangle { anchors.centerIn: parent; width: parent.width * 0.3; height: width; radius: width / 2; color: Colours.surface }
                }
            }
            ShellText { anchors.centerIn: parent; symbol: "palette"; font.pixelSize: parent.height * 0.27; color: Colours.primary }
        }
    }
}
