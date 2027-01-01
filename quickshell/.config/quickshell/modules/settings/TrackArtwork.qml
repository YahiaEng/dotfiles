import QtQuick
import Quickshell
import "../"
import "../bar"
import "../dashboard"

Item {
    id: art
    required property string slug
    required property string label
    required property string value
    readonly property bool paletteArt: slug === "appearance" && ["Desktop theme", "Color palettes", "Where palette colors appear"].includes(label)
    readonly property bool fontSample: label.toLowerCase().includes("font")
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
                sourceSize.width: 384
                mipmap: true
                antialiasing: true
                Rectangle {
                    anchors.centerIn: parent
                    height: parent.height * 0.32
                    width: height
                    radius: width / 2
                    color: Colours.primary
                }
            }
            RecordCover {
                height: parent.height
                width: height
                number: PageRegistry.collectionFor(parent.page)
                ink: Colours.primary
                tint: 0.22
                rotation: -5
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
                    height: Math.max(38, Math.min(width * 0.58, art.height - 28))
                    color: Colours.surfaceContainerHighest
                    radius: 8
                    border.width: 2
                    border.color: art.label === display.modelData.name ? Colours.primary : Colours.outline
                    Image {
                        anchors { fill: parent; margins: 5 }
                        source: art.wallpaper
                        sourceSize.width: 400
                        asynchronous: false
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
        visible: art.paletteArt
        anchors.centerIn: parent
        width: height * 2.55
        height: Math.min(parent.height - 18, 146, parent.width / 2.55)
        Rectangle {
            width: parent.height
            height: width
            radius: 4
            antialiasing: true
            rotation: -7
            color: Colours.onSurface
            Image {
                anchors { fill: parent; margins: 6 }
                source: art.wallpaper
                antialiasing: true
                mipmap: true
                sourceSize.width: 420
                asynchronous: false
                fillMode: Image.PreserveAspectCrop
            }
        }
        Rectangle {
            x: parent.height * 0.77
            width: parent.height * 0.84
            height: parent.height * 0.94
            antialiasing: true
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
                        antialiasing: true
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

    Loader {
        anchors.centerIn: parent
        height: Math.min(118, parent.height - 8)
        width: Math.min(parent.width, height * 2.8)
        active: art.slug === "appearance" && !art.paletteArt
        sourceComponent: Item {
            ShellText {
                anchors.centerIn: parent
                visible: art.fontSample
                text: "Aa  012"
                font.family: art.label === "Interface font" ? AppearanceStyle.bodyFamily : AppearanceStyle.fonts.mono
                font.pixelSize: Math.min(parent.height * 0.76, parent.width / 4.5)
                color: SettingsInk.accent
            }
            Row {
                anchors.centerIn: parent
                visible: art.label === "Settings layout"
                spacing: 18
                Repeater {
                    model: PageRegistry.layouts
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: (parent.parent.width - 36) / 3
                        height: width * 0.76
                        radius: 8
                        color: Colours.surfaceContainerHigh
                        border.color: modelData.display === art.value ? SettingsInk.accent : Colours.outline
                        border.width: modelData.display === art.value ? 2 : 1
                        ShellText {
                            anchors.centerIn: parent
                            symbol: ["album", "desktop_windows", "orbit"][parent.index]
                            color: parent.modelData.display === art.value ? SettingsInk.accent : Colours.onSurface
                            font.pixelSize: parent.height * 0.58
                        }
                    }
                }
            }
            Item {
                anchors.centerIn: parent
                height: parent.height
                width: height
                visible: !art.fontSample && art.label !== "Settings layout"
                Repeater {
                    model: 8
                    Rectangle {
                        required property int index
                        width: parent.width * 0.19
                        height: width
                        radius: art.label === "Kando theme" ? width / 2 : 4
                        x: (parent.width - width) / 2 + Math.cos(index * Math.PI / 4) * parent.width * 0.395
                        y: (parent.height - height) / 2 + Math.sin(index * Math.PI / 4) * parent.height * 0.395
                        color: [Colours.primary, Colours.secondary, Colours.tertiary][index % 3]
                    }
                }
                ShellText {
                    anchors.centerIn: parent
                    symbol: art.label === "Kando theme" ? "pie_chart" : art.label === "Window material" ? "layers" : "apps"
                    font.pixelSize: parent.height * 0.32
                    color: SettingsInk.accent
                }
            }
        }
    }
}
