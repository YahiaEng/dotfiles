import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import "../"
import "../dashboard"

PanelWindow {
    id: dock
    signal launcherRequested
    signal dashboardRequested
    property bool taskbar: false
    readonly property var pins: Prefs.getValue("launcher.favouriteApps")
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
    readonly property int cell: taskbar ? 86 : 48
    anchors {
        bottom: true
        left: taskbar
        right: taskbar
    }
    margins.bottom: taskbar || autoHide ? 0 : 8
    implicitWidth: Math.min((screen?.width || 800) - 20, 62 + groups.length * cell)
    implicitHeight: collapsed ? 5 : 52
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
        radius: dock.taskbar ? 0 : 18
        color: Colours.surface
        border.color: Colours.outline
    }
    AtlasButton {
        id: launcher
        palette: AtlasPalette {}
        visible: !dock.collapsed
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: "✦"
        width: 46
        Accessible.name: "Open Atlas launcher"
        onClicked: dock.launcherRequested()
    }
    ListView {
        anchors {
            left: launcher.right
            right: status.left
            verticalCenter: parent.verticalCenter
        }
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
            width: dock.cell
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
            contentItem: Column {
                spacing: 1
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: dock.taskbar ? 26 : app.hovered ? 36 : Math.abs(dock.hoveredIndex - app.index) === 1 ? 30 : 26
                    height: width
                    Behavior on width {
                        NumberAnimation {
                            duration: Motion.standardDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                    source: Quickshell.iconPath(app.modelData.entry?.icon || "application-x-executable")
                    fillMode: Image.PreserveAspectFit
                }
                ShellText {
                    visible: dock.taskbar
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: app.modelData.name
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    color: Colours.onSurface
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 14
                    height: 3
                    radius: 2
                    color: Colours.primary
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
                    onTriggered: Prefs.setValue("launcher.favouriteApps", dock.pins.includes(app.modelData.key) ? dock.pins.filter(id => id !== app.modelData.key) : dock.pins.concat(app.modelData.key))
                }
            }
        }
    }
    Row {
        id: status
        palette: AtlasPalette {}
        readonly property int trayLimit: Math.max(1, Math.floor((dock.width * 0.30 - 44) / 28))
        readonly property var trayItems: dock.taskbar ? SystemTray.items.values : []
        visible: !dock.collapsed
        anchors.right: parent.right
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
            visible: dock.taskbar
            text: Qt.formatTime(clock.date, "hh:mm")
            onClicked: dock.dashboardRequested()
        }
    }
}
