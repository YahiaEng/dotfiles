import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../"
import "../dashboard"

PanelWindow {
    id: bar
    required property bool muted
    signal controlsRequested()
    signal searchRequested()
    signal settingsRequested()
    signal inboxRequested()
    anchors { left: true; right: true; top: true }
    implicitHeight: 30
    exclusiveZone: 30
    color: Qt.alpha(Colours.surfaceContainerHigh, 0.92)
    WlrLayershell.namespace: "atlas-menubar"
    readonly property string activeId: ToplevelManager.activeToplevel?.appId || ""
    readonly property string activeName: activeId === "org.quickshell" ? "Atlas Shell" : activeId ? DesktopEntries.heuristicLookup(activeId)?.name || activeId : "Desktop"
    readonly property string helper: Quickshell.env("HOME") + "/.config/hypr/scripts/desktop-app-menu"
    property var entries: []
    onActiveIdChanged: actions.close()
    Process {
        id: menuQuery
        stdout: StdioCollector { id: result }
        onExited: {
            if (command[1] !== bar.activeId) return;
            try { bar.entries = JSON.parse(result.text); } catch (_) { bar.entries = []; }
            actions.open();
        }
    }
    component MenuButton: ToolButton {
        font.family: AppearanceStyle.bodyFamily
        height: bar.implicitHeight
        font.pixelSize: 13
        palette.buttonText: Colours.onSurface
        palette.windowText: Colours.onSurface
    }
    Row {
        anchors.left: parent.left
        anchors.leftMargin: 10
        MenuButton {
            id: appButton
            text: bar.activeName
            font.bold: true
            onClicked: {
                menuQuery.command = [bar.helper, bar.activeId];
                menuQuery.running = true;
            }
            AtlasMenu {
                id: actions
                popupType: Popup.Window
                y: appButton.height
                Instantiator {
                    model: bar.entries
                    MenuItem {
                        required property var modelData
                        text: modelData.label
                        onTriggered: Quickshell.execDetached([bar.helper, bar.activeId, JSON.stringify(modelData)])
                    }
                    onObjectAdded: (index, item) => actions.insertItem(index, item)
                    onObjectRemoved: (index, item) => actions.removeItem(item)
                }
                MenuItem { text: "System Settings"; onTriggered: bar.settingsRequested() }
                MenuItem { text: "Search applications"; onTriggered: bar.searchRequested() }
            }
        }
    }
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 8
        AiWorkspaceButton {
            output: bar.screen
            width: 32
            height: bar.implicitHeight
            background: Rectangle {
                radius: 5
                color: parent.checked ? Colours.primaryContainer : parent.hovered ? Colours.surfaceContainerHighest : "transparent"
                border.color: Colours.primary
                border.width: parent.visualFocus ? 1 : 0
            }
        }
        MenuButton { text: bar.muted ? "volume_off" : "volume_up"; font.family: Design.symbolFontFamily; Accessible.name: "Sound controls"; onClicked: bar.controlsRequested() }
        MenuButton { text: "⌕"; Accessible.name: "Spotlight"; onClicked: bar.searchRequested() }
        MenuButton { text: "tune"; font.family: Design.symbolFontFamily; Accessible.name: "Control Center"; onClicked: bar.controlsRequested() }
        MenuButton {
            visible: BarEntryModel.entryVisible("power")
            text: "power_settings_new"
            font.family: Design.symbolFontFamily
            Accessible.name: "Power Menu"
            onClicked: PopoutController.requestPowerMenu(bar.screen)
        }
        SystemClock { id: clock; precision: SystemClock.Minutes }
        MenuButton { text: Qt.formatDateTime(clock.date, "ddd d MMM  HH:mm"); onClicked: bar.inboxRequested() }
    }
}
