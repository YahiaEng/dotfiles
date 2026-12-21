// modules/settings/Settings.qml — a real XDG toplevel (FloatingWindow),
// not a layer surface (PD-01, RESEARCH.md A3 — measured live this task:
// class "org.quickshell", takes keyboard focus, both open()/toggle() IPC
// verbs drive it). Root import is plain `import Quickshell` — FloatingWindow
// arrives via `default import Quickshell._Window`
// (/usr/lib/qt6/qml/Quickshell/qmldir:7); do not import Quickshell._Window
// explicitly.
//
// Composition: a left NavRail beside a lazily-incubated Pages host
// (RESEARCH.md pattern, Caelestia's Nexus.qml shape), both driven by one
// SettingsState instance owned here — NOT a singleton, so a
// closed-and-reopened window starts fresh (SettingsState.qml's own header).
//
// ── Focus-retention MEASUREMENTS (third tracer-checkpoint round,
//    2026-08-20). Reproduction throughout: open Settings with the cursor
//    confirmed OUTSIDE its bounds, dispatch
//    `hl.dsp.focus({window="class:^(kitty)$"})` (the compositor's own
//    focus path — the measurable proxy for a real follow_mouse hover
//    stealing focus, since `hl.dsp.cursor.move` warps do NOT drive
//    Hyprland's focus system at all: measured 3x, including a warp
//    squarely inside another window's bounds, zero effect on
//    `hyprctl activewindow`), then read `hyprctl activewindow -j` and try
//    the candidate close path.
//    - `stayfocused` window rule: DOES NOT EXIST in this build's Lua
//      vocabulary. `hl.window_rule({..., stayfocused = true})` throws
//      "unknown field 'stayfocused'" directly from Hyprland's own
//      validator — also tried forcefocus/keepfocus/keep_focus/
//      force_focus/pin_focus/focus_lock, all rejected the same way. Dead.
//    - Reactive re-dispatch alone (`Window.onActiveChanged` -> re-issuing
//      `hl.dsp.focus` at self, no grab): `Window.active` (Qt's own
//      belief) flips back to true, but `hyprctl activewindow`
//      (Hyprland's authoritative state) stays on the window that stole
//      focus. 4/4 clean trials: Esc did not survive a genuine focus
//      steal with only this in place.
//    - `HyprlandFocusGrab` (below), added on top of the above: the
//      earlier round's revert was an UNTESTED fear, not a measurement,
//      and was wrong. Measured: it correctly ignores the Theme
//      dropdown's own Menu popup (no false `onCleared` across a
//      popup()/close() cycle). Against the focus-steal reproduction,
//      `hyprctl activewindow` STILL moves to the other window and
//      `onCleared` does NOT fire — but Esc closes the window anyway,
//      12/12 clean trials, with the window confirmed still open right up
//      to the Escape press (no premature close via `onCleared`). Reading:
//      `hyprland-focus-grab-v1` captures wl_keyboard routing at a lower
//      protocol layer than window activation — `activewindow` is
//      reporting which window LOOKS focused, not which surface actually
//      receives the next key event once a grab is active. `activewindow`
//      is therefore NOT a reliable proxy for keyboard delivery once a
//      grab is in play, which is exactly what makes this fix work.
//    - `Super+comma` (the same `openSettings()` toggle a real
//      GlobalShortcut press invokes) ALSO survives a genuine focus steal,
//      7/7 clean trials, with or without the grab: it is
//      compositor-dispatched, bypassing wl_seat keyboard-focus routing
//      entirely. Kept as the documented alternate close path.
import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../"
import "../dashboard"
import "../appearance" as AtelierComponents

