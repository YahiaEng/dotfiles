pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string helper: Quickshell.env("HOME") + "/.config/hypr/scripts/atlas-greeter"
    property var options: []
    property string activeTheme: ""
    property bool available: false
    property string error: ""
    readonly property bool busy: applyTheme.running
    property bool authorizationRequested: false
    readonly property bool authorizing: busy && authorizationRequested

    function refresh() {
        if (!catalog.running)
            catalog.running = true;
    }

    function select(value) {
        if (!available || busy || (activeTheme === value && value !== "atlas-appearance"))
            return;
        error = "";
        authorizationRequested = false;
        applyTheme.command = [helper, "--graphical", value];
        applyTheme.running = true;
    }

    Process {
        id: catalog
        command: [root.helper, "--catalog"]
        stdout: StdioCollector { id: result }
        onExited: code => {
            if (code !== 0) {
                root.available = false;
                root.error = "Could not read the login themes.";
                return;
            }
            const state = JSON.parse(result.text);
            const wasAvailable = root.available;
            if (!root.options.length)
                root.options = state.options;
            root.activeTheme = state.active;
            root.available = state.available && state.graphical;
            if (!state.available)
                root.error = "Qt 6 SDDM is unavailable.";
            else if (!state.graphical)
                root.error = "Set up graphical login theme switching with the dotfiles installer.";
            else if (!wasAvailable)
                root.error = "";
        }
    }

    Process {
        id: applyTheme
        environment: ({ "SHELL": null })
        stdout: SplitParser {
            onRead: line => {
                if (line === "authorization-requested")
                    root.authorizationRequested = true;
            }
        }
        stderr: StdioCollector { id: applyError }
        onExited: code => {
            if (code === 126)
                root.error = "Login theme change cancelled.";
            else if (code !== 0)
                root.error = applyError.text.trim() || "Could not change the login theme.";
            root.refresh();
        }
    }
}
