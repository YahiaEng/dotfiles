pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Singleton {
    id: root

    readonly property string niriSocket: Quickshell.env("NIRI_SOCKET")
    readonly property bool isWeaselway: Quickshell.env("DONT_PROMPT_WSL_INSTALL") === "1"
    readonly property bool isNiri: !isWeaselway && niriSocket.length > 0
        && Quickshell.env("XDG_CURRENT_DESKTOP").split(":").includes("niri")
    readonly property bool niriInstalled: niriSessionFile.loaded
    readonly property bool niriFullscreen: isNiri
        && ToplevelManager.toplevels.values.some(window => window.activated && window.fullscreen)

    property var workspaces: []
    property var windows: []
    property var requestedWorkspace: 0
    property var singleTiledWindows: ({})
    property var floatingWindowIds: new Set()
    property var recentlyTiledWindowIds: new Set()

    onWindowsChanged: {
        if (!isNiri)
            return;
        const floating = new Set();
        for (const window of windows) {
            if (window.is_floating)
                floating.add(window.id);
            else if (floatingWindowIds.has(window.id))
                recentlyTiledWindowIds.add(window.id);
        }
        floatingWindowIds = floating;
        Qt.callLater(root.fillSingleTiledWindows);
    }

    function fillSingleTiledWindows() {
        const single = {};
        for (const window of windows) {
            if (window.is_floating || window.workspace_id == null)
                continue;
            const workspace = window.workspace_id;
            single[workspace] = single[workspace] === undefined ? window.id : null;
        }
        for (const workspace of Object.keys(single)) {
            const id = single[workspace];
            // Maximizing a floating dialog temporarily moves it into tiling.
            // Leave its width alone while the Wayland handler restores it.
            if (id !== null && id !== singleTiledWindows[workspace] && !recentlyTiledWindowIds.has(id))
                Quickshell.execDetached(["niri", "msg", "action", "set-window-width", "--id", String(id), "100%"]);
        }
        singleTiledWindows = single;
        recentlyTiledWindowIds.clear();
    }

    // Some clients ask to maximize again after their initial configure.
    // That Niri state bypasses tiling gaps. Use the Wayland handle to return
    // the exact window to its previous layout without moving focus.
    Instantiator {
        model: root.isNiri ? ToplevelManager.toplevels : null

        delegate: Connections {
            id: toplevel
            required property var modelData
            target: modelData

            function keepGaps() {
                if (target?.maximized && !target.fullscreen)
                    target.maximized = false;
            }

            function onMaximizedChanged() { Qt.callLater(toplevel.keepGaps); }
            function onFullscreenChanged() { Qt.callLater(toplevel.keepGaps); }
            Component.onCompleted: Qt.callLater(toplevel.keepGaps)
        }
    }

    FileView {
        id: niriSessionFile
        path: root.isWeaselway ? "" : "/usr/share/wayland-sessions/niri-dotfiles.desktop"
        preload: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    function workspacesFor(output) {
        return workspaces.filter(workspace => workspace.output === output)
            .sort((a, b) => a.idx - b.idx);
    }

    function focusWorkspace(id) {
        if (!workspaces.some(workspace => workspace.id === id))
            return;
        requestedWorkspace = id;
        workspaceCommand.connected = true;
    }

    function applyEvent(event) {
        if (event.WorkspacesChanged) {
            workspaces = event.WorkspacesChanged.workspaces;
        } else if (event.WorkspaceActivated) {
            const { id, focused } = event.WorkspaceActivated;
            const active = workspaces.find(workspace => workspace.id === id);
            if (!active)
                return;
            workspaces = workspaces.map(workspace => Object.assign({}, workspace, {
                is_active: workspace.output === active.output ? workspace.id === id : workspace.is_active,
                is_focused: focused ? workspace.id === id : workspace.is_focused
            }));
        } else if (event.WorkspaceUrgencyChanged) {
            const { id, urgent } = event.WorkspaceUrgencyChanged;
            workspaces = workspaces.map(workspace => workspace.id === id
                ? Object.assign({}, workspace, { is_urgent: urgent }) : workspace);
        } else if (event.WindowsChanged) {
            windows = event.WindowsChanged.windows;
        } else if (event.WindowOpenedOrChanged) {
            const window = event.WindowOpenedOrChanged.window;
            if (windows.some(current => current.id === window.id))
                windows = windows.map(current => current.id === window.id ? window : current);
            else
                windows = windows.concat(window);
        } else if (event.WindowClosed) {
            windows = windows.filter(window => window.id !== event.WindowClosed.id);
        }
    }

    Process {
        id: eventStream
        running: root.isNiri
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.applyEvent(JSON.parse(line));
                } catch (error) {
                    console.warn("Niri IPC:", error);
                }
            }
        }
        onExited: {
            root.workspaces = [];
            root.windows = [];
            if (root.isNiri)
                reconnect.restart();
        }
    }

    Timer {
        id: reconnect
        interval: 1000
        onTriggered: eventStream.running = true
    }

    // Niri's CLI accepts a monitor-local index. A stable IPC id also lets
    // a bar activate a workspace on a display which currently lacks focus.
    Socket {
        id: workspaceCommand
        path: root.niriSocket
        onConnectionStateChanged: {
            if (connected) {
                write(JSON.stringify({ Action: { FocusWorkspace: { reference: { Id: root.requestedWorkspace } } } }) + "\n");
                flush();
            }
        }
        parser: SplitParser {
            onRead: line => {
                workspaceCommand.connected = false;
                if (JSON.parse(line).Err)
                    console.warn("Niri workspace focus failed:", line);
            }
        }
    }
}
