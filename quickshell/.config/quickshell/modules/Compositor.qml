pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Singleton {
    id: root
    property var casts: []
    property string shareTarget: ""

    readonly property string niriSocket: Quickshell.env("NIRI_SOCKET")
    readonly property bool isWeaselway: Quickshell.env("DONT_PROMPT_WSL_INSTALL") === "1"
    readonly property bool isNiri: !isWeaselway && niriSocket.length > 0
        && Quickshell.env("XDG_CURRENT_DESKTOP").split(":").includes("niri")
    readonly property var desktops: Quickshell.env("XDG_CURRENT_DESKTOP").toLowerCase().split(":")
    readonly property bool isMango: !isWeaselway && desktops.includes("mango")
    readonly property bool isUmbriel: !isWeaselway && desktops.includes("umbriel")
    property bool nativeWindowLens: false
    readonly property bool externalWorkspaces: isNiri || isMango || isUmbriel
    readonly property string sessionName: isMango ? "Mango" : isUmbriel ? "Umbriel" : isNiri ? "Niri" : "Hyprland"
    readonly property bool niriInstalled: niriSessionFile.loaded
    readonly property bool niriFullscreen: isNiri
        && ToplevelManager.toplevels.values.some(window => window.activated && window.fullscreen)

    property string focusedOutputName: ""
    readonly property string keyboardOutputName: isNiri ? (workspaces.find(ws => ws.is_focused)?.output ?? "")
        : externalWorkspaces ? focusedOutputName : (Hyprland.focusedMonitor?.name ?? "")

    property string umbrielOutputLayout: ""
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

    FileView { id: mangoEntry; path: "/usr/share/wayland-sessions/mango-atlas.desktop"; preload: true; printErrors: false }
    FileView { id: umbrielEntry; path: "/usr/share/wayland-sessions/umbriel-atlas.desktop"; preload: true; printErrors: false }
    readonly property bool alternateSessionInstalled: niriInstalled || mangoEntry.loaded || umbrielEntry.loaded

    function fullscreenOn(output) {
        if (isMango || isUmbriel) return windows.some(w => w.fullscreen && w.visible && w.output === output?.name);
        if (!output) return false;
        if (!isNiri) return !!Hyprland.monitorFor(output)?.activeWorkspace?.hasFullscreen;
        const active = workspacesFor(output.name).find(ws => ws.is_active);
        if (!active) return false;
        return ToplevelManager.toplevels.values.some(t => t.fullscreen && t.screens.includes(output)
            && (t.activated || windows.some(w => w.workspace_id === active.id && w.title === t.title && w.app_id === t.appId)));
    }

    // The layer may be shifted by a compositor's exclusive zones. Only pause
    // background artwork if a single window covers every possible origin.
    function coversDesktopCard(output, layerWidth, layerHeight, x, y, width, height) {
        if (!output || isNiri) return false;
        const left = output.x + x, top = output.y + y;
        const right = left + width + Math.max(0, output.width - layerWidth);
        const bottom = top + height + Math.max(0, output.height - layerHeight);
        function covers(wx, wy, ww, wh) {
            return wx <= left && wy <= top && wx + ww >= right && wy + wh >= bottom;
        }
        if (isMango || isUmbriel)
            return windows.some(w => w.visible && w.output === output.name && covers(w.x, w.y, w.width, w.height));
        return (Hyprland.monitorFor(output)?.activeWorkspace?.toplevels.values || []).some(t => {
            const w = t.lastIpcObject;
            return w?.at && w?.size && covers(w.at[0], w.at[1], w.size[0], w.size[1]);
        });
    }

    function overlapsBottom(output, width, depth) {
        if (!output) return false;
        if (isNiri) return true; // Niri's IPC exposes column-relative layout, not screen rectangles.
        const left = output.x + (output.width - width) / 2;
        const top = output.y + output.height - depth;
        function intersects(x, y, w, h) {
            return x < left + width && x + w > left && y < top + depth && y + h > top;
        }
        if (isMango || isUmbriel)
            return windows.some(w => w.visible && w.output === output.name && intersects(w.x, w.y, w.width, w.height));
        const monitor = Hyprland.monitorFor(output);
        return (monitor?.activeWorkspace?.toplevels.values || []).some(t => {
            const win = t.lastIpcObject;
            return win?.at && win?.size && intersects(win.at[0], win.at[1], win.size[0], win.size[1]);
        });
    }

    function applySnapshot(msg) {
        if (isUmbriel && msg.event === "screencast") {
            shareTarget = msg.data.output || (msg.data.kind === "follow_output" ? focusedOutputName : "");
        } else if (isMango && msg.monitors) {
            focusedOutputName = msg.monitors.find(output => output.active)?.name ?? "";
        } else if (isUmbriel && msg.event === "outputs") {
            focusedOutputName = msg.data.find(output => output.focused)?.name ?? "";
            const layout = JSON.stringify(msg.data.filter(o => o.enabled)
                .map(o => [o.name, o.config_name]).sort((a, b) => a[0].localeCompare(b[0])));
            if (layout !== umbrielOutputLayout) {
                umbrielOutputLayout = layout;
                Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/umbriel-workspaces"]);
            }
        } else if (isMango && msg.all_tags) {
            const tags = [];
            for (const monitor of msg.all_tags)
                for (const t of monitor.tags)
                    tags.push({id:t.index, idx:t.index, output:monitor.monitor, is_active:t.is_active,
                               is_urgent:t.is_urgent, occupied:t.client_count > 0});
            workspaces = tags;
        } else if (isMango && msg.clients) {
            windows = msg.clients.map(w => ({id:w.id, app_id:w.appid, title:w.title, output:w.monitor, tags:w.tags,
                x:w.x, y:w.y, width:w.width, height:w.height, fullscreen:w.is_fullscreen, visible:w.is_visible}));
        } else if (isUmbriel && msg.event === "workspaces") {
            focusedOutputName = msg.data.find(workspace => workspace.focused)?.output ?? focusedOutputName;
            workspaces = msg.data.map(w => ({id:w.id, idx:w.index, name:w.named ? w.name : "", output:w.output, is_active:w.active,
                is_urgent:w.urgent, occupied:w.occupied}));
        } else if (isUmbriel && msg.event === "windows") {
            windows = msg.data.map(w => ({id:w.id, app_id:w.app_id, title:w.title, workspace_id:w.workspace, output:w.output,
                x:w.x, y:w.y, width:w.w, height:w.h, fullscreen:w.fullscreen, visible:w.visible}));
        }
    }

    Instantiator {
        model: root.isMango ? [["mmsg","watch","all-tags"],["mmsg","watch","all-clients"]]
            : root.isUmbriel ? [["umbriel","subscribe","workspaces,windows,outputs,screencast"]] : []
        delegate: Process {
            id: feed
            required property var modelData
            command: modelData
            running: true
            stdout: SplitParser { onRead: line => {
                try { root.applySnapshot(JSON.parse(line)); } catch (error) { console.warn(root.sessionName, error); }
            } }
            onExited: {
                if (root.isUmbriel || modelData.includes("all-tags")) root.workspaces = [];
                if (root.isUmbriel || modelData.includes("all-clients")) root.windows = [];
                retry.restart();
            }
            property Timer retryTimer: Timer { id: retry; interval: 1000; onTriggered: feed.running = true }
        }
    }

    Instantiator {
        model: root.isMango && Quickshell.screens.length > 1 ? 1 : 0
        delegate: Process {
            id: monitorFeed
            running: true
            command: ["mmsg", "watch", "all-monitors"]
            stdout: SplitParser { onRead: line => {
                try { root.applySnapshot(JSON.parse(line)); } catch (error) { console.warn("Mango outputs:", error); }
            } }
            onExited: monitorRetry.restart()
            property Timer retryTimer: Timer { id: monitorRetry; interval: 1000; onTriggered: monitorFeed.running = true }
        }
    }

    function workspacesFor(output) {
        return workspaces.filter(workspace => workspace.output === output)
            .sort((a, b) => a.idx - b.idx);
    }

    // Umbriel can append an evacuated workspace with the same name as a
    // local one after unplugging a display. Only the native position owns
    // the digit. Keep the evacuated windows reachable as an extra slot.
    readonly property var workspaceNumbers: {
        const numbers = {};
        if (!isNiri && !isUmbriel) return numbers;
        const reserved = new Set();
        const nextExtra = new Map();
        for (const ws of workspaces.slice().sort((a, b) => a.idx - b.idx)) {
            const match = /^atlas-([1-9])$/.exec(ws.name ?? "");
            const pin = ws.name === "ai" ? 10 : (match ? Number(match[1]) : 0);
            const key = ws.output + "/" + pin;
            if (pin && !reserved.has(key)) {
                numbers[ws.id] = pin;
                reserved.add(key);
            } else {
                const number = nextExtra.get(ws.output) ?? 11;
                numbers[ws.id] = number;
                nextExtra.set(ws.output, number + 1);
            }
        }
        return numbers;
    }

    function workspaceNumber(ws) {
        return isMango ? ws.idx : (workspaceNumbers[ws.id] ?? 0);
    }

    function workspaceLabel(ws) {
        const number = workspaceNumber(ws);
        if (number === 10) return "AI workspace";
        if (number > 10 && ws.name === "ai") return "AI workspace · " + number;
        if (number > 10 && ws.name && !/^atlas-[1-9]$/.test(ws.name)) return ws.name;
        return "Workspace " + number;
    }

    function barWorkspaces(output) {
        const local = workspacesFor(output);
        // Niri names are global. A numbered button on another output follows
        // the destination there, just like the corresponding Super shortcut.
        const candidates = isNiri ? local.concat(workspaces.filter(ws =>
            ws.output !== output && workspaceNumber(ws) <= 10)) : local;
        return candidates.filter(ws => {
            const number = workspaceNumber(ws);
            if (number === 10 || (number > 0 && number <= 6)) return true;
            if (ws.output !== output) return false;
            return ws.is_active || ws.is_urgent || ws.occupied || (number > 10 && ws.name)
                || (isNiri && windows.some(window => window.workspace_id === ws.id));
        }).sort((a, b) => workspaceNumber(a) - workspaceNumber(b));
    }

    function focusWindow(id) {
        if (isNiri) Quickshell.execDetached(["niri", "msg", "action", "focus-window", "--id", String(id)]);
        else if (isUmbriel) Quickshell.execDetached(["umbriel", "msg", "window-focus", String(id)]);
        else if (isMango) Quickshell.execDetached(["mmsg", "dispatch", "focusid", "client," + id]);
    }

    function focusWorkspace(id, output) {
        if (isMango || isUmbriel) {
            const space = workspacesFor(output).find(ws => ws.id === id);
            if (space) Quickshell.execDetached(isMango ? ["mmsg", "dispatch", "viewcrossmon," + space.idx + "," + output]
                : ["umbriel", "msg", "workspace-switch", String(space.idx), "--output", output]);
            return;
        }
        if (!workspaces.some(workspace => workspace.id === id))
            return;
        requestedWorkspace = id;
        workspaceCommand.connected = true;
    }

    function applyEvent(event) {
        if (event.CastsChanged) casts = event.CastsChanged.casts;
        else if (event.CastStartedOrChanged) {
            const cast = event.CastStartedOrChanged.cast;
            casts = casts.filter(c => c.stream_id !== cast.stream_id).concat(cast);
        } else if (event.CastStopped) casts = casts.filter(c => c.stream_id !== event.CastStopped.stream_id);
        else if (event.WorkspacesChanged) {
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
            root.casts = [];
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
