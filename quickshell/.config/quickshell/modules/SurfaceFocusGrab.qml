import QtQuick
import Quickshell
import Quickshell.Hyprland

LazyLoader {
    id: owner
    required property var surface
    property var companion: null
    property bool requested: true
    signal dismissed()
    active: requested && !Compositor.externalWorkspaces && !surface.transferringOutput
    HyprlandFocusGrab {
        windows: owner.companion ? [owner.surface, owner.companion] : [owner.surface]
        active: true
        onCleared: if (!owner.surface.transferringOutput) owner.dismissed()
    }
}