Scope {
    id: win

    property var screen
    property Item paperButton: null
    readonly property var currentScreen: host.item?.screen ?? screen
    readonly property real width: content.width

    signal closeRequested()
    function _beginDismiss() { content.dismiss(); }

    // Task 2 (ConnectivityPage) — re-emitted from SettingsState's own
    // signal of the same shape (see SettingsState.qml's header); shell.qml
    // listens on this and calls the guarded `openPanel(name)`.
    signal panelRequested(name: string)

    // Seeds SettingsState's currentPageIdx on construction only — the
    // shell-root `openSettingsPage()` deep-link's first-open path (see
    // shell.qml). Read once at Component.onCompleted below.
    property int initialPageIdx: PageRegistry.overviewIndex

    // Task 13 (D-01 bundle 4) — relayed onto `sState` at construction, the
    // same shape `initialPageIdx` already uses. `AudioPage.qml` reads
    // `sState.audioBackend` — pages are incubated with only `{ sState }`
    // (Pages.qml's own `incubateObject` call), so the state object is the
    // only channel a dynamically-incubated page has back to this window.
    property var audioBackend: null
    // quick-260821-6z1 fix wave — same relay shape as audioBackend above,
    // for NetworkPage.qml's own inline Wi-Fi/Bluetooth controls.
    property var wifiBackend: null
    property var bluetoothBackend: null

    readonly property SettingsState sState: SettingsState {
        audioBackend: win.audioBackend
        wifiBackend: win.wifiBackend
        bluetoothBackend: win.bluetoothBackend
    }

    readonly property int screenHeight: win.currentScreen?.height || 1080

    // The current page's name rides in the title, as Caelestia's
    // WindowFactory.qml does ("Nexus — %1"), so the window is identifiable
    // from a taskbar or an alt-tab list rather than reading "Settings" on
    // all ten pages. Index-guarded: `currentPageIdx` is seeded from
    // `initialPageIdx` and could in principle arrive out of range.
    readonly property string title: {
        var pages = PageRegistry.pages;
        var idx = win.sState ? win.sState.currentPageIdx : 0;
        return (idx >= 0 && idx < pages.length) ? "Settings — " + pages[idx].label : "Settings";
    }
    // ── Frost (quick-260826-1n9, D-1) — the window's own `color:` was
    //    invisible before this change: `background` below (the Rectangle
    //    that actually covers the window) painted opaque
    //    `Colours.surface` over it regardless. Matches the shape
    //    every other translucent surface in this shell uses
    //    (PanelDialog.qml:187+270, PowerMenu.qml:982, Launcher.qml:754,
    //    Dashboard.qml:819, SectionPopout.qml:544): `color: "transparent"`
    //    on the toplevel, `Qt.rgba(base…, opacity)` on the interior fill.
    //    0.78 is the `PanelDialog`/`PowerMenu`/`SectionPopout` WEIGHT
    //    (operator-locked), not the launcher's lighter 0.38 drawer weight.
    //    `surfaceBase`/`panelSurfaceOpacity` are declared LOCALLY, exactly
    //    as every one of those five precedents does — `Design.
    //    panelSurfaceOpacity` does NOT exist (PowerMenu.qml:222-227's own
    //    recorded finding) and reaching for it resolves to undefined/NaN
    //    opacity with no load error.
    readonly property color surfaceBase: Colours.surface
    readonly property real panelSurfaceOpacity: 0.97
    readonly property int availableWidth: Math.max(1, (win.currentScreen?.width || 1920) - 24)
    readonly property int availableHeight: Math.max(1, win.screenHeight - 112)
    readonly property int preferredHeight: Math.min(800, availableHeight)
    readonly property int preferredWidth: Math.min(1200, availableWidth)

    LazyLoader {
        id: host
        active: true
        component: win.paperButton ? attachedWindow : floatingWindow
    }

    Component {
        id: attachedWindow
        PanelWindow {
            screen: win.screen
            visible: !LoginThemeBackend.authorizing
            anchors { top: true; left: true }
            margins.left: win.paperButton ? AppearanceStyle.paperPanelLeft(win.paperButton, implicitWidth, screen?.width ?? implicitWidth) : 8
            implicitWidth: win.preferredWidth
            implicitHeight: Math.min(win.preferredHeight,
                Math.max(1, win.screenHeight - (win.paperButton?.paperBar.height ?? 0) - 8))
            exclusiveZone: 0
            exclusionMode: ExclusionMode.Normal
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "atlas-paper-settings"
            WlrLayershell.keyboardFocus: win.sState.suspendFocusGrab ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            color: "transparent"
        }
    }

    Component {
        id: floatingWindow
        FloatingWindow {
            screen: win.screen
            visible: !LoginThemeBackend.authorizing
            title: win.title
            color: "transparent"
            minimumSize.width: Math.min(340, win.availableWidth)
            minimumSize.height: Math.min(380, win.availableHeight)
            implicitHeight: win.preferredHeight
            implicitWidth: win.preferredWidth
        }
    }

    readonly property bool compactNavigation: width < 720
    property bool browsingPages: false
    readonly property int defaultNavRailWidth: AppearanceStyle.pixel
        ? Math.min(252, Math.max(206, Math.round(width / 4)))
        : AppearanceStyle.mac ? 248 : Math.min(304, Math.max(224, Math.round(width * 0.265)))
    property int draggedNavRailWidth: 0
    readonly property int navRailWidth: clampRailWidth(win.draggedNavRailWidth
        || Prefs.getValue("settings.sidebarWidth") || win.defaultNavRailWidth)

    function clampRailWidth(proposed) {
        const minimum = 192;
        const maximum = Math.max(minimum, Math.min(440, panes.width - sidebarGrip.width - 500));
        return Math.max(minimum, Math.min(maximum, Math.round(proposed)));
    }

    readonly property int headerBottom: desktopHeader.visible ? desktopHeader.y + desktopHeader.height
        : paperHeader.visible ? paperHeader.y + paperHeader.height
        : homeHeader.visible ? homeHeader.y + homeHeader.height
        : questHeader.visible ? questHeader.y + questHeader.height : 0

    PaperScroll {
        id: content
        parent: host.item?.contentItem ?? null
        anchors.fill: parent
        managed: true
        onDismissed: win.closeRequested()

        Rectangle {
            id: background
            anchors.fill: parent
            visible: !AppearanceStyle.pixel && !AppearanceStyle.homeComputer && !AppearanceStyle.paper
            // The colour ROLE stays Colours.surface (the operator asked
            // for frost, not a different colour) — only the alpha channel
            // changes, via win.panelSurfaceOpacity above.
            color: Qt.rgba(win.surfaceBase.r, win.surfaceBase.g, win.surfaceBase.b, AppearanceStyle.mac ? 1 : glass.active ? (Compositor.nativeWindowLens ? 0.60 : 0.32) : win.panelSurfaceOpacity)

            AtlasWindowGlass { id: glass; anchors.fill: parent; visible: !AppearanceStyle.pixel }

            Behavior on color {
                enabled: Motion.motionEnabled
                ColorAnimation {
                    duration: Motion.colourDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Motion.colourEasing
                }
            }
        }

        HomeBevel { anchors.fill: parent; visible: AppearanceStyle.homeComputer }
        HomeTitle {
            id: homeHeader
            visible: AppearanceStyle.homeComputer
            height: visible ? implicitHeight : 0
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 4 }
            title: "Settings"
            glyph: "settings"
            closable: true
            onCloseRequested: win._beginDismiss()
        }

        QuestFrame {
            anchors.fill: parent
            visible: AppearanceStyle.pixel
        }

        QuestTitleBar {
            id: questHeader
            visible: AppearanceStyle.pixel
            height: visible ? implicitHeight : 0
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 6 }
            title: win.width < 430 ? "Settings" : "System Settings"
            subtitle: win.width < 430 ? "" : "Desktop preferences"
            glyph: "tune"
            onCloseRequested: win._beginDismiss()
        }

        PaperFrame { anchors.fill: parent; visible: AppearanceStyle.paper }
        PaperTitle {
            id: paperHeader
            visible: AppearanceStyle.paper
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
            title: "Settings"
            onCloseRequested: win._beginDismiss()
        }

        Rectangle {
            id: desktopHeader
            readonly property var settingsWindow: AppearanceStyle.mac ? ToplevelManager.toplevels.values.find(
                window => window.appId === "org.quickshell" && window.title === win.title) : null
            visible: AppearanceStyle.windows || AppearanceStyle.mac
            anchors { top: parent.top; left: parent.left; right: parent.right }
            height: 46
            color: AppearanceStyle.windows ? Colours.surfaceContainerHigh : Qt.alpha(Colours.surfaceContainer, 0.92)
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 1
                color: Colours.outlineVariant
            }
            ShellText {
                anchors {
                    left: parent.left; leftMargin: AppearanceStyle.mac ? 84 : 16
                    right: AppearanceStyle.mac ? parent.right : close.left
                    rightMargin: AppearanceStyle.mac ? 84 : 8
                    verticalCenter: parent.verticalCenter
                }
                horizontalAlignment: AppearanceStyle.mac ? Text.AlignHCenter : Text.AlignLeft
                text: AppearanceStyle.mac ? "System Settings" : "Settings"
                fontRole: "heading"
                font.weight: Font.DemiBold
                font.pixelSize: AppearanceStyle.windows ? 18 : 16
                elide: Text.ElideRight
                color: Colours.onSurface
            }
            Row {
                visible: AppearanceStyle.mac
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                Repeater {
                    model: AppearanceStyle.mac ? [
                        ["Close", "close", Colours.macClose],
                        ["Minimize", "remove", Colours.macMinimize],
                        ["Zoom", "open_in_full", Colours.macZoom]
                    ] : []
                    AtlasButton {
                        id: light
                        required property var modelData
                        required property int index
                        width: 22; height: 28
                        padding: 0
                        enabled: index === 0 || !!desktopHeader.settingsWindow
                        Accessible.name: modelData[0] + " Settings"
                        background: Item {
                            Rectangle {
                                anchors.centerIn: parent
                                width: 13; height: 13; radius: 7
                                color: light.enabled ? light.modelData[2] : Colours.outline
                                border.color: Qt.alpha(Colours.shadeBlack, 0.12)
                            }
                        }
                        contentItem: ShellText {
                            visible: light.hovered || light.visualFocus
                            symbol: light.modelData[1]
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            font.pixelSize: 11
                            color: Colours.shadeBlack
                        }
                        onClicked: {
                            const window = desktopHeader.settingsWindow;
                            if (index === 0) win._beginDismiss();
                            else if (window && index === 1) window.minimized = true;
                            else if (window) window.maximized = !window.maximized;
                        }
                    }
                }
            }
            AtlasButton {
                id: close
                visible: !AppearanceStyle.mac
                anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: 10 }
                width: 32
                height: 28
                text: "close"
                font.family: Design.symbolFontFamily
                Accessible.name: "Close Settings"
                onClicked: win._beginDismiss()
            }
        }

        AtlasButton {
            id: destinations
            visible: win.compactNavigation
            anchors { top: parent.top; topMargin: win.headerBottom + 6; left: parent.left; right: parent.right; leftMargin: 6; rightMargin: 6 }
            text: win.browsingPages ? "Back to " + PageRegistry.pages[win.sState.currentPageIdx].label
                : "Settings  ›  " + PageRegistry.pages[win.sState.currentPageIdx].label
            Accessible.name: win.browsingPages ? text : "Choose a settings page"
            onClicked: win.browsingPages = !win.browsingPages
        }

        Row {
            id: panes
            anchors.fill: parent
            anchors.leftMargin: AppearanceStyle.pixel ? 4 : 0
            anchors.rightMargin: AppearanceStyle.pixel ? 4 : 0
            anchors.bottomMargin: AppearanceStyle.pixel ? 4 : 0
            anchors.topMargin: win.headerBottom + (win.compactNavigation ? destinations.height + 12 : 0)
            NavRail {
                id: navRail
                width: win.compactNavigation ? parent.width : win.navRailWidth
                height: parent.height
                visible: !win.compactNavigation || win.browsingPages
                sState: win.sState
                onDestinationChosen: {
                    win.browsingPages = false;
                    escCatcher.forceActiveFocus();
                }
            }
            AtelierComponents.AtRailGrip {
                id: sidebarGrip
                width: 12
                height: parent.height
                visible: !win.compactNavigation
                startWidth: navRail.width
                activeFocusOnTab: visible
                Accessible.role: Accessible.Splitter
                Accessible.name: "Resize settings sidebar"
                onDragged: proposed => win.draggedNavRailWidth = win.clampRailWidth(proposed)
                onDragFinished: {
                    if (!win.draggedNavRailWidth) return;
                    Prefs.setValue("settings.sidebarWidth", win.draggedNavRailWidth);
                    win.draggedNavRailWidth = 0;
                }
                Keys.onLeftPressed: Prefs.setValue("settings.sidebarWidth", win.clampRailWidth(startWidth - 16))
                Keys.onRightPressed: Prefs.setValue("settings.sidebarWidth", win.clampRailWidth(startWidth + 16))
                Keys.onEscapePressed: escCatcher.forceActiveFocus()
            }
            Pages {
                id: pagesHost
                visible: !win.compactNavigation || !win.browsingPages
                width: win.compactNavigation ? parent.width : parent.width - navRail.width - sidebarGrip.width
                height: parent.height
                sState: win.sState
            }
        }
        Shortcut {
            sequence: "Alt+Left"
            enabled: navRail.searchOrigin !== null
            onActivated: {
                if (win.compactNavigation) win.browsingPages = true;
                navRail.returnToResults();
            }
        }
        Shortcut {
            sequence: "Ctrl+F"
            onActivated: {
                if (win.compactNavigation) win.browsingPages = true;
                Qt.callLater(navRail.focusSearch);
            }
        }

        // Esc dismiss — same `content` Item + Keys.onEscapePressed shape
        // PanelDialog.qml:222-227 already uses for its own frame. Declared
        // AFTER the Row above so it never intercepts clicks meant for the nav
        // rail or page content (z-order follows declaration order).
        Item {
            id: escCatcher
            anchors.fill: parent
            focus: true
            // Sub-page mechanism (quick task 260825-wj2 Task 1) — Escape pops
            // one sub-page level when one is open, matching the back-arrow
            // affordance's own action; only closes the whole window once the
            // sub-page stack is empty.
            Keys.onEscapePressed: {
                if (win.compactNavigation && win.browsingPages) { win.browsingPages = false; return; }
                if (win.sState.subPageIdxStack.length > 0)
                    win.sState.closeSubPage();
                else
                    win._beginDismiss();
            }

            // Arrow-key nav rail selection (Dashboard.qml:725-726's own
            // clamped-arrow idiom, translated from its horizontal Left/Right
            // tab strip to this vertical rail's Up/Down): each press moves
            // and IMMEDIATELY activates the adjacent page — no separate
            // highlight-then-commit step, matching both Dashboard's own
            // direct-activate model and this rail's existing click behaviour
            // (a NavRail click also activates immediately). Clamped at both
            // ends: at index 0 an Up press and at index 3 a Down press change
            // nothing.
            //
            // SPEC CORRECTION (operator, second live-pass): the first Left/
            // Right attempt mirrored Up/Down as a second page-switch axis —
            // wrong model. The operator's own words: "I want left/right
            // arrows to move between the left side and right side of the
            // options menu." This is TWO-PANE FOCUS, not paging: Right moves
            // keyboard focus from the rail INTO the content pane (Pages.qml's
            // own row-focus tracking, since these rows use this shell's
            // existing virtual-selection idiom — the rail itself is not a
            // real QML focus chain either, see NavRail.qml); Left returns
            // focus to the rail. Up/Down navigate WITHIN whichever pane
            // currently holds focus: rail entries (unchanged, above) when the
            // rail holds it, content-pane rows (`pagesHost.moveContentRow`)
            // when the content pane does.
            Keys.onUpPressed: {
                if (pagesHost.contentFocused)
                    pagesHost.moveContentRow(-1);
                else
                    navRail.movePage(-1);
            }
            Keys.onDownPressed: {
                if (pagesHost.contentFocused)
                    pagesHost.moveContentRow(1);
                else
                    navRail.movePage(1);
            }
            Keys.onLeftPressed: pagesHost.exitContent()
            Keys.onRightPressed: pagesHost.enterContent()

            // Fix WR-02 (code review, quick-260821-6z1 fix wave) — the
            // two-pane focus ring above had no way to ACT on the row it
            // highlighted. Dispatches to whichever row currently holds
            // `contentRowIdx`, via `Pages.qml`'s own duck-typed
            // `activateContentRow()` — see that function's header for which
            // row types respond and why SliderRow is a named, sized
            // follow-up rather than handled here.
            Keys.onReturnPressed: pagesHost.activateContentRow()
            Keys.onEnterPressed: pagesHost.activateContentRow()
            Keys.onSpacePressed: pagesHost.activateContentRow()

            // Re-claims QML-level focus every time this window (re)gains real
            // OS activation — fixes the original construction-time race
            // (Component.onCompleted alone can fire before
            // `Window.window` even exists, ~150ms window, measured in the
            // second tracer-checkpoint round). Alone, this does not survive a
            // genuine external focus steal — the `HyprlandFocusGrab` below is
            // what makes Esc survive that case (see the file header's
            // measurements for both).
            Window.onActiveChanged: {
                if (escCatcher.Window.active)
                    escCatcher.forceActiveFocus();
            }
            Component.onCompleted: forceActiveFocus()
        }
    }

    Connections {
        target: win.sState
        function onClose() {
            win._beginDismiss();
        }
        function onPanelRequested(name) {
            win.panelRequested(name);
            win._beginDismiss();
        }
    }

    // Click-outside-dismiss (D-06 discretion, matching Dashboard.qml:526's
    // own HyprlandFocusGrab + onCleared shape) AND the mechanism that
    // makes Esc survive a genuine focus steal (see the file header's
    // measurements — `onCleared` itself never fires for a focus() steal,
    // but the grab's own wl_keyboard capture is what keeps Escape
    // reaching this window regardless). The click-outside half of this
    // specifically is NOT machine-verified end to end: it needs a real
    // mouse click, which no tool on this host can synthesize.
    HyprlandFocusGrab {
        id: grab
        // Plus any toplevel a page has opened and registered — the Browse
        // file picker is the first (quick task 260826-oyu, defect 2). Without
        // it the grab holds input exclusively to `win` and the picker is dead
        // to the pointer, with its clicks landing on the window behind.
        // Keep the Paper bar in the grab when Settings opens below its button.
        windows: host.item ? [host.item].concat(win.paperButton ? [win.paperButton.paperBar] : [], win.sState.extraGrabWindows) : []
        // Released while a page has an EXTERNAL toplevel up (a polkit
        // password prompt, a portal dialog) — see
        // SettingsState.externalDialogOpen for the measurement. Those
        // windows belong to another process and cannot join `windows`
        // above, so the exclusive grab has to step aside or their clicks
        // land here instead.
        active: !!host.item && !Compositor.externalWorkspaces && !win.sState.suspendFocusGrab
        // Guarded for the same reason: with the grab released, the
        // ordinary click-outside dismiss must not fire and close Settings
        // out from under the dialog the operator is typing into.
        onCleared: {
            if (!win.sState.suspendFocusGrab)
                win._beginDismiss();
        }
    }

    Component.onCompleted: win.sState.currentPageIdx = win.initialPageIdx
}
