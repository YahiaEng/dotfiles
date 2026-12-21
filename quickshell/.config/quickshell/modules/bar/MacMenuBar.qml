import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.UPower
import "../"
import "../dashboard"

PanelWindow {
    id: bar
    required property bool muted
    required property var network
    signal panelRequested(string name)
    signal launcherRequested(string mode)
    function browse(path) {
        Quickshell.execDetached(["luciole", Quickshell.env("HOME") + path]);
    }
    readonly property var activeWindow: ToplevelManager.activeToplevel
    signal controlsRequested()
    function searchRequested() { launcherRequested("apps"); }
    signal settingsRequested()
    signal inboxRequested()
    anchors { left: true; right: true; top: true }
    implicitHeight: 36
    exclusiveZone: implicitHeight
    color: Qt.alpha(Colours.surfaceContainerHigh, AppearanceStyle.mode === "light" ? 0.49 : 0.6)
    WlrLayershell.namespace: "atlas-menubar"
    readonly property string activeId: ToplevelManager.activeToplevel?.appId || ""
    readonly property string activeName: activeId === "dev.noctalia.luciole" ? "Files" : activeId === "org.quickshell" ? "Atlas Shell" : activeId ? DesktopEntries.heuristicLookup(activeId)?.name || activeId : "Desktop"
    readonly property string helper: Quickshell.env("HOME") + "/.config/hypr/scripts/desktop-app-menu"
    property var entries: []
    onActiveIdChanged: {
        entries = [];
        for (const menu of [actions, fileMenu, editMenu, viewMenu, places, windows, helpMenu])
            menu?.close();
    }
    function readMenu() {
        if (activeId && !menuQuery.running) {
            menuQuery.command = [helper, activeId];
            menuQuery.running = true;
        }
    }
    Process {
        id: menuQuery
        stdout: StdioCollector { id: result }
        onExited: {
            if (command[1] !== bar.activeId) return;
            try { bar.entries = JSON.parse(result.text); } catch (_) { bar.entries = []; }
        }
    }
    component MenuButton: ToolButton {
        id: button
        horizontalPadding: 9
        font.family: AppearanceStyle.bodyFamily
        font.weight: Font.Medium
        background: Rectangle {
            radius: 6
            color: button.down || button.hovered ? Qt.alpha(Colours.onSurface, 0.13) : "transparent"
            border.width: button.visualFocus ? 1 : 0
            border.color: Colours.primary
        }
        contentItem: Text {
            text: button.text
            font: button.font
            color: Colours.onSurface
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        height: bar.implicitHeight
        font.pixelSize: 15
        palette.buttonText: Colours.onSurface
        palette.windowText: Colours.onSurface
    }
    Row {
        anchors.left: parent.left
        anchors.leftMargin: 9
        MenuButton {
            text: "\uf179"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 21
            Accessible.name: "System menu"
            onClicked: systemMenu.open()
            MacMenu {
                id: systemMenu
                y: bar.height
                MacMenuItem { text: "System Settings…"; onTriggered: bar.settingsRequested() }
                MacMenuItem { text: "Applications…"; onTriggered: bar.searchRequested() }
                MenuSeparator {}
                MacMenuItem { text: "Power Menu…"; visible: BarEntryModel.entryVisible("power"); onTriggered: PopoutController.requestPowerMenu(bar.screen) }
            }
        }
        MenuButton {
            id: appButton
            text: bar.activeName
            font.weight: Font.Bold
            width: Math.min(implicitWidth, bar.width > 800 ? 180 : 112)
            onClicked: actions.open()
            MacMenu {
                id: actions
                owner: bar
                y: appButton.height
                MacMenuItem { text: "System Settings"; onTriggered: bar.settingsRequested() }
                MacMenuItem { text: "Search applications"; onTriggered: bar.searchRequested() }
            }
        }
        Row {
            visible: bar.width >= 980
            MenuButton {
                text: "File"
                onClicked: fileMenu.open()
                MacMenu {
                    id: fileMenu
                    owner: bar
                    category: "File"
                    y: bar.height
                    MacMenuItem { text: "New File Manager Window"; onTriggered: bar.browse("") }
                    MacMenuItem { text: "New Terminal"; onTriggered: Quickshell.execDetached(["atlas-terminal"]) }
                    MenuSeparator {}
                    MacMenuItem { text: "Close Window"; enabled: !!bar.activeWindow; onTriggered: bar.activeWindow?.close() }
                }
            }
            MenuButton {
                text: "Edit"
                onClicked: editMenu.open()
                MacMenu {
                    id: editMenu
                    owner: bar
                    category: "Edit"
                    y: bar.height
                    MacMenuItem { text: "Show Clipboard"; onTriggered: bar.launcherRequested("clipboard") }
                    MacMenuItem { text: "Emoji & Symbols"; onTriggered: bar.launcherRequested("symbols") }
                }
            }
            MenuButton {
                text: "View"
                onClicked: viewMenu.open()
                MacMenu {
                    id: viewMenu
                    owner: bar
                    category: "View"
                    y: bar.height
                    MacMenuItem { text: "Appearance…"; onTriggered: bar.launcherRequested("theme") }
                    MacMenuItem { text: "Wallpaper…"; onTriggered: bar.launcherRequested("wallpaper") }
                    MacMenuItem { text: "Show Notifications"; onTriggered: bar.inboxRequested() }
                }
            }
            MenuButton {
                text: "Go"
                onClicked: places.open()
                MacMenu {
                    id: places
                    owner: bar
                    category: "Go"
                    y: bar.height
                    MacMenuItem { text: "Home"; onTriggered: bar.browse("") }
                    MacMenuItem { text: "Documents"; onTriggered: bar.browse("/Documents") }
                    MacMenuItem { text: "Downloads"; onTriggered: bar.browse("/Downloads") }
                    MacMenuItem { text: "Pictures"; onTriggered: bar.browse("/Pictures") }
                    MacMenuItem { text: "Applications"; onTriggered: bar.searchRequested() }
                }
            }
            MenuButton {
                text: "Window"
                onClicked: windows.open()
                MacMenu {
                    id: windows
                    owner: bar
                    category: "Window"
                    y: bar.height
                    Instantiator {
                        model: ToplevelManager.toplevels.values
                        MacMenuItem {
                            required property var modelData
                            text: (modelData.title || modelData.appId).slice(0, 54)
                            checked: modelData.activated
                            onTriggered: {
                                if (modelData.minimized) modelData.minimized = false;
                                modelData.activate();
                            }
                        }
                        onObjectAdded: (index, item) => windows.insertItem(index, item)
                        onObjectRemoved: (index, item) => windows.removeItem(item)
                    }
                    Instantiator {
                        model: MacWindows.minimized
                        MacMenuItem {
                            required property var modelData
                            text: "Restore " + modelData.title
                            onTriggered: modelData.minimized = false
                        }
                        onObjectAdded: (index, item) => windows.insertItem(index, item)
                        onObjectRemoved: (index, item) => windows.removeItem(item)
                    }
                    MacMenuItem {
                        text: "Minimize"
                        enabled: !!bar.activeWindow
                        onTriggered: {
                            const item = bar.activeId === "org.quickshell" && MacWindows.bars.find(
                                b => b.targetWindow?.title === bar.activeWindow?.title);
                            if (item) item.minimized = true;
                            else if (bar.activeWindow) bar.activeWindow.minimized = true;
                        }
                    }
                }
            }
            MenuButton {
                text: "Help"
                onClicked: helpMenu.open()
                MacMenu {
                    id: helpMenu
                    owner: bar
                    category: "Help"
                    y: bar.height
                    MacMenuItem { text: "Keyboard Shortcuts"; onTriggered: bar.launcherRequested("keybinds") }
                    MacMenuItem { text: "Search Applications"; onTriggered: bar.searchRequested() }
                }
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
        MenuButton {
            visible: UPower.displayDevice?.isPresent === true && bar.width > 650
            text: Math.round((UPower.displayDevice?.percentage ?? 0) * 100) + "%"
            Accessible.name: "Battery charge " + text
            onClicked: bar.controlsRequested()
        }
        MenuButton {
            visible: bar.width > 540
            text: bar.network.wifiDevice?.connected ? "wifi" : bar.network.wifiEnabled ? "wifi_find" : "lan"
            font.family: Design.symbolFontFamily
            font.pixelSize: 21
            Accessible.name: "Network"
            onClicked: bar.panelRequested("wifi")
        }
        MenuButton {
            visible: bar.width > 540
            text: bar.muted ? "volume_off" : "volume_up"
            font.family: Design.symbolFontFamily
            font.pixelSize: 21
            Accessible.name: "Sound controls"
            onClicked: bar.panelRequested("audio")
        }
        MenuButton {
            text: "search"
            font.family: Design.symbolFontFamily
            font.pixelSize: 21
            Accessible.name: "Spotlight"
            onClicked: bar.searchRequested()
        }
        MenuButton {
            Accessible.name: "Control Center"
            width: 35
            onClicked: bar.controlsRequested()
            contentItem: Column {
                spacing: 2
                topPadding: Math.round((height - 14) / 2)
                Repeater {
                    model: 2
                    Rectangle {
                        required property int index
                        width: 17; height: 6; radius: 3
                        color: Colours.onSurface
                        Rectangle {
                            x: parent.index ? 12 : 1; y: 1
                            width: 4; height: 4; radius: 2
                            color: Colours.surface
                        }
                    }
                }
            }
        }
        SystemClock { id: clock; precision: SystemClock.Minutes }
        MenuButton { text: Qt.formatDateTime(clock.date, bar.width > 520 ? "ddd MMM d   h:mm AP" : "h:mm AP"); onClicked: bar.inboxRequested() }
    }
}
