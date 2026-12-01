pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string helper: "/usr/local/bin/arch-checkpoint"
    property var catalog: ({checkpoints: [], days: 30, pending: ""})
    property bool available: false
    readonly property bool busy: action.running
    property string message: ""

    function refresh() {
        if (!probe.running)
            probe.running = true;
    }

    function apply(args) {
        if (!available || busy)
            return;
        message = "";
        action.command = ["pkexec", helper].concat(args);
        action.running = true;
    }

    Process {
        id: probe
        command: ["sh", "-c", "test -x \"$1\" || exit 127; exec \"$1\" status", "checkpoint-status", root.helper]
        stdout: StdioCollector { id: result }
        stderr: StdioCollector { id: probeError }
        onExited: code => {
            if (code === 0) {
                try {
                    const catalog = JSON.parse(result.text);
                    if (JSON.stringify(catalog) !== JSON.stringify(root.catalog))
                        root.catalog = catalog;
                    root.available = true;
                    return;
                } catch (error) {
                    root.message = "Could not read the checkpoint list.";
                }
            } else if (code !== 127) {
                root.message = probeError.text.trim() || "Could not read checkpoint storage.";
            }
            root.available = false;
        }
    }

    Process {
        id: action
        environment: ({ "SHELL": null })
        stderr: StdioCollector { id: actionError }
        onExited: code => {
            root.message = code === 0 ? "" : (actionError.text.trim() || "Action cancelled or failed.");
            root.refresh();
        }
    }
}
