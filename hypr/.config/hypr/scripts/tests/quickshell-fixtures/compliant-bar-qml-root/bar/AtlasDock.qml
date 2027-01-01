import Quickshell
import Quickshell.Wayland

PanelWindow {
    WlrLayershell.namespace: "atlas-dock-reveal"
    exclusiveZone: 0
}

PanelWindow {
    WlrLayershell.namespace: "atlas-app-dock"
    exclusiveZone: 16
}
