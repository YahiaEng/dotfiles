//@ pragma UseQApplication
// FIX (quick task 260823-65s, Task 3 operator feedback) — required so
// TrayCapsule.qml/TrayPopout.qml's right-click display() can render a
// platform (DBusMenu) menu at all. Measured: right-clicking a tray item
// produced six repetitions in ~/.cache/quickshell.log of "Cannot display
// PlatformMenuEntry as quickshell was not started in QApplication mode" —
// proof the MouseArea and display() call were already correct; only the
// application class was wrong. This pragma is SHELL-WIDE, not tray-local:
// it switches Quickshell's underlying Qt application class for every
// surface this root owns (bar, notification server/popups/centre, OSD,
// launcher, dashboard, settings) — re-verify the whole shell, not just
// the tray, every time this line is touched.
//
// shell.qml — Quickshell shell root (D-01/D-02/D-19)
//
// Headless by design: this root renders nothing on its own. Its only
// visible surface is modules/Probe.qml, summoned only via the
// GlobalShortcut below (Super+Shift+G, quickshell:probe — see
// hypr/.config/hypr/config/keybinds.conf and
// quickshell/.config/quickshell/shortcuts.json).
//
// LazyLoader with active:false is the summon mechanism (RESEARCH.md
// preferred approach): no wl_surface exists at all until the shortcut
// fires, so `hyprctl layers -j` level 3 stays empty in daily use (D-02).
// Deactivating on dismiss (rather than merely hiding) destroys the
// surface the same way, keeping the click-outside-dismiss path
// mechanically identical to the not-yet-summoned state.
//
// Per D-01 this probe graduates into the permanent shell root rather than
// being deleted — it is not scaffolding. Phase 14's dashboard drawer
// mounts into this same root later.
import QtQml
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "modules"
import "modules/dashboard"
import "modules/bar"
import "modules/notifications"
import "modules/toast"
import "modules/centre"
import "modules/osd"
import "modules/session"
import "modules/settings"
import "modules/launcher"
import "modules/lock"
import "modules/screensaver"
import "modules/packages"
import "modules/appearance"

