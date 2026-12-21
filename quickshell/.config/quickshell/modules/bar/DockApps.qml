pragma Singleton

import Quickshell
import "../"

Singleton {
    readonly property var favorites: Prefs.getValue("launcher.favouriteApps")
    readonly property var hiddenApps: Prefs.getValue("bar.hiddenDockApps")
    readonly property var suggestions: {
        const entries = DesktopEntries.applications.values;
        return [["dev.noctalia.luciole", "thunar", "org.kde.dolphin"], ["zen", "firefox", "chromium"], [Prefs.getValue("apps.terminal"), "foot", "kitty", "Alacritty"],
                ["codium", "code"], ["spotify", "vlc"]].map(options => options.find(id => entries.some(e => e.id === id))).filter(Boolean);
    }
    readonly property var pins: Array.from(new Set(favorites.concat(suggestions.filter(id => !hiddenApps.includes(id)))))
    function artwork(key) {
        switch (key) {
        case "dev.noctalia.luciole": return "files";
        case "foot": case "kitty": return "terminal";
        default: return "";
        }
    }
    function pin(key) {
        if (pins.includes(key)) {
            if (suggestions.includes(key)) Prefs.setValue("bar.hiddenDockApps", hiddenApps.concat(key));
            if (favorites.includes(key)) Prefs.setValue("launcher.favouriteApps", favorites.filter(id => id !== key));
        } else Prefs.setValue("launcher.favouriteApps", favorites.concat(key));
    }
}
