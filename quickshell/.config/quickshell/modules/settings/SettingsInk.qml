pragma Singleton
import QtQuick
import Quickshell
import "../"

Singleton {
    function linear(channel) {
        return channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4)
    }
    function luminance(c: color): real {
        return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b)
    }
    // Keep the palette hue, moving it toward the better pole only as far
    // as the actual painted surface requires. Allow for 8-bit rounding.
    function readable(ink: color, paper: color): color {
        const bg = luminance(paper) + 0.05
        const pole = bg > 0.229 ? Colours.shadeBlack : Colours.highlightWhite
        for (let i = 0; i < 21; ++i) {
            const candidate = i ? Qt.tint(ink, Qt.alpha(pole, i / 20)) : ink
            const fg = luminance(candidate) + 0.05
            if (Math.max(fg / bg, bg / fg) >= 4.57) return candidate
        }
        return pole
    }
    readonly property color accent: readable(Colours.primary, Qt.tint(Colours.surface, Qt.alpha(Colours.primary, 0.055)))
    readonly property color desk: readable(Colours.tertiary, Colours.surface)
    readonly property color metal: Qt.tint(luminance(Colours.surface) > 0.4
        ? Colours.brassShadow : Colours.brassGold, Qt.alpha(Colours.secondary, 0.22))
    readonly property color selection: Qt.tint(Colours.surface, Qt.alpha(Colours.primary, 0.13))
    readonly property color selectedText: readable(Colours.primary, selection)
}
