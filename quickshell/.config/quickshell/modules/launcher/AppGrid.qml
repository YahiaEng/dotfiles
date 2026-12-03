import QtQuick
import QtQuick.Controls
import Quickshell
import "../"
import "../bar"
import "../dashboard"

Column {
    id: root
    required property var apps
    required property real maxHeight
    signal launchRequested(var entry)
    signal menuRequested()
    readonly property var pinned: DockApps.pins.map(id => apps.find(entry => entry.id === id)).filter(Boolean)
    property bool showAll: !BarStyle.windows || !pinned.length
    property alias currentIndex: grid.currentIndex
    readonly property alias count: grid.count
    readonly property alias columns: grid.columns
    function activate() {
        if (grid.currentIndex >= 0 && grid.currentIndex < grid.count)
            launchRequested(grid.model[grid.currentIndex]);
    }

    spacing: 8
    Item {
        width: parent.width
        height: 36
        ShellText {
            anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter
            text: root.showAll ? "Applications" : "Pinned"
            color: Colours.onSurface; font.pixelSize: 17; font.weight: Font.DemiBold
        }
        Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            AtlasButton {
                visible: BarStyle.windows && root.pinned.length > 0
                text: root.showAll ? "Pinned" : "All apps"
                onClicked: root.showAll = !root.showAll
            }
            AtlasButton { text: "Shell menu"; onClicked: root.menuRequested() }
        }
    }
    GridView {
        id: grid
        readonly property int columns: Math.max(1, Math.floor(width / (BarStyle.mac ? 108 : 88)))
        width: parent.width
        cellWidth: width / columns
        cellHeight: BarStyle.mac ? 100 : 84
        height: Math.min(root.maxHeight, cellHeight * Math.min(4, Math.ceil(count / columns)))
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        model: root.showAll ? root.apps : root.pinned
        currentIndex: 0
        onModelChanged: currentIndex = count ? 0 : -1
        delegate: AtlasButton {
            id: tile
            required property var modelData
            required property int index
            width: grid.cellWidth; height: grid.cellHeight
            Accessible.name: modelData.name
            onClicked: root.launchRequested(modelData)
            background: Rectangle {
                anchors.margins: 2
                radius: BarStyle.mac ? 16 : 9
                color: tile.hovered || grid.currentIndex === tile.index ? Qt.alpha(Colours.primary, 0.16) : "transparent"
            }
            contentItem: Column {
                topPadding: 5
                spacing: 6
                Image {
                    id: icon
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: BarStyle.mac ? 46 : 34; height: width
                    sourceSize: Qt.size(width, height)
                    source: tile.modelData.icon ? Quickshell.iconPath(tile.modelData.icon, "") : ""
                    fillMode: Image.PreserveAspectFit
                    ShellText {
                        anchors.centerIn: parent; visible: icon.status !== Image.Ready
                        text: "apps"; font.family: Design.symbolFontFamily; font.pixelSize: 27; color: Colours.onSurfaceVariant
                    }
                }
                ShellText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: tile.modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight
                    font.pixelSize: 12; color: Colours.onSurface
                }
            }
        }
    }
}
