pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Singleton {
    id: layout
    property string editingOutput: ""
    FileView {
        id: windowsDisplays
        path: Compositor.isWeaselway ? Quickshell.env("XDG_RUNTIME_DIR") + "/arch-hyprland-displays-windows" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    function identity(screen) {
        const number = /^Virtual-(\d+)$/.exec(screen?.name || "");
        if (number && Compositor.isWeaselway) {
            const row = windowsDisplays.text().trim().split("\n")[Number(number[1]) - 1];
            if (row) {
                const fields = row.trim().split(/\s+/);
                return fields[7] && fields[7] !== "-" ? fields[7] : fields[0];
            }
        }
        return screen?.serialNumber || screen?.name || "default";
    }
    readonly property var displays: Prefs.getValue("desktop.widgets")
    function state(screen, kind) {
        return displays[identity(screen)]?.[kind] || {};
    }
    function enabled(screen, kind) {
        return state(screen, kind).enabled ?? (kind === "weather" && Prefs.getValue("weather.pin"));
    }
    function update(screen, kind, patch) {
        const key = identity(screen);
        const cards = Object.assign({}, displays[key]);
        cards[kind] = Object.assign({}, cards[kind], patch);
        Prefs.setValue("desktop.widgets", Object.assign({}, displays, { [key]: cards }));
    }
    function reset(screen) {
        const copy = Object.assign({}, displays);
        delete copy[identity(screen)];
        Prefs.setValue("desktop.widgets", copy);
    }
}
