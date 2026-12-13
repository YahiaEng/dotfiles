import QtQuick
import QtQuick.Controls.Basic as Basic
import ".."
import "../dashboard"

Column {
    id: picker

    property string query: ""
    property string preferredDesktop: AppearanceStyle.desktop
    property real availableHeight: 540
    signal desktopRequested(string desktop)

    readonly property var entries: AppearanceStyle.catalog.filter(entry =>
        entry.name.toLowerCase().includes(query.trim().toLowerCase()))
    readonly property int count: entries.length
    readonly property int columns: width >= 532 ? 6 : width >= 285 ? 3 : 2
    readonly property var selected: entries[currentIndex]
    readonly property bool selectedIsActive: selected?.id === AppearanceStyle.desktop
    property int currentIndex: 0
    property string highlightedDesktop: ""
    spacing: 10

    function selectDesktop() {
        const previous = entries.findIndex(entry => entry.id === highlightedDesktop);
        const preferred = entries.findIndex(entry => entry.id === preferredDesktop);
        currentIndex = previous >= 0 ? previous : Math.max(0, preferred);
    }

    function activate() {
        if (selected && !selectedIsActive && !AppearanceStyle.busy)
            desktopRequested(selected.id);
    }

    onEntriesChanged: selectDesktop()
    onCurrentIndexChanged: if (selected) highlightedDesktop = selected.id
    Component.onCompleted: selectDesktop()

    function previewUrl(desktop, surface) {
        return Qt.resolvedUrl("../../assets/desktops/" + desktop + "-" + surface + ".webp");
    }

    Item {
        id: previewHeader
        width: parent.width
        height: 34
        visible: !!picker.selected

        ShellText {
            anchors { left: parent.left; right: applyButton.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            text: picker.selected?.name || ""
            heading: true
            font.pixelSize: 22
            font.weight: Font.DemiBold
            color: Colours.onSurface
            elide: Text.ElideRight
        }

        AtlasButton {
            id: applyButton
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            height: parent.height
            width: implicitWidth + 8
            text: "Use " + (picker.selected?.name || "desktop")
            visible: !picker.selectedIsActive
            enabled: !AppearanceStyle.busy
            Accessible.name: "Use " + (picker.selected?.name || "desktop")
            onClicked: picker.activate()
        }

        ShellText {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            visible: picker.selectedIsActive
            text: "Current desktop"
            color: Colours.onSurfaceVariant
            font.pixelSize: 13
        }
    }

    Row {
        id: previews
        width: parent.width
        visible: !!picker.selected
        spacing: 8

        Repeater {
            model: [{key: "launcher", label: "Launcher"}, {key: "panel", label: "Panels"}]

            delegate: Column {
                required property var modelData
                width: Math.max(1, (previews.width - previews.spacing) / 2)
                spacing: 5

                ShellTile {
                    width: parent.width
                    height: Math.max(55, Math.min(width * 9 / 16,
                        picker.availableHeight - desktopGrid.implicitHeight - previewHeader.height - 55))
                    radius: 10
                    color: Colours.surfaceContainerLow
                    accent: Colours.outlineVariant

                    Image {
                        anchors.fill: parent
                        anchors.margins: 3
                        source: picker.selected ? picker.previewUrl(picker.selected.id, modelData.key) : ""
                        fillMode: Image.PreserveAspectFit
                        Accessible.name: (picker.selected?.name || "") + " " + modelData.label + " preview"
                    }
                }

                ShellText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.label
                    color: Colours.onSurfaceVariant
                    font.pixelSize: 12
                }
            }
        }
    }

    Grid {
        id: desktopGrid
        width: parent.width
        columns: picker.columns
        spacing: 6
        visible: picker.count > 0

        Repeater {
            model: picker.entries

            delegate: Basic.AbstractButton {
                id: choice
                required property var modelData
                required property int index
                readonly property bool activeDesktop: modelData.id === AppearanceStyle.desktop
                readonly property bool highlighted: index === picker.currentIndex
                width: Math.max(1, (desktopGrid.width - desktopGrid.spacing * (picker.columns - 1)) / picker.columns)
                height: thumbnail.height + 34
                text: modelData.name
                hoverEnabled: true
                focusPolicy: Qt.TabFocus
                Accessible.name: modelData.name + (activeDesktop ? ", current desktop" : "")
                Accessible.selected: highlighted
                onActiveFocusChanged: if (activeFocus) picker.currentIndex = index
                onClicked: {
                    picker.currentIndex = index;
                    InterfaceSounds.play("tick");
                }

                background: ShellTile {
                    radius: 8
                    color: choice.highlighted ? Colours.primaryContainer
                        : choice.hovered ? Colours.surfaceContainerHighest : Colours.surfaceContainer
                    accent: choice.highlighted ? Colours.primary : Colours.outlineVariant
                    Rectangle {
                        anchors.fill: parent
                        radius: AppearanceStyle.controlRadius(8)
                        color: "transparent"
                        border.width: choice.highlighted || choice.visualFocus ? 2 : 0
                        border.color: Colours.primary
                    }
                }

                contentItem: Item {
                    Image {
                        id: thumbnail
                        width: Math.max(1, parent.width - 10)
                        height: Math.min(picker.columns === 6 ? 79 : 44, width * 9 / 16)
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 5 }
                        source: picker.previewUrl(choice.modelData.id, "launcher")
                        fillMode: Image.PreserveAspectCrop
                        clip: true
                    }
                    Row {
                        anchors { top: thumbnail.bottom; bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                        spacing: 3

                        ShellText {
                            width: Math.min(implicitWidth, Math.max(1, choice.width - (choice.activeDesktop ? 22 : 8)))
                            height: parent.height
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignHCenter
                            text: choice.modelData.name
                            color: choice.highlighted ? Colours.onPrimaryContainer : Colours.onSurface
                            font.pixelSize: picker.width < 650 ? 11 : 13
                            font.weight: choice.highlighted ? Font.DemiBold : Font.Normal
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                        ShellText {
                            visible: choice.activeDesktop
                            anchors.verticalCenter: parent.verticalCenter
                            symbol: "check"
                            color: choice.highlighted ? Colours.onPrimaryContainer : Colours.primary
                            font.pixelSize: 13
                        }
                    }
                }
            }
        }
    }

    ShellText {
        visible: !picker.count
        width: parent.width
        topPadding: 16
        bottomPadding: 16
        text: "No matching desktops"
        horizontalAlignment: Text.AlignHCenter
        color: Colours.onSurfaceVariant
    }
}
