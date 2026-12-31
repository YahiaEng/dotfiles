import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Services.SystemTray
import "../"
import "../dashboard"
import "../notifications"
import "rail.js" as Rail
import "spine.js" as Flow

Item {
    id: rail
    required property var host
    readonly property bool vertical: host.vertical
    readonly property bool leftSide: host.onLeft
    readonly property int length: vertical ? height : width
    readonly property int depth: vertical ? width : height
    readonly property bool spine: host.spine
    readonly property bool folio: BarStyle.shape === "folio"
    readonly property bool mosaic: BarStyle.shape === "mosaic"
    readonly property bool consoleBar: BarStyle.shape === "console"
    readonly property bool cove: BarStyle.shape === "cove"
    readonly property color ink: folio ? Colours.surface : Colours.onSurface
    readonly property color paper: folio ? Colours.onSurface : Colours.surface
    readonly property var spaces: Compositor.externalWorkspaces ? Compositor.barWorkspaces(host.screen?.name) : Hyprland.workspaces.values
    readonly property var current: Compositor.externalWorkspaces
        ? spaces.find(ws => ws.is_active && ws.output === host.screen?.name)
        : Hyprland.monitorFor(host.screen)?.activeWorkspace
    readonly property int active: numberOf(current)
    readonly property var numbers: {
        if (Prefs.getValue("bar.capsules.workspaces") === false) return [];
        const ids = Compositor.externalWorkspaces ? [] : [1,2,3,4,5,6];
        for (const ws of spaces) {
            const n = numberOf(ws);
            if (n > 0 && n !== Compositor.aiWorkspaceNumber && !ids.includes(n)) ids.push(n);
        }
        return ids.sort((a,b) => a-b);
    }
    function numberOf(ws) {
        return !ws ? 0 : Compositor.externalWorkspaces ? Compositor.workspaceNumber(ws) : ws.id;
    }
    function space(n) {
        return spaces.find(ws => numberOf(ws) === n);
    }
    function windows(ws) {
        return Compositor.externalWorkspaces ? Compositor.windowsInWorkspace(ws) : ws?.toplevels.values ?? [];
    }
    function remote(ws) {
        if (!ws) return "";
        const name = Compositor.externalWorkspaces ? ws.output : ws.monitor?.name;
        return name && name !== host.screen?.name ? name : "";
    }
    function app(ws) {
        const first = windows(ws)[0];
        const id = (first?.app_id || first?.wayland?.appId || first?.lastIpcObject?.class || "").split(".").pop();
        if (!id) return {name: "Empty", icon: "add"};
        const match = [
            [/zen|firefox|chrom|brave/i,"Web","language"], [/codium|code|idea|studio/i,"Code","code"],
            [/foot|kitty|term/i,"Shell","terminal"], [/discord|slack|telegram/i,"Chat","chat"],
            [/spotify|music/i,"Music","music_note"], [/luciole|thunar|files/i,"Files","folder"]
        ].find(row => row[0].test(id));
        return match ? {name:match[1], icon:match[2]} : {name:id, icon:"apps"};
    }
    function activate(n) {
        PopoutController.closeNow();
        const ws = space(n);
        if (Compositor.externalWorkspaces) {
            if (ws) Compositor.focusWorkspace(ws.id, host.screen.name);
        } else if (ws) ws.activate();
        else if (Number.isInteger(n) && n >= 1 && n <= 10)
            Hyprland.dispatch("hl.dsp.focus({workspace=" + n + "})");
    }
    readonly property var trayItems: SystemTray.items.values.filter(item => item && !/^(nm-applet|blueman)/i.test(item.id))
    readonly property var wired: Networking.devices.values.find(dev => dev.type === DeviceType.Wired && dev.connected)
    readonly property var available: {
        const enabled = name => Prefs.getValue("bar.capsules." + name) !== false;
        const items = ["ai","controls","handle","readout"];
        if (enabled("launcher")) items.push("launcher");
        if (enabled("systemTray")) items.push("tray");
        if (enabled("system")) {
            if (["cpu","ram","disk","gpu"].some(id => BarEntryModel.entryVisible(id))) items.push("resources");
            if (BarEntryModel.entryVisible("updates")) items.push("updates");
        }
        if (enabled("clockActions"))
            for (const id of ["clock","notifications","settings","power"])
                if (BarEntryModel.entryVisible(id)) items.push(id);
        if (enabled("mediaConnectivity")) {
            for (const id of ["audio","bluetooth","media"])
                if (BarEntryModel.entryVisible(id)) items.push(id);
            if (BarEntryModel.entryVisible("battery") && BarBattery.present) items.push("battery");
            if (BarEntryModel.entryVisible("network")) items.push("wifi","ethernet");
        }
        return items;
    }
    // A frame strip can shorten just one end of the layer. Convert the
    // display midpoint to local coordinates before laying out the title.
    readonly property real midpoint: spine && host.screen
        ? (vertical ? host.screen.height : host.screen.width) / 2 - host.alongOrigin : length / 2
    readonly property var plan: Rail.layout(BarStyle.shape, vertical, length, numbers, active, available, !!current, midpoint)
    function cell(id) { return plan.items.find(item => item.id === id); }
    // A compact rail can lose its workspace readout during a resize. Keep
    // exactly one loader alive and anchor it to System when that happens.
    readonly property string workspaceKey: cove ? "handle" : consoleBar ? "readout" : "focus"
    readonly property bool compactWorkspaces: numbers.length > 0 && !cell(workspaceKey)
        && plan.items.filter(item => item.id === "ws").length < numbers.length
    function supports(section) {
        return section === "workspaces" ? numbers.length > 0 || cove : available.includes(section);
    }
    readonly property var symbols: ({
        battery: "battery_full", launcher: folio ? "folder" : "change_history", notifications: NotifServer.unreadCount ? "notifications_active" : "notifications",
        controls: "tune", wifi: "wifi", bluetooth: "bluetooth", ethernet: "lan", tray: "expand_more",
        media: "music_note", resources: "memory", updates: "deployed_code_update", settings: "settings",
        power: "power_settings_new", dashboard: "dashboard", overview: "grid_view", workspaces: "grid_view", clock: "calendar_month",
        audio: host.audioBackend?.masterMuted ? "volume_off" : "volume_up"
    })
    readonly property var titles: ({
        battery:"Battery", launcher:"Launcher", notifications:"Notifications", controls:"System", wifi:"Wi-Fi", bluetooth:"Bluetooth",
        ethernet:"Ethernet", tray:"System tray", media:"Media", resources:"Performance", updates:"Updates",
        settings:"Settings", power:"Power", dashboard:"Dashboard", overview:"Workspaces", workspaces:"Workspaces", clock:"Calendar", audio:"Audio"
    })
    function action(id) {
        if (id === "dashboard") host.dashboardRequested(0);
        else if (id === "launcher") host.menuRequested();
        else if (id === "notifications") host.inboxRequested();
        else if (id === "overview") host.overviewRequested();
        else if (id === "settings") host.settingsRequested();
        else if (id === "power") PopoutController.requestPowerMenu(host.screen);
        else { PopoutController.pin(id); return; }
        PopoutController.closeNow();
    }
    SystemClock { id: clock; enabled: rail.host.barRendered; precision: SystemClock.Minutes }

    component Band: Rectangle {
        required property int start
        required property int end
        property int inset: 0
        x: rail.vertical ? inset : start
        y: rail.vertical ? start : inset
        width: Math.max(0, rail.vertical ? rail.depth - inset * 2 : end - start)
        height: Math.max(0, rail.vertical ? end - start : rail.depth - inset * 2)
        color: rail.paper
    }
    readonly property Item firstBand: cove ? handleBand : spine || folio ? solidBand : keyBand
    readonly property Item lastBand: consoleBar ? systemBand : null
    Band { id: solidBand; visible: rail.spine || rail.folio; start: 0; end: rail.length }
    Band {
        id: keyBand
        visible: rail.mosaic || rail.consoleBar
        start: rail.plan.start - 5
        end: (rail.mosaic ? rail.plan.last : rail.plan.end) + 5
        radius: rail.mosaic ? 14 : 8
        inset: rail.host.dimensions.tight ? 3 : 4
        border.color: Qt.alpha(rail.ink, 0.21)
    }
    Band {
        id: systemBand
        visible: rail.consoleBar
        start: rail.plan.right - 5
        end: rail.plan.last + 5
        radius: 8
        inset: rail.host.dimensions.tight ? 3 : 4
        border.color: Qt.alpha(rail.ink, 0.21)
    }
    SpineJoin {
        id: handleBand
        visible: rail.cove
        vertical: rail.vertical
        onLeft: rail.leftSide
        radius: 23
        x: vertical ? 0 : rail.plan.start - 12
        y: vertical ? rail.plan.start - 12 : 0
        width: vertical ? rail.depth : rail.plan.last - rail.plan.start + 24
        height: vertical ? rail.plan.last - rail.plan.start + 24 : rail.depth
    }
    Repeater {
        model: rail.plan.items.filter(item => item.id === "ws" || item.id === "ai")
        delegate: RailWorkspace {
            required property var modelData
            owner: rail
            slot: modelData
        }
    }

    readonly property bool ownsDrawer: spine && host === PopoutController.activeBar && PopoutController.anyOpen
    readonly property string aim: ownsDrawer && !PopoutController.pinnedSection && !PopoutController.popoutHovered
        ? PopoutController.spineTarget || PopoutController.openSection : PopoutController.openSection
    readonly property var hoverSlot: cell(aim === "workspaces" ? workspaceKey : aim) ?? cell("controls")
    readonly property real hoverCenter: (hoverSlot?.at ?? 0) + (hoverSlot?.size ?? 0)/2
    property bool keepAwake: false
    IdleInhibitor { window: rail.host; enabled: rail.keepAwake }
    function trayMenu(item) {
        const slot = cell("tray") ?? cell("controls");
        const origin = mapToItem(null,vertical && !leftSide ? 0 : vertical ? depth : slot.at,vertical ? slot.at : depth);
        PopoutController.closeNow();
        Qt.callLater(() => { if (item && rail.host) item.display(rail.host,origin.x,origin.y); });
    }
    readonly property bool canShowDrawer: ownsDrawer && host.barRendered && supports(PopoutController.openSection)
    onCanShowDrawerChanged: {
        if (ownsDrawer && !canShowDrawer) PopoutController.closeNow();
        if (canShowDrawer) releaseLayer.stop();
        else if (drawerLoader.active) releaseLayer.restart();
    }
    // Mapping a software-rendered Wayland layer can take several frames.
    // Reuse only the empty surface on a quick return to this display.
    Timer { id: releaseLayer; interval: 2000 }
    LazyLoader {
        active: rail.spine && rail.host === PopoutController.activeBar && rail.host.barRendered
            && (rail.canShowDrawer || releaseLayer.running)
        id: drawerLoader
        readonly property var owner: rail
        component: SpineDrawer { rail: drawerLoader.owner }
    }
    // The drawer can outlive a hover and can use System as a compact
    // anchor. Neither is evidence that the pointer is over a button.
    HoverHandler {
        id: pointer
        enabled: rail.spine && rail.host.barRendered && !rail.host.barTransitionRunning
    }
    Rectangle {
        id: hoverMark
        readonly property var targetSlot: {
            if (!pointer.enabled) return null;
            const pin = rail.ownsDrawer ? PopoutController.pinnedSection : "";
            if (pin) return rail.cell(pin === "workspaces" ? rail.workspaceKey : pin) ?? null;
            if (!pointer.hovered) return null;
            const point = pointer.point.position;
            return Flow.hit(rail.plan.items,rail.vertical ? point.y : point.x);
        }
        property var previous: null
        property real center: 0
        property real size: 0
        property bool tracking: false
        function follow() {
            const next = targetSlot;
            if (next && previous && next.at === previous.at && next.size === previous.size) return;
            const travel = Motion.motionEnabled && Flow.sameGroup(previous,next,rail.plan.right);
            previous = next;
            if (!next) {
                glide.stop();
                tracking = false;
                return;
            }
            const mid = next.at+next.size/2;
            if (travel) {
                move.to = mid;
                resize.to = next.size;
                glide.restart();
            } else {
                glide.stop();
                center = mid;
                size = next.size;
            }
            tracking = true;
        }
        onTargetSlotChanged: follow()
        ParallelAnimation {
            id: glide
            NumberAnimation {
                id: move
                target: hoverMark; property: "center"
                duration: Motion.leafShort2Duration
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                id: resize
                target: hoverMark; property: "size"
                duration: Motion.leafShort2Duration
                easing.type: Easing.OutCubic
            }
        }
        opacity: tracking ? 1 : 0
        Behavior on opacity {
            enabled: Motion.motionEnabled
            NumberAnimation { duration: Motion.leafShort2Duration }
        }
        x: rail.vertical ? 6 : center-size/2
        y: rail.vertical ? center-size/2 : 6
        width: rail.vertical ? rail.depth-12 : size
        height: rail.vertical ? size : rail.depth-12
        radius: 16
        color: Qt.alpha(Colours.primary,0.12)
    }
    // Travel the two ends of the underline separately. Workspace hit areas
    // and the title remain invariant while the active selection changes.
    Rectangle {
        id: underline
        z: 2
        readonly property var slot: rail.plan.items.find(i=>i.id === "ai" ? rail.active === Compositor.aiWorkspaceNumber : i.number === rail.active)
        readonly property real center: (slot?.at ?? 0)+(slot?.size ?? 0)/2
        readonly property real half: Math.min(12,((slot?.size ?? 34)-10)/2)
        property real begin: center-half
        property real end: center+half
        visible: rail.spine && !!slot
        x: rail.vertical ? rail.leftSide ? rail.depth-5 : 3 : begin
        y: rail.vertical ? begin : rail.depth-6
        width: rail.vertical ? 2 : Math.max(2,end-begin)
        height: rail.vertical ? Math.max(2,end-begin) : 2
        color: Colours.primary
        radius: 1
        Behavior on begin {
            id: beginTravel
            enabled: underline.visible && Motion.motionEnabled
            NumberAnimation {
                duration: Motion.leafLong2Duration * (beginTravel.targetValue > underline.begin ? 1.5 : 1)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Flow.spatial
            }
        }
        Behavior on end {
            id: endTravel
            enabled: underline.visible && Motion.motionEnabled
            NumberAnimation {
                duration: Motion.leafLong2Duration * (endTravel.targetValue < underline.end ? 1.5 : 1)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Flow.spatial
            }
        }
    }

    // Keep a single trigger per section. The system button is also the anchor
    // for a compacted control opened from its menu or from the keyboard.
    Repeater {
        model: ["launcher","focus","readout","handle","controls","audio","wifi","bluetooth","notifications",
            "media","resources","clock","ethernet","updates","tray","battery"]
        delegate: PopoutTrigger {
            id: trigger
            required property string modelData
            readonly property string key: modelData
            function _overflowMenuAnchor() { return mapToItem(null, 0, height); }
            readonly property var slot: rail.cell(key)
            readonly property var origin: slot || rail.cell("controls")
            readonly property bool workspace: ["handle","focus","readout"].includes(key)
            sectionId: workspace ? "workspaces" : key
            available: workspace ? key === rail.workspaceKey && (!!slot || rail.supports("workspaces")) : rail.supports(key)
            enabled: !!slot
            visible: !!slot
            x: rail.vertical ? 0 : origin?.at ?? 0
            y: rail.vertical ? origin?.at ?? 0 : 0
            width: rail.vertical ? rail.depth : origin?.size ?? 0
            height: rail.vertical ? origin?.size ?? 0 : rail.depth
            Accessible.role: Accessible.Button
            Accessible.name: key === "battery" ? "Battery " + BarBattery.label + ", " + BarBattery.status
                : workspace ? "Workspaces" : rail.titles[key]
            popoutComponent: ({
                battery: batteryView, audio: audioView, wifi: wifiView, bluetooth: btView, clock: calendarView,
                resources: statsView, media: mediaView, tray: trayView, ethernet: wiredView, updates: updatesView
            })[key] ?? menuView
            Component {
                id: batteryView
                SectionPopout {
                    sectionId: "battery"
                    popoutTitle: "Battery"
                    popoutGlyph: "battery_full"
                    onWayfindingActivated: PopoutController.requestDashboard(2)
                    BatteryDetails { width: parent.width }
                }
            }
            Component { id: audioView; AudioPopout { audioBackend: rail.host.audioBackend } }
            Component { id: wifiView; WifiPopout { wifiBackend: rail.host.wifiBackend } }
            Component { id: btView; BluetoothPopout { bluetoothBackend: rail.host.bluetoothBackend } }
            Component { id: calendarView; ClockPopout { currentDate: clock.date } }
            Component { id: statsView; ResourcesPopout { systemResources: rail.host.systemResources } }
            Component { id: mediaView; MediaPopout { mediaBackend: rail.host.mediaBackend } }
            Component { id: updatesView; UpdatesPopout {} }
            Component { id: wiredView; EthernetPopout { ethernetDevice: rail.wired } }
            Component { id: trayView; TrayPopout { barWindow: rail.host; overflowItems: rail.trayItems; menuAnchorSource: trigger } }
            Component { id: menuView; RailMenu { owner: rail; sectionId: trigger.sectionId } }

            Rectangle {
                anchors.centerIn: parent
                visible: !rail.spine
                width: Math.min(parent.width, rail.vertical ? 40 : parent.width)
                height: Math.min(parent.height, !rail.vertical ? 34 : parent.height)
                radius: 18
                color: trigger.ownsPopout && PopoutController.openSection === trigger.sectionId
                    ? Qt.alpha(Colours.primary, 0.20) : mouse.hovered ? Qt.alpha(rail.ink, 0.12) : "transparent"
                HoverHandler { id: mouse }
            }
            ShellText {
                anchors.centerIn: parent
                visible: !trigger.workspace && trigger.key !== "clock" && trigger.key !== "battery" && !meters.visible
                symbol: rail.symbols[trigger.key] ?? ""
                color: rail.ink
                font.pixelSize: trigger.key === "launcher" ? 23 : 19
                anchors.horizontalCenterOffset: rail.folio && trigger.width > 84 && trigger.key === "launcher" ? -28 : 0
            }
            Loader {
                anchors.centerIn: parent
                active: trigger.key === "battery" && !!trigger.slot
                sourceComponent: Grid {
                    columns: rail.vertical ? 1 : 2
                    spacing: rail.vertical ? 1 : 5
                    horizontalItemAlignment: Grid.AlignHCenter
                    verticalItemAlignment: Grid.AlignVCenter
                    BatteryGauge { paper: rail.paper }
                    ShellText {
                        visible: trigger.slot && trigger.slot.size > 32
                        text: BarBattery.label
                        color: rail.ink
                        font { pixelSize: rail.vertical ? 12 : 13; weight: Font.DemiBold }
                    }
                }
            }
            ShellText {
                visible: rail.folio && trigger.width > 84 && trigger.key === "launcher"
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: 11
                text: "ATLAS"
                font { pixelSize: 13; bold: true }
                color: rail.ink
            }
            Loader {
                active: trigger.key === "clock" && rail.consoleBar
                anchors.centerIn: parent
                sourceComponent: SegmentClock {
                    time: Qt.formatDateTime(clock.date, "HHmm")
                    vertical: rail.vertical
                }
            }
            ShellText {
                visible: trigger.key === "clock" && !rail.consoleBar
                anchors.centerIn: parent
                text: Qt.formatDateTime(clock.date, rail.vertical ? "HH\nmm" : "HH:mm")
                font.pixelSize: rail.length < 520 ? 15 : 18
                font.weight: Font.DemiBold
                horizontalAlignment: Text.AlignHCenter
                color: rail.ink
            }
            ShellText {
                visible: trigger.workspace && trigger.key !== "handle"
                rotation: trigger.key === "focus" && rail.vertical ? 90 : 0
                anchors.centerIn: parent
                width: rotation ? parent.height - 4 : parent.width - 4
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                textFormat: Text.PlainText
                text: (trigger.key === "focus" ? "" : "WS " + rail.active + (rail.vertical || rail.consoleBar ? "\n" : "   "))
                    + rail.app(rail.current).name
                color: rail.ink
                font { pixelSize: rail.consoleBar ? 12 : 15; weight: Font.DemiBold }
            }
            Grid {
                anchors.centerIn: parent
                columns: rail.vertical ? 1 : 3
                horizontalItemAlignment: Grid.AlignHCenter
                verticalItemAlignment: Grid.AlignVCenter
                spacing: rail.vertical ? 2 : 7
                visible: trigger.key === "handle"
                ShellText {
                    text: String(rail.active)
                    font { pixelSize: 27; weight: Font.Bold }
                    color: Colours.primary
                }
                Column {
                    ShellText {
                        text: rail.app(rail.current).name
                        width: rail.vertical ? 46 : 54
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                        font { pixelSize: 13; weight: Font.DemiBold }
                        color: rail.ink
                    }
                    ShellText {
                        visible: !rail.vertical
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: rail.windows(rail.current).length + " open"
                        font.pixelSize: 11
                        color: Colours.onSurfaceVariant
                    }
                }
                ShellText {
                    visible: trigger.width >= 96 || rail.vertical
                    symbol: rail.vertical ? rail.leftSide ? "chevron_right" : "chevron_left" : "expand_more"
                    font.pixelSize: 17
                    color: rail.ink
                }
            }
            Grid {
                id: meters
                visible: rail.consoleBar && trigger.key === "resources"
                anchors.centerIn: parent
                columns: rail.vertical ? 1 : 2
                spacing: 5
                readonly property real load: rail.host.systemResources?.cpuFraction ?? 0
                Row {
                    height: 23; spacing: 2
                    Repeater {
                        model: meters.visible ? 8 : 0
                        Rectangle {
                            required property int index
                            width: 3; height: 3 + index * 2
                            anchors.bottom: parent.bottom
                            color: index < meters.load * 8 ? Colours.primary : Colours.outline
                        }
                    }
                }
                ShellText {
                    text: "CPU " + Math.round(meters.load * 100) + "%"
                    color: rail.ink
                    font.pixelSize: 11
                }
            }
            MouseArea {
                anchors.fill: parent
                enabled: !rail.spine && ["launcher","clock","notifications"].includes(trigger.key)
                onClicked: rail.action(trigger.key === "clock" ? "dashboard" : trigger.key)
            }
            WheelHandler {
                enabled: trigger.key === "audio"
                target: null
                onWheel: event => {
                    const backend = rail.host.audioBackend;
                    if (backend?.pipewireReady && event.angleDelta.y)
                        backend.setMasterVolume(Math.max(0, Math.min(1, backend.masterVolume
                            + Math.sign(event.angleDelta.y) * Design.barScrollStepPercent / 100)));
                }
            }
        }
    }
}
