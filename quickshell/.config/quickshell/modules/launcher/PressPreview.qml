import QtQuick
import ".."
import "../dashboard"

Rectangle {
    id: preview
    required property var picker
    readonly property var entry: picker.comparing ? picker.activeEntry : picker.selected
    readonly property bool compact: width < 820
    readonly property var surfaces: ["bar", "launcher", "panel"]
    color: Colours.surfaceContainer
    border.color: Colours.outlineVariant
    radius: AppearanceStyle.controlRadius(14)
    MouseArea { anchors.fill: parent }

    // Pass the palette down this component tree only, including when
    // comparing with the active choice. Other monitors keep committed colors.
    readonly property var scheme: picker.comparing || picker.isActive ? Colours : entry?.palette ?? Colours

    Item {
        id: frame
        anchors { top: parent.top; left: parent.left; right: parent.right; bottom: toolbar.top; margins: 10 }
        // These are reference captures, never screenshots of the user's session.
        Image {
            id: sample
            anchors.fill: parent
            visible: !preview.picker.colors
            source: visible && preview.entry
                ? Qt.resolvedUrl("../../assets/desktops/" + preview.entry.id + "-" + preview.surfaces[preview.picker.scene] + ".webp") : ""
            asynchronous: true
            retainWhileLoading: true
            fillMode: Image.PreserveAspectFit
            Accessible.name: preview.entry?.label + " sample"
        }
        Text {
            anchors.centerIn: parent
            visible: sample.status === Image.Error
            color: Colours.onSurface
            text: "Sample unavailable"
        }

        Loader {
            anchors.fill: parent
            active: preview.picker.colors
            sourceComponent: Item {
                clip: true
                Image {
                    anchors.fill: parent
                    asynchronous: true
                    source: "file://" + ThemeSnapshot.directory + "/current.jpg"
                    sourceSize.width: 1920
                    fillMode: Image.PreserveAspectCrop
                }
                // Use the active layout with its native empty states. No
                // device providers, polling or interactive system controls.
                Rectangle {
                    anchors.centerIn: parent
                    width: page.width + 24
                    height: page.height + 24
                    scale: Math.min(1, (frame.width - 24) / width, (frame.height - 24) / height)
                    color: preview.scheme.surface
                    radius: AppearanceStyle.controlRadius(Design.popoutCornerRadius)
                    border.color: preview.scheme.outlineVariant
                    Loader {
                        id: page
                        width: item?.implicitWidth ?? 760
                        height: item?.implicitHeight ?? 540
                        anchors.centerIn: parent
                        sourceComponent: AppearanceStyle.homeComputer ? home
                            : AppearanceStyle.pixel ? lanes
                            : Prefs.getValue("dashboard.layout.dash") === "bento" ? bento
                            : Prefs.getValue("dashboard.layout.dash") === "column" ? column : lanes
                    }
                    Component { id: lanes; DashLanes { scheme: preview.scheme } }
                    Component { id: column; DashboardTab { scheme: preview.scheme } }
                    Component { id: bento; DashBento { scheme: preview.scheme } }
                    Component {
                        id: home
                        HomeSystemPanel {
                            scheme: preview.scheme
                            resources: null
                            player: null
                            sound: null
                            wifi: null
                            bluetooth: null
                            mediaIndex: -1
                            performanceIndex: -1
                        }
                    }
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: preview.picker.inspect()
            onWheel: event => {
                if (event.angleDelta.y) preview.picker.choose(preview.picker.index + (event.angleDelta.y < 0 ? 1 : -1));
            }
        }
    }

    Column {
        id: toolbar
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        spacing: 7

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: (preview.entry?.label ?? "") + "   ·   " + (preview.picker.colors
                ? AppearanceStyle.manifest.name + " on current wallpaper" : "Theme sample")
            color: Colours.onSurface
            font.pixelSize: 15
            font.weight: Font.DemiBold
            width: Math.min(implicitWidth, preview.width - 14)
            elide: Text.ElideRight
        }

        Flow {
            width: Math.min(preview.width - 12, scenes.width + actions.width + spacing)
            spacing: 6
            Row {
                id: scenes
                spacing: 4
                Repeater {
                    model: preview.picker.colors ? [] : ["Bar", "Launcher", "Dashboard"]
                    PressButton {
                        required property int index
                        required property string modelData
                        text: modelData
                        compact: preview.compact
                        prominent: preview.picker.scene === index
                        onClicked: preview.picker.scene = index
                    }
                }
            }
            Row {
                id: actions
                spacing: 4
                PressButton { compact: preview.compact; text: "Previous"; symbol: "arrow_back"; onClicked: preview.picker.choose(preview.picker.index - 1) }
                PressButton { compact: preview.compact; text: "Next"; symbol: "arrow_forward"; onClicked: preview.picker.choose(preview.picker.index + 1) }
                PressButton {
                    text: "Before"
                    compact: preview.compact
                    enabled: !!preview.picker.activeEntry
                    prominent: preview.picker.comparing
                    onPressedChanged: preview.picker.comparing = pressed
                }
                PressButton {
                    compact: preview.compact
                    text: "Apply"
                    prominent: true
                    enabled: !preview.picker.isActive && !preview.picker.comparing && !AppearanceStyle.busy
                    onClicked: preview.picker.applySelection()
                }
                PressButton { compact: preview.compact; text: "Back"; symbol: "close"; onClicked: preview.picker.inspect() }
            }
        }
    }
}
