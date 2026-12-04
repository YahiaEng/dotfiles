pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool active: false
    readonly property string helper: Quickshell.env("HOME") + "/.config/hypr/scripts/atlas-recorder"
    function stop() { Quickshell.execDetached([helper, "stop"]); }
    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/atlas-recording-" +
            (Quickshell.env("WAYLAND_DISPLAY") || "default").split("/").pop()
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: probe.running = true
        onLoadFailed: root.active = false
    }
    Process {
        id: probe
        command: [root.helper, "status"]
        onExited: code => root.active = code === 0
    }
}
