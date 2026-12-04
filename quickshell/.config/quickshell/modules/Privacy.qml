pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    property var objects: ({})
    property var links: []
    property bool hyprSharing: false
    readonly property var captures: {
        const result = links.slice();
        if (!result.some(row => row.kind === "Screen share")) {
            for (const cast of Compositor.casts) {
                if (!cast.target?.Nothing)
                    result.push({kind: "Screen share", app: "", device: cast.target?.Output?.name || ""});
            }
            if (hyprSharing)
                result.push({kind: "Screen share", app: "", device: ""});
        }
        return result;
    }

    Connections {
        target: Hyprland
        enabled: !Compositor.externalWorkspaces && !Compositor.isNiri
        function onRawEvent(event) {
            if (event.name === "screencast")
                root.hyprSharing = event.data.split(",")[0] === "1";
        }
    }
    function update(batch) {
        for (const obj of batch) {
            if (!obj.type && !obj.info) {
                delete objects[obj.id];
                continue;
            }
            if (obj.type && !/:(Node|Link|Client|Device)$/.test(obj.type)) continue;
            const old = objects[obj.id] || {};
            const props = Object.assign({}, old.props, obj.info?.props);
            objects[obj.id] = Object.assign({}, old, {type: obj.type || old.type, props},
                obj.info?.state === undefined ? {} : {state: obj.info.state},
                obj.info?.["output-node-id"] === undefined ? {} :
                {source: obj.info["output-node-id"], sink: obj.info["input-node-id"]});
        }
        const seen = new Set(), rows = [];
        for (const link of Object.values(objects)) {
            if (link.state !== "active" || link.source === undefined) continue;
            const src = objects[link.source]?.props, sink = objects[link.sink]?.props;
            if (!src || !sink) continue;
            const cls = src["media.class"] || "", input = sink["media.class"];
            const client = objects[sink["client.id"]]?.props || {};
            let kind = "";
            if (cls.startsWith("Audio/Source") && input === "Stream/Input/Audio")
                kind = "Microphone";
            if (cls.startsWith("Video/Source") && input === "Stream/Input/Video") {
                const role = sink["media.role"] || src["media.role"];
                const provider = src["node.name"] || "";
                kind = role === "Screen" || /portal|screencast|^niri$/.test(provider) ? "Screen share"
                    : role === "Camera" || /v4l2|libcamera/.test(provider) || src["device.id"] !== undefined ? "Camera" : "Video capture";
            }
            const key = link.source + ":" + link.sink;
            if (!kind || seen.has(key)) continue;
            seen.add(key);
            rows.push({kind, app: sink["application.name"] || client["application.name"] || client["application.process.binary"] || "",
                device: src["node.description"] || (kind === "Screen share" ? Compositor.shareTarget : src["node.nick"]) || ""});
        }
        if (JSON.stringify(rows) !== JSON.stringify(links)) links = rows;
    }
    Process {
        id: monitor
        command: ["pw-dump", "-N", "-m"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n]\n"
            onRead: chunk => {
                try { root.update(JSON.parse(chunk + "\n]")); }
                catch (error) { console.warn("PipeWire privacy monitor:", error); }
            }
        }
        onExited: { root.objects = {}; root.links = []; retry.restart(); }
    }
    Timer { id: retry; interval: 5000; onTriggered: monitor.running = true }
}
