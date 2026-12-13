import QtQuick
import Quickshell
import Quickshell.Io
import "../../filepicker"

Item {
    id: chooser

    required property var settingsState
    property alias title: fallback.title
    property alias startPath: fallback.startPath
    property alias filterLabel: fallback.filterLabel
    property alias nameFilters: fallback.nameFilters
    property alias selectDirectories: fallback.selectDirectories
    property bool portalPending: false

    signal accepted(string path)

    visible: false

    function open(): void {
        if (portalPending || fallback.active)
            return;
        portalPending = true;
        const helper = Quickshell.env("HOME") + "/.config/hypr/scripts/portal-file-chooser.py";
        const mode = selectDirectories ? ["--directory"] : [];
        portal.command = ["python3", helper].concat(mode, ["--", title, startPath, filterLabel], nameFilters);
        portal.running = true;
    }

    function finish(reply): void {
        if (!portalPending)
            return;
        portalPending = false;
        if (reply.status === "accepted")
            accepted(reply.path);
        else if (reply.status !== "cancelled")
            fallback.open();
    }

    Binding {
        target: chooser.settingsState
        property: "fileChooserOpen"
        value: true
        when: chooser.portalPending
    }

    Binding {
        target: chooser.settingsState
        property: "extraGrabWindows"
        value: fallback.item ? [fallback.item] : []
        when: fallback.item !== null
    }

    Process {
        id: portal

        stdout: StdioCollector { id: response }
        onExited: code => {
            let reply = {};
            if (code === 0) {
                try {
                    reply = JSON.parse(response.text);
                } catch (error) {
                    console.warn("Settings file chooser:", error);
                }
            }
            chooser.finish(reply);
        }
        onRunningChanged: {
            if (!running && chooser.portalPending)
                Qt.callLater(chooser.finish, {});
        }
    }

    FilePicker {
        id: fallback
        onAccepted: path => chooser.accepted(path)
    }
}
