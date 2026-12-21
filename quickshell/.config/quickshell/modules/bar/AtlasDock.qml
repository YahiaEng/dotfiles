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
    readonly property real startCenter: launcher.x + launcher.width / 2
    signal launcherRequested
    signal notificationsRequested
    signal recentRequested(real inset)
    signal overviewRequested
    signal audioRequested(real inset)
    signal settingsRequested
    signal dismissRequested()
    signal calendarRequested()
    property bool calendarOpen: false
    property bool popoutOpen: false
    property bool idleHidden: false
    property bool taskbar: false
    property bool bluetoothEnabled: false
    property var lastActiveWindow: ({})
    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() {
            const win = ToplevelManager.activeToplevel;
            if (win && !dock.taskbar)
                dock.lastActiveWindow[win.appId] = win;
        }
    }
    onGroupsChanged: {
        const keep = {};
        for (const group of groups)
            for (const win of group.windows)
                if (lastActiveWindow[win.appId] === win) keep[win.appId] = win;
        lastActiveWindow = keep;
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
        for (const id of DockApps.pins)
            add(id, null);
        for (const w of ToplevelManager.toplevels.values)
            if (!w.screens.length || w.screens.includes(screen))
                add(w.appId || w.title, w);
        const ordered = Array.from(apps.values());
        if (!dock.taskbar) {
            for (const bar of MacWindows.minimized)
                ordered.push({ key: bar.title, name: bar.title, minimizedBar: bar, windows: [] });
            const files = ordered.findIndex(group => group.key === "dev.noctalia.luciole");
            if (files >= 0 && files < DockApps.pins.length)
                ordered.unshift(ordered.splice(files, 1)[0]);
            ordered.splice(ordered[0]?.key === "dev.noctalia.luciole" ? 1 : 0, 0,
                { key: "atlas-applications", launcher: true, name: "Applications", windows: [] });
        }
        return ordered;
    }
    readonly property bool glass: Prefs.getValue("appearance.windowMaterial") === "liquid-glass"
    readonly property bool autoHide: Prefs.getValue("bar.autohideDock")
    property bool revealed: false
    // Animate only entry and exit. Pointer motion samples the same continuous
    // curve for all icons, with no layout changes or per-cell animation restart.
    readonly property real pointerX: dockHover.point.position.x
    property real magnification: !taskbar && !collapsed && dockHover.hovered ? 1 : 0
    Behavior on magnification {
        enabled: Motion.motionEnabled
        NumberAnimation { duration: Motion.staggerOffsetDuration; easing.type: Easing.OutQuad }
    }
    function zoomAt(center) {
        if (!magnification) return 1;
        const delta = (pointerX - center) / (cell * 1.65);
        const falloff = Math.max(0, 1 - delta * delta);
        return 1 + 0.16 * magnification * falloff * falloff;
    }
    readonly property bool shouldHide: idleHidden || (autoHide && Compositor.overlapsBottom(screen, width, 52))
    readonly property bool collapsed: shouldHide && !revealed && !popoutOpen
    // Mango can send leave when the dock resizes under a stationary pointer.
    // Keep the edge target stationary until the pointer moves onto the dock.
    LazyLoader {
        id: wakeStrip
        active: dock.visible && dock.shouldHide && !dock.popoutOpen
        PanelWindow {
            screen: dock.screen
            anchors { bottom: true; left: dock.taskbar; right: dock.taskbar }
            implicitWidth: dock.implicitWidth
            readonly property bool edgeOccupied: edgeHover.hovered
            implicitHeight: 4
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "atlas-dock-reveal"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            color: "transparent"
            TapHandler { onTapped: { dock.revealed = true; conceal.restart(); } }
            HoverHandler {
                id: edgeHover
                onHoveredChanged: {
                    if (hovered) {
                        conceal.stop();
                        dock.revealed = true;
                    } else conceal.restart();
                }
            }
        }
    }
    property Item hintTarget: null
    function updateHint(button) {
        if (button.hovered) hintTarget = button;
        else if (hintTarget === button) hintTarget = null;
    }
    onHintTargetChanged: {
        hint.visible = false;
        if (hintTarget) hintDelay.restart();
        else hintDelay.stop();
    }
    Timer {
        id: hintDelay
        interval: dock.taskbar ? 450 : 260
        onTriggered: if (dock.hintTarget?.hovered && !dock.collapsed) hint.visible = true
    }
    PopupWindow {
        id: hint
        visible: false
        anchor.item: dock.hintTarget
        anchor.edges: Edges.Top
        anchor.gravity: Edges.Top
        anchor.margins.top: 6
        grabFocus: false
        mask: Region {}
        color: "transparent"
        implicitWidth: hintLabel.implicitWidth + 20
        implicitHeight: hintLabel.implicitHeight + 10
        Rectangle {
            anchors.fill: parent; radius: 7
            color: Colours.surfaceContainerHigh
            border.color: Qt.alpha(Colours.onSurface, 0.2)
            ShellText {
                id: hintLabel; anchors.centerIn: parent
                text: dock.hintTarget?.Accessible.name ?? ""
                font.pixelSize: 13; color: Colours.onSurface
            }
        }
    }
    readonly property int cell: taskbar ? 44 : 62
    anchors {
        bottom: true
        left: taskbar
        right: taskbar
    }
    margins.bottom: taskbar || autoHide || idleHidden ? 0 : 8
    implicitWidth: Math.min((screen?.width || 800) - 20, (taskbar ? 166 : 4 * cell + 34) + groups.length * cell + (privacy.visible ? privacy.width : 0) + (recordButton.visible ? recordButton.width : 0) + (focusButton.visible ? focusButton.width : 0))
    implicitHeight: collapsed ? 5 : taskbar ? 50 : 80
    exclusiveZone: autoHide ? 0 : taskbar ? 50 : 80
    LazyLoader {
        active: dock.popoutOpen
        TaskbarDismissArea {
            screen: dock.screen
            barInset: dock.visible ? dock.implicitHeight : 0
            onDismissRequested: dock.dismissRequested()
        }
    }
    HoverHandler {
        id: dockHover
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
        onTriggered: dock.revealed = dockHover.hovered || !!wakeStrip.item?.edgeOccupied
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
        radius: AppearanceStyle.pixel ? 0 : dock.taskbar ? 0 : dock.glass ? 29 : 24
        PixelFrame { anchors.fill: parent; visible: AppearanceStyle.pixel }
        color: Qt.alpha(Colours.surface, dock.glass ? (dock.taskbar ? 0.66 : 0.36) : dock.taskbar ? 0.97 : 0.90)
        border.color: Qt.alpha(Colours.onSurface, 0.32)
        border.width: dock.taskbar || dock.glass ? 0 : 1
        GlassRim { anchors.fill: parent; visible: dock.glass && !dock.taskbar; cornerRadius: parent.radius }
        Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: Qt.alpha(Colours.onSurface, 0.22); visible: dock.taskbar }
    }
    MouseArea {
        anchors.fill: parent
        enabled: dock.popoutOpen
        acceptedButtons: Qt.AllButtons
        onPressed: dock.dismissRequested()
    }
    readonly property int navigationWidth: (dock.taskbar ? launcher.width : 0) + (workspaceButton.visible ? workspaceButton.width : 0)
        + (aiButton.visible ? aiButton.width : 0)
    readonly property real groupWidth: Math.max(0, Math.min(groups.length * cell,
        width - navigationWidth - status.width - (taskbar ? 20 : 28)))
    AtlasButton {
        id: workspaceButton
        x: launcher.x + launcher.width; anchors.verticalCenter: parent.verticalCenter
        visible: !dock.collapsed && dock.taskbar && dock.width >= 600
        width: 42; height: 38
        Accessible.name: "Task View"
        onHoveredChanged: dock.updateHint(this)
        onClicked: dock.overviewRequested()
        contentItem: ShellText {
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            text: "filter_none"; font.family: Design.symbolFontFamily; font.pixelSize: 21; color: Colours.onSurface
        }
        background: Rectangle { radius: 8; color: workspaceButton.hovered ? Colours.surfaceContainerHighest : "transparent" }
    }
    AtlasButton {
        id: launcher
        visible: dock.taskbar && !dock.collapsed
        x: dock.taskbar ? Math.max(5, Math.min((dock.width - dock.groupWidth - dock.navigationWidth) / 2, status.x - dock.groupWidth - dock.navigationWidth - 8)) : 8
        anchors.verticalCenter: parent.verticalCenter
        width: 44; height: width
        Accessible.name: "Start"
        onClicked: dock.launcherRequested()
        onHoveredChanged: dock.updateHint(this)
        background: Rectangle { radius: 12; color: launcher.hovered && dock.taskbar ? Colours.primaryContainer : "transparent" }
        contentItem: Item {
            Grid {
                anchors.centerIn: parent; columns: 2; spacing: 2
                Repeater {
                    model: 4
                    Rectangle { width: 10; height: width; radius: 1; color: Colours.primary }
                }
            }
        }
    }
    AiWorkspaceButton {
        id: aiButton
        output: dock.screen
        bottomBar: true
        x: launcher.x + launcher.width + (workspaceButton.visible ? workspaceButton.width : 0)
        anchors.verticalCenter: parent.verticalCenter
        visible: dock.taskbar && !dock.collapsed
        width: 38
        height: 38
        background: Rectangle {
            radius: 8
            color: aiButton.checked ? Colours.primaryContainer : aiButton.hovered ? Colours.surfaceContainerHighest : "transparent"
            border.color: Colours.primary
            border.width: aiButton.visualFocus ? 1 : 0
        }
    }
    Rectangle {
        visible: !dock.taskbar && !dock.collapsed
        x: status.x - 7; anchors.verticalCenter: parent.verticalCenter
        width: 1; height: 45; color: Qt.alpha(Colours.onSurface, 0.22)
    }
    ListView {
        id: appList
        x: launcher.x + dock.navigationWidth + (dock.taskbar ? 2 : 0)
        width: dock.groupWidth
        anchors.verticalCenter: parent.verticalCenter
        palette: AtlasPalette {}
        visible: !dock.collapsed
        height: dock.taskbar ? 50 : 78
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
            onHoveredChanged: dock.updateHint(app)
            readonly property real zoom: dock.zoomAt(appList.x + x - appList.contentX + width / 2)
            required property var modelData
            width: dock.cell
            height: dock.taskbar ? 50 : 78
            verticalPadding: dock.taskbar ? 4 : 3
            Rectangle {
                visible: !dock.taskbar && app.index > 0 && app.index === DockApps.pins.length + 1
                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                width: 1; height: 26; color: Qt.alpha(Colours.onSurface, 0.24)
            }
            Accessible.name: modelData.name
            function launch() {
                dock.hintTarget = null;
                if (modelData.minimizedBar) {
                    modelData.minimizedBar.minimized = false;
                    return;
                }
                if (modelData.launcher) {
                    dock.launcherRequested();
                    return;
                }
                if (!dock.taskbar && Motion.motionEnabled) bounce.restart();
                if (modelData.entry)
                    AppLaunch.launchDesktop(modelData.entry.id + ".desktop");
            }
            onClicked: {
                dock.dismissRequested();
                const windows = modelData.windows;
                if (!windows.length) {
                    launch();
                } else if (dock.taskbar && windows.length > 1) {
                    actions.open();
                } else {
                    const last = dock.lastActiveWindow[windows[0].appId];
                    const win = windows.find(w => w.activated) ?? (windows.includes(last) ? last : null)
                        ?? windows.find(w => !w.minimized) ?? windows[0];
                    if (dock.taskbar && win.activated)
                        win.minimized = true;
                    else {
                        if (win.minimized) win.minimized = false;
                        win.activate();
                    }
                }
            }
            TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: app.launch() }
            onPressAndHold: if (!modelData.launcher) actions.open()
            Keys.onMenuPressed: modelData.launcher ? launch() : actions.open()
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: app.modelData.launcher ? app.launch() : actions.open()
            }
            readonly property bool focused: modelData.windows.some(w => w.activated)
            background: Rectangle {
                anchors.margins: 3; radius: 8
                color: dock.taskbar && (app.hovered || app.focused) ? Colours.surfaceContainerHighest : "transparent"
            }
            contentItem: Item {
                Rectangle {
                    visible: !dock.taskbar && !appIcon.art
                    anchors.centerIn: appIcon
                    transformOrigin: Item.Bottom
                    scale: app.zoom
                    width: appIcon.width * 1.09
                    height: width
                    radius: width * 0.27
                    border.color: Qt.alpha(Colours.highlightWhite, 0.62)
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.alpha(Colours.highlightWhite, 0.90) }
                        GradientStop { position: 1; color: Qt.alpha(Colours.highlightWhite, 0.57) }
                    }
                }
                Image {
                    id: appIcon
                    anchors.verticalCenter: parent.verticalCenter
                    x: (parent.width - width) / 2
                    anchors.verticalCenterOffset: -2
                    width: dock.taskbar ? 27 : art ? 55 : 48
                    height: width
                    scale: app.zoom
                    transformOrigin: Item.Bottom
                    readonly property string art: dock.taskbar ? "" : app.modelData.launcher ? "apps" : app.modelData.minimizedBar?.artwork || DockApps.artwork(app.modelData.key)
                    transform: Scale {
                        id: bounceScale
                        origin.x: appIcon.width / 2
                        origin.y: appIcon.height
                    }
                    SequentialAnimation {
                        id: bounce
                        NumberAnimation { target: bounceScale; property: "yScale"; to: 0.78; duration: Motion.staggerOffsetDuration; easing.type: Easing.OutQuad }
                        NumberAnimation { target: bounceScale; property: "yScale"; to: 1; duration: Motion.spatialInDuration; easing.type: Easing.OutBack }
                    }
                    source: art ? Qt.resolvedUrl("../../assets/macos/" + art + ".svg") : app.modelData.entry?.icon ? Quickshell.iconPath(app.modelData.entry.icon, "") : ""
                    fillMode: Image.PreserveAspectFit
                }
                ShellText {
                    anchors.centerIn: appIcon
                    transformOrigin: Item.Bottom
                    scale: app.zoom
                    visible: appIcon.status !== Image.Ready
                    text: app.modelData.name.slice(0, 1).toUpperCase(); color: Colours.primary
                    font.weight: Font.Bold; font.pixelSize: 21
                }
                Rectangle {
                    visible: !!app.modelData.minimizedBar
                    anchors { right: appIcon.right; bottom: appIcon.bottom }
                    width: 19; height: 19; radius: 9.5
                    color: Colours.primary
                    border.color: Colours.surface
                    ShellText {
                        anchors.centerIn: parent
                        symbol: "open_in_new"
                        font.pixelSize: 13
                        color: Colours.onPrimary
                    }
                }
                Rectangle {
                    anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                    width: dock.taskbar ? app.focused ? 17 : 7 : 4; height: dock.taskbar ? 3 : 4
                    radius: 2; color: !dock.taskbar ? Colours.onSurface : app.focused ? Colours.primary : Colours.onSurfaceVariant
                    visible: app.modelData.windows.length > 0
                }
            }
            AtlasMenu {
                id: actions
                palette: AtlasPalette {}
                onAboutToShow: { dock.hintTarget = null; dock.dismissRequested(); }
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
                    visible: !!app.modelData.minimizedBar
                    text: "Restore"
                    onTriggered: app.launch()
                }
                MenuItem {
                    visible: !app.modelData.minimizedBar
                    text: "New window"
                    enabled: !!app.modelData.entry
                    onTriggered: app.launch()
                }
                MenuItem {
                    visible: !app.modelData.minimizedBar
                    enabled: !!app.modelData.entry
                    text: DockApps.pins.includes(app.modelData.key) ? "Unpin" : "Pin to bar"
                    onTriggered: DockApps.pin(app.modelData.key)
                }
            }
        }
    }
    Row {
        id: status
        palette: AtlasPalette {}
        readonly property real fixedWidth: control.width + bell.width + dateButton.width
            + (powerButton.visible ? powerButton.width : 0)
            + (focusButton.visible ? focusButton.width : 0) + (recordButton.visible ? recordButton.width : 0)
            + (privacy.visible ? privacy.width : 0)
        readonly property int traySlots: Math.max(0, Math.floor((dock.width / 2 - fixedWidth - 12) / 28))
        readonly property int trayLimit: trayItems.length > traySlots ? Math.max(0, traySlots - 1) : traySlots
        readonly property var trayItems: dock.taskbar ? SystemTray.items.values : []
        visible: !dock.collapsed
        anchors.right: parent.right
        anchors.rightMargin: dock.taskbar ? 6 : 10
        anchors.verticalCenter: parent.verticalCenter
        Repeater {
            model: status.trayItems.slice(0, status.trayLimit)
            AtlasButton {
                id: trayButton
                required property var modelData
                width: 28
                height: 32
                anchors.verticalCenter: parent.verticalCenter
                contentItem: TaskbarTrayGlyph { id: trayGlyph; entry: trayButton.modelData; bluetoothEnabled: dock.bluetoothEnabled }
                background: Rectangle {
                    radius: 7
                    color: trayButton.down ? Colours.primaryContainer : trayButton.hovered ? Colours.surfaceContainerHighest
                        : trayGlyph.bluetooth ? "transparent" : Colours.surfaceContainerHigh
                    border.width: trayButton.visualFocus ? 2 : 0
                    border.color: Colours.primary
                }
                Accessible.name: trayGlyph.bluetooth ? "Bluetooth" : modelData.title
                onHoveredChanged: dock.updateHint(this)
                onClicked: {
                    dock.dismissRequested();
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
                        dock.dismissRequested();
                        const p = parent.mapToItem(null, 0, 0);
                        parent.modelData.display(dock, p.x, p.y);
                    }
                }
            }
        }
        AtlasButton {
            id: overflowButton
            visible: status.trayItems.length > status.trayLimit
            width: 28
            text: "⋯"
            Accessible.name: "More tray icons"
            onClicked: { dock.dismissRequested(); overflow.open(); }
            AtlasMenu {
                id: overflow
                palette: AtlasPalette {}
                popupType: Popup.Window
                height: Math.min(implicitHeight, (dock.screen?.height || 720) - dock.height - 12)
                y: -height
                background: Rectangle {
                    implicitWidth: 216
                    implicitHeight: 36
                    radius: 8
                    color: Colours.surfaceContainerHigh
                    border.color: Colours.outline
                }
                Instantiator {
                    model: status.trayItems.slice(status.trayLimit)
                    MenuItem {
                        id: trayEntry
                        required property var modelData
                        text: modelData.id === "blueman" ? "Bluetooth" : modelData.title || modelData.id
                        Accessible.name: text
                        contentItem: Row {
                            spacing: 8
                            TaskbarTrayGlyph {
                                width: 20; height: 20
                                anchors.verticalCenter: parent.verticalCenter
                                entry: trayEntry.modelData
                                bluetoothEnabled: dock.bluetoothEnabled
                            }
                            ShellText {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(0, parent.width - 26)
                                text: trayEntry.text
                                color: Colours.onSurface
                                elide: Text.ElideRight
                            }
                        }
                        background: Rectangle {
                            implicitHeight: 32
                            radius: 6
                            color: trayEntry.highlighted ? Colours.surfaceContainerHighest : "transparent"
                        }
                        onTriggered: {
                            if (!modelData.onlyMenu)
                                modelData.activate();
                            else
                                modelData.display(dock, status.x + overflowButton.x, overflowButton.y + status.y);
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
        FocusButton { id: focusButton; anchors.verticalCenter: parent.verticalCenter }
        RecordingButton { id: recordButton; anchors.verticalCenter: parent.verticalCenter }
        PrivacyButton { id: privacy; anchors.verticalCenter: parent.verticalCenter }
        Repeater {
            model: dock.taskbar ? [] : [
                ["calendar", "Calendar"], ["settings", "System Settings"],
                ["downloads", "Downloads"], ["trash", "Trash"]
            ]
            AtlasButton {
                id: utility
                required property var modelData
                width: dock.cell; height: dock.cell
                Accessible.name: modelData[1]
                onHoveredChanged: dock.updateHint(this)
                onClicked: {
                    dock.hintTarget = null;
                    if (modelData[0] !== "calendar") dock.dismissRequested();
                    switch (modelData[0]) {
                    case "settings": dock.settingsRequested(); break;
                    case "calendar": dock.calendarRequested(); break;
                    case "downloads": Quickshell.execDetached(["luciole", Quickshell.env("HOME") + "/Downloads"]); break;
                    case "trash": Quickshell.execDetached(["luciole", "trash:///"]); break;
                    }
                }
                background: Rectangle { color: "transparent"; radius: 14; border.width: utility.visualFocus ? 2 : 0; border.color: Colours.primary }
                contentItem: Item {
                    DockImage {
                        artwork: utility.modelData[0]
                        scale: dock.zoomAt(utility.parent.x + utility.x + utility.width / 2)
                        ShellText {
                            visible: parent.artwork === "calendar"
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height * 0.07
                            text: Qt.formatDate(clock.date, "ddd").toUpperCase()
                            color: Colours.highlightWhite; font.bold: true; font.pixelSize: parent.width * 0.17
                        }
                        ShellText {
                            visible: parent.artwork === "calendar"
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height * 0.30
                            text: Qt.formatDate(clock.date, "d")
                            color: Colours.shadeBlack; font.weight: Font.Medium; font.pixelSize: parent.width * 0.52
                        }
                    }
                }
            }
        }
        AtlasButton {
            id: control
            visible: dock.taskbar
            anchors.verticalCenter: parent.verticalCenter
            width: 42; height: 40
            Accessible.name: dock.taskbar ? "Quick Settings" : "Settings"
            onClicked: dock.taskbar ? dock.audioRequested(dock.width - status.x - control.x - control.width) : dock.settingsRequested()
            onHoveredChanged: dock.updateHint(this)
            contentItem: ShellText { horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; symbol: dock.taskbar ? "volume_up" : "tune"; font.pixelSize: 23; color: Colours.onSurface }
            background: Rectangle { radius: 10; color: control.hovered || !dock.taskbar ? Colours.surfaceContainerHigh : "transparent" }
        }
        AtlasButton {
            id: bell
            visible: dock.taskbar
            anchors.verticalCenter: parent.verticalCenter
            width: 38; height: 40
            Accessible.name: "Recent notifications"
            onHoveredChanged: dock.updateHint(this)
            onClicked: {
                dock.hintTarget = null;
                const rightEdge = (dock.taskbar ? 0 : (dock.screen.width - dock.width) / 2) + status.x + bell.x + bell.width;
                dock.recentRequested(Math.max(8, dock.screen.width - rightEdge));
            }
            contentItem: ShellText {
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: "notifications"; font.family: Design.symbolFontFamily; font.pixelSize: 22; color: Colours.onSurface
            }
            background: Rectangle { radius: 9; color: bell.hovered ? Colours.surfaceContainerHigh : "transparent" }
        }
        AtlasButton {
            id: powerButton
            anchors.verticalCenter: parent.verticalCenter
            visible: dock.taskbar && BarEntryModel.entryVisible("power")
            width: 38; height: 40
            activationSound: ""
            Accessible.name: "Power Menu"
            onHoveredChanged: dock.updateHint(this)
            onClicked: {
                dock.hintTarget = null;
                PopoutController.requestPowerMenu(dock.screen);
            }
            contentItem: ShellText {
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                symbol: "power_settings_new"
                font.pixelSize: 21
                color: Colours.onSurface
            }
            background: Rectangle { radius: 9; color: powerButton.hovered ? Colours.surfaceContainerHigh : "transparent" }
        }
        AtlasButton {
            id: dateButton
            visible: dock.taskbar; width: Math.min(144, Math.max(79, dateLabel.implicitWidth + horizontalPadding * 2)); height: 42
            Accessible.name: "Clock and calendar"
            onClicked: dock.calendarRequested()
            LazyLoader {
                id: calendarLoader
                active: dock.visible && dock.calendarOpen
                TaskbarCalendar {
                    screen: dock.screen
                    today: clock.date
                    onDismissRequested: dock.dismissRequested()
                    onNotificationsRequested: dock.notificationsRequested()
                }
            }
            contentItem: Column {
                ShellText { width: parent.width; horizontalAlignment: Text.AlignRight; text: Qt.formatTime(clock.date, "HH:mm"); font.pixelSize: 14; font.weight: Font.DemiBold; color: Colours.onSurface }
                ShellText { id: dateLabel; width: parent.width; elide: Text.ElideRight; horizontalAlignment: Text.AlignRight; text: Qt.formatDate(clock.date, "ddd, d MMM"); font.pixelSize: 11; color: Colours.onSurfaceVariant }
            }
            background: Rectangle { radius: 7; color: dateButton.hovered ? Colours.surfaceContainerHigh : "transparent" }
        }
    }
}
