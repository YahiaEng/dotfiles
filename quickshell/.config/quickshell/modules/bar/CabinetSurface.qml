import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../dashboard"

PanelWindow {
    id: surface
    property bool opened: false
    property real homeAnchorX: width / 2
    signal dismissRequested()
    function close() { if (opened) sheet.dismiss(); }
    anchors { left: true; right: true; top: true; bottom: true }
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.namespace: opened ? "atlas-program-cabinet" : "atlas-cabinet-desktop"
    WlrLayershell.layer: opened ? WlrLayer.Overlay : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: opened ? null : desktopMask

    Region {
        id: desktopMask
        item: sheet
    }

    MouseArea {
        anchors.fill: parent
        enabled: surface.opened
        onPressed: surface.close()
    }

    PaperScroll {
        id: sheet
        managed: surface.opened
        scrollEnabled: false
        homeMotion: surface.opened
        width: Math.max(1, Math.min(cabinet.implicitWidth, parent.width - 26))
        height: Math.max(1, Math.min(cabinet.implicitHeight, parent.height - 2 * HomeComputer.popoutGap))
        x: surface.opened ? HomeComputer.popoutLeft(surface.homeAnchorX, width, parent.width)
            : (parent.width - width) / 2
        readonly property real shown: Motion.panelProgress(progress)
        y: surface.opened ? Math.max(0, parent.height - height - HomeComputer.popoutGap) + Motion.panelOffset(shown, 1)
            : Math.max(6, (parent.height - height) * .42)
        opacity: surface.opened ? shown : 1
        clip: true
        onDismissed: surface.dismissRequested()

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        ProgramCabinet {
            id: cabinet
            anchors.fill: parent
            output: surface.screen
            opened: surface.opened
            onDismissRequested: surface.close()
            Keys.onEscapePressed: surface.close()
            Component.onCompleted: if (surface.opened) Qt.callLater(() => forceActiveFocus())
        }
    }
}