ShellRoot {
    id: root

    Binding {
        target: GradientPhase
        property: "suspended"
        value: lockInstance.lock.locked && !lockInstance.unlocking
    }

    // Qt exposes a placeholder while Hyprland has no real Wayland output.
    // Creating a panel on it can leave the panel detached when the display returns.
    readonly property var desktopScreens: Quickshell.screens.filter(screen => screen.name && screen.name !== "FALLBACK")
    // Weaselway assigns the chosen main display to its first virtual output.
    readonly property var mainScreen: Quickshell.env("DONT_PROMPT_WSL_INSTALL") === "1"
        ? desktopScreens.find(screen => screen.name === "Virtual-1") ?? null
        : null
    readonly property var primaryBarScreen: mainScreen || desktopScreens[0] || null
    property var remountingBars: []
    readonly property var barScreens: desktopScreens.filter(screen =>
        !remountingBars.includes(screen.name)
        && (!Compositor.isWeaselway || screen === primaryBarScreen || /^Virtual-[1-4]$/.test(screen.name)))
    property var dashboardScreen: focusedMenuScreen()
    property var launcherScreen: focusedMenuScreen()

    function focusedMenuScreen(preferred) {
        if (preferred && desktopScreens.includes(preferred)) return preferred;
        return desktopScreens.find(output => output.name === Compositor.keyboardOutputName) ?? primaryBarScreen;
    }

    // Umbriel's subscription can still describe the previous focus after
    // reconnect. Confirm keyboard summons once, without polling while idle.
    function confirmKeyboardOutput(loader, callback) {
        if (!Compositor.isUmbriel || Quickshell.screens.length < 2) return;
        const opened = loader?.item;
        outputQuery.callbacks.push(output => {
            if (!loader || (loader.active && loader.item === opened)) callback(output);
        });
        if (!outputQuery.running) outputQuery.running = true;
    }
    Process {
        id: outputQuery
        property var callbacks: []
        command: ["umbriel", "outputs", "--json"]
        stdout: StdioCollector { id: outputSnapshot }
        onExited: code => {
            const pending = callbacks;
            callbacks = [];
            if (code !== 0) return;
            try {
                const name = JSON.parse(outputSnapshot.text).find(o => o.focused)?.name;
                const output = Quickshell.screens.find(s => s.name === name);
                if (output) for (const apply of pending) apply(output);
            } catch (error) { console.warn("Could not read Umbriel output focus", error); }
        }
    }

    property string dashboardOutputName: ""
    property string launcherOutputName: ""
    property string panelOutputName: ""
    property string settingsOutputName: ""

    // A compositor can destroy a layer surface before Qt migrates its screen.
    // Remap the existing window and retain its output binding and view state.
    function recoverLayer(window, outputName, fallback, place, visibility) {
        if (!window || !outputName || Quickshell.screens.some(screen => screen.name === outputName))
            return;
        window.transferringOutput = true;
        window.visible = false;
        place(fallback);
        window.visible = visibility ? Qt.binding(visibility) : true;
        Qt.callLater(() => { if (window) window.transferringOutput = false; });
    }

    function recoverOutputs() {
        const screens = desktopScreens;
        if (calendarScreen && !screens.includes(calendarScreen)) calendarScreen = null;
        if (cabinetScreen && !screens.includes(cabinetScreen)) cabinetScreen = null;
        if (paperNoteScreen && !screens.includes(paperNoteScreen)) paperNoteScreen = null;
        if (!screens.length) return;
        const fallback = focusedMenuScreen() ?? screens[0];
        const missing = name => name && !screens.some(screen => screen.name === name);
        if (overviewLoader.active && !screens.includes(overviewScreen))
            overviewScreen = fallback;
        recoverLayer(dashboardLoader.item, dashboardOutputName, fallback, output => {
            dashboardScreen = output;
            dashboardOutputName = output.name;
        });
        recoverLayer(launcherLoader.item, launcherOutputName, fallback, output => {
            launcherScreen = output;
            launcherOutputName = output.name;
        });
        const panel = [audioPanelLoader, wifiPanelLoader, bluetoothPanelLoader].find(loader => loader.active)?.item;
        recoverLayer(panel, panelOutputName, fallback, output => {
            panelScreen = output;
            panelOutputName = output.name;
        });
        if (NotifServer.centreOpen)
            recoverLayer(notifCentreInstance, notifCentreInstance.hostOutputName, fallback, output => {
                notifCentreInstance.screen = output;
                notifCentreInstance.hostOutputName = output.name;
            }, () => notifCentreInstance.offsetScale < 1);
        const settings = settingsLoader.item;
        if (settings && missing(settingsOutputName)) {
            settingsOutputName = fallback.name;
            settings.screen = fallback;
            // Niri keeps the removed output’s workspace. Activate the
            // existing toplevel so its search is reachable on that workspace.
            const window = ToplevelManager.toplevels.values.find(w => w.appId === "org.quickshell" && w.title === settings.title);
            window?.activate();
        }
    }
    Connections {
        target: Quickshell
        function onScreensChanged() { Qt.callLater(root.recoverOutputs); }
    }

    function hoverDashboard(screen): void {
        if (!dashboardLoader.active)
            dashboardScreen = screen;
        dashboardHoverSummoned = true;
        dashboardShortcut.toggle();
    }

    function hoverLauncher(screen): void {
        if (!launcherLoader.active)
            launcherScreen = screen;
        launcherHoverSummoned = true;
        launcherMenuShortcut._toggleMenu();
    }

    // ── Edge bar style resolution (quick task 260824-ns3, Task 1, Q2/Q4) ──
    // Read ONCE here — the single resolution point every consumer (both/all
    // EdgeBar loaders below, Launcher.qml, Dashboard.qml, Bar.qml) reads,
    // never a second `Prefs.getValue` call re-derived at another call site.
    // `_edgeBarStyleRaw` is the raw stored string; `edgeBarStyle` clamps it
    // against the five allowed values (the VALUE allow-list `indexOf`
    // catches what Prefs.getValue's `typeof` guard cannot — an unknown but
    // correctly-typed string), falling back to the default "continuous" on
    // no match.
    readonly property string _edgeBarStyleRaw: Prefs.getValue("edgeBar.style")
    readonly property var _edgeBarStyles: ["off", "continuous", "brackets", "segmented", "halo"]
    readonly property string windowMaterial: Prefs.getValue("appearance.windowMaterial")
    onWindowMaterialChanged: Qt.callLater(applyWindowMaterial)
    function applyWindowMaterial() {
        if (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") && !Compositor.isMango && !Compositor.isNiri && !Compositor.isUmbriel)
            materialUpdate.restart();
    }
    Timer {
        id: materialUpdate
        interval: 1
        onTriggered: {
            if (!materialProcess.running) {
                materialProcess.command = [Quickshell.env("HOME") + "/.config/hypr/scripts/atlas-window-material", root.windowMaterial];
                materialProcess.running = true;
            }
        }
    }
    Process {
        id: materialProcess
        stdout: StdioCollector {
            onStreamFinished: Compositor.nativeWindowLens = text.trim() === "acrylic"
        }
        onExited: (code, status) => {
            if (code !== 0) Compositor.nativeWindowLens = false;
            if (command[1] !== root.windowMaterial) root.applyWindowMaterial();
        }
    }
    readonly property string desktopLayout: Prefs.getValue("bar.layout")
    readonly property string edgeBarStyle: BarStyle.adaptive || AppearanceStyle.pixel ? "off" : desktopLayout !== "rails" ? "off" : root._edgeBarStyles.indexOf(root._edgeBarStyleRaw) !== -1 ? root._edgeBarStyleRaw : "continuous"
    // Answers "is any rail present at all" — NEVER "is the style non-off"
    // reasoned about at a call site. Launcher.qml's direction branch reads
    // ONLY this predicate, per Q2b — the load-bearing detail that keeps a
    // future style that renders nothing while being non-off from silently
    // flipping the launcher's direction.
    readonly property bool edgeBarRailPresent: root.edgeBarStyle !== "off"
    // A SEPARATE predicate from the one above (Q3-brackets): rails can be
    // present while panels do not weld to them. Brackets is the only style
    // today where these two diverge — Launcher.qml and Dashboard.qml read
    // THIS one for attachment (flares, rim clip, corner radii, flush
    // margin), never edgeBarRailPresent.
    readonly property bool edgeBarPanelsAttach: root.edgeBarRailPresent && root.edgeBarStyle !== "brackets"
    // Operator round 11 — resolved ONCE here beside `edgeBarStyle`, for
    // the same reason that one is: two EdgeBar instances read it and a
    // second Prefs.getValue at either call site would be a divergent
    // resolution point.
    readonly property bool edgeBarAnimatedBulge: Prefs.getValue("edgeBar.animatedBulge")
    // Operator round 12 — Segmented has no "animate the bulge" choice any
    // more (the row is hidden on it in BarPage.qml), so the stored pref
    // must not be able to strand it in the permanent-merge state it can no
    // longer be switched out of. Forced true HERE, once, beside the style
    // resolution, rather than at each of the four loaders — every strip
    // reads this one value and there is no second place for the two to
    // disagree. Both ternary branches are real bools: never `undefined`,
    // which would remove the binding outright.
    // ── HOVER-SUMMON PROVENANCE (operator round 12) ─────────────────────
    // Which path opened a drawer, so it can decide whether leaving it with
    // the pointer should dismiss it. Set immediately BEFORE the loader is
    // activated — the drawer snapshots the value in its own
    // Component.onCompleted, which runs after this, so the ordering is
    // what makes a plain property sufficient here rather than a signal.
    //
    // DEFAULT FALSE, and every path that is not a bulge hover sets it back
    // to false explicitly rather than relying on the last writer. A stale
    // true would arm a keyboard summon, which is exactly what the operator
    // ruled out.
    property bool dashboardHoverSummoned: false
    property bool launcherHoverSummoned: false

    // Which config panel, if any, is currently spawning from the top rail
    // (quick task 260825-pyf). Resolved ONCE here beside the other edge-bar
    // predicates, for the same reason those are: the rail reads it twice
    // (bulge width and swell) and a second copy would be a second thing to
    // keep in sync. Returns the panel's own item so the rail can size
    // itself off `panelWidth` rather than off a number restated here.
    readonly property var _openTopPanel: {
        if (wifiPanelLoader.active && wifiPanelLoader.item)
            return wifiPanelLoader.item;
        if (bluetoothPanelLoader.active && bluetoothPanelLoader.item)
            return bluetoothPanelLoader.item;
        if (audioPanelLoader.active && audioPanelLoader.item)
            return audioPanelLoader.item;
        return null;
    }

    readonly property bool edgeBarAnimatedBulgeEffective: root.edgeBarStyle === "segmented"
        ? true
        : root.edgeBarAnimatedBulge

    // Selected-tab memory (D-14, Phase 14 Plan 03): the dashboard drawer's
    // LazyLoader destroys the surface on dismiss, so this is the only
    // thing that outlives it — Dashboard.qml seeds its pager from this on
    // summon and reports every change back via tabSelected. Session-level
    // memory only (CONTEXT.md's discretion note); never persisted to disk.
    property int dashboardTabIndex: 0

    // Mirrors Dashboard.qml's own `tabIndexMedia` constant (D-15's fixed
    // tab order: Dashboard, Media, Performance, Weather — Media is index
    // 1). That property lives on the Dashboard instance itself, which is
    // unreachable from here before the drawer is first summoned (the
    // LazyLoader below has no `item` until `active` is true) — the same
    // reason MediaPopout.qml's own wayfinding handler already passes a
    // literal `1` with an identical comment rather than a cross-file
    // property reference (modules/bar/MediaPopout.qml:125-128). Declared
    // here, once, so `mediaShortcut` below references this named constant
    // rather than repeating that literal at a second site.
    readonly property int dashboardTabIndexMedia: 1

    // Home-directory accessor (Phase 18 Plan 15) — the same
    // `Quickshell.env("HOME")` idiom QuickToggles.qml/PanelDialog.qml
    // already use for their own fixed-argv Process commands, reused here
    // rather than a second accessor.
    property string homeDir: Quickshell.env("HOME")

    // ── Notification server (Phase 19 Plan 01 tracer, QNOTIF-01,
    //    T-19-02) — a live reference at root scope, not behind any
    //    LazyLoader and carrying no `active` property, forcing the
    //    pragma-Singleton's construction at shell start rather than
    //    lazily on whichever surface first touches it. NotifPopupStack
    //    (this same plan's Task 3) becomes the real per-frame consumer of
    //    NotifServer.popups; this binding exists independently so the
    //    D-Bus name is claimed and held for the whole process lifetime
    //    even before that surface exists.
    readonly property int notifServerUnreadCount: NotifServer.unreadCount

    // ── Notification popup stack (Phase 19 Plan 01 tracer, QNOTIF-02) —
    //    mounted unconditionally at root, matching Bar.qml's own
    //    always-on posture rather than a summon-via-LazyLoader shape: a
    //    notification can arrive at any moment for the whole session,
    //    not only while some other surface is open (this plan's own
    //    key_links). Its own ListView content — empty by default — is
    //    what keeps it visually inert until a real notification exists.
    NotifPopupStack { id: notifStack; screen: root.primaryBarScreen }

    // ── Notification centre (Phase 19 Plan 06, D-19-14, QNOTIF-06) — the
    //    third top-level frame in this shell, mounted unconditionally like
    //    NotifPopupStack/Toast above rather than behind a LazyLoader: its
    //    own header explains why (history/DND must never depend on this
    //    window's existence). `audioBackend`/`wifiBackend`/
    //    `bluetoothBackend` are threaded in exactly as Dashboard's own
    //    instantiation below does, so its footer's shared toggle grid
    //    (Task 3) can relay them into ToggleState the same way
    //    QuickToggles.qml's drawer instance already does — a second
    //    instantiation re-asserting the identical object reference, by
    //    that file's own design, never a second source.
    NotifCentre {
        screen: root.mainScreen
        id: notifCentreInstance
        onVisibleChanged: if (!visible && !NotifServer.centreOpen) {
            recent = false;
            screen = Qt.binding(() => root.mainScreen);
        }
        audioBackend: audioBackendInstance
        wifiBackend: wifiBackendInstance
        bluetoothBackend: bluetoothBackendInstance
        // Quick task 260819-6oy — the News tab's feed-fetcher seam.
        newsBackend: newsBackendInstance
        // GATE-02 round 11 — terminus of the centre's chevron relay, the
        // same `openPanel(name)` the dashboard's own identical grid
        // already terminates on (line ~270). openPanel owns the guard and
        // the loader lookup exactly once; nothing is duplicated here.
        onPanelRequested: name => root.openPanel(name, notifCentreInstance.screen)
    }

    Connections {
        target: NotifServer
        function onCentreOpenChanged() { if (NotifServer.centreOpen) root.dismissPopouts("notifications"); }
        function onInboxRequested(output) { notifCentreInstance.toggle(output ?? root.focusedMenuScreen()); }
    }

    // ── Notification suppression fullscreen input (Phase 19 Plan 05,
    //    QNOTIF-10) — a `Binding`, never an imperative write, mirroring
    //    this file's own `PopoutController.barSettled` binding below.
    //    `fullscreenBlocking` (declared further down this file) is the
    //    single existing owner of "is a fullscreen client focused"
    //    (RESEARCH.md Pattern 6) — NotifServer.qml deliberately recomputes
    //    nothing of its own; it only receives this value.
    Binding {
        target: NotifServer
        property: "fullscreenBlocking"
        value: Compositor.fullscreenOn(notifStack.screen)
    }
    Binding {
        target: NotifServer
        property: "desktopUnavailable"
        value: lockInstance.sessionLocked || root.desktopScreens.length === 0
    }
    Binding {
        target: NotifServer
        property: "desktopIdle"
        value: root.barVisibilityState === "hidden-idle" || screensaverInstance.active
    }
    Binding {
        target: NotifServer
        property: "historyVisible"
        value: notifCentreInstance.historyVisible
    }

    // ── Do-not-disturb toast (Phase 19 Plan 05, Task 3, D-19-36) — one
    //    always-mounted Toast instance (the surface exists for the
    //    process lifetime, matching NotifPopupStack's own always-on
    //    posture; it stays invisible until `show()` is called). The
    //    icon glyph and the two copy strings are local shell.qml state,
    //    bound reactively into the toast's own static content below —
    //    this is what makes `Toast.qml` itself carry zero do-not-disturb
    //    strings (its own header explains why) while still supplying
    //    genuinely reactive content per this file's own single instance.
    property string dndToastGlyph: "do_not_disturb_on"
    property string dndToastHeading: ""
    property string dndToastBody: ""

    Toast {
        id: dndToast

        ShellText {
            font.pixelSize: Design.iconSizeMd
            symbol: root.dndToastGlyph
            color: BarRoles.notifSurfaceFg
        }
        Column {
            spacing: Design.spacingXs
            ShellText {
                text: root.dndToastHeading
                heading: true
                font.pixelSize: Design.fontBody
                font.weight: Design.weightEmphasis
                color: BarRoles.notifSurfaceFg
            }
            ShellText {
                text: root.dndToastBody
                font.pixelSize: Design.fontLabel
                color: BarRoles.notifSurfaceFg
            }
        }
    }

    Connections {
        target: NotifServer
        function onDndToggled(newValue, heading, body) {
            root.dndToastGlyph = newValue ? "do_not_disturb_on" : "do_not_disturb_off";
            root.dndToastHeading = heading;
            root.dndToastBody = body;
            dndToast.show();
        }
    }

    // ── OSD indicators (Phase 20 Plan 04 tracer, QOSD-01/QOSD-03) — a
    //    second `Toast` instance (D-20-02/D-20-04), always-mounted like
    //    the DND toast above rather than behind a LazyLoader: the OSD must
    //    react to a volume/brightness/caps-lock change at any moment for
    //    the whole session, not only while some other surface is open.
    //    `audioBackend` is threaded in exactly as `Bar`/`Dashboard` below
    //    already do — Osd.qml never mounts its own AudioBackend.
    Osd {
        id: osdInstance
        audioBackend: audioBackendInstance
        // D-20-31 (Phase 20 Plan 07) — the OSD's own cross-surface
        // suppression gate, bound to the power menu's LazyLoader `active`
        // rather than a second, independently-tracked "is the menu open"
        // flag. See Osd.qml's own header for the full reasoning, including
        // why the notification centre does NOT get the same treatment.
        powerMenuOpen: powerMenuLoader.active
    }

    // ── Brightness IPC surface (Phase 20 Plan 05, QOSD-01/QOSD-04 — Rule 2
    //    deviation, missing critical functionality, see 20-05-SUMMARY.md).
    //    `.planning/todos/pending/2026-08-15-brightness-osd-unverifiable-
    //    on-desktop.md`'s option (a): route the WRITE through
    //    `BrightnessBackend` so the backend itself remains the OSD
    //    trigger's sole emitter (D-20-05's "trigger is backend state,
    //    never the keybind" stays literally true), rather than option
    //    (b) (poll while visible) — chosen because this repo already has
    //    a proven, zero-new-process actuation path for exactly this shape
    //    (`bar-visibility.sh`'s own `qs ipc call bar <verb>` precedent,
    //    itself run from a Hyprland keybind's `exec_cmd`), so no new
    //    mechanism is introduced, only a second target on the SAME
    //    mechanism. `BrightnessBackend.adjust(steps)` already applies
    //    `Design.barScrollStepPercent` (5) internally — the identical
    //    step size the raw `brightnessctl ... set 5%+/-` exec it replaces
    //    used, so this is a trigger-path fix, not a behaviour change.
    //    `raise`/`lower` (not `show`/anything CLI11 could collide with —
    //    T-18-17's own finding) return a string for a bounded caller to
    //    log, mirroring `overviewIpc.toggle()`'s own shape below. ───────
    IpcHandler {
        id: osdIpc
        target: "osd"

        function raise(): string {
            BrightnessBackend.adjust(1);
            return "raised";
        }
        function lower(): string {
            BrightnessBackend.adjust(-1);
            return "lowered";
        }
    }

    // ── Notification test IPC surface (Phase 19 Plan 04, Task 3 — Rule 2
    //    deviation, missing critical functionality) — the plan's own
    //    fault-injection fixture (notif-fault-inject) needs a mechanical,
    //    screenshot-free way to read the popup stack's count/index/text
    //    and to invoke a tracked notification's own action exactly the way
    //    a real card's action-button TapHandler would. No such surface
    //    existed before this plan. RESEARCH.md's own "IPC handler shape"
    //    code example already reserves a `notifs` IpcHandler target for
    //    the centre/DND verbs a later plan adds — this extends that SAME
    //    target rather than minting a second one, with only the verbs
    //    this fixture needs today. `invokeAction` calls the real
    //    `NotificationAction.invoke()` method (the same one a card's own
    //    action-button TapHandler calls), not a synthetic bus signal, so
    //    the fixture exercises the shell's actual code path rather than
    //    standing in for it.
    IpcHandler {
        id: notifsIpc
        target: "notifs"

        function count(): int {
            return NotifServer.popups.length;
        }
        function historyCount(): int {
            return NotifServer.history.length;
        }
        function indexOf(id: int): int {
            for (var i = 0; i < NotifServer.popups.length; i++) {
                if (NotifServer.popups[i].notifId === id)
                    return i;
            }
            return -1;
        }
        function textOf(id: int): string {
            var idx = notifsIpc.indexOf(id);
            if (idx === -1)
                return "";
            return NotifServer.popups[idx].summary + "|" + NotifServer.popups[idx].body;
        }
        function invokeAction(id: int, identifier: string): bool {
            var idx = notifsIpc.indexOf(id);
            if (idx === -1)
                return false;
            var actions = NotifServer.popups[idx].actions;
            for (var i = 0; i < actions.length; i++) {
                if (actions[i].identifier === identifier) {
                    actions[i].invoke();
                    return true;
                }
            }
            return false;
        }

        // ── Centre toggle verb (Phase 19 Plan 06, D-19-16) — extends this
        //    SAME "notifs" target rather than minting a second one, per
        //    RESEARCH.md's own "IPC handler shape" example, which already
        //    reserved this target for exactly this verb. Calls
        //    notifCentreInstance's own toggle() directly (below, same
        //    file) rather than re-deriving its open/close logic here —
        //    this IPC verb and the GlobalShortcut below share that one
        //    implementation. The bell in ClockActionsCapsule.qml cannot
        //    reach this window instance (a different file, mounted inside
        //    Bar.qml) and instead calls NotifServer's own public verbs
        //    directly — the same two calls toggle()'s own body makes,
        //    just inlined at that one cross-file call site. ──────────────
        function toggleCentre(): string {
            const expandingRecent = notifCentreInstance.recent;
            notifCentreInstance.toggle(root.focusedMenuScreen());
            if (NotifServer.centreOpen && !expandingRecent) root.confirmKeyboardOutput(null, output => {
                if (NotifServer.centreOpen && !notifCentreInstance.recent) {
                    notifCentreInstance.screen = output;
                    notifCentreInstance.hostOutputName = output.name;
                }
            });
            return NotifServer.centreOpen ? "open" : "closed";
        }
    }

    // ── Prefs IPC surface (quick-260821-6z1 Task 1, D-02) — mirrors the
    //    `notifs` target's own shape immediately above: a mechanical,
    //    screenshot-free way to drive `Prefs.getValue`/`Prefs.setValue`
    //    directly — the SAME functions a settings row's own handler calls,
    //    not a synthetic stand-in for them. Also a genuinely useful
    //    scripting surface on its own, consistent with this repo's
    //    "write configs humans will edit" convention. `set()` coerces its
    //    string argument to bool/number/string, since IPC callers (a shell
    //    script, `qs ipc call`) can only ever pass strings — a settings
    //    row calls `Prefs.setValue()` directly with an already-typed
    //    value and does not go through this coercion at all. ────────────
    IpcHandler {
        id: prefsIpc
        target: "prefs"

        // Fix (verifier's low-severity finding, quick-260821-6z1 fix
        // wave): an unannotated return type made QML's own qmltc/qmlsc
        // treat every call site as needing a runtime coercion to `void`,
        // logging an `ERROR`-level "should be coerced to void because the
        // function called is insufficiently annotated" line on every
        // `qs ipc call prefs set ...` — pure log noise (the return value
        // was still used correctly), but this project debugs through that
        // exact log channel. `_coerce` genuinely returns bool, number, OR
        // string depending on its input, so `var` is the correct
        // annotation — not `bool`/`real`/`string` alone.
        function _coerce(s: string): var {
            if (s === "true")
                return true;
            if (s === "false")
                return false;
            if (/^-?\d+$/.test(s))
                return parseInt(s, 10);
            if (/^-?\d*\.\d+$/.test(s))
                return parseFloat(s);
            return s;
        }

        function get(key: string): string {
            return String(Prefs.getValue(key));
        }

        function set(key: string, value: string): bool {
            return Prefs.setValue(key, prefsIpc._coerce(value));
        }

        function keys(): string {
            return Prefs.listKeys();
        }
    }

    // QS-03 per-screen fan-out (D-12, Phase 12 arrangement B — arrangement
    // A, a Variants+LazyLoader fan-out declared here in shell.qml,
    // reproduced 11-QUICKSHELL-EVIDENCE.md's FM2 post-hotplug visibility
    // break verbatim and was reverted). The fan-out now lives entirely
    // inside modules/Probe.qml (rooted at `Variants` instead of
    // `PanelWindow`), so shell.qml touches the local `Probe` type exactly
    // once, same as the pre-Phase-12 single-screen design. `probeInstance`
    // exposes a shared `active` property and `dismissRequested` signal
    // that Probe.qml's own per-screen delegates all bind to/emit.
    Probe {
        id: probeInstance
        onDismissRequested: probeInstance.active = false
    }

    // Criterion-5 screencopy feasibility probe (11-05 Task 1), same
    // summon-via-LazyLoader mechanism as the probe above, second
    // GlobalShortcut/manifest entry proving D-17's declared-manifest
    // mechanism scales to a second surface. Structurally untouched by
    // this plan (QS-03 changes the probe's fan-out only) — kept on its
    // original single-LazyLoader shape as a control.
    LazyLoader {
        id: screencopyProbeLoader
        active: false

        ScreencopyProbe {
            onDismissRequested: screencopyProbeLoader.active = false
        }
    }

    // ── Animated close for the two summonable drawers (quick task
    //    260823-9ak, operator round 9) ──────────────────────────────────
    // Both Launcher.qml and Dashboard.qml carry a `_beginDismiss()` that
    // plays an exit animation and only then emits `dismissRequested`, which
    // the loaders below answer by deactivating. But every TOGGLE-OFF path
    // in this file wrote `<loader>.active = false` directly, which destroys
    // the wl_surface on the spot and skips that animation entirely.
    //
    // Measured before changing anything, by polling `hyprctl layers` after
    // a dismiss trigger: the launcher surface vanished 21ms after Super+
    // Space and the dashboard 38ms after Super+D, against a ~450ms exit.
    // So the three binds the operator named — Super+Space, Super-tap and
    // Super+D — had NO dismiss animation at all; only Escape, click-outside
    // and launch-an-app ever reached `_beginDismiss()`. Retiming the
    // animation alone would have changed nothing on those binds.
    //
    // Routing every close through here fixes that once rather than in five
    // places. The `typeof` check is not defensive padding: `loader.item` is
    // null whenever the loader is inactive, and a LazyLoader mid-teardown
    // can hand back an item whose functions have already gone — falling
    // back to the direct write keeps the surface closing either way, which
    // is the behaviour that must never regress.
    //
    // KNOWN EDGE, deliberately accepted: pressing the same bind again
    // WHILE the exit is playing is now a no-op (`_beginDismiss` guards
    // re-entry) rather than an instant close-then-reopen. The surface is
    // gone ~450ms later and the next press opens normally.
    function _dismissLoader(loader) {
        if (!loader || !loader.active)
            return;
        const item = loader.item;
        if (item && typeof item._beginDismiss === "function")
            item._beginDismiss();
        else
            loader.active = false;
    }

    // Dashboard drawer (Phase 14 tracer, D-09/D-14/DASH-01): the same
    // summon-via-LazyLoader mechanism as the two probes above. Deactivating
    // destroys the wl_surface rather than hiding it, so `hyprctl layers -j`
    // goes empty on every dismissal path (D-14). Single instance — no
    // per-screen Variants fan-out, per D-14/QS-03 (PROJECT.md D-13).
    LazyLoader {
        id: dashboardLoader
        active: false

        // Round 12 — the single reset point for the hover-summon flag.
        // Clearing on DEACTIVATE rather than trying to set false in every
        // non-hover caller means the flag is true only between the bulge
        // hover that set it and the moment that drawer goes away; any
        // later summon that does not set it therefore starts false by
        // construction. There is no list of callers to keep in sync.
        onActiveChanged: if (dashboardLoader.active) {
            root.dismissPopouts("dashboard");
            // Keep the chosen output until this surface closes.
            root.dashboardScreen = root.dashboardScreen;
            root.dashboardOutputName = root.dashboardScreen?.name ?? "";
        } else {
            root.dashboardHoverSummoned = false;
            root.paperDashboardButton = null;
            root.dashboardScreen = Qt.binding(() => root.focusedMenuScreen());
        }

        Dashboard {
            screen: root.dashboardScreen
            paperButton: root.paperDashboardButton
            initialTabIndex: root.dashboardTabIndex
            hostBar: root.dashboardScreen ? PopoutController.barForScreen(root.dashboardScreen) : barInstance
            edgeBarPanelsAttach: root.edgeBarPanelsAttach
            hoverSummoned: root.dashboardHoverSummoned
            questRail: root.questRailFor(screen)
            mediaBackend: mediaBackendInstance
            weatherBackend: weatherBackendInstance
            systemResources: systemResourcesInstance
            // 15-07 — the same three panel backends threaded into the
            // drawer's quick-toggle grid so its Volume/Wi-Fi/Bluetooth
            // tiles read live truth without touching a service singleton.
            audioBackend: audioBackendInstance
            wifiBackend: wifiBackendInstance
            bluetoothBackend: bluetoothBackendInstance
            onDismissRequested: dashboardLoader.active = false
            onTabSelected: (index) => root.dashboardTabIndex = index
            // 15-07 — the ONLY place panelRequested becomes a summon. No
            // guard, no loader lookup here: openPanel() below owns both,
            // exactly once (Flagged Assumption 2's resolution).
            onPanelRequested: (name) => {
                const output = root.dashboardScreen;
                if (name === "quest-inbox" || name === "quest-controls")
                    root._dismissLoader(dashboardLoader);
                if (name === "quest-inbox")
                    notifCentreInstance.toggle(output);
                else
                    root.openPanel(name, output);
            }
        }
    }

    // Shared data backends (D-14, Phase 14 Plan 03) — mounted once at the
    // shell root, siblings of dashboardLoader rather than inside it, so
    // they warm-hold/settle independently of the drawer surface's own
    // destroy-on-dismiss lifecycle. drawerOpen gates each backend's
    // eventual timer/process so nothing runs while the drawer is closed
    // (zero idle footprint, matching the tracer's own promise). Mounting
    // both here — rather than letting 14-05/14-07 each mount their own —
    // is the scope correction 14-03-PLAN.md records: it is what leaves
    // those two plans exactly one file each to touch, so wave 3 can run in
    // parallel.
    MediaBackend {
        id: mediaBackendInstance
        // Widened by Phase 18 Plan 05's bar always-on charge — see the
        // named comment block beside audioTruthNeeded below for the full
        // reasoning; the same charge applies here.
        drawerOpen: dashboardLoader.active || monitorBars.instances.some(bar => bar.requiresMedia)
    }

    // ── In-process lock screen (quick task 260827-833, LOCK-01) ──────────
    // A plain, always-on child — NOT behind a LazyLoader, unlike
    // dashboardLoader above. Lock.qml's own screencopy pre-warm has to run
    // at shell start, and a lock that has to be incubated before it can
    // lock is a lock that races the compositor. `mediaBackend` is relayed
    // down the same "shared instance as an untyped property" way
    // `mediaBackend: mediaBackendInstance` is already relayed into
    // `dashboardLoader`'s `Dashboard {}` above.
    // Task 2 (LOCK-01) widens the relay to weatherBackend/systemResources
    // for the "caelestia" three-column layout's left/right tiles — the
    // SAME shared instances every other consumer reads, read-only, per
    // this task's own instruction: "if relaying a backend into the lock
    // would widen its always-live gate, relay it read-only and leave the
    // gate alone" (D-14's zero-idle doctrine). Neither backend's
    // `drawerOpen` gate is touched here.
    Lock {
        id: lockInstance
        mediaBackend: mediaBackendInstance
        weatherBackend: weatherBackendInstance
        systemResources: systemResourcesInstance
    }

    // ── In-process idle screensaver (quick task 260827-b52) ─────────────
    // Always-on and cheap: this Scope mounts nothing visible until its
    // `show()` runs — the Variants inside it hold `active: false`, so no
    // wl_surface exists at all in daily use, the same zero-idle posture
    // `probeVariants` above keeps.
    //
    // `mediaBackend` and `fullscreenBlocking` are relayed for the D4
    // inhibit ruling (stay away while a player is Playing or a window is
    // fullscreen), read-only and using the SAME shared instances every
    // other consumer reads. `fullscreenBlocking` is relayed rather than
    // recomputed inside the module — this root already tracks it for the
    // bar and the launcher, and a second reader of the same IPC object
    // would be a second source of truth for one fact.
    Screensaver {
        id: screensaverInstance
        mediaBackend: mediaBackendInstance
        fullscreenBlocking: root.fullscreenBlocking
        // The lock screen blurs a live ScreencopyView of the output, so a
        // saver still on screen when it mounts is what ends up blurred
        // behind the password field. Relayed from the same always-on Lock
        // instance above rather than re-derived.
        sessionLocked: lockInstance.lock.locked
    }

    WeatherBackend {
        id: weatherBackendInstance
        drawerOpen: !lockInstance.lock.locked && (dashboardLoader.active || widgetEditor.item?.weatherEnabled || forecastCards.instances.some(item => item.visible && item.weatherEnabled))
    }

    Variants {
        id: forecastCards
        model: AppearanceStyle.paper ? [] : Quickshell.screens
        DesktopWidgets {
            required property var modelData
            screen: modelData
            visible: !lockInstance.lock.locked && !Compositor.fullscreenOn(modelData) && DesktopLayout.editingOutput !== modelData.name
            weather: weatherBackendInstance
            resources: systemResourcesInstance
            media: mediaBackendInstance
        }
    }

    LazyLoader {
        id: widgetEditor
        readonly property var output: Quickshell.screens.find(s => s.name === DesktopLayout.editingOutput) ?? null
        active: !!output && !lockInstance.lock.locked && !Compositor.fullscreenOn(output)
        onActiveChanged: if (!active && DesktopLayout.editingOutput) DesktopLayout.editingOutput = ""
        DesktopWidgets {
            screen: widgetEditor.output
            editing: true
            weather: weatherBackendInstance
            resources: systemResourcesInstance
            media: mediaBackendInstance
        }
    }

    Connections {
        target: DesktopLayout
        function onEditingOutputChanged() {
            if (DesktopLayout.editingOutput) dashboardLoader.active = false;
        }
    }

    IpcHandler {
        target: "desktopWidgets"
        function edit(): void {
            if (!lockInstance.lock.locked) DesktopLayout.editingOutput = root.focusedMenuScreen()?.name ?? "";
        }
    }

    // Fetch feeds only while the News page is open.
    NewsBackend {
        id: newsBackendInstance
        centreOpen: notifCentreInstance.newsOpen
    }

    // Round-3 render-gate correction (14-06, defect B — "warm cache across
    // opens"): moved here from inside Dashboard.qml for EXACTLY the reason
    // this comment block already states for MediaBackend/WeatherBackend
    // above — mounting inside the LazyLoader means the whole reader is
    // destroyed and rebuilt on every dismiss, so "keep the last-known
    // reading in memory across a close/reopen" is structurally impossible
    // from in there: there is no "last known" once the instance holding it
    // no longer exists. `drawerOpen` still gates every timer/process
    // exactly as before (D-36's zero-idle doctrine is untouched — polling
    // still stops dead on dismiss); only the VALUES now genuinely survive
    // the dismiss-and-resummon cycle, the way MediaBackend/WeatherBackend's
    // already do.
    SystemResources {
        id: systemResourcesInstance
        drawerOpen: (dashboardLoader.active && !!dashboardLoader.item?.showsResourceMetrics)
            || widgetEditor.item?.monitorVisible === true
            || forecastCards.instances.some(item => item.visible && item.monitorVisible)
            || PopoutController.openSection === "resources"
            || monitorBars.instances.some(bar => bar.showsResourceMetrics
                || (lockInstance.lock.locked && bar.requiresResources))
    }

    // Each real output owns its bar and its layer-shell lifetime.
    component OutputBar: Bar {
        id: outputBar
        readonly property bool showsResourceMetrics: barRendered && requiresResources
        // Map once the saved appearance and per-output placement have settled.
        property bool mounted: false
        Component.onCompleted: Qt.callLater(() => { if (outputBar) mounted = true; })
        visible: mounted && root.desktopLayout === "rails"
        // Quick task 260824-ns3, Task 3 (Q4b, REVERSES D-2) — threaded so
        // Bar.qml can weld its own slab to the edge bar's rails on
        // Continuous, the one style where the bar and the rail share a
        // single silhouette.
        edgeBarStyle: root.edgeBarStyle
        // The dashboard's bulge, when the bar IS the top edge (quick task
        // 260829-2ov, operator round 4). Threaded from the SAME two sources
        // the top strip reads — `edgeBarAnimatedBulgeEffective` and the
        // dashboard's own loader — so the bar's bulge and a rail's bulge
        // cannot drift into different behaviours.
        animatedBulge: root.edgeBarAnimatedBulgeEffective
        // Holds the swell for as long as the surface it summoned is up, so
        // the bulge does not collapse under the dashboard the moment the
        // pointer leaves it and enters the panel.
        openRailMenu: {
            if (!railMenus) return "";
            if (dashboardOpen) return "clock";
            if (NotifServer.centreOpen && notifCentreInstance.screen === outputBar.screen) return "notifications";
            if (launcherLoader.active && root.launcherScreen === outputBar.screen
                    && [LauncherState.modeApps, LauncherState.modeMenu].includes(LauncherState.mode)) return "launcher";
            return "";
        }
        dashboardOpen: dashboardLoader.active && (root.dashboardScreen || root.primaryBarScreen) === outputBar.screen
        audioBackend: audioBackendInstance
        mediaBackend: mediaBackendInstance
        systemResources: systemResourcesInstance
        wifiBackend: wifiBackendInstance
        bluetoothBackend: bluetoothBackendInstance
        // Phase 18 Plan 15 (QBAR-07) — a binding, never an external write.
        // The same shape the backend gate properties above already use.
        visibilityState: root.desktopLayout === "rails" ? root.barVisibilityState : "hidden-hard"
        // Phase 18 Plan 16 (QBAR-08) — the whole composition. BarReveal is
        // a pure function of live pointer/modifier state; 18-15 already
        // folded revealOverride into barRendered and excluded it from
        // zoneReserved, so nothing in Bar.qml itself changes to make
        // reveal work. See BarReveal.qml's own header for the full
        // ownership statement.
        revealOverride: root.desktopLayout === "rails" && BarReveal.revealActive
        onPanelRequested: (name) => root.openPanel(name, outputBar.screen)
        onDashboardRequested: (tabIndex) => {
            root.dashboardScreen = outputBar.screen;
            root.dashboardTabIndex = tabIndex;
            dashboardLoader.active = true;
        }
        // Operator request (2026-08-21): the bar's settings glyph reaches
        // the same `openSettings()` verb Super+comma and the QML menu
        // already call — never a second summon path.
        onSettingsRequested: root.openSettings()
        onMenuRequested: root.openLauncher(LauncherState.modeMenu, outputBar.screen)
        onLauncherDwellTriggered: if (!launcherLoader.active) root.hoverLauncher(outputBar.screen)
        onInboxRequested: notifCentreInstance.toggle(outputBar.screen)
        onOverviewRequested: root.toggleOverview(outputBar.screen)
        onDashboardDwellTriggered: if (!dashboardLoader.active) root.hoverDashboard(outputBar.screen)
    }

    readonly property var barInstance: monitorBars.instances.find(bar => bar.screen === primaryBarScreen) ?? null

    Binding {
        target: PopoutController
        property: "defaultBar"
        value: barInstance
    }

    Binding {
        target: PopoutController
        property: "otherBars"
        value: monitorBars.instances.filter(bar => bar !== root.barInstance)
    }

    Variants {
        id: monitorBars
        model: root.desktopLayout === "rails" ? root.barScreens : []
        OutputBar {
            required property var modelData
            screen: modelData
        }
    }

    // ── Edge bar (quick task 260823-9ak Task 3+4 R1/R2/R3/R4/D-2, restyled
    //    quick task 260824-ns3) — style-picker-gated strips. Gated on
    //    `root.edgeBarRailPresent` via a LazyLoader, PER INSTANCE (not a
    //    shared wrapper Item) so EACH strip's own wl_surface is destroyed
    //    when disabled — R3 demands OFF unmount entirely (a
    //    mounted-but-`visible:false` layer surface keeps its
    //    `exclusiveZone`, which would silently fail R3's "exactly today's
    //    behaviour" requirement). Otherwise the same permanent-while-on
    //    posture `barInstance` above and the notification popup stack
    //    already use — never behind a loader keyed on anything transient.
    //    `style:` is threaded onto every instance (Task 1) and EdgeBar.qml
    //    routes its own shape off it (Tasks 3-6).
    //
    //    FOUR loaders, not two (Task 4). The horizontal pair is present on
    //    every non-off style; the VERTICAL pair only on the two styles that
    //    draw all four edges — Halo and Brackets. Per-instance loaders
    //    throughout, never a shared wrapper Item: R3's original reasoning
    //    still applies, a mounted-but-`visible:false` layer surface keeps
    //    its `exclusiveZone`, so unmounting is the only way a style can
    //    genuinely cost nothing on the edges it does not draw.
    //
    // ── A STYLE CHANGE REMOUNTS THE STRIPS, IT DOES NOT MUTATE THEM ─────
    //    MEASURED on this host 2026-08-25, and the reason this gate
    //    exists: a layer surface's `exclusiveZone` can be RAISED after it
    //    is mapped (probed 0 -> 42: `reserved` followed) and can be
    //    changed between two positive values (Halo's 6 -> 2 followed), but
    //    a change to ZERO is NOT applied — the old reservation persists
    //    for the life of the surface (probed 6 -> 0 and 99 -> 0: `reserved`
    //    stayed at 6 and 99).
    //
    //    Brackets reserves nothing on any edge, so without this gate,
    //    switching to it from any other style would leave a 6px band
    //    reserved forever with nothing drawn in it — and switching to it
    //    at STARTUP does the same, because `Prefs` resolves after the
    //    top/bottom loaders have already mounted on the default style.
    //
    //    `_edgeBarMountArmed` drops for exactly one event-loop turn on
    //    every style change, which destroys all four strips and lets the
    //    new style's surfaces be created from scratch with the reservation
    //    it actually wants. This is the same reasoning R3 already applies
    //    to OFF, extended to the case R3 did not have: a style that is on
    //    but costs less than the one before it.
    property bool _edgeBarMountArmed: true
    function remountEdgeRails() {
        root._edgeBarMountArmed = false;
        Qt.callLater(() => {
            root._edgeBarMountArmed = true;
        });
    }

    onEdgeBarStyleChanged: {
        PopoutController.closeNow();
        root.remountEdgeRails();
        root._applyWindowRim();
    }

    Connections {
        target: BarStyle
        function onShapeChanged() {
            PopoutController.closeNow();
            root.remountEdgeRails();
        }
    }

    Connections {
        target: BarEntryModel
        function onIsVerticalChanged() {
            PopoutController.closeNow();
            if (BarStyle.styled)
                root.remountEdgeRails();
        }
    }

    // ── RIMLESS WINDOWS WHILE ANY RAIL IS UP (operator round 12) ────────
    // "For all styles, except off, I want you to make hyprland windows
    // rimless/without the border."
    //
    // Routed through `hypr-overrides.sh look --border-size`, never a direct
    // hyprctl call: that script validates against a closed allowlist,
    // applies live via `hyprctl eval`, VERIFIES against `hyprctl -j` rather
    // than trusting the `ok` reply, and persists atomically so the value
    // survives the `hyprctl reload` the theme pipeline fires on every theme
    // switch. `hyprctl keyword` is not an option here at all — this build
    // answers it with "keyword can't work with non-legacy parsers. Use
    // eval." (measured, not assumed), the same Lua-parser family that makes
    // `hyprctl dispatch workspace N` a silent no-op on this host.
    //
    // COOPERATING WITH THE WINDOW MANAGER PAGE. That page already owns a
    // border-size slider reading the live value. If this simply forced 0
    // and restored a hardcoded 3, it would quietly discard whatever the
    // operator set there. Instead the live value is READ first and stashed
    // in `edgeBar.restoreBorderSize`, and only a NON-ZERO reading is
    // stashed — on a restart with a rail already up the live value is
    // already 0, and capturing that would destroy the remembered size.
    function _applyWindowRim(): void {
        if (Compositor.externalWorkspaces)
            return;
        if (root.edgeBarStyle === "off") {
            root._setBorderSize(Prefs.getValue("edgeBar.restoreBorderSize"));
        } else {
            borderProbe.running = true;
        }
    }

    function _setBorderSize(px: int): void {
        Quickshell.execDetached([
            Quickshell.env("HOME") + "/.config/hypr/scripts/hypr-overrides.sh",
            "look",
            "--border-size",
            String(px)
        ]);
    }

    Process {
        id: borderProbe
        command: ["hyprctl", "getoption", "general:border_size", "-j"]
        stdout: StdioCollector { id: borderProbeCollector }
        onExited: (code) => {
            if (code === 0) {
                try {
                    const live = JSON.parse(borderProbeCollector.text).int;
                    // Only a real border is worth remembering — see above.
                    if (live > 0)
                        Prefs.setValue("edgeBar.restoreBorderSize", live);
                } catch (e) {
                    console.warn("shell: could not parse border_size probe — "
                        + "leaving edgeBar.restoreBorderSize at its stored value");
                }
            }
            root._setBorderSize(0);
        }
    }

    // Applied once at startup too, not only on change — see the call in
    // the shell root's single `Component.onCompleted` further down. It
    // cannot live in a second handler of its own: two
    // `Component.onCompleted` blocks on the SAME object is a duplicate
    // signal handler, which QML rejects outright.

    readonly property bool edgeBarFourSided: edgeBarStyle === "halo" || edgeBarStyle === "brackets"
    readonly property bool edgeBarDetachedContinuous: edgeBarStyle === "continuous" && BarStyle.styled
    readonly property bool outerBarRailCovered: BarStyle.styled && root.barVisibilityState !== "hidden-hard"

    property var controlScreen: null
    Variants {
        id: macMenuBars
        model: BarStyle.mac ? root.barScreens : []
        MacMenuBar {
            required property var modelData
            muted: audioBackendInstance.masterMuted
            network: wifiBackendInstance
            onPanelRequested: name => root.openPanel(name, modelData)
            onLauncherRequested: mode => {
                root.dismissPopouts("launcher");
                root.launcherScreen = modelData;
                launcherMenuShortcut._toggleMenu(mode);
            }
            screen: modelData
            visible: !Compositor.fullscreenOn(modelData) && root.barVisibilityState !== "hidden-hard"
            onControlsRequested: { root.dismissPopouts("controls"); root.controlScreen = modelData; }
            onSettingsRequested: root.openSettings()
            onInboxRequested: { notifCentreInstance.screen = modelData; notifCentreInstance.open(); }
        }
    }
    LazyLoader {
        active: !!root.controlScreen && BarStyle.bottomBar && Quickshell.screens.includes(root.controlScreen)
            && !Compositor.fullscreenOn(root.controlScreen)
        DesktopControls {
            screen: root.controlScreen
            audio: audioBackendInstance
            onDismissRequested: root.controlScreen = null
            onSettingsRequested: { root.controlScreen = null; root.openSettings(); }
            onPanelRequested: name => { const output = root.controlScreen; root.controlScreen = null; root.openPanel(name, output); }
        }
    }
    property var calendarScreen: null
    // The open cabinet owns one output. Empty workspaces host the desktop copy.
    property var cabinetScreen: null
    property real homeCabinetAnchorX: 0
    property real homeCalendarAnchorX: 0
    property real homeLauncherAnchorX: 0
    property real homeOverviewAnchorX: 0
    property real homePanelAnchorX: 0
    readonly property string homeMenuMode: BarStyle.bottomBar && !AppearanceStyle.homeComputer
        ? LauncherState.modeApps : LauncherState.modeMenu

    function openCabinet(output, anchorX) {
        if (!AppearanceStyle.homeComputer || lockInstance.lock.locked || !output || Compositor.fullscreenOn(output))
            return;
        if (cabinetScreen === output) {
            cabinetLoader.item?.close();
            return;
        }
        dismissPopouts("cabinet");
        homeCabinetAnchorX = anchorX ?? output.width / 2;
        cabinetScreen = output;
    }

    Variants {
        model: AppearanceStyle.homeComputer ? Quickshell.screens : []
        CabinetSurface {
            required property var modelData
            screen: modelData
            visible: !lockInstance.lock.locked && !Compositor.fullscreenOn(modelData)
                && root.cabinetScreen !== modelData && DesktopLayout.editingOutput !== modelData.name
                && !root.homeOutsideDismissOpen && !launcherLoader.active && !overviewLoader.active
                && !dashboardLoader.active && !powerMenuLoader.active && root.controlScreen === null
                && HomeComputer.windowsFor(HomeComputer.active(modelData), modelData).length === 0
        }
    }
    LazyLoader {
        id: cabinetLoader
        active: AppearanceStyle.homeComputer && root.cabinetScreen !== null && !lockInstance.lock.locked
            && !Compositor.fullscreenOn(root.cabinetScreen)
        onActiveChanged: if (!active) root.cabinetScreen = null
        CabinetSurface {
            screen: root.cabinetScreen
            homeAnchorX: root.homeCabinetAnchorX
            opened: true
            onDismissRequested: root.cabinetScreen = null
        }
    }
    IpcHandler {
        target: "cabinet"
        function toggle(): void { root.openCabinet(root.focusedMenuScreen()); }
    }

    Variants {
        id: homeTaskbars
        model: AppearanceStyle.homeComputer ? root.barScreens : []
        HomeTaskbar {
            required property var modelData
            screen: modelData
            // The secure lock covers this layer. Keep it ready behind the lock.
            visible: !Compositor.fullscreenOn(modelData)
                && root.barVisibilityState !== "hidden-hard"
            cabinetOpen: root.cabinetScreen === screen
            calendarOpen: root.calendarScreen === screen
            calendarAnchorX: root.homeCalendarAnchorX
            muted: audioBackendInstance.masterMuted
            networkAvailable: wifiBackendInstance.wifiEnabled
            bluetoothEnabled: bluetoothBackendInstance.adapterEnabled
            dismissBehindPopout: !lockInstance.lock.locked && root.homeOutsideDismissOpen
            dismissOnBar: root.homeOutsideDismissOpen || overviewLoader.active || root.cabinetScreen !== null || launcherLoader.active
            onDismissRequested: root.dismissPopouts()
            onMenuRequested: anchorX => {
                root.launcherScreen = screen;
                root.homeLauncherAnchorX = anchorX;
                launcherMenuShortcut._toggleMenu(LauncherState.modeMenu);
            }
            onCabinetRequested: anchorX => root.openCabinet(screen, anchorX)
            onOverviewRequested: anchorX => root.toggleOverview(screen, null, anchorX)
            onCalendarRequested: anchorX => {
                root.dismissPopouts("calendar");
                root.homeCalendarAnchorX = anchorX;
                root.calendarScreen = screen;
            }
            onCalendarDismissed: if (root.calendarScreen === screen) root.calendarScreen = null
            onNotificationsRequested: anchorX => notifCentreInstance.toggle(screen, null, anchorX)
            onPanelRequested: (name, anchorX) => root.openPanel(name, screen, undefined, null, anchorX)
        }
    }
    property var paperNoteScreen: null
    property Item paperNoteButton: null
    property bool paperNoteFromMargin: false
    property Item paperDashboardButton: null
    property Item paperLauncherButton: null
    property Item paperOverviewButton: null
    property Item paperSettingsButton: null
    property Item paperCalendarButton: null
    property Item paperPanelButton: null
    property int paperNoteWorkspace: 0
    property int paperNoteIndex: 0
    readonly property Item paperActiveButton: {
        if (launcherLoader.active) return paperLauncherButton;
        if (paperNoteScreen) return paperNoteButton;
        if (overviewLoader.active) return paperOverviewButton;
        if (dashboardLoader.active) return paperDashboardButton;
        if (settingsLoader.active && paperSettingsButton) return paperSettingsButton;
        if (calendarScreen) return paperCalendarButton;
        if (NotifServer.centreOpen) return notifCentreInstance.paperButton;
        return _openTopPanel ? paperPanelButton : null;
    }

    function openPaperNote(output, index, button, fromMargin) {
        if (!AppearanceStyle.paper || !output || lockInstance.lock.locked || Compositor.fullscreenOn(output)) return;
        const workspace = HomeComputer.active(output);
        if (workspace <= 0) return;
        root.dismissPopouts("notes");
        root.paperNoteWorkspace = workspace;
        root.paperNoteIndex = index;
        root.paperNoteButton = button ?? null;
        root.paperNoteFromMargin = fromMargin ?? false;
        root.paperNoteScreen = output;
    }

    IpcHandler {
        target: "paperNotes"
        function open(): void { root.openPaperNote(root.focusedMenuScreen(), 0); }
    }

    Variants {
        model: AppearanceStyle.paper ? root.desktopScreens : []
        PaperDesktop {
            required property var modelData
            screen: modelData
            visible: !lockInstance.lock.locked && !Compositor.fullscreenOn(modelData)
                && DesktopLayout.editingOutput !== modelData.name
            onNoteRequested: index => root.openPaperNote(screen, index, null, true)
        }
    }
    LazyLoader {
        id: paperNoteLoader
        active: AppearanceStyle.paper && !!root.paperNoteScreen && !lockInstance.lock.locked
            && root.paperNoteWorkspace === HomeComputer.active(root.paperNoteScreen)
        onActiveChanged: if (!active) Qt.callLater(() => { if (!active) root.paperNoteScreen = null; })
        PaperNoteEditor {
            screen: root.paperNoteScreen
            paperButton: root.paperNoteButton
            fromMargin: root.paperNoteFromMargin
            workspace: root.paperNoteWorkspace
            noteIndex: root.paperNoteIndex
            onDismissRequested: root.paperNoteScreen = null
        }
    }
    Variants {
        id: paperBars
        model: AppearanceStyle.paper ? root.barScreens : []
        PaperBar {
            required property var modelData
            screen: modelData
            activeButton: root.paperActiveButton
            visible: !Compositor.fullscreenOn(modelData) && root.barVisibilityState !== "hidden-hard"
            onRequested: (name, button) => {
                const opensLauncher = name === "menu" || name === "apps";
                if (!opensLauncher) launcherLoader.active = false;
                if (name !== "notes") root.paperNoteScreen = null;
                if (name !== "overview") overviewLoader.active = false;
                if (name !== "dashboard") dashboardLoader.active = false;
                if (name !== "settings" && root.paperSettingsButton) settingsLoader.active = false;
                if (name !== "calendar") root.calendarScreen = null;
                if (name !== "inbox" && NotifServer.centreOpen) notifCentreInstance.close();
                if (!root.panelLoaderFor(name)) root.closeAllPanels(false);
                switch (name) {
                case "menu":
                case "apps":
                    if (launcherLoader.active && root.paperLauncherButton === button) {
                        root._dismissLoader(launcherLoader);
                    } else {
                        launcherLoader.active = false;
                        root.launcherScreen = screen;
                        root.paperLauncherButton = button;
                        LauncherState.pendingMode = name === "menu" ? LauncherState.modeMenu : LauncherState.modeApps;
                        launcherLoader.active = true;
                    }
                    break;
                case "notes":
                    if (root.paperNoteScreen === screen && root.paperNoteButton === button)
                        paperNoteLoader.item?.close();
                    else {
                        root.paperNoteScreen = null;
                        root.openPaperNote(screen, 0, button);
                    }
                    break;
                case "overview":
                    root.toggleOverview(screen, button);
                    break;
                case "dashboard":
                    if (dashboardLoader.active && root.paperDashboardButton === button) root._dismissLoader(dashboardLoader);
                    else {
                        root.dashboardScreen = screen;
                        root.dashboardOutputName = screen.name;
                        root.paperDashboardButton = button;
                        root.dashboardTabIndex = 0;
                        dashboardLoader.active = true;
                    }
                    break;
                case "settings":
                    root.openSettings(button);
                    break;
                case "calendar":
                    if (root.calendarScreen === screen) paperCalendarLoader.item?.close();
                    else {
                        root.paperCalendarButton = button;
                        root.calendarScreen = screen;
                    }
                    break;
                case "inbox":
                    notifCentreInstance.toggle(screen, button);
                    break;
                default:
                    root.openPanel(name, screen, undefined, button);
                }
            }
        }
    }
    LazyLoader {
        id: paperCalendarLoader
        active: AppearanceStyle.paper && !!root.calendarScreen && !lockInstance.lock.locked
        TaskbarCalendar {
            screen: root.calendarScreen
            paperButton: root.paperCalendarButton
            today: paperClock.date
            onDismissRequested: root.calendarScreen = null
            onNotificationsRequested: {
                const output = screen;
                root.calendarScreen = null;
                notifCentreInstance.toggle(output);
            }
        }
    }
    SystemClock { id: paperClock; precision: SystemClock.Minutes }

    onDesktopLayoutChanged: { controlScreen = null; calendarScreen = null; paperNoteScreen = null; }
    readonly property bool homeOutsideDismissOpen: calendarScreen !== null || NotifServer.centreOpen
        || wifiPanelLoader.active || audioPanelLoader.active || bluetoothPanelLoader.active || osdInstance.toastActive
    readonly property bool taskbarPopoutOpen: calendarScreen !== null || launcherLoader.active
        || audioPanelLoader.active || wifiPanelLoader.active || bluetoothPanelLoader.active || NotifServer.centreOpen

    // Replacing a popout releases its focus and input region before the next one opens.
    function dismissPopouts(keep) {
        if (keep !== "calendar") calendarScreen = null;
        if (keep !== "cabinet") cabinetScreen = null;
        if (keep !== "launcher" && launcherLoader.active) finishLauncher();
        if (keep !== "panel") closeAllPanels(false);
        if (keep !== "notifications" && (NotifServer.centreOpen || notifCentreInstance.visible))
            notifCentreInstance.close(true);
        if (keep !== "overview") overviewLoader.active = false;
        if (keep !== "dashboard") dashboardLoader.active = false;
        if (keep !== "notes") paperNoteScreen = null;
        if (keep !== "controls") controlScreen = null;
        if (keep !== "power") powerMenuLoader.active = false;
        if (keep !== "bar") PopoutController.closeNow();
        if (keep !== "settings" && paperSettingsButton) settingsLoader.active = false;
        if (AppearanceStyle.homeComputer && osdInstance.toastActive) osdInstance.hide();
    }

    Connections {
        target: PopoutController
        function onOpenSectionChanged() {
            if (PopoutController.openSection) root.dismissPopouts("bar");
        }
        function onPowerMenuRequested(screen) { root.togglePowerMenu("", screen); }
    }

    function finishLauncher() {
        const command = launcherLoader.item?.afterDismissCommand;
        launcherLoader.active = false;
        if (command) Qt.callLater(() => Quickshell.execDetached(command));
    }

    Variants {
        id: desktopDocks
        model: BarStyle.bottomBar && !AppearanceStyle.homeComputer ? root.barScreens : []
        AtlasDock {
            required property var modelData
            screen: modelData
            // The compositor masks desktop surfaces throughout a secure lock.
            // Keeping the surface mapped avoids a Mango remap during unlock.
            visible: !Compositor.fullscreenOn(modelData)
                && (root.barVisibilityState !== "hidden-hard" || root.fullscreenBlocking)
            bluetoothEnabled: bluetoothBackendInstance.adapterEnabled
            taskbar: BarStyle.windows
            idleHidden: root.barVisibilityState === "hidden-idle"
            popoutOpen: taskbar && root.taskbarPopoutOpen
            calendarOpen: root.calendarScreen === modelData
            onDismissRequested: root.dismissPopouts()
            onCalendarRequested: {
                root.dismissPopouts("calendar");
                root.calendarScreen = calendarOpen ? null : modelData;
            }
            onLauncherRequested: {
                root.dismissPopouts("launcher");
                root.launcherScreen = modelData;
                launcherMenuShortcut._toggleMenu(LauncherState.modeApps);
            }
            onRecentRequested: inset => {
                root.dismissPopouts("notifications");
                if (taskbar && NotifServer.centreOpen && notifCentreInstance.recent && notifCentreInstance.screen === modelData)
                    notifCentreInstance.close();
                else notifCentreInstance.showRecent(modelData, inset);
            }
            onNotificationsRequested: {
                root.dismissPopouts("notifications");
                notifCentreInstance.screen = modelData;
                notifCentreInstance.open();
            }
            onOverviewRequested: { root.dismissPopouts("overview"); root.toggleOverview(modelData); }
            onAudioRequested: { root.dismissPopouts("controls"); root.controlScreen = modelData; }
            onSettingsRequested: root.openSettings()
        }
    }

    component OutputEdges: Scope {
        id: outputEdges
        property var outputScreen: null
        readonly property var questRail: questRailLoader.item
        readonly property bool railsPresent: root.edgeBarRailPresent && root._edgeBarMountArmed
        readonly property var outputBar: outputScreen ? PopoutController.barForScreen(outputScreen) : barInstance
        readonly property bool vertical: BarEntryModel.orientationFor(outputScreen) !== "horizontal"
        readonly property bool mergedTop: root.edgeBarStyle === "continuous" && !BarStyle.styled && !vertical
        readonly property bool rightRail: mergedTop || root.edgeBarDetachedContinuous || (root.edgeBarStyle === "continuous" && !!outputBar?.onLeft)
        readonly property real barReservation: outputBar?.zoneReserved
            ? outputBar.reservedZoneExtent + (outputBar.vertical ? (outputBar.onLeft ? outputBar.margins.left : outputBar.margins.right) : outputBar.margins.top) : 0
        readonly property real rightJoinExtension: root.edgeBarDetachedContinuous && outputEdges.vertical
            ? barReservation : 0
        readonly property bool rightCoversBarEdge: root.outerBarRailCovered && outputEdges.vertical
        readonly property bool outerBrackets: BarStyle.styled && root.edgeBarStyle === "brackets"

        LazyLoader {
            id: questRailLoader
            active: !!outputEdges.outputScreen && AppearanceStyle.pixel
                && root.barVisibilityState === "visible" && !Compositor.fullscreenOn(outputEdges.outputScreen)
            QuestEdgeRail {
                screen: outputEdges.outputScreen
                animationAllowed: !lockInstance.sessionLocked && !screensaverInstance.active
                appsOpen: launcherLoader.active && root.launcherScreen === outputEdges.outputScreen
                    && LauncherState.mode === LauncherState.modeApps
                dashboardOpen: dashboardLoader.active && root.dashboardScreen === outputEdges.outputScreen
                onAppsRequested: {
                    dashboardLoader.active = false;
                    if (launcherLoader.active && root.launcherScreen === outputEdges.outputScreen
                        && LauncherState.mode === LauncherState.modeApps) {
                        root._dismissLoader(launcherLoader);
                        return;
                    }
                    if (launcherLoader.active && root.launcherScreen !== outputEdges.outputScreen)
                        launcherLoader.active = false;
                    root.openLauncher(LauncherState.modeApps, outputEdges.outputScreen);
                }
                onDashboardRequested: {
                    launcherLoader.active = false;
                    if (dashboardLoader.active && root.dashboardScreen !== outputEdges.outputScreen)
                        dashboardLoader.active = false;
                    if (!dashboardLoader.active) {
                        root.dashboardScreen = outputEdges.outputScreen;
                        root.dashboardOutputName = outputEdges.outputScreen.name;
                    }
                    dashboardShortcut.toggle();
                }
            }
        }

        LazyLoader {
            active: outputEdges.railsPresent && !outputEdges.mergedTop
            EdgeBar {
                screen: outputEdges.outputScreen
                edge: "top"
                reservePaintedEdge: Compositor.externalWorkspaces && !(outputEdges.barReservation > 0 && !outputEdges.vertical)
                style: root.edgeBarStyle
                runsToCorner: root.edgeBarDetachedContinuous
                cornerRunExtension: outputEdges.rightJoinExtension
                absoluteEdge: outputEdges.outerBrackets || (root.outerBarRailCovered && !outputEdges.vertical)
                bulgeWidth: root._openTopPanel && outputEdges.outputScreen === root.panelScreen
                    ? root._openTopPanel.panelWidth : Design.edgeBarBulgeWidthTop
                animatedBulge: root.edgeBarAnimatedBulgeEffective
                surfaceOpen: (dashboardLoader.active && outputEdges.outputScreen === root.dashboardScreen)
                    || (root._openTopPanel !== null && outputEdges.outputScreen === root.panelScreen)
                onBulgeHoverTriggered: root.hoverDashboard(outputEdges.outputScreen)
            }
        }

        LazyLoader {
            active: outputEdges.railsPresent
            EdgeBar {
                screen: outputEdges.outputScreen
                edge: "bottom"
                reservePaintedEdge: Compositor.externalWorkspaces
                style: root.edgeBarStyle
                absoluteEdge: outputEdges.outerBrackets
                runsToCorner: outputEdges.rightRail
                cornerRunExtension: outputEdges.rightJoinExtension
                bulgeWidth: Design.edgeBarBulgeWidthBottom
                animatedBulge: root.edgeBarAnimatedBulgeEffective
                surfaceOpen: launcherLoader.active && outputEdges.outputScreen === root.launcherScreen
                onBulgeHoverTriggered: root.hoverLauncher(outputEdges.outputScreen)
            }
        }

        LazyLoader {
            active: root.edgeBarFourSided && root._edgeBarMountArmed
            EdgeBar {
                screen: outputEdges.outputScreen
                edge: "left"
                reservePaintedEdge: Compositor.externalWorkspaces
                style: root.edgeBarStyle
                absoluteEdge: outputEdges.outerBrackets
                animatedBulge: root.edgeBarAnimatedBulgeEffective
            }
        }

        LazyLoader {
            active: (root.edgeBarFourSided || outputEdges.rightRail) && root._edgeBarMountArmed
            EdgeBar {
                screen: outputEdges.outputScreen
                edge: "right"
                reservePaintedEdge: Compositor.externalWorkspaces && !(outputEdges.barReservation > 0 && outputEdges.vertical)
                style: root.edgeBarStyle
                animatedBulge: root.edgeBarAnimatedBulgeEffective
                fullRun: outputEdges.rightRail
                standaloneCornerRun: root.edgeBarDetachedContinuous
                absoluteEdge: outputEdges.outerBrackets || outputEdges.rightCoversBarEdge
                cornerTopReservation: !standaloneCornerRun || absoluteEdge ? 0
                    : (outputEdges.vertical || !root.outerBarRailCovered ? Design.edgeBarThickness : outputEdges.barReservation)
                cornerBottomReservation: standaloneCornerRun && !absoluteEdge ? Design.edgeBarThickness : 0
            }
        }

        LazyLoader {
            active: root.desktopLayout === "rails" && root.barVisibilityState !== "visible"
            HotZone { screen: outputEdges.outputScreen }
        }
    }

    Variants {
        id: monitorEdges
        model: root.barScreens
        OutputEdges {
            required property var modelData
            outputScreen: modelData
        }
    }

    function questRailFor(output) {
        if (!output || !AppearanceStyle.pixel)
            return null;
        return monitorEdges.instances.find(edges => edges.outputScreen === output)?.questRail ?? null;
    }

    // ── Audio panel (Phase 15 Plan 02 tracer, PANEL-02/PANEL-06) ─────────
    // Same summon-via-LazyLoader mechanism as the dashboard drawer above.
    // `AudioBackend`'s `panelOpen` gate is bound to this loader's own
    // `active`, so the backend's `PwObjectTracker` — and therefore all
    // PipeWire polling — tracks zero nodes while the panel is dismissed.
    LazyLoader {
        id: questControlsLoader
        active: false

        QuestQuickSettings {
            screen: root.panelScreen
            audioBackend: audioBackendInstance
            wifiBackend: wifiBackendInstance
            onDismissFinished: questControlsLoader.active = false
            onPanelRequested: name => {
                const output = root.panelScreen;
                if (name === "ethernet") {
                    questControlsLoader.active = false;
                    PopoutController.selectBar(PopoutController.barForScreen(output), true);
                    PopoutController.pin("ethernet");
                } else {
                    root.openPanel(name, output);
                }
            }
        }
    }

    LazyLoader {
        id: audioPanelLoader
        active: false

        AudioPanel {
            taskbarInset: root.audioTaskbarInset
            paperButton: root.paperPanelButton
            homeAnchorX: root.homePanelAnchorX
            onAdvancedRequested: page => root.openSettingsPage(page, screen)
            screen: root.panelScreen
            hostBar: PopoutController.barForScreen(root.panelScreen)
            backend: audioBackendInstance
            // Threaded, never re-derived — see PanelDialog.attached.
            attached: root.edgeBarPanelsAttach
            // Deactivates on dismissFINISHED, so the exit animation is
            // allowed to play instead of the surface being destroyed on
            // the first frame of it.
            onDismissFinished: audioPanelLoader.active = false
        }
    }

    // 15-07 Task 1, branch B taken — measured live: with the drawer open
    // and the audio panel closed, AudioBackend's PwObjectTracker (gated on
    // `panelOpen` alone) tracks zero nodes, so `defaultSink.audio` stays
    // null and the Volume tile's `masterMuted` read is frozen at its
    // `false` fallback regardless of the real sink state — `wpctl
    // set-mute @DEFAULT_AUDIO_SINK@ toggle` from a terminal did not move
    // the tile. `audioTruthNeeded` widens the gate to "some summoned
    // surface is reading live audio truth" — the drawer's Volume tile is
    // the second such surface, alongside the audio panel itself. The wifi
    // and bluetooth backends' gates are left untouched (see AudioBackend.qml
    // vs WifiBackend.qml/BluetoothBackend.qml): those two already expose
    // their enable-state as plain, ungated bindings onto their service
    // singletons, and widening THEIR gates would start the scanner/
    // discovery whenever the drawer is open, which D-15-15/D-15-18 forbid.
    // This does not edit AudioBackend.qml itself — 15-02/15-04 own that
    // file outright; it only changes which loaders feed its own gate.
    // ── Phase 18 Plan 05 — the bar's permanent always-on charge ──────────
    // This is where the shell's backend gates first widen to
    // permanently-live: the always-on bar now keeps audio, media and
    // system-resources truth live for the whole session, not merely while
    // a summoned surface is open. The widening condition is derived from
    // the one entry list (BarEntryModel.requiresAudio/requiresMedia/
    // requiresResources, re-exported through barInstance) rather than
    // hand-set per backend, so the charge is enumerable and re-narrowable
    // from a single place. 18-BAR-IDLE-BASELINE.md is the pre-widening
    // reading and 18-18's soak diffs against it, so this is a named
    // charge against QBAR-11, not an unexplained creep.
    //
    // WifiBackend and BluetoothBackend are deliberately left untouched:
    // their gates start scanning and discovery, which D-15-15/D-15-18
    // forbid running always-on (see this file's own comment block above,
    // beside audioTruthNeeded's original declaration) — the bar reads
    // only those two backends' ungated connection-state bindings.
    //
    // ── Phase 19 Plan 06 widening — the centre's own volume/mic sliders ──
    // NotifServer.centreOpen joins the OR-chain for the identical reason
    // dashboardLoader.active already does: CentreFooter's sliders read
    // AudioBackend.masterVolume/inputVolume, which are only live while
    // this gate is true (A6, this file's own PwObjectTracker precedent).
    // Without this, the centre's sliders would show frozen defaults while
    // open — the exact "separate, disagreeing volume state" QNOTIF-08
    // forbids. NotifCentre is never behind a LazyLoader (D-19-14's
    // always-on posture), so `centreOpen` — not a loader's own `active` —
    // is the only signal available here for "is the centre currently
    // showing".
    // ── Phase 20 Plan 04 widening — the OSD's own state-driven trigger ───
    // D-20-05 requires an external `wpctl` call or a bar scroll to raise
    // the IDENTICAL indicator a hardware key does — which is only
    // possible if AudioBackend's PwObjectTracker holds the default sink
    // LIVE for the whole session (A6, this file's own PwObjectTracker
    // precedent above), not merely while some other surface happens to be
    // open. `osdInstance` above is a permanent, always-mounted surface
    // (never behind a LazyLoader, matching the bar's own `requiresAudio`
    // shape), so this term is unconditionally true rather than gated on a
    // loader's `active` the way every other term in this OR-chain is.
    readonly property bool osdNeedsAudioTruth: true

    readonly property bool audioTruthNeeded: dashboardLoader.active || questControlsLoader.active || audioPanelLoader.active || monitorBars.instances.some(bar => bar.requiresAudio) || NotifServer.centreOpen || root.osdNeedsAudioTruth

    AudioBackend {
        id: audioBackendInstance
        panelOpen: root.audioTruthNeeded
    }

    // ── Wifi panel (Phase 15 Plan 03, PANEL-03/PANEL-06) ─────────────────
    // Same summon-via-LazyLoader mechanism as the audio panel above.
    // `WifiBackend`'s `panelOpen` gate is bound to this loader's own
    // `active` — 15-05's scanner inherits the same zero-idle-on-dismiss
    // gate without shell.qml needing to change again.
    LazyLoader {
        id: wifiPanelLoader
        active: false

        WifiPanel {
            screen: root.panelScreen
            paperButton: root.paperPanelButton
            homeAnchorX: root.homePanelAnchorX
            onAdvancedRequested: page => root.openSettingsPage(page, screen)
            hostBar: PopoutController.barForScreen(root.panelScreen)
            backend: wifiBackendInstance
            // Threaded, never re-derived — see PanelDialog.attached.
            attached: root.edgeBarPanelsAttach
            // Deactivates on dismissFINISHED, so the exit animation is
            // allowed to play instead of the surface being destroyed on
            // the first frame of it.
            onDismissFinished: wifiPanelLoader.active = false
        }
    }

    // ── Settings → Network page inline wiring (quick-260821-6z1 fix wave,
    //    operator request: "make wifi and bluetooth options open
    //    inline"). NetworkPage.qml is a SECOND consumer of these same
    //    backend instances (never a second WifiBackend/BluetoothBackend —
    //    the AudioPage precedent's own rule), so `panelOpen` must widen
    //    to cover "the settings window is open and showing the Network
    //    page" — without this, the backend's live truth (wifi scanning)
    //    stays off while NetworkPage.qml is the one actually rendering it,
    //    and the inline list would always read empty. Null-guarded:
    //    `settingsLoader.item` does not exist until the loader has
    //    actually incubated its content. ────────────────────────────────
    // Split as of quick task 260825-wj2 Task 4 (D-8): Bluetooth moved to
    // its own page ("Connected devices"), so it now gets its OWN slug
    // lookup and its OWN gate below — `settingsShowingNetwork` covers Wi-Fi
    // only from here down.
    //
    // Both pages' indexes are LOOKED UP by their stable `slug`, never
    // hardcoded. `settings-index-check` guards PageRegistry/PageCompRegistry/
    // RowIndex against index drift, but it cannot see a literal index living
    // over here in shell.qml — a page reorder would silently gate these
    // backends on the wrong page, leaving the inline list empty with no
    // error. Same two-stage slug resolution `openSettingsPage()` uses below
    // (:850). -1 when absent, which no currentPageIdx can equal.
    readonly property int networkPageIdx: {
        for (var i = 0; i < PageRegistry.pages.length; i++) {
            if (PageRegistry.pages[i].slug === "network")
                return i;
        }
        return -1;
    }
    readonly property int bluetoothPageIdx: {
        for (var i = 0; i < PageRegistry.pages.length; i++) {
            if (PageRegistry.pages[i].slug === "bluetooth")
                return i;
        }
        return -1;
    }

    readonly property bool settingsShowingNetwork: settingsLoader.active && settingsLoader.item !== null && settingsLoader.item.sState.currentPageIdx === root.networkPageIdx
    readonly property bool settingsShowingBluetooth: settingsLoader.active && settingsLoader.item !== null && settingsLoader.item.sState.currentPageIdx === root.bluetoothPageIdx

    WifiBackend {
        id: wifiBackendInstance
        panelOpen: wifiPanelLoader.active || root.settingsShowingNetwork
    }

    // ── Bluetooth panel (Phase 15 Plan 03, PANEL-04/PANEL-06) ────────────
    // Same summon-via-LazyLoader mechanism as the wifi panel above.
    // `BluetoothBackend`'s `panelOpen` gate is bound to this loader's own
    // `active` — 15-06's discovery inherits the same zero-idle-on-dismiss
    // gate without shell.qml needing to change again. With this the third
    // and final namespace this phase adds is complete.
    LazyLoader {
        id: bluetoothPanelLoader
        active: false

        BluetoothPanel {
            screen: root.panelScreen
            paperButton: root.paperPanelButton
            homeAnchorX: root.homePanelAnchorX
            onAdvancedRequested: page => root.openSettingsPage(page, screen)
            hostBar: PopoutController.barForScreen(root.panelScreen)
            backend: bluetoothBackendInstance
            // Threaded, never re-derived — see PanelDialog.attached.
            attached: root.edgeBarPanelsAttach
            // Deactivates on dismissFINISHED, so the exit animation is
            // allowed to play instead of the surface being destroyed on
            // the first frame of it.
            onDismissFinished: bluetoothPanelLoader.active = false
        }
    }

    BluetoothBackend {
        id: bluetoothBackendInstance
        // Same widening as WifiBackend above, same reason — discovery
        // itself stays opt-in (BluetoothBackend.qml's own `startDiscovery()`
        // is still the only call site), but the device model and adapter
        // state need to be live while this page is showing it. Gated on
        // `settingsShowingBluetooth`, NOT `settingsShowingNetwork` — quick
        // task 260825-wj2 Task 4 (D-8) split Bluetooth onto its own page.
        panelOpen: bluetoothPanelLoader.active || root.settingsShowingBluetooth
    }

    // ── Workspace overview (Phase 16 Plan 02, the phase's tracer,
    //    OVER-01/OVER-02) ────────────────────────────────────────────────
    // Same summon-via-LazyLoader mechanism as the panels above — a
    // full-screen surface this time, so there is no backend to gate: the
    // ScreencopyView instances inside Overview.qml's tile are destroyed
    // with the wl_surface itself on every dismissal path (D-14/D-32/D-36
    // zero-idle doctrine), the same guarantee the panels get from backend
    // gating by a different mechanism.
    property var overviewScreen: null
    LazyLoader {
        id: overviewLoader
        active: false

        component: AppearanceStyle.homeComputer || AppearanceStyle.paper ? homeOverview : Compositor.externalWorkspaces ? sessionOverview : hyprOverview
    }
    Component {
        id: homeOverview
        HomeOverview {
            screen: root.overviewScreen
            paperButton: root.paperOverviewButton
            homeAnchorX: root.homeOverviewAnchorX
            onDismissRequested: overviewLoader.active = false
        }
    }
    Component {
        id: sessionOverview
        SessionOverview { screen: root.overviewScreen; onDismissRequested: overviewLoader.active = false }
    }
    Component {
        id: hyprOverview
        Overview { screen: root.overviewScreen; onDismissRequested: overviewLoader.active = false }
    }

    // D-16-19: the overview is deliberately exempt from the
    // `fullscreenBlocking` guard every other summonable surface here
    // respects. The drawer and panels are informational/control surfaces
    // where popping over a game is an interruption; the overview is a
    // navigation surface, and navigation is what is needed most while
    // trapped in a fullscreen app — `Super+2` already works while
    // fullscreen, so refusing `Super+Tab` while allowing it would block the
    // escape hatch while leaving the fire exit open.
    //
    // The close half goes through `_dismissLoader()` (:480) rather than
    // writing `active = false`, so a Super+Tab press while the overview is
    // open plays Overview's exit cascade instead of destroying the surface
    // on frame one (quick task 260825-v3u). The open half still writes
    // `active` directly — there is nothing to animate on the way in until
    // the surface exists. Same known edge `_dismissLoader`'s own header
    // already documents for the launcher and drawer: pressing the bind
    // again DURING the exit is a no-op rather than an instant reopen,
    // because `_beginDismiss()` guards re-entry.
    function toggleOverview(output, button, anchorX) {
        if (overviewLoader.active && (!button || root.paperOverviewButton === button))
            root._dismissLoader(overviewLoader);
        else {
            root.dismissPopouts("overview");
            root.overviewScreen = root.focusedMenuScreen(output);
            root.homeOverviewAnchorX = anchorX ?? (root.overviewScreen?.width ?? 0) / 2;
            root.paperOverviewButton = button ?? null;
            overviewLoader.active = true;
            if (!output) confirmKeyboardOutput(overviewLoader, screen => root.overviewScreen = screen);
        }
    }

    // Warm existing posters once the shell is up. Keep the picker itself lazy.
    Timer {
        interval: 1800
        running: true
        onTriggered: WallpaperLibrary.refresh()
    }

    // ── Launcher (quick task 260822-sht — the native QML launcher that
    //    replaced the retired external launcher + backend daemon) ────────
    // Same summon-via-LazyLoader mechanism as the panels/overview above.
    // Stages 1-2 (Tasks 1-9) built this surface alongside the still-live
    // retired launcher, by design (the plan's own ordering constraint —
    // retiring the old surface's binds and process is Task 10, and the
    // rest of the retired tree is deleted in Task 12); that overlap is
    // now fully resolved.
    LazyLoader {
        id: launcherLoader
        active: false

        // Round 12 — see dashboardLoader's twin comment.
        onActiveChanged: if (launcherLoader.active) {
            root.dismissPopouts("launcher");
            // Keep the chosen output until this surface closes.
            root.launcherScreen = root.launcherScreen;
            root.launcherOutputName = root.launcherScreen?.name ?? "";
        } else {
            root.launcherHoverSummoned = false;
            root.paperLauncherButton = null;
            root.homeLauncherAnchorX = 0;
            root.launcherScreen = Qt.binding(() => root.focusedMenuScreen());
        }

        Launcher {
            startCenter: desktopDocks.instances.find(dock => dock.screen === root.launcherScreen)?.startCenter ?? width / 2
            screen: root.launcherScreen
            paperButton: root.paperLauncherButton
            homeAnchorX: root.homeLauncherAnchorX
            hostBar: root.launcherScreen ? PopoutController.barForScreen(root.launcherScreen) : barInstance
            questRail: root.questRailFor(screen)
            // Threaded from the single shell-root resolution point (Task
            // 4/6, D-5; split into two predicates by quick task 260824-ns3
            // Task 1, Q2) — Launcher.qml has no `root` id of its own to
            // read (a separate document's ids are not visible there).
            edgeBarRailPresent: root.edgeBarRailPresent
            edgeBarPanelsAttach: root.edgeBarPanelsAttach
            hoverSummoned: root.launcherHoverSummoned
            onSettingsRowRequested: row => {
                launcherLoader.active = false;
                if (settingsLoader.active && settingsLoader.item) {
                    settingsLoader.item.sState.selectSearchResult(row);
                } else {
                    root.settingsInitialPageIdx = row.pageIdx;
                    root.pendingSettingsRow = row;
                    settingsLoader.active = true;
                }
            }
            onDismissRequested: root.finishLauncher()
        }
    }

    // dashboardShortcut's own toggle-with-fullscreenBlocking-guard shape,
    // reused verbatim: an already-open launcher always closes, a closed
    // one only opens when not fullscreen-blocked.
    GlobalShortcut {
        id: launcherShortcut
        appid: "quickshell"
        name: "launcher"
        onPressed: {
            if (launcherLoader.active) {
                root._dismissLoader(launcherLoader);
            } else if (!root.fullscreenBlocking) {
                launcherLoader.active = true;
            }
        }
    }

    // ── Launcher IPC (quick task 260822-sht, Task 2) ──────────────────────
    // `panelIpc`'s own shape (functions only, below), reused for the
    // launcher: this handler must live in shell.qml's own permanently-
    // mounted scope rather than inside Launcher.qml itself, because
    // Launcher.qml is destroyed whenever `launcherLoader.active` is false
    // (D-14's zero-idle doctrine) — an IpcHandler declared inside it would
    // cease to exist the moment the surface is closed, and could never
    // SUMMON a closed launcher, only control an already-open one.
    //
    // `open(mode)` sets `LauncherState.pendingMode` BEFORE activating the
    // loader, so `LauncherState.reset()` (called from Launcher.qml's own
    // `Component.onCompleted` on every fresh summon) picks it up and opens
    // directly in that mode rather than always landing on apps mode — the
    // seam Tasks 7-9's menu leaves and Task 8's Super+C repoint use to
    // request a specific starting mode. Reuses `launcherShortcut`'s own
    // fullscreenBlocking guard rather than writing `launcherLoader.active`
    // a second, divergent way.
    function openLauncher(mode, output) {
        if (!launcherLoader.active) {
            if (root.fullscreenBlocking && mode !== "capture" && !mode.startsWith("capture-result-") && mode !== "recordaudio")
                return "";
            if (output) root.launcherScreen = output;
            LauncherState.pendingMode = mode || "";
            launcherLoader.active = true;
            if (!output) root.confirmKeyboardOutput(launcherLoader, confirmed => {
                root.launcherScreen = confirmed;
                root.launcherOutputName = confirmed.name;
            });
        } else if (mode && launcherLoader.item && !launcherLoader.item._dismissing) {
            LauncherState.pendingMode = mode;
            LauncherState.reset();
        }
        return "launcher";
    }

    IpcHandler {
        id: launcherIpc
        target: "launcher"

        function status(): string {
            return launcherLoader.active ? launcherLoader.item?.renderedMode ?? "" : "";
        }

        function open(mode: string): string {
            return root.openLauncher(mode);
        }

        // An already-open launcher closes unconditionally, matching
        // `launcherShortcut`'s own close branch (closing is deliberately
        // ungated, D-11). Otherwise defers to `open()` above.
        function toggle(): string {
            if (launcherLoader.active) {
                root._dismissLoader(launcherLoader);
                return "";
            }
            return launcherIpc.open("");
        }

        function toggleMenu(): string {
            if (lockInstance.lock.locked)
                return "";
            if (launcherLoader.active) {
                root._dismissLoader(launcherLoader);
                return "";
            }
            return launcherIpc.open(root.homeMenuMode);
        }

        function toggleHome(): void {
            if (!lockInstance.lock.locked)
                launcherMenuShortcut._toggleMenu();
        }
    }

    // ── Launcher menu-mode shortcut (quick task 260822-sht, Task 3) ───────
    // Super-tap (`keybinds.lua`'s `SUPER_L` release bind) needs to open the
    // launcher directly into menu mode (D-2's 9 verb-based roots) rather
    // than the default apps mode `launcherShortcut` above opens into. A
    // bare `GlobalShortcut`'s `onPressed` carries no argument, so this
    // cannot reuse `launcherShortcut`'s own name/handler — it is a
    // DISTINCT shortcut name that sets `LauncherState.pendingMode` BEFORE
    // activating the loader, mirroring `launcherShortcut`'s own toggle-
    // with-fullscreenBlocking-guard shape otherwise. Phase 7's
    // launcher/menu split is preserved: Super+Space stays apps-only, this
    // bind stays menu-only, and this rebuild does not collapse them into
    // one entry point.
    GlobalShortcut {
        id: launcherMenuShortcut
        appid: "quickshell"
        name: "launcher-menu"

        // ── Both edges, deliberately (fix: "Super-tap does nothing") ──────
        // This is the ONLY bind in keybinds.lua that uses `release = true`
        // (line 82) — the Super-TAP edge, which D-02 needs so a tap can be
        // told apart from Super held for any other combo. The handler
        // originally implemented `onPressed` alone, so the shortcut fired on
        // an edge nothing was listening for and the tap silently did nothing.
        //
        // The predecessor bind worked because it was a plain `exec_cmd(...)`
        // process spawn of the retired external launcher — no protocol
        // edges involved at all.
        // Routing the same bind through `global` put it on the
        // hyprland-global-shortcuts protocol, where press and release are
        // DISTINCT signals: `bar-reveal` (line ~1429) is bound to this SAME
        // physical chord on the press edge and has always handled both, which
        // is the proof both edges reach a client.
        //
        // Which edge a release-bound `global` dispatch delivers was NOT
        // verifiable from here — reproducing it needs a real Super keypress,
        // and this host has no input-injection tool (wtype misroutes to the
        // focused toplevel). So rather than guess an edge and ship a
        // coin-flip, both are wired to one handler and `_lastToggleMs` makes
        // a double delivery idempotent: if the protocol turns out to send
        // both edges for this bind, the second lands inside the window and is
        // dropped instead of immediately re-closing what the first opened.
        readonly property int _tapDebounceMs: 250
        property real _lastToggleMs: 0

        function _toggleMenu(mode) {
            const now = Date.now();
            if (now - launcherMenuShortcut._lastToggleMs < launcherMenuShortcut._tapDebounceMs)
                return;
            launcherMenuShortcut._lastToggleMs = now;

            if (launcherLoader.active) {
                root._dismissLoader(launcherLoader);
            } else if (!root.fullscreenBlocking) {
                LauncherState.pendingMode = mode ?? root.homeMenuMode;
                launcherLoader.active = true;
            }
        }

        onPressed: launcherMenuShortcut._toggleMenu()
        onReleased: launcherMenuShortcut._toggleMenu()
    }

    // ── Power menu (Phase 20 Plan 06, the power half's tracer, QPOWER-01)
    // ────────────────────────────────────────────────────────────────────
    // Same summon-via-LazyLoader mechanism as the panels/overview above —
    // the dialog exists only while summoned. Exempt from `fullscreenBlocking`
    // for the same reason the overview is (D-16-19, above): a
    // session-ending action must remain reachable from inside a fullscreen
    // app, arguably more than navigation is — refusing it would trap the
    // user rather than merely inconvenience them.
    LazyLoader {
        id: powerMenuLoader
        active: false
        property string initialAction: ""
        property var requestedScreen: null

        PowerMenu {
            screen: root.desktopScreens.includes(powerMenuLoader.requestedScreen)
                ? powerMenuLoader.requestedScreen : root.mainScreen
            initialAction: powerMenuLoader.initialAction
            onDismissRequested: powerMenuLoader.active = false
        }
    }

    // D-20-32 (Phase 20 Plan 07) — opening the menu dismisses live
    // notification popups. All three of this surface's entry points
    // (Super+Shift+Q's GlobalShortcut, the QML menu's dispatch, and the
    // bar's `powerCell`) already converge on THIS one function (see the
    // comments beside each), so gating the dismissal here — on the
    // OPENING transition only, never on close — is the single place both
    // cross-surface effects for this plan fire from, rather than one call
    // per entry point. Nothing is lost: NotifServer.qml's own
    // `dismissAllPopups()` only clears the ON-SCREEN stack; every
    // notification is already recorded into `history` unconditionally on
    // arrival (D-19-07), before this function is ever reachable.
    function togglePowerMenu(initialAction, screen) {
        if (powerMenuLoader.active) {
            if (powerMenuLoader.item) powerMenuLoader.item.requestDismiss();
            else powerMenuLoader.active = false;
            return;
        }
        root.dismissPopouts("power");
        InterfaceSounds.play("launch");
        powerMenuLoader.initialAction = initialAction || "";
        powerMenuLoader.requestedScreen = screen ?? null;
        powerMenuLoader.active = true;
        NotifServer.dismissAllPopups();
    }

    IpcHandler {
        target: "power"
        function toggle(): void { root.togglePowerMenu(); }
        function showLogout(): void {
            if (powerMenuLoader.item)
                powerMenuLoader.item.focusAction("Log Out");
            else
                root.togglePowerMenu("Log Out");
        }
    }

    IpcHandler {
        target: "dashboard"
        function toggle(): void { root.toggleKeyboardDashboard(false); }
        function toggleMedia(): void { root.toggleKeyboardDashboard(true); }
    }

    function toggleKeyboardDashboard(media) {
        const opening = !dashboardLoader.active;
        if (media) mediaShortcut.toggle();
        else dashboardShortcut.toggle();
        if (opening && dashboardLoader.active) confirmKeyboardOutput(dashboardLoader, output => {
            dashboardScreen = output;
            dashboardOutputName = output.name;
        });
    }

    // D-16-23 check 6's capture-check verb — the same `IpcHandler` pattern
    // as `panelIpc` below (one handler, one target, functions only), so a
    // blank grid is machine-detectable rather than dependent on someone
    // noticing.
    IpcHandler {
        id: overviewIpc
        target: "overview"

        function destinations(): string {
            return overviewLoader.item?.renderedDestinations?.() ?? "";
        }

        // Mirrors panelIpc.open()'s before/after read shape: a plain
        // property read before and after the guarded toggle, never a
        // direct write to overviewLoader.active from in here.
        function toggle(): string {
            var wasActive = overviewLoader.active;
            root.toggleOverview();
            // Dismissal can finish immediately or after the exit cascade.
            if (wasActive)
                return !overviewLoader.active || overviewLoader.item?._dismissing ? "overview" : "";
            return overviewLoader.active ? "overview" : "";
        }

        function status(): string {
            if (!overviewLoader.active || !overviewLoader.item)
                return "active=false tiles=0 windows=0 withContent=0";
            var ov = overviewLoader.item;
            return "active=true tiles=" + ov.tileCount + " windows=" + ov.thumbnailCount
                + " withContent=" + ov.thumbnailsWithContent + (ov.softwareRendering ? " previewMode=icons" : "");
        }
    }

    // ── Settings window (quick task 260820-sqd, Task 1, D-02/PD-01) ──────
    // A real XDG toplevel (`FloatingWindow`), not a layer surface — the
    // same summon-via-LazyLoader mechanism as every other surface here,
    // but with no `WlrLayershell` namespace to register in
    // quickshell-doctor's QSD_BAR_SURFACE_ROWS (that registry keys on a
    // layer surface's namespace, which a toplevel does not have).
    // `settingsInitialPageIdx` mirrors `dashboardTabIndex`'s own shape
    // above: the ONLY way to seed which page the window opens on, read
    // once at construction via `initialPageIdx` (Settings.qml), never
    // pushed imperatively into an item that may not exist yet the instant
    // the loader activates.
    property var pendingSettingsRow: null
    property int settingsInitialPageIdx: PageRegistry.indexOfSlug("appearance")

    // ── The package workbench (quick task 260828-75k, D4) ─────────────
    //    Its own toplevel behind a LazyLoader, the FilePicker pattern: the
    //    window is constructed on first open, so declaring it here costs
    //    nothing until something calls open(). The BACKEND deliberately
    //    lives outside this loader (it is a singleton), so closing the
    //    window does not discard the 1420-record model or abandon a
    //    removal preview that is still resolving.
    Workbench {
        id: packagesWorkbench
    }

    // Every other surface (the bar popout, the launcher's `pkg` route, the
    // Settings page) asks for the workbench by raising a signal on the
    // backend singleton they all already hold — nothing else in the tree
    // can reach this instance, and threading a handle through three
    // subtrees to avoid one Connections block would be worse.
    Connections {
        target: PackagesBackend

        function onOpenWorkbenchRequested(focusName, filterName) {
            if (filterName && filterName.length > 0)
                packagesWorkbench.openFilter(filterName);
            else if (focusName && focusName.length > 0)
                packagesWorkbench.openOn(focusName);
            else
                packagesWorkbench.open();
        }
    }

    IpcHandler {
        target: "packages-window"

        function open(): void {
            packagesWorkbench.open();
        }

        function openOn(name: string): void {
            packagesWorkbench.openOn(name);
        }

        // Opens straight onto one source — the same entry point the
        // launcher's System > Updates leaf takes, exposed so a keybind can
        // use it and so the route is testable without a mouse.
        function openFilter(filterName: string): void {
            packagesWorkbench.openFilter(filterName);
        }

        function close(): void {
            packagesWorkbench.close();
        }
    }

    // ── The Atelier (quick task 260828-ah9, D-01/D-02) ─────────────────
    //    Its own toplevel behind a LazyLoader, the Workbench pattern:
    //    constructed on first open, costs nothing until then. The BACKEND
    //    deliberately lives outside this loader (it is a singleton), so
    //    closing the window does not discard the icon-theme/font model.
    Atelier {
        id: appearanceAtelier
    }

    // Every other surface (the launcher's `icon`/`font` routes, the menu
    // tree's Style leaves, a keybind) asks for the Atelier by raising a
    // signal on the backend singleton they all already hold — nothing
    // else in the tree can reach this instance, and threading a handle
    // through three subtrees to avoid one Connections block would be
    // worse (Workbench's own recorded rationale, mirrored here).
    Connections {
        target: AppearanceBackend

        function onOpenAtelierRequested(tab) {
            if (tab && tab.length > 0)
                appearanceAtelier.openTab(tab);
            else
                appearanceAtelier.open();
        }
    }

    IpcHandler {
        target: "appearance-window"

        function open(tab: string): void {
            if (tab && tab.length > 0)
                appearanceAtelier.openTab(tab);
            else
                appearanceAtelier.open();
        }

        function close(): void {
            appearanceAtelier.close();
        }
    }

    LazyLoader {
        id: settingsLoader
        active: false
        onActiveChanged: {
            if (active) {
                root.dismissPopouts("settings");
                root.settingsOutputName = root.focusedMenuScreen(root.paperSettingsButton?.paperBar.screen)?.name ?? "";
            } else
                root.paperSettingsButton = null;
        }

        Settings {
            paperButton: root.paperSettingsButton
            screen: root.paperSettingsButton?.paperBar.screen ?? root.mainScreen
            onCurrentScreenChanged: Qt.callLater(() => {
                const outputs = Quickshell.screens;
                if (currentScreen && outputs.includes(currentScreen) && outputs.some(s => s.name === root.settingsOutputName))
                    root.settingsOutputName = currentScreen.name;
            })
            initialPageIdx: root.settingsInitialPageIdx
            Component.onCompleted: if (root.pendingSettingsRow) {
                const row = root.pendingSettingsRow;
                root.pendingSettingsRow = null;
                Qt.callLater(() => sState.selectSearchResult(row));
            }
            // Task 13 (D-01 bundle 4) — threads the shell's SINGLE
            // AudioBackend instance into the settings window the same way
            // every other consumer below (dashboardLoader, audioPanelLoader,
            // NotifCentre, Osd) already receives it — never a second
            // instance. `audioTruthNeeded`'s own OR-chain already includes
            // `root.osdNeedsAudioTruth`, an unconditional `true` (the OSD's
            // own always-on requirement), so AudioBackend's live PipeWire
            // tracking is ALREADY permanently on — no gate widening needed
            // here, only the relay.
            audioBackend: audioBackendInstance
            // quick-260821-6z1 fix wave (operator: "make wifi and
            // bluetooth options open inline") — same relay shape as
            // audioBackend above, but THESE two backends' `panelOpen`
            // gate DOES widen (see `root.settingsShowingNetwork` beside
            // wifiBackendInstance/bluetoothBackendInstance above) since
            // neither is unconditionally live the way audio is.
            wifiBackend: wifiBackendInstance
            bluetoothBackend: bluetoothBackendInstance
            // Operator live-pass item "opens on last tab" (root-caused
            // live, not assumed): `settingsInitialPageIdx` is a
            // shell-root property that ONLY the `openPage()` deep-link
            // path writes — nothing ever reset it back afterward, so it
            // leaked into every SUBSEQUENT open (even a bare Super+comma
            // press), not just the deep-linked one. Confirmed with a
            // temporary diagnostic: after one `openPage "shell"` call,
            // `initialPageIdx` read back as 3 on every later open. Reset
            // it to 0 on every close, so only an open that IMMEDIATELY
            // follows a fresh `openPage()` call ever starts anywhere but
            // Appearance.
            onCloseRequested: {
                settingsLoader.active = false;
                root.settingsInitialPageIdx = PageRegistry.indexOfSlug("appearance");
            }
            // Task 2 (ConnectivityPage) — routes through the SAME guarded
            // summon function every other panel entry point uses
            // (audioPanelShortcut, the drawer's own chevrons); never a
            // direct loader-active write from here.
            onPanelRequested: name => root.openPanel(name, settingsLoader.item?.currentScreen)
        }
    }

    // The single guarded summon function every entry point below defers
    // to — GlobalShortcut, the `settings` IpcHandler, and the QML menu's
    // Settings leaf (`qs ipc call settings open`, MenuTree.qml). An
    // A repeated summon closes the open window,
    // whatever is fullscreen behind it (D-02/D-06's "pressing it again
    // closes it"), mirroring `dashboardShortcut`'s own onPressed shape
    // above verbatim.
    function openSettings(button) {
        if (settingsLoader.item?.restoreMinimized()) return;
        if (settingsLoader.active && button && button !== root.paperSettingsButton) {
            root.paperSettingsButton = button;
            root.settingsOutputName = button.paperBar.screen.name;
        } else if (settingsLoader.active) {
            root._dismissLoader(settingsLoader);
        } else if (!root.fullscreenBlocking) {
            root.paperSettingsButton = button ?? null;
            settingsLoader.active = true;
        }
    }

    // Deep-link to a settings page by name (F-05's foundation, extended by
    // quick-260821-6z1 Task 2's ten-page split, PD-03) — resolves the
    // name via a TWO-STAGE rule (both documented on PageRegistry.qml's own
    // header): exact `slug` match FIRST (the new, precise per-page keys),
    // then `category` first-match-wins by index SECOND (the four legacy
    // keys this function accepted before the split — `appearance`,
    // `connectivity`, `display`, `shell` — which must keep resolving to
    // whichever page is first in `pages[]` carrying that category). Seeds
    // `settingsInitialPageIdx` for a first-open, and pushes directly into
    // the live SettingsState when the window is already open (safe: the
    // item is guaranteed to exist once `active` was already true on a
    // prior frame, unlike the just-activated case above).
    function openSettingsPage(name, output) {
        var idx = -1;
        for (var i = 0; i < PageRegistry.pages.length; i++) {
            if (PageRegistry.pages[i].slug === name) {
                idx = i;
                break;
            }
        }
        if (idx === -1) {
            for (var j = 0; j < PageRegistry.pages.length; j++) {
                if (PageRegistry.pages[j].category === name) {
                    idx = j;
                    break;
                }
            }
        }
        if (idx === -1)
            return false;
        root.settingsInitialPageIdx = idx;
        if (!settingsLoader.active) {
            if (root.fullscreenBlocking)
                return false;
            settingsLoader.active = true;
        } else if (settingsLoader.item) {
            root.dismissPopouts("settings");
            settingsLoader.item.restoreMinimized();
            settingsLoader.item.sState.currentPageIdx = idx;
        }
        if (output) root.settingsOutputName = output.name;
        return true;
    }

    GlobalShortcut {
        id: settingsShortcut
        appid: "quickshell"
        name: "settings"
        onPressed: root.openSettings()
    }

    // ── Settings IPC surface — `open()`/`toggle()`/`openPage(name)`,
    //    mirroring `panelIpc`'s own shape: every verb defers to the
    //    guarded summon functions above, never writes `settingsLoader.active`
    //    directly. ────────────────────────────────────────────────────────
    IpcHandler {
        id: settingsIpc
        target: "settings"

        function open(): string {
            var wasActive = settingsLoader.active;
            root.openSettings();
            return (settingsLoader.active !== wasActive) ? "settings" : "";
        }

        function toggle(): string {
            return settingsIpc.open();
        }

        function openPage(name: string): string {
            return root.openSettingsPage(name) ? name : "";
        }
    }

    // ── Panel family — the single guarded summon path (PANEL-06, binding
    //    correction over 15-PATTERNS.md's own wrong inline snippet: the
    //    DASH-08 guard lives inside `openPanel(name)` and nowhere else, so
    //    every summon path — this plan's Super+A, 15-07's tile chevron,
    //    15-08's retired-bar IPC call — shares the one guard.) ───────────
    // ── Closes through the panel's own ANIMATED dismiss (quick task
    //    260825-pyf) ─────────────────────────────────────────────────────
    // These three lines used to set `active = false` directly, which
    // destroys the surface on the first frame of its exit. MEASURED that
    // way: a dismiss via `qs ipc call panel toggle wifi` had the surface
    // gone ~112ms later against a spatial-in token of 500ms — i.e. the exit
    // never played at all on this path.
    //
    // It mattered because this is the MAIN path, not a corner: `openPanel`
    // calls it both to toggle a panel shut and to clear the others before
    // opening one, so Super+A, the tile chevrons and the IPC verb all came
    // through here. Only Esc and focus-loss reached `requestDismiss()`, so
    // the animation would have looked broken exactly where it is used most
    // and correct where it is used least — the kind of split that reads as
    // "sometimes it animates" rather than as a bug with a location.
    //
    // Each panel now runs its own exit and deactivates its loader on
    // `dismissFinished`. Null-guarded: an active LazyLoader whose item has
    // not incubated yet has nothing to ask, so it is torn down directly.
    // `animated` defaults TRUE — a plain close plays the exit. It is passed
    // FALSE only when another panel is about to take this one's place.
    //
    // WHY THE SPLIT, and it is not caution: with an animated close the
    // outgoing surface lives for the exit's whole duration, so a
    // panel-to-panel switch briefly has TWO of them up. That is not just
    // untidy — all three are the same 850px frame in the same centred
    // position, so the overlap reads as a glitch rather than as a
    // crossfade, and it breaks D-15-25's at-most-one-panel invariant that
    // quickshell-doctor's `panel-namespace-conformance` check enforces
    // (which is how this was caught: `cross[count=2]`, not by looking).
    // Replacing is therefore instant; only a genuine dismiss animates.
    function closeAllPanels(animated) {
        var wantAnim = (animated === undefined) ? true : !!animated;
        var loaders = [audioPanelLoader, wifiPanelLoader, bluetoothPanelLoader, questControlsLoader];
        for (var i = 0; i < loaders.length; i++) {
            if (!loaders[i].active)
                continue;
            // Null-guarded: an active LazyLoader whose item has not
            // incubated yet has nothing to ask, so it is torn down directly.
            if (wantAnim && loaders[i].item)
                loaders[i].item.requestDismiss();
            else
                loaders[i].active = false;
        }
    }

    // Name-to-loader resolution, shared by openPanel() below and the
    // shell-root IPC surface's toggle() verb (Phase 15 Plan 03, Task 1) —
    // one mapping, two callers, rather than a second switch duplicated
    // inside the handler. An unrecognised name resolves to null.
    function panelLoaderFor(name) {
        if (name === "quest-controls")
            return AppearanceStyle.pixel ? questControlsLoader : null;
        if (name === "audio")
            return audioPanelLoader;
        if (name === "wifi")
            return wifiPanelLoader;
        if (name === "bluetooth")
            return bluetoothPanelLoader;
        return null;
    }

    property var panelScreen: mainScreen
    property real audioTaskbarInset: 10
    function openPanel(name, output, inset, button, anchorX) {
        var targetLoader = root.panelLoaderFor(name);
        // An unrecognised name resolves to null and does nothing at all.
        if (!targetLoader)
            return;

        // An already-open panel always closes, whatever is fullscreen
        // behind it — the refusal guard must never trap a summoned panel,
        // mirroring dashboardShortcut's own existing rule.
        if (targetLoader.active && (!output || panelScreen === output)) {
            root.closeAllPanels();
            return;
        }
        // Otherwise, refuse entirely over a fullscreen client —
        // no notification, no sound, no visible acknowledgement (DASH-08's
        // whole point).
        const targetScreen = root.focusedMenuScreen(output);
        if (Compositor.fullscreenOn(targetScreen))
            return;

        // Instant: another panel is replacing this one — see closeAllPanels.
        root.dismissPopouts("panel");
        root.closeAllPanels(false);
        root.homePanelAnchorX = anchorX ?? targetScreen?.width ?? 0;
        audioTaskbarInset = inset ?? 10;
        paperPanelButton = button ?? null;
        panelScreen = targetScreen;
        panelOutputName = targetScreen?.name ?? "";
        targetLoader.active = true;
        if (!output) confirmKeyboardOutput(targetLoader, confirmed => {
            panelScreen = confirmed;
            panelOutputName = confirmed.name;
        });
    }

    // Suppress keyboard-opened panels over true fullscreen on the target output.
    readonly property bool fullscreenBlocking: Compositor.isMango || Compositor.isUmbriel
        ? Compositor.fullscreenOn(root.dashboardScreen || root.mainScreen)
        : Compositor.isNiri ? Compositor.niriFullscreen : Compositor.hyprFullscreen(Hyprland.activeToplevel)

    // Hyprland.activeToplevel.lastIpcObject can lag the instant a
    // fullscreen toggle fires; force a refresh on the compositor's own
    // "fullscreen" socket2 event (event name confirmed live this session
    // via a raw socket read — not assumed) so the guard reads current
    // state at the moment Super+D is pressed.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") root.applyWindowMaterial();
            if (event.name === "fullscreen") {
                Hyprland.refreshToplevels();
            }
        }
    }

    // ══════════════════════════════════════════════════════════════════
    // The bar owner publishes one state for all layouts. Quickshell watches
    // it and reports fullscreen and unlock activity back to the owner.
    // ══════════════════════════════════════════════════════════════════

    property string barVisibilityState: "visible"

    FileView {
        id: barStateFile
        path: root.homeDir + "/.cache/bar-visibility.d/.state"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.setBarVisibility(text().trim())
    }

    Process {
        id: unlockBarWake
        command: [root.homeDir + "/.config/hypr/scripts/bar-visibility.sh", "idle", "show"]
        onExited: barStateFile.reload()
    }
    Connections {
        target: lockInstance
        function onUnlockingChanged() {
            if (!lockInstance.unlocking) return;
            if (root.barVisibilityState === "hidden-idle") root.setBarVisibility("visible");
            unlockBarWake.running = true;
        }
    }

    // Hyprland's watchdog checks the compositor's actual layers against this
    // layout, including enough geometry to catch a panel misplaced on wake.
    function barSurfacePlan() {
        return barScreens.map(screen => {
            const panels = [];
            if (desktopLayout === "rails")
                panels.push(["quickshell-bar", BarStyle.shape === "mosaic" && BarEntryModel.orientationFor(screen) === "horizontal" ? "bottom"
                    : BarEntryModel.orientationFor(screen) === "vertical-left" ? "left"
                    : BarEntryModel.orientationFor(screen) === "vertical-right" ? "right" : "top"]);
            const fullscreen = Compositor.fullscreenOn(screen);
            if (AppearanceStyle.pixel && barVisibilityState === "visible" && !fullscreen)
                panels.push(["atlas-quest-edge-rail", "bottom"]);
            if (!fullscreen && barVisibilityState !== "hidden-hard") {
                if (AppearanceStyle.paper) panels.push(["atlas-paper-bar", "top"]);
                if (AppearanceStyle.homeComputer) panels.push(["atlas-home-taskbar", "bottom"]);
                if (BarStyle.mac) panels.push(["atlas-menubar", "top"]);
            }
            if (BarStyle.bottomBar && !AppearanceStyle.homeComputer && !fullscreen
                && (barVisibilityState !== "hidden-hard" || fullscreenBlocking))
                panels.push(["atlas-app-dock", "bottom"]);
            // Hyprland adds the anchored margin once for a positive exclusive zone.
            const edges = ["left", "top", "right", "bottom"];
            const reservations = [0, 0, 0, 0];
            for (const [name, edge] of panels) {
                const group = { "quickshell-bar": monitorBars, "atlas-paper-bar": paperBars,
                    "atlas-home-taskbar": homeTaskbars, "atlas-menubar": macMenuBars,
                    "atlas-app-dock": desktopDocks }[name];
                const surface = group ? group.instances.find(item => item.screen === screen) : questRailFor(screen);
                if (!surface) return { output: screen.name, x: screen.x, y: screen.y,
                    width: screen.width, height: screen.height, panels, reservations: null };
                const axis = edges.indexOf(edge);
                if (name === "quickshell-bar" && surface.spine)
                    reservations.fill(surface.frameInset);
                const depth = name === "quickshell-bar" ? surface.reservedZoneExtent
                    : name === "atlas-quest-edge-rail" ? surface.metrics.reserved
                    : name === "atlas-app-dock" ? surface.exclusiveZone : surface.implicitHeight;
                reservations[axis] = depth > 0 ? depth + surface.margins[edge] : 0;
            }
            return { output: screen.name, x: screen.x, y: screen.y, reservations,
                width: screen.width, height: screen.height, panels };
        });
    }

    function setBarVisibility(next) {
        if (root.barVisibilityState === next) return;
        if (next !== "visible" && next !== "hidden-idle" && next !== "hidden-hard") {
            console.warn("setBarVisibility: refusing unknown state '" + next + "'");
            return;
        }
        root.barVisibilityState = next;
        console.log("bar: visibility=" + next + " zone=" + (next === "hidden-hard" ? "released" : "reserved"));
    }

    // Keep the direct controls used by diagnostics and existing callers.
    IpcHandler {
        id: barIpc
        target: "bar"

        function show(): string {
            root.setBarVisibility("visible");
            return root.barVisibilityState;
        }
        function hideIdle(): string {
            root.setBarVisibility("hidden-idle");
            return root.barVisibilityState;
        }
        function hideHard(): string {
            root.setBarVisibility("hidden-hard");
            return root.barVisibilityState;
        }
        function status(): string {
            return root.barVisibilityState;
        }
        function surfacePlan(): string {
            return JSON.stringify(root.barSurfacePlan());
        }
        function remount(output: string): bool {
            if (!root.barScreens.some(screen => screen.name === output)) return false;
            if (PopoutController.activeBar?.screen?.name === output) PopoutController.closeNow();
            root.remountingBars = [...root.remountingBars, output];
            Qt.callLater(() => {
                root.remountingBars = root.remountingBars.filter(name => name !== output);
            });
            return true;
        }
    }

    // ── popout IPC (quick task 260825-pyf) ──────────────────────────────
    // The bar's eight glance surfaces were the ONLY summonable surfaces in
    // this shell with no IPC target — launcher, panel, overview, settings
    // and bar all have one. They could be opened by pointer alone, and
    // there is no input-injection tool on this host (`hl.dsp.movecursor` is
    // nil on this build, and `wtype` types into the focused window), so a
    // popout could not be put on screen to be measured at all.
    //
    // That matters more here than convenience: this project has twice
    // shipped visibly broken surfaces through fully green automated gates
    // (Phase 8's bar, Phase 16's thumbnails' two false passes), and the
    // standing rule is that every visual claim comes from grim plus a raw
    // pixel dump. A surface that cannot be summoned cannot be dumped.
    //
    // Deliberately a THIN wrapper over PopoutController's own guarded
    // entry points — open() already validates the section id against its
    // own allowlist and returns false for anything else, so no id
    // validation is restated here and no second source of truth for the
    // section list is created.
    function selectFocusedBar(section) {
        const bar = PopoutController.barForScreen(root.focusedMenuScreen());
        return PopoutController.isValidSection(section) && !!bar?.supportsSection(section)
            && PopoutController.selectBar(bar, true);
    }

    IpcHandler {
        id: popoutIpc
        target: "popout"

        // pin(), not open(): a hover-preview dismisses itself the moment
        // the combined hover region reports empty, and an IPC caller has
        // no pointer in that region — an unpinned popout would close again
        // before it could be captured.
        function open(section: string): string {
            return root.selectFocusedBar(section) && PopoutController.pin(section) ? section : "";
        }
        function close(): string {
            PopoutController.close();
            return "";
        }
        function toggle(section: string): string {
            if (root.selectFocusedBar(section)) PopoutController.toggle(section);
            return PopoutController.openSection;
        }
        function status(): string {
            return PopoutController.openSection;
        }
        function sections(): string {
            return PopoutController.sections.join(" ");
        }
    }

    // ── Fullscreen intent reporter (D-18-28) — replaces the retired
    //    standalone fullscreen-watcher socket2 listener script. Reports
    //    on the CHANGE of the already-derived `fullscreenBlocking` value
    //    above rather than inside the Hyprland Connections block's own
    //    onRawEvent handler — that block's refresh is asynchronous and
    //    the value is not yet current at the instant the raw event
    //    arrives; that existing block is left exactly as it is, since it
    //    is what makes the value current in the first place. While the shell is down nothing
    //    reports fullscreen at all, which is exactly why the startup
    //    resync below exists. Two fixed-argv Process objects, deliberately
    //    never one object with a mutated command, so no element of either
    //    argv is ever computed. ─────────────────────────────────────────
    Process {
        id: fullscreenHideProcess
        command: [root.homeDir + "/.config/hypr/scripts/bar-visibility.sh", "fullscreen", "hide"]
    }
    Process {
        id: fullscreenShowProcess
        command: [root.homeDir + "/.config/hypr/scripts/bar-visibility.sh", "fullscreen", "show"]
    }
    function reportFullscreenIntent() {
        if (root.fullscreenBlocking)
            fullscreenHideProcess.startDetached();
        else
            fullscreenShowProcess.startDetached();
    }
    onFullscreenBlockingChanged: root.reportFullscreenIntent()

    // ── Startup resync — a shell restart cannot leave the bar stranded
    //    with a stale intent from a crash. Declares fullscreen intent
    //    FIRST, then forces a reassert through a single non-repeating
    //    one-shot below (Component.onCompleted): a `fullscreen=hide`
    //    intent that outlived a crash would otherwise still be on disk,
    //    and a reassert reading it first would hide a bar with no
    //    fullscreen window on screen. The quarter second exists solely so
    //    the detached intent write above lands before the forced read
    //    below. This Timer is explicitly exempt from the phase's
    //    zero-idle discipline because it does not repeat — it fires once
    //    per shell start and is inert forever after, which is not the
    //    recurring cost that discipline polices. ──────────────────────
    Process {
        id: reassertProcess
        command: [root.homeDir + "/.config/hypr/scripts/bar-visibility.sh", "reassert"]
        onExited: barStateFile.reload()
    }
    Timer {
        id: startupReassertTimer
        interval: 250
        repeat: false
        running: false
        onTriggered: reassertProcess.running = true
    }
    Component.onCompleted: {
        // Order is load-bearing — see the comment above.
        root.applyWindowMaterial();
        root.reportFullscreenIntent();
        startupReassertTimer.running = true;
        // Operator round 12 — put the window border into the state the
        // stored edge-bar style implies. Last because it is independent of
        // the two above and must not be able to reorder them.
        root._applyWindowRim();
    }

    // ── Shell-root IPC surface (Phase 15 Plan 03, Task 1) — the seam every
    //    entry point that is not Super+A reaches a panel through. Both
    //    verbs route their summon half through `openPanel()` above, so the
    //    fullscreen refusal guard it owns is read in exactly one place;
    //    neither verb reads that guard itself and neither writes a
    //    loader's `active` property directly — `toggle()`'s close branch
    //    defers to `closeAllPanels()`, the very function `openPanel()`'s
    //    own already-open branch already calls. Neither return value is
    //    ever surfaced as on-screen feedback — the refusal stays silent by
    //    design.
    IpcHandler {
        id: panelIpc
        target: "panel"

        // Resolves the name, calls the guarded summon function above, and
        // reports whether the panel's active state actually changed.
        // Reading `targetLoader.active` before and after is a plain
        // property read, never a direct write.
        function open(name: string): string {
            var targetLoader = root.panelLoaderFor(name);
            if (!targetLoader)
                return "";
            var wasActive = targetLoader.active;
            root.openPanel(name);
            return (targetLoader.active !== wasActive) ? name : "";
        }

        // An already-open panel closes via `closeAllPanels()` rather than
        // a direct `active` write here. Otherwise defers to `open()`
        // above. Closing is deliberately ungated (D-11's own comment on
        // this file), matching `dashboardShortcut`'s and
        // `audioPanelShortcut`'s own close behaviour.
        function toggle(name: string): string {
            var targetLoader = root.panelLoaderFor(name);
            if (!targetLoader)
                return "";
            if (targetLoader.active) {
                root.closeAllPanels();
                return name;
            }
            return panelIpc.open(name);
        }
    }

    GlobalShortcut {
        id: probeShortcut
        appid: "quickshell"
        name: "probe"
        onPressed: probeInstance.active = !probeInstance.active
    }

    GlobalShortcut {
        id: screencopyProbeShortcut
        appid: "quickshell"
        name: "screencopy-probe"
        onPressed: screencopyProbeLoader.active = !screencopyProbeLoader.active
    }

    GlobalShortcut {
        id: dashboardShortcut
        appid: "quickshell"
        name: "dashboard"
        // An already-open drawer always closes, whatever is fullscreen
        // behind it — the refusal guard must never trap a summoned drawer
        // (D-11). Otherwise, only open when fullscreenBlocking is false;
        // when blocked, do nothing at all — no notification, no sound, no
        // visible acknowledgement (DASH-08's whole point).
        //
        // Named `toggle()` (quick task 260823-9ak, Task 5, R5) rather than
        // inlined directly on `onPressed`, mirroring `launcherMenuShortcut`'s
        // own `_toggleMenu()` shape below — so the top edge-bar strip's
        // dwelled-hover signal (EdgeBar.qml's `bulgeHoverTriggered`) can
        // call the SAME code path the keybind runs, never a second,
        // divergent `dashboardLoader.active` write.
        function toggle() {
            if (dashboardLoader.active) {
                root._dismissLoader(dashboardLoader);
            } else if (!root.fullscreenBlocking) {
                if (AppearanceStyle.pixel)
                    root.dashboardTabIndex = 0;
                dashboardLoader.active = true;
            }
        }
        onPressed: dashboardShortcut.toggle()
    }

    // D-21-12 (Phase 21 Plan 07, QMEDIA-01): restores reachability for the
    // retired standalone media card's own opener (RETIRE-06), which died
    // with the Phase 18 bar retirement (RETIRE-02) and has had no caller since
    // (21-BEHAVIOUR-BASELINE.md D-01). Opens the dashboard DIRECTLY on the
    // Media tab — reuses the existing loader-open path (`dashboardLoader`)
    // and the existing initial-tab-index parameter (`root.dashboardTabIndex`)
    // rather than any new machinery, mirroring `onDashboardRequested`
    // above (the bar's own wayfinding handler for the same summon shape).
    // Toggle-with-fullscreen-guard shape is copied verbatim from
    // `dashboardShortcut` above: D-21-12's own text describes only the
    // open behaviour, not close, so toggle is the consistent choice
    // against its sibling shortcuts rather than a bare "open" — a small
    // resolved call, recorded here rather than left to read as an
    // accident. On open the tab index is forced to Media every time
    // (never left at whatever tab was last open), on an already-open
    // drawer this always closes it, matching `dashboardShortcut`'s own
    // "never trap a summoned drawer" rule (D-11).
    GlobalShortcut {
        id: mediaShortcut
        appid: "quickshell"
        name: "media"
        function toggle() {
            if (dashboardLoader.active) {
                root._dismissLoader(dashboardLoader);
            } else if (!root.fullscreenBlocking) {
                root.dashboardTabIndex = root.dashboardTabIndexMedia;
                dashboardLoader.active = true;
            }
        }
        onPressed: mediaShortcut.toggle()
    }

    // D-15-04 — the keybind asymmetry, one documented sentence: Super+A is
    // the only panel keybind: of the three panels only the audio mixer
    // displaces a daily-opened application (pavucontrol), the free
    // plain-Super single letters on this host are A, G, H, J, K, M, O and
    // U — W, B and V are all taken among 67 mainMod binds — so D-09's
    // first-letter mnemonic convention can be honoured for exactly one of
    // the three, and minting Super+Shift+W/Super+Shift+B for the other two
    // would give three sibling panels built from one shared component
    // visibly inconsistent chord shapes.
    GlobalShortcut {
        id: audioPanelShortcut
        appid: "quickshell"
        name: "audio-panel"
        // Calls openPanel() and never touches audioPanelLoader.active
        // directly — the DASH-08 guard lives inside openPanel() exactly
        // once (binding correction over 15-PATTERNS.md).
        onPressed: root.openPanel("audio")
    }

    // D-16-18: `Super+O` sits beside `Super+D` (Dashboard) and `Super+A`
    // (Audio), honouring D-09's first-letter mnemonic. `O` is confirmed
    // free among this host's remaining plain-Super letters. Calls
    // toggleOverview() directly (not openPanel()) — the overview is not a
    // member of the guarded panel family and, per D-16-19, deliberately
    // consults no fullscreen guard at all.
    GlobalShortcut {
        id: overviewShortcut
        appid: "quickshell"
        name: "overview"
        onPressed: root.toggleOverview()
    }

    // ── Notification centre (Phase 19 Plan 06, D-19-16) — `N` matches the
    //    outgoing daemon's own Super+N chord (keybinds.lua, repointed by
    //    this same plan from an exec_cmd shelling to an external client onto
    //    this GlobalShortcut). No fullscreen refusal guard, matching the
    //    overview's own reasoning above rather than the dashboard's: a
    //    notification is not an interruption a fullscreen game needs
    //    protecting from in the same way a drawer is — it is the surface
    //    that already suppressed itself while fullscreen (QNOTIF-10) — and
    //    an already-open centre must always be closable regardless.
    GlobalShortcut {
        id: notifCentreShortcut
        appid: "quickshell"
        name: "notif-centre"
        onPressed: notifCentreInstance.toggle(root.focusedMenuScreen())
    }

    // ── Power menu (Phase 20 Plan 06, QPOWER-01/D-20-22) — repoints the
    //    retired GTK4 power-menu surface's own Super+Shift+Q chord
    //    (keybinds.lua) onto this GlobalShortcut, that surface
    //    RETIRE-05-deleted (Phase 20 Plan 10). All three consumers this
    //    plan repoints (this bind, the QML menu's power entry, the
    //    bar's `powerCell`) call `root.togglePowerMenu()` above — one
    //    verb, three callers, per D-17's declared-manifest mechanism. ────
    GlobalShortcut {
        id: powerMenuShortcut
        appid: "quickshell"
        name: "power-menu"
        onPressed: root.togglePowerMenu()
    }

    // ── Held-Super reveal (Phase 18 Plan 16, QBAR-08) — SHIPPED. ─────────
    // The sole writer of BarReveal.superHeld. 18-16 drafted this block and
    // reverted it: keybind-doctor's chord-collision check compared
    // (modmask, key) WITHOUT the release flag, so the press bind below and
    // the pre-existing Super-tap RELEASE bind read as one chord claimed
    // twice. That was a checker limitation, not a real conflict — the same
    // script's shadow check has always distinguished binds by
    // (modmask, key, keycode, release). The collision check now compares
    // the edge too, and `shortcuts.json`'s bar-reveal entry declares
    // `"release": false` to claim the press edge explicitly, so the two
    // binds are different tuples on both sides of the cross-check.
    //
    // Both edges genuinely exist on the QML side: the installed Hyprland
    // GlobalShortcut type declares `pressed`/`released` signals (read from
    // its own qmltypes, not assumed), correcting RESEARCH.md's Open
    // Question 2 — that scan was incomplete, not wrong about the risk.
    //
    // setSuperHeld() rather than a direct property write, so BarReveal
    // keeps exactly one write site for superHeld no matter how many edges
    // call in. The hover half (HotZone.qml) reports through
    // BarReveal.reportHover() on the same principle and is untouched here;
    // BarReveal composes the two into revealCondition itself.
    GlobalShortcut {
        id: barRevealShortcut
        appid: "quickshell"
        name: "bar-reveal"
        onPressed: BarReveal.setSuperHeld(true)
        onReleased: BarReveal.setSuperHeld(false)
    }
}
