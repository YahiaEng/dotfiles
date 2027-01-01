import Quickshell
import Quickshell.Wayland

PanelWindow {
    WlrLayershell.namespace: opened ? "atlas-program-cabinet" : "atlas-cabinet-desktop"
    exclusiveZone: 0
}
