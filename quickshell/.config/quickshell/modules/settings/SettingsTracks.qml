import QtQuick
import "../"
import "../dashboard"

Item {
    id: list
    required property Pages host
    required property int collection
    signal chosen(var row)
    required property bool playing
    readonly property bool animate: playing && visible && Motion.motionEnabled
        && !Prefs.getValue("appearance.staticArtwork") && tracks.currentIndex >= 0
    // One clock for the selected track. The study offsets the other two
    // bars by 320 and 180 ms within a 1.2 s cycle.
    property real phase: 0
    NumberAnimation on phase {
        running: list.animate
        from: 0
        to: 1
        duration: Motion.leafLong4Duration * 2
        loops: Animation.Infinite
    }

    ShellText {
        id: heading
        anchors { top: parent.top; topMargin: 16; left: parent.left; leftMargin: 18; right: parent.right; rightMargin: 6 }
        text: "SIDE " + "ABCDEF"[list.collection] + "   /   " + list.host.tracks.length + (list.host.tracks.length === 1 ? " TRACK" : " TRACKS")
        color: SettingsInk.accent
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
        readonly property int countVisible: Math.max(1, Math.round(height / (list.width < 300 ? 41 : 45)))
        snapMode: ListView.SnapToItem
        delegate: AtlasButton {
            id: track
            required property int index
            required property var modelData
            readonly property bool selected: ListView.isCurrentItem
            width: ListView.view.width
            height: Math.max(34, tracks.height / tracks.countVisible - tracks.spacing)
            text: modelData?.label ?? ""
            onClicked: list.chosen(modelData)
            background: Rectangle {
                radius: 7
                color: track.selected ? SettingsInk.selection : Qt.alpha(Colours.primary, track.hovered ? 0.07 : 0)
                border.color: track.visualFocus ? Colours.primary : "transparent"
            }
            contentItem: Row {
                spacing: 8
                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 18
                    ShellText {
                        visible: !track.selected
                        anchors.verticalCenter: parent.verticalCenter
                        text: String(track.index + 1).padStart(2, "0")
                        font.pixelSize: 13
                        color: Colours.onSurfaceVariant
                    }
                    Loader {
                        active: track.selected
                        anchors.verticalCenter: parent.verticalCenter
                        sourceComponent: Row {
                            height: 16
                            spacing: 2
                            Repeater {
                                model: [0, 4 / 15, 3 / 20]
                                Rectangle {
                                    required property real modelData
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.alignWhenCentered: false
                                    width: 3
                                    height: 13 * (0.625 + 0.375 * Math.cos(
                                        2 * Math.PI * ((list.animate ? list.phase : 0.12) + modelData)))
                                    radius: 1
                                    antialiasing: true
                                    color: SettingsInk.selectedText
                                }
                            }
                        }
                    }
                }
                ShellText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: track.text
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    width: Math.max(0, parent.width - 38 - value.width)
                    font.pixelSize: list.width < 300 ? 13 : 15
                    elide: Text.ElideRight
                    color: track.selected ? SettingsInk.selectedText : Colours.onSurface
                }
                ShellText {
                    id: value
                    anchors.verticalCenter: parent.verticalCenter
                    text: track.modelData?.currentDisplay || (typeof track.modelData?.checked === "boolean" ? (track.modelData.checked ? "On" : "Off") : "")
                    width: list.width > 290 ? Math.min(implicitWidth, list.width * 0.36) : 0
                    visible: width > 0
                    horizontalAlignment: Text.AlignRight
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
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
