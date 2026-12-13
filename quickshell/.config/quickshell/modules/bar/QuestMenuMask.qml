import Quickshell
import Quickshell.Wayland

Region {
    id: mask
    required property var surface
    property var rail: null
    width: surface.width
    height: surface.height

    // The two layer surfaces share horizontal bounds and the output's bottom edge.
    Region {
        intersection: Intersection.Subtract
        x: mask.rail?.controlRegion.x ?? 0
        y: mask.rail ? mask.height + mask.surface.margins.bottom
            + (mask.surface.exclusionMode === ExclusionMode.Ignore ? 0 : mask.rail.exclusiveZone)
            - mask.rail.height + mask.rail.controlRegion.y : 0
        width: mask.rail?.controlRegion.width ?? 0
        height: mask.rail?.controlRegion.height ?? 0
    }
}
