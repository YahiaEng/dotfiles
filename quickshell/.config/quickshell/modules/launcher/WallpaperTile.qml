import QtQuick
import QtQuick.Window
import Quickshell.Io
import ".."
import "../dashboard"

Item {
    id: tile
    required property var pickerView
    required property string modelData
    required property int index
    property bool galleryTile: false
    readonly property bool paperPrint: galleryTile && AppearanceStyle.paper
    readonly property real skew: galleryTile && !paperPrint ? 0.33 : 0
    readonly property bool chosen: tile.pickerView.selection === modelData
    readonly property bool movingImage: galleryTile && chosen && modelData === pickerView.settledSelection
        && !tile.pickerView.gridMode && !tile.pickerView.posterOnly && modelData.includes("/live/")
    readonly property bool videoEntry: /\.(mp4|webm|mkv|mov|avi|m4v)$/i.test(modelData)
    readonly property bool liveEntry: modelData.includes("/live/")
    readonly property string themeName: pickerView.themeLabel(pickerView.themeOf(modelData)) || "Unsorted"
    readonly property string filename: modelData.split("/").pop()
    readonly property bool largePoster: galleryTile && liveEntry
    readonly property string cacheKey: largePoster ? "1920/" + modelData : modelData
    property url thumb: ""
    property bool thumbnailFailed: false
    function loadThumbnail() {
        if (!pickerView || !modelData) return;
        thumb = pickerView.cachedThumbs[cacheKey] || "";
        if (thumb.toString() || thumbnail.running) return;
        thumbnail.entry = cacheKey;
        thumbnail.command = [pickerView.home + "/.config/hypr/scripts/atlas-wallpaper-thumb", "--size", largePoster ? "1920" : "640", pickerView.pathFor(modelData)];
        thumbnail.running = true;
    }
    Component.onCompleted: loadThumbnail()
    onModelDataChanged: {
        thumbnailFailed = false;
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
                if (entry === tile.cacheKey) tile.thumb = uri;
            } else if (entry === tile.cacheKey) {
                tile.thumbnailFailed = true;
            }
            if (entry !== tile.cacheKey) Qt.callLater(tile.loadThumbnail);
        }
    }
    Loader {
        id: printFrame
        anchors.fill: parent
        anchors.margins: 2
        active: tile.paperPrint
        sourceComponent: PaperFrame {
            readonly property real captionHeight: printCaption.implicitHeight
            edge: tile.chosen ? Colours.primary : Colours.outline
            stroke: tile.chosen ? 2 : 1
            ShellText {
                id: printCaption
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 4; bottomMargin: 5 }
                visible: tile.chosen
                horizontalAlignment: Text.AlignHCenter
                fontRole: "readout"
                text: tile.filename.replace(/\.[^.]+$/, "")
                elide: Text.ElideMiddle
                color: Colours.onSurface
            }
        }
    }
    Rectangle {
        id: frame
        anchors.fill: parent
        anchors.margins: tile.paperPrint ? 9 : tile.galleryTile ? 1 : 6
        anchors.bottomMargin: tile.paperPrint ? (printFrame.item?.captionHeight ?? 0) + 12
            : tile.galleryTile ? 1 : caption.height + 6
        clip: true
        color: tile.galleryTile && still.status !== Image.Ready ? "transparent" : Colours.surfaceVariant
        transform: Matrix4x4 {
            matrix: Qt.matrix4x4(1, -tile.skew, 0, frame.height * tile.skew / 2,
                                 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
        }
        Image {
            id: still
            anchors.fill: parent
            anchors.leftMargin: tile.skew ? -frame.height * 0.17 : 0
            anchors.rightMargin: anchors.leftMargin
            // Do not race the thumbnail helper with a second decode of an 8K original.
            source: tile.thumb.toString() || (tile.thumbnailFailed && !tile.liveEntry
                ? tile.pickerView.fileUrl(tile.pickerView.pathFor(tile.modelData)) : "")
            sourceSize.width: tile.largePoster ? 1920 : tile.galleryTile ? 640 : 360
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            transform: Matrix4x4 {
                id: unskew
                matrix: Qt.matrix4x4(1, tile.skew, 0, -frame.height * tile.skew / 2,
                                     0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
            }
        }
        Image {
            anchors.fill: still
            transform: Matrix4x4 { matrix: unskew.matrix }
            source: tile.galleryTile && tile.chosen && !tile.liveEntry
                && tile.modelData === tile.pickerView.settledSelection
                ? tile.pickerView.fileUrl(tile.pickerView.pathFor(tile.modelData)) : ""
            // Only the expanded card needs more detail than the cached thumbnail.
            sourceSize.width: Math.ceil((tile.pickerView.posterWidth
                + tile.pickerView.posterHeight * (tile.skew ? 0.34 : 0)) * Screen.devicePixelRatio)
            sourceSize.height: Math.ceil(tile.pickerView.posterHeight * Screen.devicePixelRatio)
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
        }
        Loader {
            active: tile.movingImage
            anchors.fill: parent
            anchors.leftMargin: still.anchors.leftMargin
            anchors.rightMargin: anchors.leftMargin
            transform: Matrix4x4 { matrix: unskew.matrix }
            sourceComponent: tile.videoEntry ? videoComponent : animatedComponent
        }
        Component {
            id: videoComponent
            Loader {
                source: "../WallpaperVideo.qml"
                onLoaded: item.mediaSource = Qt.binding(() => tile.movingImage && tile.videoEntry ? tile.pickerView.fileUrl(tile.pickerView.pathFor(tile.modelData)) : "")
            }
        }
        Component {
            id: animatedComponent
            AnimatedImage {
                asynchronous: true
                cache: false
                fillMode: Image.PreserveAspectCrop
                source: tile.movingImage && !tile.videoEntry ? tile.pickerView.fileUrl(tile.pickerView.pathFor(tile.modelData)) : ""
            }
        }
        Rectangle {
            visible: !tile.galleryTile
            x: 5; y: 5
            width: Math.min(parent.width - 10, chipText.implicitWidth + 12)
            height: chipText.implicitHeight + 5
            radius: 4
            color: Qt.alpha(Colours.surface, 0.94)
            ShellText {
                id: chipText
                anchors.centerIn: parent
                width: Math.min(implicitWidth, parent.width - 8)
                text: tile.themeName
                elide: Text.ElideRight
                font.pixelSize: 12
                color: Colours.onSurface
            }
        }
        HoverHandler { id: galleryHover; enabled: tile.galleryTile }
        ThemedToolTip { visible: galleryHover.hovered; text: tile.themeName + " · " + tile.filename }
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
            text: (tile.pickerView.favorites.includes(tile.modelData) ? "★ " : "") + tile.filename
        }
    }
    TapHandler {
        parent: tile.galleryTile ? frame : tile
        onTapped: tile.pickerView.currentIndex = tile.index
        onDoubleTapped: tile.pickerView.activate()
    }
}
