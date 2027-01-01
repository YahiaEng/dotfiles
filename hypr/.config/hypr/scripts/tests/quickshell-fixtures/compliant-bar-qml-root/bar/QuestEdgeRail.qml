import Quickshell
import Quickshell.Wayland

PanelWindow {
    WlrLayershell.namespace: "atlas-quest-edge-rail"
    exclusiveZone: 16
}

PanelWindow {
    WlrLayershell.namespace: "atlas-quest-scenery"
    exclusiveZone: 0
}
