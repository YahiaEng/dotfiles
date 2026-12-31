pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "pixel-icons.js" as PixelIcons

Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property var selection: ThemeSnapshot.data
    readonly property string desktop: selection.desktop || inventory.legacyDesktop || (selection.style === "pixel" ? "pixel-quest" : "atlas")
    readonly property var manifest: selection.manifest || catalog.find(item => item.id === desktop) || ({})
    readonly property var catalog: inventory.desktops || []
    readonly property var inventory: {
        try { return JSON.parse(desktopCatalog.text); } catch (_) { return {}; }
    }
    Process {
        running: true
        command: ["python3", root.home + "/.config/theme-engine/lib/appearance.py", "shell-catalog"]
        stdout: StdioCollector { id: desktopCatalog }
    }
    readonly property bool paper: desktop === "paper"
    readonly property bool homeComputer: desktop === "home-computer"
    readonly property bool pixel: desktop === "pixel-quest"
    readonly property bool windows: desktop === "windows"
    readonly property bool mac: desktop === "macos"
    readonly property string sound: selection.sound || Prefs.getValue("sound.profile")
    readonly property var fonts: selection.profile?.fonts ?? manifest.fonts ?? ({})
    readonly property string bodyFamily: fonts.body || fonts.ui || "Adwaita Sans"
    readonly property string headingFamily: fonts.heading || bodyFamily
    readonly property string readoutFamily: fonts.readout || bodyFamily
    readonly property string monoFamily: fonts.mono || readoutFamily
    readonly property string paletteName: selection.paletteName ?? legacyPalette.text().trim()
    readonly property string mode: selection.mode ?? (legacyMode.text().trim() || "dark")
    readonly property bool ink: paper && paletteName === "ink"
    readonly property string symbolFamily: fonts.symbol || "Material Symbols Rounded"

    function paperPanelLeft(button, width, availableWidth, alignRight = false) {
        const edge = button.paperX + (alignRight ? button.width - width : 0);
        return Math.round(Math.max(8, Math.min(edge, availableWidth - width - 8)));
    }

    FontLoader { source: Qt.resolvedUrl("../assets/paper/EBGaramond-Medium.ttf") }
    FileView {
        id: legacyPalette
        path: root.selection.paletteName === undefined ? ThemeSnapshot.directory + "/current-theme" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    FileView {
        id: legacyMode
        path: root.selection.mode === undefined ? ThemeSnapshot.directory + "/mode" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    function describeFont(role) {
        const fallback = selection.profile?.fontFallbacks?.[role];
        return fallback ? fallback.selected + " (fallback for " + fallback.requested + ")"
            : role === "body" ? bodyFamily : fonts[role] || "";
    }
    function familyFor(role) {
        switch (role) {
        case "heading": return headingFamily;
        case "readout": return readoutFamily;
        case "icon": return symbolFamily;
        default: return bodyFamily;
        }
    }
    readonly property string pixelIconFamily: icons.name
    readonly property color questCase: questFace(Colours.surface, "#515f4a", 0.17)
    readonly property color questHeader: questFace(Colours.surface, "#101a16", 0.30)
    readonly property color questWell: questWellFor(Colours)
    function questWellFor(scheme) { return questFace(scheme.surface, "#061613", 0.40); }
    readonly property color questSeam: questSeamFor(Colours)
    function questSeamFor(scheme) { return questFace(scheme.outline, questWellFor(scheme), 0.48); }
    readonly property color questBronze: questFace(Colours.primary, questCase, 0.48)
    readonly property int questRailButtonHeight: 36
    readonly property int questHudCell: 34
    readonly property int questHudGap: 6

    function questRailMetrics(rpg: bool): var {
        const height = rpg ? 64 : 51;
        const crest = rpg ? Math.floor((height - questRailButtonHeight) / 2) - 7 : 4;
        return { height, crest, reserved: rpg ? height : 16 };
    }

    function questRailPopupMargin(rpg: bool, reserved: real): real {
        const rail = questRailMetrics(rpg);
        return Math.max(0, rail.height - rail.crest + 8 - reserved);
    }
    readonly property bool busy: operation.running
    property string error: ""
    signal finished()
    function pixelGlyph(glyph) {
        return pixel && pixelIconFamily ? PixelIcons.forSymbol(glyph) : "";
    }
    function questFace(surface: color, tint: color, amount: real): color {
        return Qt.tint(surface, Qt.alpha(tint, amount));
    }
    function questAccent(section, scheme = Colours) {
        switch (section) {
        case "audio":
        case "media":
        case "notifications":
            return scheme.tertiary;
        case "clock":
        case "resources":
        case "updates":
            return scheme.primary;
        default:
            return scheme.secondary;
        }
    }
    function controlRadius(radius) {
        if (pixel || homeComputer || paper) return 0;
        if (windows) return Math.min(radius, 6);
        return radius;
    }
    function refuse(message) {
        error = message;
        console.warn(message);
        return false;
    }
    function permits(setting, value) {
        const field = setting + "s";
        const spec = catalog.find(item => item.id === desktop) ?? manifest;
        if (spec?.[field]?.includes(value)) return true;
        const owners = catalog.filter(item => item[field]?.includes(value)).map(item => item.name);
        return refuse(owners.length ? value + " belongs to " + owners.join(" and ") : "Unknown " + setting + ": " + value);
    }
    function apply(action, value = "") {
        if (operation.running) return;
        error = "";
        operation.command = [home + "/.config/theme-engine/theme-apply", action].concat(value ? [value] : []);
        operation.running = true;
    }
    FontLoader { id: icons; source: Qt.resolvedUrl("../assets/pixelart-icons.ttf") }
    Process {
        id: operation
        stderr: StdioCollector { id: errors }
        onExited: code => {
            if (code !== 0) root.error = errors.text.trim() || "Appearance change failed";
            ThemeSnapshot.refresh();
            root.finished();
        }
    }
}
