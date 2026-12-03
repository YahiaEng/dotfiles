import QtQuick
import Quickshell
import Quickshell.Hyprland

LazyLoader {
    id: owner
    required property var surface
    property bool requested: true
    signal dismissed()
    active: requested && !Compositor.externalWorkspaces && !surface.transferringOutput
    HyprlandFocusGrab {
        windows: [owner.surface]
        active: true
        onCleared: if (!owner.surface.transferringOutput) owner.dismissed()
    }
}
