pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string directory: home + "/Pictures/Wallpapers"
    readonly property string picker: home + "/.config/hypr/scripts/wallpaper-picker.sh"
    property var entries: []
    property var printDetails: ({})
    property var thumbnails: ({})
    property string activePath: ""
    property string applyingPath: ""
    property string catalogError: ""
    property string applyError: ""
    property bool loaded: false
    readonly property bool busy: applyingPath !== ""
    property double catalogReadAt: 0
    property bool selectionDirty: false
    signal applyFinished(string path, bool succeeded)

    // Hold only the opening fan's decoded 640px prints. There is no window
    // and no original image decoding until a picker explicitly asks for it.
    Instantiator {
        model: Math.min(9, root.entries.length)
        Image {
            required property int index
            readonly property int first: Math.max(0, root.entries.indexOf(root.activePath))
            readonly property int offset: index % 2 ? -(index + 1) / 2 : index / 2
            readonly property string entry: root.entries[(first + offset + root.entries.length) % root.entries.length] || ""
            asynchronous: true
            visible: false
            fillMode: Image.PreserveAspectCrop
            source: root.thumbnails[entry] || ""
        }
    }

    // Center and side cells share prints. Limit cold misses to two decoders,
    // putting a new selection ahead of queued offscreen requests.
    signal posterReady(string key, string uri)
    property var pending: []
    function requestPoster(tile) {
        if (firstWorker.keys.includes(tile.cacheKey) || secondWorker.keys.includes(tile.cacheKey)) return;
        // A delegate may be recycled before a decoder is free.
        if (!pending.includes(tile)) pending.push(tile);
        Qt.callLater(dispatch);
    }
    function dispatch() {
        pending = pending.filter(tile => tile && tile.waiting);
        for (const worker of [firstWorker, secondWorker]) {
            if (worker.running || worker.keys.length || !pending.length) continue;
            const index = pending.findIndex(tile => tile.priority);
            const first = pending[Math.max(0, index)];
            const batch = [first];
            // Run the selected print alone. Amortize Python startup for its neighbors.
            if (!first.priority && !first.largePoster) {
                for (const tile of pending) {
                    if (!tile.largePoster && !batch.some(t => t.entry === tile.entry)) batch.push(tile);
                    if (batch.length === 4) break;
                }
            }
            worker.keys = batch.map(tile => tile.cacheKey);
            pending = pending.filter(tile => !worker.keys.includes(tile.cacheKey));
            worker.command = [home + "/.config/hypr/scripts/atlas-wallpaper-thumb",
                "--size", first.largePoster ? "1920" : "640", "--batch"]
                .concat(batch.map(tile => directory + "/" + tile.entry));
            worker.running = true;
        }
    }
    component PosterWorker: Process {
        id: worker
        property var keys: []
        stdout: SplitParser {
            onRead: line => {
                const key = worker.keys.shift();
                if (!key) return;
                const uri = line.startsWith("file://") ? line : "";
                if (uri) root.thumbnails[key] = uri;
                root.posterReady(key, uri);
            }
        }
        onExited: {
            for (const key of keys) root.posterReady(key, "");
            keys = [];
            Qt.callLater(root.dispatch);
        }
    }
    PosterWorker { id: firstWorker }
    PosterWorker { id: secondWorker }

    function refresh() {
        if (catalog.running || (loaded && Date.now() - catalogReadAt < 10000))
            return;
        catalogError = "";
        catalog.running = true;
        catalogTimeout.restart();
    }

    function refreshActive() {
        selectionDirty = true;
        if (!busy && !catalog.running && !active.running)
            selectionRefresh.restart();
    }

    function apply(path) {
        if (!path || busy)
            return false;
        applyError = "";
        applyingPath = path;
        setter.running = true;
        return true;
    }

    FileView {
        path: root.loaded ? ThemeSnapshot.directory + "/current.jpg" : ""
        preload: false
        watchChanges: true
        printErrors: false
        onFileChanged: root.refreshActive()
    }

    Timer {
        id: catalogTimeout
        interval: 8000
        onTriggered: {
            root.catalogError = "Wallpaper catalog did not respond";
            catalog.running = false;
        }
    }

    Process {
        id: catalog
        command: [root.home + "/.config/hypr/scripts/atlas-wallpaper-thumb", "--catalog"]
        stdout: StdioCollector { id: listing }
        onExited: code => {
            catalogTimeout.stop();
            if (code === 0) {
                try {
                    const result = JSON.parse(listing.text);
                    if (!Array.isArray(result.entries) || typeof result.active !== "string")
                        throw new Error("Wallpaper catalog is incomplete");
                    if (!active.running && !root.selectionDirty)
                        root.activePath = result.active;
                    root.thumbnails = result.thumbs || ({});
                    if (result.entries.length !== root.entries.length || result.entries.some((path, i) => root.entries[i] !== path))
                        root.entries = result.entries;
                    root.catalogReadAt = Date.now();
                    root.loaded = true;
                } catch (error) {
                    root.catalogError = String(error);
                }
            } else if (!root.catalogError) {
                root.catalogError = "Could not read wallpaper catalog";
            }
            if (root.selectionDirty)
                root.refreshActive();
        }
    }

    Timer {
        id: selectionRefresh
        interval: 75
        onTriggered: {
            if (root.busy || catalog.running || active.running)
                return;
            root.selectionDirty = false;
            active.running = true;
        }
    }

    Process {
        id: active
        command: [root.picker, "--active"]
        stdout: StdioCollector { id: selected }
        onExited: code => {
            if (code === 0 && !root.selectionDirty)
                root.activePath = selected.text.trim();
            if (root.selectionDirty)
                root.refreshActive();
        }
    }

    Process {
        id: setter
        command: [root.picker, "--set", root.applyingPath]
        stderr: StdioCollector { id: errorOutput }
        onExited: code => {
            const path = root.applyingPath;
            root.applyingPath = "";
            if (code !== 0)
                root.applyError = errorOutput.text.trim().split("\n").filter(Boolean).pop()
                    || "Could not set wallpaper";
            root.refreshActive();
            root.applyFinished(path, code === 0);
        }
    }
}
