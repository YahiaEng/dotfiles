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
