import QtQuick
import QtMultimedia
import Quickshell.Io
import ".."
import "../dashboard"

Item {
    id: tile
    required property var pickerView
    required property string modelData
    required property int index
    property bool galleryTile: false
    readonly property bool chosen: tile.pickerView.selection === modelData
    readonly property bool movingImage: galleryTile && PathView.isCurrentItem && chosen && !tile.pickerView.gridMode && !tile.pickerView.posterOnly && modelData.includes("/live/")
    property url thumb: pickerView.cachedThumbs[modelData] || ""
    Process {
        id: thumbnail
        command: [tile.pickerView.home + "/.config/hypr/scripts/atlas-wallpaper-thumb", tile.pickerView.pathFor(tile.modelData)]
        Component.onCompleted: if (!tile.thumb.toString())
            running = true
        stdout: StdioCollector {
            onStreamFinished: tile.thumb = text.trim()
        }
    }
    Rectangle {
        id: frame
        anchors {
            top: parent.top
            bottom: caption.top
            left: parent.left
            right: parent.right
            margins: 9
        }
        clip: true
        color: Colours.surfaceVariant
        transform: Matrix4x4 {
            matrix: Qt.matrix4x4(1, tile.galleryTile ? -0.09 : 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
        }
        Image {
            anchors.fill: parent
            anchors.leftMargin: -frame.height * 0.1
            source: tile.thumb
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            transform: Matrix4x4 {
                matrix: Qt.matrix4x4(1, tile.galleryTile ? 0.09 : 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
            }
        }
        Loader {
            active: tile.movingImage
            anchors.fill: parent
            sourceComponent: /\.(mp4|webm|mkv|mov|avi|m4v)$/i.test(tile.modelData) ? videoComponent : animatedComponent
        }
        Component {
            id: videoComponent
            VideoOutput {
                id: output
                fillMode: VideoOutput.PreserveAspectCrop
                MediaPlayer {
                    source: tile.pickerView.fileUrl(tile.pickerView.pathFor(tile.modelData))
                    videoOutput: output
                    audioOutput: null
                    loops: MediaPlayer.Infinite
                    autoPlay: true
                }
            }
        }
        Component {
            id: animatedComponent
            AnimatedImage {
                asynchronous: true
                cache: false
                fillMode: Image.PreserveAspectCrop
                source: tile.pickerView.fileUrl(tile.pickerView.pathFor(tile.modelData))
            }
        }
        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: tile.chosen ? 2 : 0
            border.color: Colours.primary
        }
    }
    ShellText {
        id: caption
        anchors.bottom: parent.bottom
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideMiddle
        color: tile.chosen ? Colours.onSurface : Colours.onSurfaceVariant
        text: (tile.pickerView.favorites.includes(tile.modelData) ? "★ " : "") + tile.modelData
    }
    TapHandler {
        onTapped: tile.pickerView.currentIndex = tile.index
        onDoubleTapped: tile.pickerView.activate()
    }
}
