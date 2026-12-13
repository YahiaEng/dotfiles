import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../"

Item {
    id: root
    required property var backend
    required property var audioBackend
    signal detailsRequested()

    readonly property real durationSeconds: backend?.lengthSeconds ?? 0
    readonly property real positionSeconds: backend?.positionSeconds ?? 0
    readonly property bool controlDragActive: seek.pressed
    readonly property var cascadeBands: [card]
    implicitWidth: 692
    implicitHeight: card.implicitHeight

    function clockLabel(seconds: int): string {
        return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0");
    }

    ShellTile {
        id: card
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: implicitHeight
        implicitHeight: Math.max(art.implicitHeight, details.implicitHeight) + 18
        color: AppearanceStyle.questFace(AppearanceStyle.questWell, AppearanceStyle.questAccent("media"), 0.09)
        accent: AppearanceStyle.questSeam
        RowLayout {
            anchors.fill: parent
            anchors.margins: 9
            spacing: 12
            Rectangle {
                id: art
                Layout.preferredWidth: Math.min(220, Math.round(parent.width * 0.35))
                Layout.fillHeight: true
                implicitHeight: Math.min(183, Math.round(parent.width * 0.38))
                color: AppearanceStyle.questWell
                border.width: 1
                border.color: AppearanceStyle.questSeam
                Image {
                    anchors.fill: parent
                    anchors.margins: 2
                    source: root.backend?.artPath ? "file://" + root.backend.artPath : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                ShellText {
                    anchors.centerIn: parent
                    visible: !root.backend?.artPath
                    symbol: "music_note"
                    font.pixelSize: 40
                    color: Colours.secondary
                }
            }
            ColumnLayout {
                id: details
                Layout.fillWidth: true
                spacing: 5
                ShellText {
                    text: root.backend?.activePlayer?.identity || "Media player"
                    font.pixelSize: Design.fontLabel
                    color: Colours.onSurfaceVariant
                }
                ShellText {
                    Layout.fillWidth: true
                    text: root.backend?.displayTitle || "Nothing playing"
                    font.pixelSize: Design.fontHeading
                    font.bold: true
                    elide: Text.ElideRight
                    color: Colours.onSurface
                }
                ShellText {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.backend?.displayArtist || ""
                    font.pixelSize: Design.fontLabel
                    elide: Text.ElideRight
                    color: Colours.onSurfaceVariant
                }
                Slider {
                    id: seek
                    Layout.fillWidth: true
                    implicitHeight: 18
                    from: 0
                    to: Math.max(1, root.durationSeconds)
                    value: root.positionSeconds
                    enabled: root.backend?.canSeek === true
                    Accessible.name: "Playback position"
                    onMoved: root.backend?.seekTo(Math.round(value))
                    background: Rectangle {
                        y: (seek.height - height) / 2
                        width: seek.width
                        height: 6
                        color: Colours.surfaceVariant
                        Rectangle { width: seek.visualPosition * parent.width; height: parent.height; color: AppearanceStyle.questAccent("media") }
                    }
                    handle: Rectangle {
                        x: seek.visualPosition * (seek.width - width)
                        y: (seek.height - height) / 2
                        width: 7
                        height: 12
                        color: Colours.primary
                    }
                }
                RowLayout {
                    ShellText {
                        Layout.fillWidth: true
                        readout: true
                        text: root.clockLabel(root.positionSeconds)
                        font.pixelSize: Design.fontLabel
                        color: Colours.onSurfaceVariant
                    }
                    ShellText {
                        readout: true
                        text: root.clockLabel(root.durationSeconds)
                        font.pixelSize: Design.fontLabel
                        color: Colours.onSurfaceVariant
                    }
                }
                RowLayout {
                    AtlasButton {
                        text: root.backend?.playing ? "pause" : "play_arrow"
                        font.family: Design.symbolFontFamily
                        font.pixelSize: 22
                        checked: true
                        enabled: root.backend?.hasPlayer === true
                        Accessible.name: root.backend?.playing ? "Pause" : "Play"
                        onClicked: root.backend?.playPause()
                    }
                    AtlasButton {
                        text: root.audioBackend?.masterMuted ? "volume_off" : "volume_up"
                        font.family: Design.symbolFontFamily
                        font.pixelSize: 22
                        Accessible.name: root.audioBackend?.masterMuted ? "Unmute" : "Mute"
                        onClicked: root.audioBackend?.setMasterMuted(!root.audioBackend.masterMuted)
                    }
                    AtlasButton { visible: root.width < 510; text: "Player controls"; onClicked: root.detailsRequested() }
                }
            }
        }
    }
}
