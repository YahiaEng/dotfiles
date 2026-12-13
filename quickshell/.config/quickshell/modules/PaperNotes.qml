pragma Singleton
import QtQuick

QtObject {
    readonly property var storage: Prefs.getValue("desktop.paperNotes") ?? ({})

    function key(output, number) {
        const useOutput = output && (Compositor.isMango || Compositor.isUmbriel || (Compositor.isNiri && number > 10));
        return useOutput ? encodeURIComponent(output.name) + "/" + number : String(number);
    }

    function forWorkspace(workspaceKey) {
        return storage[workspaceKey] ?? [];
    }

    function remove(workspaceKey, index) {
        const existing = forWorkspace(workspaceKey);
        if (index < 0 || index >= existing.length) return;
        const next = Object.assign({}, storage);
        const remaining = existing.filter((note, position) => position !== index);
        if (remaining.length) next[workspaceKey] = remaining;
        else delete next[workspaceKey];
        Prefs.setValue("desktop.paperNotes", next);
    }

    function save(workspaceKey, index, title, text, pinned) {
        const existing = forWorkspace(workspaceKey);
        if (index < 0 || index > existing.length || index >= 12) return;
        if (index === existing.length && !title.trim() && !text.trim() && !pinned) return;
        const next = existing.slice();
        next[index] = {title: title.slice(0, 64), text: text.slice(0, 660), pinned};
        Prefs.setValue("desktop.paperNotes", Object.assign({}, storage, {[workspaceKey]: next}));
    }
}
