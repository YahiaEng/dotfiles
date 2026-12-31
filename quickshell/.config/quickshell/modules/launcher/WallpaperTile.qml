import QtQuick
import Quickshell.Io
import ".."

// One image life cycle for the film, grid, search results and inspection.
Item {
    id: tile
    required property var picker
    required property string entry
    property bool detailed: false
    readonly property bool settled: detailed && entry !== "" && entry === picker.settledSelection
    readonly property bool live: entry.includes("/live/")
    readonly property bool video: /\.(mp4|webm|mkv|mov|avi|m4v)$/i.test(entry)
    readonly property url original: entry ? picker.fileUrl(picker.pathFor(entry)) : ""
    readonly property bool largePoster: settled && live && picker.posterOnly && picker.inspecting
    readonly property string cacheKey: largePoster ? "1920/" + entry : entry
    property url poster: ""
    property bool failed: false
    clip: true

    function loadPoster() {
        if (!entry || !picker) return;
        const cached = WallpaperLibrary.thumbnails[cacheKey];
        if (cached) {
            poster = cached;
            return;
        }
        if (thumbnail.running) return;
        thumbnail.pending = cacheKey;
        thumbnail.command = [picker.helper, "--size", largePoster ? "1920" : "640", picker.pathFor(entry)];
        thumbnail.running = true;
    }
    onLargePosterChanged: Qt.callLater(loadPoster)
    onEntryChanged: {
        failed = false;
        poster = "";
        Qt.callLater(loadPoster);
    }
    Component.onCompleted: loadPoster()

    Process {
        id: thumbnail
        property string pending
        stdout: StdioCollector { id: result }
        onExited: code => {
            const uri = result.text.trim();
            if (!code && uri) WallpaperLibrary.thumbnails[pending] = uri;
            if (pending !== tile.cacheKey) Qt.callLater(tile.loadPoster);
            else if (!code && uri) tile.poster = uri;
            else if (!tile.poster.toString()) tile.failed = true;
        }
    }

    Image {
        anchors.fill: parent
        source: tile.failed ? "" : tile.poster
        retainWhileLoading: tile.largePoster
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        onStatusChanged: if (status === Image.Error) tile.failed = true
    }
    Image {
        anchors.fill: parent
        source: !tile.live && (tile.settled || tile.failed) ? tile.original : ""
        sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
        sourceSize.height: Math.ceil(height * Screen.devicePixelRatio)
        asynchronous: true
        autoTransform: true
        fillMode: Image.PreserveAspectCrop
    }
    Loader {
        anchors.fill: parent
        active: tile.live && tile.settled && !tile.picker.posterOnly
        sourceComponent: tile.video ? movie : animation
        Component {
            id: movie
            Loader {
                source: "../WallpaperVideo.qml"
                onLoaded: item.mediaSource = Qt.binding(() => tile.original)
            }
        }
        Component {
            id: animation
            AnimatedImage {
                asynchronous: true
                cache: false
                fillMode: Image.PreserveAspectCrop
                source: tile.original
            }
        }
    }
}
