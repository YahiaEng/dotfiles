pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string path: Prefs.getValue("calendar.path") || ""
    property var months: ({})
    property var pending: []
    property string loading: ""
    property string sourcePath: ""
    function request(date) {
        const key = Qt.formatDate(date, "yyyy-MM");
        if (!path || !key || (months[key] && Date.now() - months[key].loaded < 30000) || pending.includes(key) || (loading === key && sourcePath === path)) return;
        pending = pending.concat(key);
        next();
    }
    function next() {
        if (loading || !pending.length) return;
        loading = pending[0];
        pending = pending.slice(1);
        sourcePath = path;
        reader.exec([Quickshell.env("HOME") + "/.config/hypr/scripts/atlas-agenda", path, loading]);
    }
    function day(date) {
        const key = Qt.formatDate(date, "yyyy-MM-dd");
        return months[key.slice(0,7)]?.days?.[key] || [];
    }
    function setup() { Quickshell.execDetached(["qs", "ipc", "call", "settings", "openPage", "notifications"]); }
    onPathChanged: { months = {}; pending = []; }
    Process {
        id: reader
        stdout: StdioCollector { id: result }
        onExited: {
            if (root.sourcePath === root.path) {
                let value;
                try { value = JSON.parse(result.text); }
                catch (_) { value = {error: "Could not read calendar"}; }
                const cache = Object.assign({}, root.months);
                if (Object.keys(cache).length >= 18) delete cache[Object.keys(cache)[0]];
                value.loaded = Date.now();
                cache[root.loading] = value;
                root.months = cache;
            }
            root.loading = "";
            Qt.callLater(root.next);
        }
    }
}
