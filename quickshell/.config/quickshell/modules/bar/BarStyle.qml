pragma Singleton

import QtQuick
import Quickshell
import "../"
import "../dashboard"

Singleton {
    id: root

    readonly property var options: [
        { value: "pacman", display: "Pacman" },
        { value: "folio", display: "Folio" },
        { value: "cove", display: "Cove" },
        { value: "mosaic", display: "Mosaic" },
        { value: "console", display: "Console" },
        { value: "spine", display: "Spine" }
    ]
    readonly property string layout: Prefs.getValue("bar.layout")
    readonly property bool windows: layout === "taskbar"
    readonly property bool mac: layout === "dock"
    readonly property bool bottomBar: windows || mac
    readonly property int barHeight: windows ? 50 : mac ? 80 : 64
    // Normal layer surfaces already exclude the bar except in auto-hide mode.
    readonly property int bottomGap: 8 + (Prefs.getValue("bar.autohideDock") ? barHeight : 0)

    readonly property string stored: {
        const value = Prefs.getValue("bar.shape");
        return ({bevel:"folio", notch:"cove", orbit:"mosaic", split:"console"})[value] ?? value;
    }
    readonly property string shape: AppearanceStyle.pixel ? "stepped" : !bottomBar && supports(root.stored) ? root.stored : "pacman"
    readonly property bool adaptive: AppearanceStyle.desktop === "atlas" && styled
    readonly property bool styled: root.shape !== "pacman"
    readonly property int spineJoinOverlap: 2

    function supports(value) {
        return root.options.some(option => option.value === value);
    }

    readonly property var profile: root.profiles[root.shape]
    readonly property int menuGap: Math.max(Design.spacingXs, root.profile.gap)
    readonly property var profiles: ({
        pacman: { extraDepth: 0, gap: 0, icons: {} },
        stepped: {
            extraDepth: 4, gap: 12,
            icons: { launcher: "quest_compass", cpu: "quest_pulse", updates: "deployed_code_update", idle: "dark_mode",
                settings: "settings", power: "power_settings_new" }
        },
        folio: { extraDepth: 0, gap: Design.spacingSm, icons: {} },
        mosaic: { extraDepth: 0, gap: Design.spacingXs, icons: {} },
        cove: { extraDepth: 0, gap: Design.spacingXs, icons: {} },
        console: { extraDepth: 0, gap: Design.spacingXs, icons: {} },
        spine: {
            extraDepth: 0, gap: 0,
            icons: { launcher: "view_stream", cpu: "monitoring", updates: "arrow_circle_down", idle: "dark_mode",
                audio: "audio_file", wifi: "network_wifi", settings: "settings_applications", power: "power" }
        }
    })

    function glyph(role, fallback) {
        return root.profile.icons[role] ?? fallback;
    }

    function reservesTop(bar) {
        return !!bar && !bar.vertical && !bar.bottom && bar.zoneReserved;
    }

    function joinsTop(bar, cardWidth) {
        return root.shape === "spine" && root.reservesTop(bar) && bar.barRendered
            && cardWidth + 2 * Design.barSideMargin <= bar.width;
    }

    function topMenuMargin(bar, joined) {
        if (joined)
            return -root.spineJoinOverlap;
        return root.menuGap + (root.reservesTop(bar) ? 0 : root.railOverhang(bar?.edgeBarStyle));
    }

    // The layer reservation covers the flat rail. Its bulge can extend past it.
    function railOverhang(style) {
        if (style === "halo")
            return Design.edgeBarHaloBulgeSwellExtra;
        return style === "continuous" || style === "segmented" ? Design.edgeBarBulgeSwellExtra : 0;
    }

    // The outer rail paints at the screen edge. Reserve enough clearance for
    // its largest dashboard swell, whether the bulge is static or animated.
    function railDepth(style, vertical) {
        if (style === "off" || (vertical && style === "segmented"))
            return 0;
        const thickness = style === "halo" ? Design.edgeBarHaloThickness : Design.edgeBarThickness;
        return thickness + (vertical ? 0 : root.railOverhang(style));
    }
}
