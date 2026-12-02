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
    readonly property bool movingImage: galleryTile && chosen && !tile.pickerView.gridMode && !tile.pickerView.posterOnly && modelData.includes("/live/")
    readonly property bool liveEntry: modelData.includes("/live/")
    property url thumb: ""
    function loadThumbnail() {
        if (!pickerView || !modelData) return;
        thumb = pickerView.cachedThumbs[modelData] || "";
        if (thumb.toString() || thumbnail.running) return;
        thumbnail.entry = modelData;
        thumbnail.command = [pickerView.home + "/.config/hypr/scripts/atlas-wallpaper-thumb", pickerView.pathFor(modelData)];
        thumbnail.running = true;
    }
    Component.onCompleted: loadThumbnail()
    onModelDataChanged: {
        thumb = "";
        Qt.callLater(loadThumbnail);
    }
    Process {
        id: thumbnail
        property string entry
        stdout: StdioCollector { id: poster }
        onExited: code => {
            const uri = poster.text.trim();
            if (code === 0 && uri && tile.pickerView) {
                tile.pickerView.cachedThumbs[entry] = uri;
                if (entry === tile.modelData) tile.thumb = uri;
            }
            if (entry !== tile.modelData) Qt.callLater(tile.loadThumbnail);
        }
    }
    Rectangle {
        id: frame
        anchors.fill: parent
        anchors.margins: tile.galleryTile ? 1 : 6
        anchors.bottomMargin: tile.galleryTile ? 1 : caption.height + 6
        clip: true
        color: Colours.surfaceVariant
        transform: Matrix4x4 {
            matrix: Qt.matrix4x4(1, tile.galleryTile ? -0.33 : 0, 0, tile.galleryTile ? frame.height * 0.165 : 0,
                                 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
        }
        Image {
            anchors.fill: parent
            anchors.leftMargin: tile.galleryTile ? -frame.height * 0.17 : 0
            anchors.rightMargin: anchors.leftMargin
            source: !tile.liveEntry && (!tile.thumb.toString() || (tile.galleryTile && tile.chosen))
                ? tile.pickerView.fileUrl(tile.pickerView.pathFor(tile.modelData)) : tile.thumb
            sourceSize.width: tile.galleryTile && tile.chosen ? Math.min(1920, Math.ceil(tile.pickerView.width * 0.52)) : 360
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            transform: Matrix4x4 {
                matrix: Qt.matrix4x4(1, tile.galleryTile ? 0.33 : 0, 0, tile.galleryTile ? -frame.height * 0.165 : 0,
                                     0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
            }
        }
        Loader {
            active: tile.movingImage
            anchors.fill: parent
            anchors.leftMargin: -frame.height * 0.17
            anchors.rightMargin: anchors.leftMargin
            transform: Matrix4x4 {
                matrix: Qt.matrix4x4(1, 0.33, 0, -frame.height * 0.165,
                                     0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
            }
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
            border.width: tile.chosen && !tile.galleryTile ? 2 : 0
            border.color: Colours.primary
        }
    }
    Rectangle {
        id: caption
        visible: !tile.galleryTile
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(0, parent.width - 12)
        height: captionText.implicitHeight + 4
        radius: 3
        color: tile.chosen ? Colours.primary : Colours.surfaceContainerHigh
        ShellText {
            id: captionText
            anchors.centerIn: parent
            width: Math.max(0, parent.width - 8)
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
            color: tile.chosen ? Colours.onPrimary : Colours.onSurface
            text: (tile.pickerView.favorites.includes(tile.modelData) ? "★ " : "") + tile.modelData
        }
    }
    TapHandler {
        parent: tile.galleryTile ? frame : tile
        onTapped: tile.pickerView.currentIndex = tile.index
        onDoubleTapped: tile.pickerView.activate()
    }
}
