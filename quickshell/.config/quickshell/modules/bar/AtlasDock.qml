import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import "../"
import "../dashboard"

PanelWindow {
    id: dock
    signal launcherRequested
    signal dashboardRequested
    signal overviewRequested
    signal audioRequested
    signal settingsRequested
    property bool taskbar: false
    readonly property var favorites: Prefs.getValue("launcher.favouriteApps")
    readonly property var hiddenApps: Prefs.getValue("bar.hiddenDockApps")
    readonly property var suggestions: {
        const entries = DesktopEntries.applications.values;
        return [["thunar", "org.kde.dolphin"], ["zen", "firefox", "chromium"], ["kitty", "Alacritty"],
                ["codium", "code"], ["spotify", "vlc"]].map(options => options.find(id => entries.some(e => e.id === id))).filter(Boolean);
    }
    readonly property var pins: Array.from(new Set(favorites.concat(suggestions.filter(id => !hiddenApps.includes(id)))))
    function pin(key) {
        if (pins.includes(key)) {
            if (suggestions.includes(key)) Prefs.setValue("bar.hiddenDockApps", hiddenApps.concat(key));
            if (favorites.includes(key)) Prefs.setValue("launcher.favouriteApps", favorites.filter(id => id !== key));
        } else Prefs.setValue("launcher.favouriteApps", favorites.concat(key));
    }
    readonly property var groups: {
        const apps = new Map();
        function add(id, win) {
            const entry = DesktopEntries.heuristicLookup(id);
            const key = entry?.id || id;
            if (!apps.has(key))
                apps.set(key, {
                    key,
                    entry,
                    name: entry?.name || id || win?.title || "Window",
                    windows: []
                });
            if (win)
                apps.get(key).windows.push(win);
        }
        for (const id of pins)
            add(id, null);
        for (const w of ToplevelManager.toplevels.values)
            if (!w.screens.length || w.screens.includes(screen))
                add(w.appId || w.title, w);
        return Array.from(apps.values());
    }
    readonly property bool autoHide: Prefs.getValue("bar.autohideDock")
    property bool revealed: false
    property int hoveredIndex: -2
    readonly property bool collapsed: autoHide && !revealed && Compositor.overlapsBottom(screen, width, 52)
    readonly property int cell: taskbar ? 44 : 52
    anchors {
        bottom: true
        left: taskbar
        right: taskbar
    }
    margins.bottom: taskbar || autoHide ? 0 : 8
    implicitWidth: Math.min((screen?.width || 800) - 20, 126 + groups.length * cell)
    implicitHeight: collapsed ? 5 : taskbar ? 50 : 64
    exclusiveZone: autoHide ? 0 : implicitHeight
    HoverHandler {
        onHoveredChanged: {
            if (hovered) {
                conceal.stop();
                dock.revealed = true;
            } else
                conceal.restart();
        }
    }
    Timer {
        id: conceal
        interval: Motion.standardDuration
        onTriggered: dock.revealed = false
    }
    TapHandler {
        enabled: dock.collapsed
        onTapped: dock.revealed = true
    }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "atlas-app-dock"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    color: "transparent"
    Rectangle {
        anchors.fill: parent
        radius: dock.taskbar ? 0 : 19
        color: Qt.alpha(Colours.surface, dock.taskbar ? 0.97 : 0.90)
        border.color: Qt.alpha(Colours.onSurface, 0.32)
        border.width: dock.taskbar ? 0 : 1
        Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: Qt.alpha(Colours.onSurface, 0.22); visible: dock.taskbar }
    }
    readonly property var workspaceNumber: Compositor.externalWorkspaces
        ? Compositor.workspacesFor(screen?.name).find(w => w.is_active)?.idx
        : Hyprland.monitorFor(screen)?.activeWorkspace?.id
    function groupCell(group) { return taskbar && width >= 800 && group.windows.length ? 128 : cell; }
    readonly property real groupWidth: Math.min(groups.reduce((total, group) => total + groupCell(group), 0),
        Math.max(cell, width - (taskbar ? 2 * Math.max(status.width + 10, workspaceButton.visible ? workspaceButton.width + 10 : 0) + 50 : status.width + 72)))
    AtlasButton {
        id: workspaceButton
        x: 8; anchors.verticalCenter: parent.verticalCenter
        visible: !dock.collapsed && dock.taskbar && dock.width >= 600
        width: 125; height: 38
        Accessible.name: "Workspace overview"
        onClicked: dock.overviewRequested()
        contentItem: Row {
            spacing: 8
            ShellText { anchors.verticalCenter: parent.verticalCenter; text: "view_carousel"; font.family: Design.symbolFontFamily; font.pixelSize: 22; color: Colours.primary }
            ShellText { anchors.verticalCenter: parent.verticalCenter; text: dock.workspaceNumber ? "Desktop " + dock.workspaceNumber : "Task view"; font.pixelSize: 13; color: Colours.onSurface }
        }
        background: Rectangle { radius: 8; color: workspaceButton.hovered ? Colours.surfaceContainerHighest : "transparent" }
    }
    AtlasButton {
        id: launcher
        visible: !dock.collapsed
        x: dock.taskbar ? Math.max(5, (dock.width - dock.groupWidth - width) / 2) : 8
        anchors.verticalCenter: parent.verticalCenter
        width: dock.taskbar ? 44 : 46; height: width
        Accessible.name: "Open Atlas launcher"
        onClicked: dock.launcherRequested()
        ToolTip.visible: hovered; ToolTip.text: "Applications"
        background: Rectangle { radius: 12; color: launcher.hovered || !dock.taskbar ? Colours.primaryContainer : "transparent" }
        contentItem: Item {
            Grid {
                anchors.centerIn: parent; columns: 2; spacing: dock.taskbar ? 2 : 3
                Repeater {
                    model: 4
                    Rectangle { required property int index; width: dock.taskbar ? 10 : 9; height: width; radius: dock.taskbar ? 1 : 3; color: dock.taskbar ? Colours.primary : [Colours.primary, Colours.tertiary, Colours.secondary, Colours.onPrimaryContainer][index] }
                }
            }
        }
    }
    Rectangle {
        visible: !dock.taskbar && !dock.collapsed
        x: launcher.x + launcher.width + 4; anchors.verticalCenter: parent.verticalCenter
        width: 1; height: 27; color: Qt.alpha(Colours.onSurface, 0.22)
    }
    ListView {
        x: launcher.x + launcher.width + (dock.taskbar ? 2 : 9)
        width: dock.groupWidth
        anchors.verticalCenter: parent.verticalCenter
        palette: AtlasPalette {}
        visible: !dock.collapsed
        height: 50
        clip: true
        orientation: ListView.Horizontal
        boundsBehavior: Flickable.StopAtBounds
        model: dock.groups
        WheelHandler {
            onWheel: event => parent.contentX = Math.max(0, Math.min(parent.contentWidth - parent.width, parent.contentX - event.angleDelta.y / 2))
        }
        delegate: AtlasButton {
            id: app
            required property int index
            onHoveredChanged: {
                if (hovered)
                    dock.hoveredIndex = index;
                else if (dock.hoveredIndex === index)
                    dock.hoveredIndex = -2;
            }
            required property var modelData
            width: dock.groupCell(modelData)
            height: 50
            Accessible.name: modelData.name
            ToolTip.visible: hovered && !actions.visible
            ToolTip.text: modelData.name
            function launch() {
                if (modelData.entry)
                    AppLaunch.launchDesktop(modelData.entry.id + ".desktop");
            }
            onClicked: {
                if (modelData.windows.length === 1)
                    modelData.windows[0].activate();
                else if (modelData.windows.length)
                    actions.popup();
                else
                    launch();
            }
            onPressAndHold: actions.popup()
            Keys.onMenuPressed: actions.popup()
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: actions.popup()
            }
            readonly property bool focused: modelData.windows.some(w => w.activated)
            background: Rectangle {
                anchors.margins: 3; radius: 8
                color: app.hovered || (dock.taskbar && app.focused) ? Colours.surfaceContainerHighest : "transparent"
            }
            contentItem: Item {
                Image {
                    id: appIcon
                    anchors.verticalCenter: parent.verticalCenter
                    x: app.width > dock.cell ? 4 : (parent.width - width) / 2
                    anchors.verticalCenterOffset: -2
                    width: dock.taskbar ? 27 : app.hovered ? 44 : Math.abs(dock.hoveredIndex - app.index) === 1 ? 39 : 35
                    height: width
                    Behavior on width { NumberAnimation { duration: Motion.standardDuration; easing.type: Easing.OutCubic } }
                    source: app.modelData.entry?.icon ? Quickshell.iconPath(app.modelData.entry.icon, "") : ""
                    fillMode: Image.PreserveAspectFit
                }
                ShellText {
                    visible: app.width > dock.cell
                    x: appIcon.x + appIcon.width + 6; width: Math.max(0, parent.width - x)
                    anchors.verticalCenter: parent.verticalCenter
                    text: app.modelData.name; elide: Text.ElideRight; color: Colours.onSurface; font.pixelSize: 12
                }
                ShellText {
                    anchors.centerIn: appIcon
                    visible: appIcon.status !== Image.Ready
                    text: app.modelData.name.slice(0, 1).toUpperCase(); color: Colours.primary
                    font.weight: Font.Bold; font.pixelSize: 21
                }
                Rectangle {
                    anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                    width: dock.taskbar ? app.focused ? 17 : 7 : 4; height: dock.taskbar ? 3 : 4
                    radius: 2; color: app.focused ? Colours.primary : Colours.onSurfaceVariant
                    visible: app.modelData.windows.length > 0
                }
            }
            Menu {
                id: actions
                popupType: Popup.Window
                y: -implicitHeight
                Instantiator {
                    model: app.modelData.windows
                    MenuItem {
                        required property var modelData
                        text: modelData.title || app.modelData.name
                        onTriggered: modelData.activate()
                    }
                    onObjectAdded: (index, object) => actions.insertItem(index, object)
                    onObjectRemoved: (index, object) => actions.removeItem(object)
                }
                MenuItem {
                    text: "New window"
                    enabled: !!app.modelData.entry
                    onTriggered: app.launch()
                }
                MenuItem {
                    enabled: !!app.modelData.entry
                    text: dock.pins.includes(app.modelData.key) ? "Unpin" : "Pin to bar"
                    onTriggered: dock.pin(app.modelData.key)
                }
            }
        }
    }
    Row {
        id: status
        palette: AtlasPalette {}
        readonly property int trayLimit: Math.max(1, Math.floor((dock.width * 0.26 - 110) / 28))
        readonly property var trayItems: dock.taskbar ? SystemTray.items.values : []
        visible: !dock.collapsed
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        Repeater {
            model: status.trayItems.slice(0, status.trayLimit)
            AtlasButton {
                required property var modelData
                width: 28
                height: 32
                contentItem: Image {
                    source: modelData.icon
                    fillMode: Image.PreserveAspectFit
                }
                Accessible.name: modelData.title
                onClicked: {
                    if (!modelData.onlyMenu)
                        modelData.activate();
                    else {
                        const p = mapToItem(null, 0, 0);
                        modelData.display(dock, p.x, p.y);
                    }
                }
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: {
                        const p = parent.mapToItem(null, 0, 0);
                        parent.modelData.display(dock, p.x, p.y);
                    }
                }
            }
        }
        AtlasButton {
            visible: status.trayItems.length > status.trayLimit
            width: 28
            text: "⋯"
            Accessible.name: "More tray icons"
            onClicked: overflow.popup()
            Menu {
                id: overflow
                popupType: Popup.Window
                y: -implicitHeight
                Instantiator {
                    model: status.trayItems.slice(status.trayLimit)
                    MenuItem {
                        required property var modelData
                        text: modelData.title || modelData.id
                        onTriggered: {
                            if (!modelData.onlyMenu)
                                modelData.activate();
                            else
                                modelData.display(dock, dock.width - 36, 0);
                        }
                    }
                    onObjectAdded: (i, entry) => overflow.insertItem(i, entry)
                    onObjectRemoved: (i, entry) => overflow.removeItem(entry)
                }
            }
        }
        SystemClock {
            id: clock
            precision: SystemClock.Minutes
        }
        AtlasButton {
            id: control
            anchors.verticalCenter: parent.verticalCenter
            width: 42; height: 40
            Accessible.name: dock.taskbar ? "Audio mixer" : "Settings"
            onClicked: dock.taskbar ? dock.audioRequested() : dock.settingsRequested()
            ToolTip.visible: hovered; ToolTip.text: Accessible.name
            contentItem: ShellText { horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: dock.taskbar ? "volume_up" : "tune"; font.family: Design.symbolFontFamily; font.pixelSize: 23; color: Colours.onSurface }
            background: Rectangle { radius: 10; color: control.hovered || !dock.taskbar ? Colours.surfaceContainerHigh : "transparent" }
        }
        AtlasButton {
            id: dateButton
            visible: dock.taskbar; width: 79; height: 42
            Accessible.name: "Clock and dashboard"
            onClicked: dock.dashboardRequested()
            contentItem: Column {
                ShellText { width: parent.width; horizontalAlignment: Text.AlignRight; text: Qt.formatTime(clock.date, "HH:mm"); font.pixelSize: 14; font.weight: Font.DemiBold; color: Colours.onSurface }
                ShellText { width: parent.width; horizontalAlignment: Text.AlignRight; text: Qt.formatDate(clock.date, "ddd, d MMM"); font.pixelSize: 11; color: Colours.onSurfaceVariant }
            }
            background: Rectangle { radius: 7; color: dateButton.hovered ? Colours.surfaceContainerHigh : "transparent" }
        }
    }
}
