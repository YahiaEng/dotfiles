import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: surface
    required property real barInset
    signal dismissRequested()
    anchors { top: true; bottom: true; left: true; right: true }
    margins.bottom: barInset
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "atlas-taskbar-dismiss"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: surface.dismissRequested()
    }
}
