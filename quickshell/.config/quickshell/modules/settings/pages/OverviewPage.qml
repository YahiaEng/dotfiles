import QtQuick
import ".."
import "../common"
import "../../"
import "../../dashboard"

PageBase {
    id: root

    title: "Overview"

    SettingsSection {
        title: "Quick links"
        icon: "settings"

        Grid {
            id: links
            readonly property bool compact: width < 420
            width: parent.width
            columns: width >= 610 ? 2 : 1
            spacing: 4

            Repeater {
                model: ["appearance", "audio", "wallpaper", "network", "bar", "bluetooth", "display", "input", "notifications", "session"]

                AtlasButton {
                    id: link
                    required property string modelData
                    readonly property int pageIdx: PageRegistry.indexOfSlug(modelData)
                    readonly property var destination: PageRegistry.pages[pageIdx]
                    width: (parent.width - (parent.columns - 1) * parent.spacing) / parent.columns
                    implicitHeight: links.compact ? 40 : 53
                    text: destination.label
                    Accessible.description: destination.description
                    onClicked: root.sState.goToPage(pageIdx)
                    Keys.onReturnPressed: click()
                    contentItem: Row {
                        spacing: 9
                        ShellText {
                            anchors.verticalCenter: parent.verticalCenter
                            symbol: link.destination.icon
                            font.pixelSize: Design.iconSizeMd
                            color: Colours.onSurface
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(0, parent.width - Design.iconSizeMd - parent.spacing)
                            ShellText {
                                width: parent.width
                                text: link.text
                                elide: Text.ElideRight
                                color: Colours.onSurface
                            }
                            ShellText {
                                width: parent.width
                                text: link.destination.description
                                visible: !links.compact
                                font.pixelSize: Design.settingsFontSub
                                elide: Text.ElideRight
                                color: Colours.onSurfaceVariant
                            }
                        }
                    }
                }
            }
        }
    }
}
