pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root
    readonly property var groups: [
        {number: 1, name: "Work", icon: "folder"},
        {number: 2, name: "Media", icon: "music_note"}
    ]
    readonly property var defaults: ({
        1: [["folder", "dev.noctalia.luciole", "thunar", "org.kde.dolphin", "org.gnome.Nautilus"],
            ["edit", "codium", "code", "org.xfce.mousepad", "org.kde.kate", "nvim"],
            ["terminal", Prefs.getValue("apps.terminal"), "foot", "kitty", "Alacritty", "org.kde.konsole"]],
        2: [["music_note", "spotify", "org.gnome.Rhythmbox3", "org.gnome.Music", "audacious"],
            ["movie", "vlc", "mpv", "org.gnome.Totem"],
            ["photo", "org.gnome.Loupe", "org.kde.gwenview", "ristretto", "imv", "feh"]]
    })
    readonly property var stored: Prefs.getValue("desktop.cabinetPins")
    readonly property var applications: DesktopEntries.applications.values
    readonly property var catalog: {
        const entries = new Map();
        for (const entry of applications) entries.set(entry.id, entry);
        return entries;
    }

    readonly property int popoutGap: 8

    function popoutLeft(anchorX, width, availableWidth) {
        return Math.round(Math.max(popoutGap, Math.min(anchorX - width / 2, availableWidth - width - popoutGap)));
    }

    function label(number) {
        return groups.find(group => group.number === number)?.name
            ?? (number === Compositor.aiWorkspaceNumber ? Compositor.aiWorkspaceLabel
                : number > 0 ? "Workspace " + number : "Current workspace");
    }

    function active(output) {
        if (Compositor.externalWorkspaces) {
            const space = Compositor.workspacesFor(output?.name ?? "").find(ws => ws.is_active);
            return groupFor(space);
        }
        return groupFor(Hyprland.monitorFor(output)?.activeWorkspace);
    }

    function groupFor(space) {
        if (!space) return 0;
        return Compositor.externalWorkspaces ? Compositor.workspaceNumber(space) : Math.max(0, space.id);
    }

    function workspace(number, output) {
        if (!number || !output) return null;
        if (!Compositor.externalWorkspaces)
            return Hyprland.workspaces.values.find(ws => ws.id === number) ?? null;
        const matches = space => groupFor(space) === number;
        return Compositor.workspacesFor(output.name).find(matches)
            ?? (Compositor.isNiri ? Compositor.workspaces.find(matches) : null);
    }

    function destinations(output) {
        if (!output) return [];
        const focused = active(output);
        const spaces = Compositor.externalWorkspaces ? Compositor.workspacesFor(output.name)
            : Hyprland.workspaces.values.filter(space => space.id > 0 && space.monitor?.name === output.name);
        const visible = [];
        for (const space of spaces) {
            const number = groupFor(space);
            if (number === Compositor.aiWorkspaceNumber) continue;
            const selected = number === focused || (Compositor.externalWorkspaces && space.is_active);
            const windows = windowsIn(space);
            if (!selected && !windows.length) continue;

            const apps = new Map();
            for (const window of windows) {
                const name = window.entry?.name || window.title || window.appId;
                apps.set(name, (apps.get(name) ?? 0) + 1);
            }
            const names = [...apps.keys()].sort((a, b) => apps.get(b) - apps.get(a) || a.localeCompare(b));
            const empty = "Workspace " + number;
            const title = names.length > 1 ? names[0] + " +" + (names.length - 1) : names[0] || empty;
            visible.push({number, selected, title, description: names.length ? names.join(", ") : empty});
        }
        const counts = new Map();
        for (const slot of visible) counts.set(slot.title, (counts.get(slot.title) ?? 0) + 1);
        for (const slot of visible)
            if (counts.get(slot.title) > 1) slot.title += " · " + slot.number;
        visible.push({
            number: Compositor.aiWorkspaceNumber, selected: focused === Compositor.aiWorkspaceNumber,
            title: Compositor.aiWorkspaceLabel, description: Compositor.aiWorkspaceLabel
        });
        return visible.sort((a, b) => a.number - b.number);
    }

    function activate(number, output) {
        const space = workspace(number, output);
        if (Compositor.externalWorkspaces) {
            if (space) Compositor.focusWorkspace(space.id, space.output);
        } else if (space) {
            space.activate();
        } else if (Number.isInteger(number) && number >= 1 && number <= 10) {
            Hyprland.dispatch("hl.dsp.focus({workspace=" + number + "})");
        }
    }

    function windowsFor(number, output) {
        return windowsIn(workspace(number, output));
    }

    function workspaceTooltip(number, output) {
        const windows = windowsFor(number, output);
        return windows.length ? windows.map(win => win.title || win.entry?.name || win.appId).join("\n")
            : number === Compositor.aiWorkspaceNumber ? Compositor.aiWorkspaceLabel : "Workspace " + number;
    }

    function windowsIn(space) {
        if (!space) return [];
        if (Compositor.externalWorkspaces)
            return Compositor.windowsInWorkspace(space).map(win => ({
                appId: win.app_id,
                entry: DesktopEntries.heuristicLookup(win.app_id || ""),
                title: win.title || win.app_id || "Window",
                focus: () => Compositor.focusWindow(win.id)
            }));
        return space.toplevels.values.map(win => {
            const appId = win.wayland?.appId || win.lastIpcObject?.class || "";
            return {
                appId,
                entry: DesktopEntries.heuristicLookup(appId),
                title: win.title || win.wayland?.title || appId || "Window",
                focus: () => win.wayland?.activate()
            };
        });
    }

    function glyphFor(entry) {
        for (const tools of Object.values(defaults))
            for (const choices of tools)
                if (choices.slice(1).includes(entry.id)) return choices[0];
        const categories = entry.categories ?? [];
        return categories.includes("Audio") ? "music_note" : categories.includes("Video") ? "movie"
            : categories.includes("Graphics") ? "photo" : "apps";
    }

    function pins(number) {
        return (stored[number] ?? (defaults[number] ?? []).map(choices => choices.slice(1).find(id => catalog.has(id))))
            .map(id => catalog.get(id)).filter(Boolean);
    }

    function togglePin(number, entry) {
        const current = stored[number] ?? pins(number).map(app => app.id);
        const next = current.includes(entry.id) ? current.filter(id => id !== entry.id) : current.concat(entry.id);
        Prefs.setValue("desktop.cabinetPins", Object.assign({}, stored, {[number]: next}));
    }
}
