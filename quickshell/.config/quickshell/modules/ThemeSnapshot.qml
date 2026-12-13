pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string directory: Quickshell.env("HOME") + "/.local/state/theme"
    readonly property var data: source.snapshot

    function refresh() {
        source.reload();
    }

    FileView {
        id: source
        property var snapshot: ({})
        blockLoading: true
        path: root.directory + "/appearance.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const snapshot = JSON.parse(text());
                if (snapshot && typeof snapshot === "object") source.snapshot = snapshot;
            } catch (error) {
                console.warn("Could not read appearance snapshot:", error);
            }
        }
    }
}
