import Quickshell
import Quickshell.Wayland

PanelWindow {
    WlrLayershell.namespace: "atlas-spine-" + modelData
    exclusiveZone: 16
}

PanelWindow {
    WlrLayershell.namespace: "atlas-spine-corners"
    exclusiveZone: 0
}
