pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Fixed pigments for artwork, contrast previews and compositing over images.
    readonly property color highlightWhite: "#ffffff"
    readonly property color macClose: "#ff605c"
    readonly property color macMinimize: "#ffbd44"
    readonly property color macZoom: "#28c840"
    readonly property var macSidebar: ["#65748b", "#8755ce", "#137fca", "#426eed", "#cd3858", "#137ad5", "#1877ce", "#4856c5", "#596675", "#6f8091", "#d83a4b", "#198759", "#1986ad"]
    readonly property color shadeBlack: "#000000"
    readonly property color homeIconOutline: "#283641"
    readonly property color homeIconHighlight: "#e9e1cb"
    readonly property color homeIconInk: "#202b32"
    readonly property color overviewBackdrop: Qt.rgba(0.055, 0.063, 0.075, 1)
    readonly property color filmStock: "#15130f"
    readonly property color filmEdge: "#786140"
    readonly property color filmStamp: "#ffc46b"
    readonly property color filmHole: "#eddfbe"
    readonly property var filmHues: ["#ef6646", "#f79c39", "#f4d14e", "#65bf85", "#6daff2", "#ad87e7", "#ef94b8", "#c5c2ba"]
    readonly property color brassInk: "#281c13"
    readonly property color brassText: "#f4dfb1"
    readonly property color brassLabel: "#d7b783"
    readonly property color brassGold: "#efc673"
    readonly property color brassShadow: "#a16b34"
    readonly property color wallpaperScrim: "#181920"
    readonly property color cursorSampleLight: "#efece6"
    readonly property color cursorSampleDark: "#232932"
    readonly property color creatureShadow: "#233038"

    // Original Press artwork keeps its inks when comparing different palettes.
    readonly property var pressCovers: ({
        "atlas": ["#f3dbad", "#172f2c"],
        "pixel-quest": ["#332538", "#ffe8a6"],
        "windows": ["#acdcfa", "#20224e"],
        "macos": ["#f6bbb8", "#591e2a"],
        "home-computer": ["#93e7cb", "#013226"],
        "paper": ["#ede4cc", "#392929"]
    })

    // Set false only on a FILE-level load failure (see loadFailed below) —
    // an explicit, inspectable flag rather than relying purely on
    // JsonAdapter's implicit per-key fallback. Not currently surfaced in
    // the UI beyond the magenta/(unmapped) captions themselves, which are
    // sufficient per D-11's "loud, not silent" requirement; kept here for
    // diagnosability (e.g. a future log line) without another plan needing
    // to touch this file to add it.
    readonly property var committed: ThemeSnapshot.data.colors ?? legacy.colors
    readonly property bool loadHealthy: !!committed?.primary

    // Legacy homes can launch the shell before their first theme-apply.
    FileView {
        id: legacy
        property var colors: ({})
        path: ThemeSnapshot.data.colors === undefined ? ThemeSnapshot.directory + "/palette.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try { colors = JSON.parse(text()); }
            catch (error) { console.warn("Could not read palette:", error); }
        }
        onLoadFailed: colors = ({})
    }

    // A picker preview never overrides the committed roles on other outputs.
    QtObject {
        id: effective

        readonly property string rolePrimary: root.committed?.primary ?? "#FF00FF"
        readonly property string roleOnPrimary: root.committed?.onPrimary ?? "#FF00FF"
        readonly property string rolePrimaryContainer: root.committed?.primaryContainer ?? "#FF00FF"
        readonly property string roleOnPrimaryContainer: root.committed?.onPrimaryContainer ?? "#FF00FF"
        readonly property string roleSecondary: root.committed?.secondary ?? "#FF00FF"
        readonly property string roleOnSecondary: root.committed?.onSecondary ?? "#FF00FF"
        readonly property string roleSecondaryContainer: root.committed?.secondaryContainer ?? "#FF00FF"
        readonly property string roleOnSecondaryContainer: root.committed?.onSecondaryContainer ?? "#FF00FF"
        readonly property string roleTertiary: root.committed?.tertiary ?? "#FF00FF"
        readonly property string roleOnTertiary: root.committed?.onTertiary ?? "#FF00FF"
        readonly property string roleTertiaryContainer: root.committed?.tertiaryContainer ?? "#FF00FF"
        readonly property string roleOnTertiaryContainer: root.committed?.onTertiaryContainer ?? "#FF00FF"
        readonly property string roleSurface: root.committed?.surface ?? "#FF00FF"
        readonly property string roleOnSurface: root.committed?.onSurface ?? "#FF00FF"
        readonly property string roleSurfaceVariant: root.committed?.surfaceVariant ?? "#FF00FF"
        readonly property string roleOnSurfaceVariant: root.committed?.onSurfaceVariant ?? "#FF00FF"
        readonly property string roleSurfaceContainerLowest: root.committed?.surfaceContainerLowest ?? "#FF00FF"
        readonly property string roleSurfaceContainerLow: root.committed?.surfaceContainerLow ?? "#FF00FF"
        readonly property string roleSurfaceContainer: root.committed?.surfaceContainer ?? "#FF00FF"
        readonly property string roleSurfaceContainerHigh: root.committed?.surfaceContainerHigh ?? "#FF00FF"
        readonly property string roleSurfaceContainerHighest: root.committed?.surfaceContainerHighest ?? "#FF00FF"
        readonly property string roleSurfaceDim: root.committed?.surfaceDim ?? "#FF00FF"
        readonly property string roleSurfaceBright: root.committed?.surfaceBright ?? "#FF00FF"
        readonly property string roleBackground: root.committed?.background ?? "#FF00FF"
        readonly property string roleOnBackground: root.committed?.onBackground ?? "#FF00FF"
        readonly property string roleOutline: root.committed?.outline ?? "#FF00FF"
        readonly property string roleOutlineVariant: root.committed?.outlineVariant ?? "#FF00FF"
        readonly property string roleError: root.committed?.error ?? "#FF00FF"
        readonly property string roleOnError: root.committed?.onError ?? "#FF00FF"
        readonly property string roleErrorContainer: root.committed?.errorContainer ?? "#FF00FF"
        readonly property string roleOnErrorContainer: root.committed?.onErrorContainer ?? "#FF00FF"
        readonly property string roleScrim: root.committed?.scrim ?? "#FF00FF"
        readonly property string roleShadow: root.committed?.shadow ?? "#FF00FF"
    }

    // Battery status must stay distinct even on Folio's inverted paper.
    readonly property var batteryInk: (paper, level, charging, plugged) => {
        const dark = paper.hslLightness < 0.5;
        const tint = (hue, saturation, lightness) => Qt.hsla(hue / 360, saturation, lightness, 1);
        if (charging) return tint(196, 0.74, dark ? 0.72 : 0.27);
        if (plugged) return tint(218, 0.52, dark ? 0.75 : 0.35);
        if (level < 0) return dark ? Qt.lighter(paper, 3) : Qt.darker(paper, 3);
        if (level <= 15) return tint(4, 0.82, dark ? 0.66 : 0.38);
        if (level <= 30) return tint(39, 0.82, dark ? 0.62 : 0.30);
        return tint(108, 0.44, dark ? 0.65 : 0.29);
    }

    readonly property alias primary: effective.rolePrimary
    readonly property alias onPrimary: effective.roleOnPrimary
    readonly property alias primaryContainer: effective.rolePrimaryContainer
    readonly property alias onPrimaryContainer: effective.roleOnPrimaryContainer
    readonly property alias secondary: effective.roleSecondary
    readonly property alias onSecondary: effective.roleOnSecondary
    readonly property alias secondaryContainer: effective.roleSecondaryContainer
    readonly property alias onSecondaryContainer: effective.roleOnSecondaryContainer
    readonly property alias tertiary: effective.roleTertiary
    readonly property alias onTertiary: effective.roleOnTertiary
    readonly property alias tertiaryContainer: effective.roleTertiaryContainer
    readonly property alias onTertiaryContainer: effective.roleOnTertiaryContainer
    readonly property alias surface: effective.roleSurface
    readonly property alias onSurface: effective.roleOnSurface
    readonly property alias surfaceVariant: effective.roleSurfaceVariant
    readonly property alias onSurfaceVariant: effective.roleOnSurfaceVariant
    readonly property alias surfaceContainerLowest: effective.roleSurfaceContainerLowest
    readonly property alias surfaceContainerLow: effective.roleSurfaceContainerLow
    readonly property alias surfaceContainer: effective.roleSurfaceContainer
    readonly property alias surfaceContainerHigh: effective.roleSurfaceContainerHigh
    readonly property alias surfaceContainerHighest: effective.roleSurfaceContainerHighest
    readonly property alias surfaceDim: effective.roleSurfaceDim
    readonly property alias surfaceBright: effective.roleSurfaceBright
    readonly property alias background: effective.roleBackground
    readonly property alias onBackground: effective.roleOnBackground
    readonly property alias outline: effective.roleOutline
    readonly property alias outlineVariant: effective.roleOutlineVariant
    readonly property alias error: effective.roleError
    readonly property alias onError: effective.roleOnError
    readonly property alias errorContainer: effective.roleErrorContainer
    readonly property alias onErrorContainer: effective.roleOnErrorContainer
    readonly property alias scrim: effective.roleScrim
    readonly property alias shadow: effective.roleShadow

    // Ordered {name, hex} list for the token inspector's swatch repeater
    // (D-15) — the ONE definition of "every colour role", never
    // hand-duplicated as a second list inside Probe.qml. Growing/renaming a
    // role only ever means touching this file.
    readonly property var roles: [
        { name: "primary", hex: primary },
        { name: "onPrimary", hex: onPrimary },
        { name: "primaryContainer", hex: primaryContainer },
        { name: "onPrimaryContainer", hex: onPrimaryContainer },
        { name: "secondary", hex: secondary },
        { name: "onSecondary", hex: onSecondary },
        { name: "secondaryContainer", hex: secondaryContainer },
        { name: "onSecondaryContainer", hex: onSecondaryContainer },
        { name: "tertiary", hex: tertiary },
        { name: "onTertiary", hex: onTertiary },
        { name: "tertiaryContainer", hex: tertiaryContainer },
        { name: "onTertiaryContainer", hex: onTertiaryContainer },
        { name: "surface", hex: surface },
        { name: "onSurface", hex: onSurface },
        { name: "surfaceVariant", hex: surfaceVariant },
        { name: "onSurfaceVariant", hex: onSurfaceVariant },
        { name: "surfaceContainerLowest", hex: surfaceContainerLowest },
        { name: "surfaceContainerLow", hex: surfaceContainerLow },
        { name: "surfaceContainer", hex: surfaceContainer },
        { name: "surfaceContainerHigh", hex: surfaceContainerHigh },
        { name: "surfaceContainerHighest", hex: surfaceContainerHighest },
        { name: "surfaceDim", hex: surfaceDim },
        { name: "surfaceBright", hex: surfaceBright },
        { name: "background", hex: background },
        { name: "onBackground", hex: onBackground },
        { name: "outline", hex: outline },
        { name: "outlineVariant", hex: outlineVariant },
        { name: "error", hex: error },
        { name: "onError", hex: onError },
        { name: "errorContainer", hex: errorContainer },
        { name: "onErrorContainer", hex: onErrorContainer },
        { name: "scrim", hex: scrim },
        { name: "shadow", hex: shadow }
    ]
}
