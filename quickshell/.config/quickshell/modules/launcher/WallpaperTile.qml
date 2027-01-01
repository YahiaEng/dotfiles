import QtQuick
import ".."

// One image life cycle for the film, grid, search results and inspection.
Item {
    id: tile
    required property var picker
    required property string entry
    property bool detailed: false
    property bool priority: detailed
    readonly property bool settled: detailed && entry !== "" && entry === picker.settledSelection
    readonly property bool live: entry.includes("/live/")
    readonly property bool video: /\.(mp4|webm|mkv|mov|avi|m4v)$/i.test(entry)
    readonly property url original: entry ? picker.fileUrl(picker.pathFor(entry)) : ""
    readonly property bool largePoster: settled && live && picker.posterOnly && picker.inspecting
    readonly property string cacheKey: largePoster ? "1920/" + entry : entry
    property url poster: ""
    property bool failed: false
    clip: true

    property bool waiting: false
    function loadPoster() {
        if (!entry || !picker) return;
        const cached = WallpaperLibrary.thumbnails[cacheKey];
        if (cached) {
            waiting = false;
            poster = cached;
            return;
        }
        waiting = true;
        WallpaperLibrary.requestPoster(tile);
    }
    onPriorityChanged: if (priority && waiting) Qt.callLater(loadPoster)
    // A recycled frame's entry can change before its derived key. Read the
    // cache only once the new key itself has been published.
    onCacheKeyChanged: {
        failed = false;
        waiting = false;
        poster = WallpaperLibrary.thumbnails[cacheKey] || (largePoster ? WallpaperLibrary.thumbnails[entry] : "") || "";
        if (cacheKey && !WallpaperLibrary.thumbnails[cacheKey]) Qt.callLater(loadPoster);
    }
    Component.onCompleted: loadPoster()

    Connections {
        enabled: tile.waiting
        target: WallpaperLibrary
        function onPosterReady(key, uri) {
            if (key !== tile.cacheKey) return;
            tile.waiting = false;
            if (uri) tile.poster = uri;
            else if (!tile.poster.toString()) tile.failed = true;
        }
    }

    Image {
        anchors.fill: parent
        source: tile.failed ? "" : tile.poster
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        onStatusChanged: if (status === Image.Error) tile.failed = true
    }
    Image {
        anchors.fill: parent
        // The small cached print already covers a normal 1× film frame.
        source: !tile.live && (tile.failed || (tile.settled && (tile.picker.inspecting
            || Math.max(width, height) * Screen.devicePixelRatio > 640))) ? tile.original : ""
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
