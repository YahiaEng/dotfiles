import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../"
import "../dashboard"

PanelWindow {
    id: bar
    signal requested(string panel, Item trigger)
    property Item activeButton: null
    readonly property bool compact: width < 920
    readonly property bool tiny: width < 515
    readonly property var workspaces: HomeComputer.destinations(screen)
        .filter(slot => slot.number !== Compositor.aiWorkspaceNumber)
    anchors { top: true; left: true; right: true }
    implicitHeight: 39
    exclusiveZone: 39
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "atlas-paper-bar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    SystemClock { id: clock; precision: SystemClock.Minutes }
    PaperFrame { anchors.fill: parent; stroke: 0 }
    Rectangle { anchors { bottom: parent.bottom; left: parent.left; right: parent.right } height: 1; color: BarRoles.outlineColour }
    Rectangle {
        anchors { bottom: parent.bottom; bottomMargin: 2; left: parent.left; right: parent.right }
        height: 1
        color: Qt.alpha(BarRoles.outlineColour, 0.38)
    }
    RowLayout {
        id: barRow
        anchors.fill: parent
        anchors.leftMargin: bar.tiny ? 4 : Math.round(Math.min(70, bar.width * .045))
        anchors.rightMargin: anchors.leftMargin
        spacing: bar.tiny ? 2 : 9

        Repeater {
            model: [
                {label:"Menu", mode:"menu", minWidth:0},
                {label:"Apps", mode:"apps", minWidth:0},
                {label:"Notes", mode:"notes", minWidth:350},
                {label:"Desks", mode:"overview", minWidth:580},
                {label:"Dashboard", mode:"dashboard", minWidth:760},
                {label:"Settings", mode:"settings", minWidth:760}
            ]
            delegate: AtlasButton {
                id: command
                required property var modelData
                readonly property real paperX: barRow.x + x
                readonly property var paperBar: bar
                visible: bar.width >= modelData.minWidth
                text: modelData.label
                horizontalPadding: bar.tiny ? 6 : 8
                checked: bar.activeButton === command
                activationSound: modelData.mode === "menu" ? "" : "click"
                onClicked: bar.requested(modelData.mode, command)
            }
        }
        Item { Layout.fillWidth: true }
        Flickable {
            id: index
            Layout.preferredWidth: Math.min(workspaceRow.width,
                bar.tiny ? Math.max(28, bar.width * .12) : Math.max(55, bar.width * .28))
            Layout.preferredHeight: bar.height
            contentWidth: workspaceRow.width
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            Row {
                id: workspaceRow
                height: parent.height
                spacing: 1
                Repeater {
                    model: bar.workspaces
                    delegate: AtlasButton {
                        required property var modelData
                        height: index.height
                        text: bar.compact ? String(modelData.number) : modelData.number + "  " + HomeComputer.label(modelData.number)
                        fontRole: "readout"
                        checked: modelData.selected
                        Accessible.name: HomeComputer.label(modelData.number)
                        onClicked: HomeComputer.activate(modelData.number, bar.screen)
                    }
                }
            }
        }
        AiWorkspaceButton {
            output: bar.screen
            Layout.preferredWidth: 32
            Layout.preferredHeight: bar.height
        }
        Repeater {
            model: [
                {label: "Network", glyph: "wifi", mode: "wifi"},
                {label: "Audio", glyph: "volume_up", mode: "audio"},
                {label: "Bluetooth", glyph: "bluetooth", mode: "bluetooth"},
                {label: "Notifications", glyph: "notifications", mode: "inbox"},
                {label: "Power Menu", glyph: "power_settings_new", mode: "power"}
            ]
            delegate: AtlasButton {
                id: status
                required property var modelData
                readonly property real paperX: barRow.x + x
                readonly property var paperBar: bar
                visible: (!bar.tiny || modelData.mode !== "bluetooth")
                    && (modelData.mode !== "power" || BarEntryModel.entryVisible("power"))
                text: modelData.glyph
                horizontalPadding: bar.tiny ? 4 : 8
                checked: bar.activeButton === status
                font.family: Design.symbolFontFamily
                font.pixelSize: 17
                Accessible.name: modelData.label
                activationSound: modelData.mode === "power" ? "" : "click"
                onClicked: {
                    if (modelData.mode === "power") PopoutController.requestPowerMenu(bar.screen);
                    else bar.requested(modelData.mode, status);
                }
            }
        }
        AtlasButton {
            id: calendarButton
            readonly property real paperX: barRow.x + x
            readonly property var paperBar: bar
            text: Qt.formatTime(clock.date, "hh:mm")
            horizontalPadding: bar.tiny ? 4 : 8
            checked: bar.activeButton === calendarButton
            fontRole: "readout"
            Accessible.name: "Calendar, " + text
            onClicked: bar.requested("calendar", calendarButton)
        }
    }
}
