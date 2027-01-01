import QtQuick
import "../"
import "../dashboard"

Item {
    id: list
    required property Pages host
    required property int collection
    signal chosen(var row)

    ShellText {
        id: heading
        anchors { top: parent.top; topMargin: 16; left: parent.left; leftMargin: 18; right: parent.right; rightMargin: 6 }
        text: "SIDE " + "ABCDEF"[list.collection] + "   /   " + PageRegistry.pages[list.host.sState.currentPageIdx].label.toUpperCase()
        color: Colours.primary
        font.pixelSize: 13
        font.letterSpacing: 1.2
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }

    ListView {
        id: tracks
        anchors { top: heading.bottom; topMargin: 14; left: parent.left; leftMargin: 10; right: parent.right; rightMargin: 6; bottom: parent.bottom; bottomMargin: 6 }
        model: list.host.tracks
        currentIndex: model.indexOf(list.host.sState.track ?? (list.host.contentFocused ? list.host.selectedTrack : null))
        highlightMoveDuration: Motion.motionEnabled ? Motion.standardDuration : 0
        onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        spacing: 2
        delegate: AtlasButton {
            id: track
            required property int index
            required property var modelData
            readonly property bool selected: ListView.isCurrentItem
            width: ListView.view.width
            height: 43
            text: modelData?.label ?? ""
            onClicked: list.chosen(modelData)
            background: Rectangle {
                radius: 7
                color: Qt.alpha(Colours.primary, track.selected ? 0.15 : track.hovered ? 0.09 : 0)
                border.color: track.visualFocus ? Colours.primary : "transparent"
            }
            contentItem: Row {
                spacing: 8
                ShellText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    text: track.selected ? (pixelGlyph || symbol) : String(track.index + 1).padStart(2, "0")
                    symbol: track.selected ? "equalizer" : ""
                    font.pixelSize: track.selected ? 20 : 13
                    color: track.selected ? Colours.primary : Colours.onSurfaceVariant
                }
                ShellText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: track.text
                    width: Math.max(0, parent.width - 38 - value.width)
                    font.pixelSize: 15
                    elide: Text.ElideRight
                    color: track.selected ? Colours.primary : Colours.onSurface
                }
                ShellText {
                    id: value
                    anchors.verticalCenter: parent.verticalCenter
                    text: track.modelData?.currentDisplay || ""
                    width: list.width > 290 ? Math.min(implicitWidth, list.width * 0.32) : 0
                    elide: Text.ElideRight
                    font.pixelSize: 13
                    color: Colours.onSurfaceVariant
                }
            }
        }
    }
    ThemedScrollBar { flickable: tracks }
    ShellText {
        anchors.centerIn: parent
        visible: tracks.count === 0
        symbol: PageRegistry.pages[list.host.sState.currentPageIdx].icon
        color: Colours.onSurfaceVariant
        font.pixelSize: 64
    }
}
