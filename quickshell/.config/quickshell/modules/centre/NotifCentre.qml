// NotifCentre.qml — the right-edge slide-out notification centre (Phase 19
// Plan 06, D-19-14..18/23, QNOTIF-06). The third top-level frame in this
// shell, after `PanelDialog.qml`/`SectionPopout.qml` — D-19-14's own
// "costly reversibility" record. Sibling of the bar and the popup stack,
// mounted unconditionally at shell.qml's root (never behind a LazyLoader):
// history and do-not-disturb must never depend on this window's own
// existence, matching `NotifPopupStack`/`Toast`'s own always-on posture.
//
// ── Summon ownership (D-19-16) ───────────────────────────────────────────
// `NotifServer.centreOpen` (a plain externally-writable bool, already
// declared by Plan 19-05's own NotifServer.qml, deliberately left
// unbound "until Plan 19-06's own centre surface binds it") is the SOLE
// source of truth this file reads for its own visibility — `offsetScale`
// below is a pure function of it, never a locally-owned duplicate. Every
// summon path (this plan's bell repoint and Super+N in shell.qml/
// ClockActionsCapsule.qml) flips that SAME property via
// `NotifServer.openCentre()` (already existing — clears the popup stack
// per D-19-37) to open, and a direct `NotifServer.centreOpen = false`
// write to close. This choice deliberately avoids editing NotifServer.qml
// or Bar.qml (both out of this plan's own `files_modified`) for a
// mediator: `centreOpen` was already public and already documented as the
// binding point this plan was expected to use, so extending its role from
// "read by the centre" to "read AND toggled by every summon path" needs
// no new file and no new property — the suppression predicate it already
// feeds is unaffected either way.
//
// A fixed layer surface hosts the animated drawer. Sliding its contents keeps
// interrupted transitions independent of compositor layer reconfiguration.
//
// ── GATE-02 gap-closure supersession of D-19-18 ──────────────────────────
// D-19-18's ORIGINAL text (kept here for the record, no longer this file's
// behaviour) specified `WlrKeyboardFocus.None` and no focus grab at all,
// deliberately forgoing click-outside dismissal as an accepted tradeoff.
// Live GATE-02 testing on the real desktop found this genuinely
// unusable: the user expects click-away AND Escape to close the centre,
// matching every other summonable surface in this shell (the dashboard
// drawer, the audio/wifi/bluetooth panels), and reported it as a defect,
// not a tradeoff they'd accept. This supersedes D-19-18 by direct
// instruction relayed through the same GATE-02 review this plan's own
// render gate answers to — implemented by adopting the IDENTICAL,
// already-proven pattern `PanelDialog.qml`/`Dashboard.qml` use:
// `WlrKeyboardFocus.OnDemand` + a `HyprlandFocusGrab` bound to this
// window's own open/close state, `content.forceActiveFocus()` on
// completion, and `Keys.onEscapePressed` — not a novel mechanism.
//
// The honest cost, stated rather than hidden: while the centre is open,
// this surface DOES now hold keyboard focus (on demand), so typing does
// NOT continue to reach whatever application was focused before it
// opened — the literal opposite of D-19-18's original promise. No
// pointer-only click-outside mechanism exists anywhere in this shell's
// own established vocabulary (Hyprland's focus-grab extension is the
// only click-away detector this codebase uses anywhere, and it is a
// combined pointer+keyboard grab, not a pointer-only one) — this is the
// "genuine conflict" GATE-02's own review anticipated, and the tradeoff
// was resolved in favour of matching this shell's other panels rather
// than inventing an unproven pointer-only mechanism on the user's live
// desktop.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../"
import "../dashboard"
import "../bar"
import "../notifications"

PanelWindow {
    id: centreWindow
    property bool transferringOutput: false

    // ── Backend seams (Task 3, D-19-20/21) — threaded down to CentreFooter
    //    -> QuickToggles exactly as shell.qml threads them into Dashboard.
    //    Declared here (Task 1) so the wiring in Task 3 is a drop-in
    //    property assignment on the existing instantiation. ───────────────
    property var audioBackend: null
    property var wifiBackend: null
    property var bluetoothBackend: null
    // Quick task 260819-6oy — the News tab's feed-fetcher seam, same shape
    // as the three above. Wired from shell.qml's own NewsBackend instance
    // (mounted in modules/dashboard/, gated on NotifServer.centreOpen at
    // its own mount site — no second gate here).
    property var newsBackend: null
    readonly property bool newsOpen: NotifServer.centreOpen && pager.currentIndex === 1
    readonly property bool historyVisible: NotifServer.centreOpen && !recent && pager.currentIndex === 0

    // ── 15-07 chevron relay, third hop (GATE-02 round 11) — mirrors
    //    Dashboard.qml's own `panelRequested` exactly, so shell.qml can
    //    terminate both on the SAME single guarded `openPanel(name)`.
    signal panelRequested(string name)

    // ── Summon verbs — see header. `open()` reuses NotifServer's own
    //    existing D-19-37 popup-clear verb rather than duplicating it;
    //    `close()` is the one new write path this file introduces. ───────
    property string hostOutputName: ""
    property bool recent: false
    property real bellInset: 0
    property Item paperButton: null
    property real homeAnchorX: screen?.width ?? 0
    property bool replaced: false

    function showRecent(output, inset) {
        replaced = false;
        paperButton = null;
        screen = output;
        hostOutputName = output?.name ?? "";
        bellInset = inset;
        recent = true;
        NotifServer.openCentre();
    }

    function open(button, anchorX) {
        replaced = false;
        paperButton = button ?? null;
        homeAnchorX = anchorX ?? screen?.width ?? 0;
        hostOutputName = screen?.name ?? "";
        recent = false;
        NotifServer.openCentre();
        content.forceActiveFocus();
    }
    function close(immediate) {
        NotifServer.centreOpen = false;
        if (immediate) replaced = true;
    }
    function toggle(output, button, anchorX) {
        if (NotifServer.centreOpen && !recent && (!output || output === screen) && (!button || button === paperButton))
            centreWindow.close();
        else {
            if (!recent && output) screen = output;
            centreWindow.open(button, anchorX);
        }
    }

    property real offsetScale: NotifServer.centreOpen ? 0 : 1
    visible: !replaced && centreWindow.offsetScale < 1

    // quick-260821-swp (R-2): offsetScale is a spatial (size/position)
    // property — retargeted onto the spatial-in/spatial-out pair.
    Behavior on offsetScale {
        enabled: Motion.motionEnabled && !centreWindow.replaced
        NumberAnimation {
            duration: NotifServer.centreOpen ? Motion.spatialInDuration : Motion.spatialOutDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: NotifServer.centreOpen
                ? (AppearanceStyle.homeComputer ? Motion.spatialInReverseEasing : Motion.spatialInEasing) : Motion.spatialOutEasing
        }
    }

    // ── Grouping and ordering (Task 2, D-19-26/27) — the ONE place
    //    per-app grouping happens; `NotifGroup.qml` is a pure view over
    //    each resulting entry. Recomputed whenever `NotifServer.history`
    //    changes; groups sorted by most-recent activity, newest at top —
    //    never alphabetical, per D-19-27's own explicit rejection of that
    //    ordering. Items within a group inherit `history`'s own
    //    newest-first order with no re-sort of their own. ─────────────────
    readonly property var groupedHistory: {
        var byApp = Object.create(null);
        var order = [];
        var hist = NotifServer.history;
        for (var i = 0; i < hist.length; i++) {
            var item = hist[i];
            var key = item.appName || "";
            if (!byApp[key]) {
                byApp[key] = { appName: key, items: [], latest: 0 };
                order.push(key);
            }
            byApp[key].items.push(item);
            if (item.timestamp > byApp[key].latest)
                byApp[key].latest = item.timestamp;
        }
        var groups = order.map(function (k) {
            return byApp[k];
        });
        groups.sort(function (a, b) {
            return b.latest - a.latest;
        });
        return groups;
    }

    // ── Per-group expand state (D-19-26's chevron) — keyed by appName,
    //    survives `groupedHistory`'s own recomputation (which produces
    //    brand-new group objects on every history change) since this map
    //    is a SEPARATE property, never derived from the grouped list
    //    itself. A group that empties simply stops appearing in
    //    `groupedHistory` — D-19-26's "auto-collapses when it empties" is
    //    therefore a structural consequence of the grouping above, not a
    //    branch this map has to implement. ───────────────────────────────
    readonly property var expandedApps: NotifServer.historyExpandedApps
    function toggleGroupExpanded(appName) {
        var next = Object.assign({}, centreWindow.expandedApps);
        next[appName] = !next[appName];
        NotifServer.historyExpandedApps = next;
    }

    // ── One shared clock for every relative timestamp in the centre
    //    (D-19-32, QBAR-11) — a single interval reading feeding every
    //    `NotifGroup` delegate's own `nowMs` property, never one polling
    //    element per row. 30 seconds is well under the coarsest bucket
    //    ("now" for <60s) this centre ever renders, so no visible label
    //    ever drifts stale by more than that margin. ───────────────────
    property real _sharedClockNow: Date.now()
    Timer {
        id: _sharedClock
        interval: 30000
        running: centreWindow.visible
        repeat: true
        onTriggered: centreWindow._sharedClockNow = Date.now()
    }

    readonly property var hostBar: PopoutController.barForScreen(screen)
    readonly property bool spineJoined: !!hostBar?.spine && hostBar.barRendered
    readonly property bool sideSpine: spineJoined && hostBar.vertical
    readonly property bool leftSpine: sideSpine && hostBar.onLeft
    readonly property int joinRadius: spineJoined ? hostBar.dimensions.radius : 0
    readonly property bool railMenu: !!hostBar?.railMenus && !recent
    readonly property var placement: railMenu ? hostBar.menuPosition(false, implicitWidth, implicitHeight,
        screen.width - (hostBar.vertical ? hostBar.exclusiveZone : 0),
        screen.height - (hostBar.vertical ? 0 : hostBar.exclusiveZone)) : null
    anchors {
        top: railMenu ? true : spineJoined ? !sideSpine : AppearanceStyle.pixel || (!centreWindow.recent && !AppearanceStyle.homeComputer && !AppearanceStyle.windows)
        bottom: railMenu ? false : spineJoined ? sideSpine : !centreWindow.paperButton && !AppearanceStyle.pixel && (centreWindow.recent || !AppearanceStyle.mac)
        right: !railMenu && !centreWindow.leftSpine && !centreWindow.paperButton && !AppearanceStyle.homeComputer
        left: railMenu || centreWindow.leftSpine || !!centreWindow.paperButton || AppearanceStyle.homeComputer
    }
    implicitWidth: railMenu ? Math.min(Design.notifSurfaceWidth,
        Math.max(1, screen.width - (hostBar.vertical ? hostBar.reservedZoneExtent : 0) - 8)) : joinRadius + Math.min(AppearanceStyle.pixel ? 385 : recent ? 352 : AppearanceStyle.homeComputer ? 640
        : AppearanceStyle.windows ? 404 : AppearanceStyle.mac ? 382 : Design.notifSurfaceWidth, Math.max(1,
        (screen?.width ?? Design.notifSurfaceWidth) - WindowInset.gapLeft - WindowInset.gapRight - (sideSpine ? hostBar.reservedZoneExtent + hostBar.frameInset : 0) - joinRadius))
    implicitHeight: railMenu ? Math.max(1, Math.min(610,
        screen.height - (hostBar.vertical ? 0 : hostBar.reservedZoneExtent) - 16)) : spineJoined ? Math.min(610 + joinRadius, (screen?.height ?? 720) - (sideSpine ? 55 : hostBar.reservedZoneExtent + 35)) : AppearanceStyle.pixel ? Math.max(1, Math.min(375, (screen?.height ?? 600) - margins.top - 55))
        : recent ? Math.min(recentContent.implicitHeight + 32, Math.max(1, (screen?.height ?? 600) - margins.bottom - WindowInset.gapTop))
        : AppearanceStyle.mac ? Math.max(1, Math.min(610, (screen?.height ?? 720) - margins.top - 105))
        : Math.max(1, Math.min(AppearanceStyle.windows ? 644 : 610, (screen?.height ?? 720) - margins.bottom - 56))
    margins.top: placement ? placement.y : spineJoined ? 0 : AppearanceStyle.pixel ? ((screen?.width ?? 800) < 800 ? 120 : 76) : recent || paperButton ? 0 : WindowInset.gapTop
    margins.right: railMenu || spineJoined || paperButton ? 0 : AppearanceStyle.pixel ? 12 : recent ? Math.max(0, Math.min(bellInset, (screen?.width ?? implicitWidth) - implicitWidth)) : WindowInset.gapRight
    margins.left: placement ? placement.x : AppearanceStyle.homeComputer
        ? HomeComputer.popoutLeft(homeAnchorX, implicitWidth, screen?.width ?? implicitWidth)
        : paperButton ? AppearanceStyle.paperPanelLeft(paperButton, implicitWidth, screen?.width ?? implicitWidth, true) : 0
    margins.bottom: railMenu || spineJoined ? 0 : AppearanceStyle.homeComputer ? HomeComputer.popoutGap
        : (recent ? 8 : WindowInset.gapBottom) + (BarStyle.bottomBar ? BarStyle.bottomGap : 0)
    exclusiveZone: 0
    exclusionMode: AppearanceStyle.pixel ? ExclusionMode.Ignore : ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notif-centre"
    // GATE-02 supersession of D-19-18 — see this file's own header.
    WlrLayershell.keyboardFocus: AppearanceStyle.homeComputer || AppearanceStyle.paper || Compositor.externalWorkspaces
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    color: "transparent"

    // The external compositors lack HyprlandFocusGrab. The top layer
    // receives outside presses below the overlay drawer and above clients.
    Variants {
        model: !BarStyle.windows && Compositor.externalWorkspaces && NotifServer.centreOpen ? Quickshell.screens : []
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { left: true; top: true; bottom: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "atlas-inbox-dismiss"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            color: "transparent"
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: centreWindow.close()
            }
        }
    }

    // ── Click-outside dismissal (GATE-02 supersession of D-19-18) ───────
    // The SAME `HyprlandFocusGrab` shape `PanelDialog.qml`/`Dashboard.qml`
    // already use, bound to this window's own open/close state rather
    // than `active: true` — those two are destroyed on dismiss (a fresh
    // grab every time), this window is permanent (D-19-14), so the grab
    // itself must toggle instead.
    SurfaceFocusGrab {
        surface: centreWindow
        companion: centreWindow.paperButton?.paperBar ?? null
        requested: !BarStyle.windows && NotifServer.centreOpen
        onDismissed: centreWindow.close()
    }

    Item {
        id: viewport
        anchors.fill: parent
        clip: true
        SpineJoin {
            visible: centreWindow.spineJoined
            vertical: centreWindow.sideSpine
            onLeft: centreWindow.leftSpine
            radius: centreWindow.joinRadius
            flushEnd: true
            x: onLeft ? 0 : drawer.x
            y: vertical ? drawer.y : 0
            width: vertical ? drawer.width * (1 - drawer.travel) : drawer.width
            height: vertical ? drawer.height : drawer.height * (1 - drawer.travel)
        }
        PaperScroll {
            id: drawer
            width: viewport.width - centreWindow.joinRadius
            height: viewport.height - centreWindow.joinRadius
            readonly property real travel: Math.min(1, Math.max(0, centreWindow.offsetScale))
            progress: 1 - travel
            edge: centreWindow.paperButton ? Qt.TopEdge : Qt.RightEdge
            readonly property real homeProgress: Motion.panelProgress(1 - travel)
            y: centreWindow.railMenu ? (centreWindow.hostBar.vertical ? 0 : (centreWindow.hostBar.bottom ? 1 : -1) * height * travel)
                : centreWindow.spineJoined ? (centreWindow.sideSpine ? centreWindow.joinRadius : -height * travel)
                : AppearanceStyle.homeComputer ? Motion.panelOffset(homeProgress, 1) : AppearanceStyle.paper ? 0
                : centreWindow.recent || AppearanceStyle.windows ? height * travel : 0
            x: centreWindow.railMenu ? (centreWindow.hostBar.vertical ? (centreWindow.hostBar.onLeft ? -1 : 1) * width * travel : 0)
                : centreWindow.spineJoined ? (centreWindow.leftSpine ? -width * travel : centreWindow.joinRadius + (centreWindow.sideSpine ? width * travel : 0))
                : AppearanceStyle.homeComputer || AppearanceStyle.paper || centreWindow.recent || AppearanceStyle.windows
                ? 0 : (AppearanceStyle.pixel || AppearanceStyle.mac ? 12 : width) * travel
            opacity: AppearanceStyle.homeComputer ? homeProgress
                : scrollEnabled ? 1 : AppearanceStyle.pixel || AppearanceStyle.mac ? 1 - travel : 1
        }
    }
    Region { id: paperMask; item: drawer.viewport }
    mask: AppearanceStyle.homeComputer ? null : paperMask
    Rectangle {
        parent: drawer.page
        anchors.fill: parent
        visible: AppearanceStyle.desktop === "atlas" && !BarStyle.styled
        radius: Design.popoutCornerRadius
        color: Qt.alpha(BarRoles.surfaceColour, 0.94)
    }

    GradientBorder {
        parent: drawer.page
        anchors.fill: parent
        visible: AppearanceStyle.desktop === "atlas" && !BarStyle.styled
        active: visible
        borderWidth: Design.borderWidth
        // GradientBorder has no uniform `radius` shorthand (per-corner only
        // — see its own header comment) — all four set to match the
        // Rectangle above's now-uniform rounding.
        topLeftRadius: Design.popoutCornerRadius
        topRightRadius: Design.popoutCornerRadius
        bottomLeftRadius: Design.popoutCornerRadius
        bottomRightRadius: Design.popoutCornerRadius
    }

    PaperFrame { parent: drawer.page; anchors.fill: parent; visible: AppearanceStyle.paper }
    NotifFrame { parent: drawer.page; anchors.fill: parent; visible: AppearanceStyle.mac || AppearanceStyle.windows }
    HomeBevel {
        parent: drawer.page
        anchors.fill: parent
        visible: AppearanceStyle.homeComputer
        face: Colours.surfaceContainerHigh
    }

    QuestFrame {
        parent: drawer.page
        anchors.fill: parent
        visible: AppearanceStyle.pixel
        accent: AppearanceStyle.questAccent("notifications")
    }

    Loader {
        parent: drawer.page
        anchors.fill: parent
        active: centreWindow.visible && !centreWindow.spineJoined && BarStyle.styled && !AppearanceStyle.pixel && !AppearanceStyle.homeComputer
        sourceComponent: BarPlate {
            railMenu: centreWindow.railMenu
            vertical: true
            part: "end"
        }
    }

    Flickable {
        id: recentViewport
        parent: drawer.page
        anchors.fill: parent
        z: 1
        visible: centreWindow.recent
        clip: true
        contentHeight: recentContent.implicitHeight + 32
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: recentContent
            x: 16
            y: 16
            width: recentViewport.width - 32
            spacing: 8
            HomeTitle {
                visible: AppearanceStyle.homeComputer
                width: parent.width
                height: implicitHeight
                title: "Recent notifications"
                glyph: "inbox"
                closable: true
                onCloseRequested: centreWindow.close()
            }
            ShellText {
                visible: !AppearanceStyle.homeComputer
                text: "Recent notifications"
                font.pixelSize: 21
                font.weight: Font.DemiBold
                color: BarRoles.notifSurfaceFg
            }
            Repeater {
                model: centreWindow.recent && centreWindow.visible ? NotifServer.history.slice(0, 3) : []
                Rectangle {
                    required property var modelData
                    width: recentContent.width
                    height: 52
                    radius: AppearanceStyle.controlRadius(8)
                    color: BarRoles.capsule
                    HomeBevel { anchors.fill: parent; visible: AppearanceStyle.homeComputer; inset: true; face: Colours.surface }
                    Column {
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                        Item {
                            width: parent.width
                            height: appLabel.implicitHeight
                            ShellText {
                                id: appLabel
                                anchors { left: parent.left; right: stamp.left; rightMargin: 8 }
                                text: modelData.appName || "Unknown"
                                font.pixelSize: 13
                                color: BarRoles.accent
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                            }
                            ShellText {
                                id: stamp
                                anchors.right: parent.right
                                readonly property date received: new Date(modelData.timestamp)
                                text: received.toDateString() === new Date(centreWindow._sharedClockNow).toDateString()
                                    ? Qt.formatTime(received, "HH:mm") : Qt.formatDate(received, "d MMM")
                                font.pixelSize: 12
                                color: BarRoles.capsuleFg
                            }
                        }
                        ShellText {
                            width: parent.width
                            text: modelData.summary || modelData.body || ""
                            font.pixelSize: 15
                            color: BarRoles.notifSurfaceFg
                            maximumLineCount: 1
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                        }
                    }
                }
            }
            ShellText {
                visible: NotifServer.history.length === 0
                text: "No recent notifications"
                color: BarRoles.capsuleFg
            }
            Row {
                spacing: 6
                InboxButton { label: "Open full history"; glyph: "inbox"; onClicked: centreWindow.open() }
                InboxButton {
                    label: NotifServer.dnd ? "DND on" : "DND off"
                    selected: NotifServer.dnd
                    onClicked: NotifServer.toggleDnd()
                }
            }
            Keys.onEscapePressed: centreWindow.close()
        }
    }

    Item {
        id: content
        visible: !centreWindow.recent
        z: 1
        parent: drawer.page
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: centreWindow.close()
        Component.onCompleted: content.forceActiveFocus()

        function selectFolder(index) {
            pager.setCurrentIndex(index);
            if (AppearanceStyle.homeComputer)
                pagerList.positionViewAtIndex(index, ListView.Beginning);
        }

        Connections {
            target: NotifServer
            function onCentreOpenChanged() {
                if (NotifServer.centreOpen) {
                    pager.setCurrentIndex(0);
                    centreWindow._sharedClockNow = Date.now();
                    if (centreWindow.recent) recentContent.forceActiveFocus();
                    else content.forceActiveFocus();
                }
            }
        }

        Item {
            id: header
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 18 }
            height: AppearanceStyle.paper ? 106 : AppearanceStyle.pixel || AppearanceStyle.homeComputer ? 95
                : AppearanceStyle.mac ? 73 : 78
            PaperTitle {
                id: paperInboxTitle
                visible: AppearanceStyle.paper
                height: visible ? implicitHeight : 0
                anchors { top: parent.top; left: parent.left; right: parent.right }
                title: ["Notifications", "News", "Quick controls"][pager.currentIndex] || "Notifications"
                onCloseRequested: centreWindow.close()
            }
            HomeTitle {
                id: homeInboxTitle
                visible: AppearanceStyle.homeComputer
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: implicitHeight
                title: "Notification Mailbox"
                glyph: "mail"
                closable: true
                onCloseRequested: centreWindow.close()
            }
            QuestTitleBar {
                id: inboxTitle
                visible: AppearanceStyle.pixel
                anchors { left: parent.left; right: parent.right; top: parent.top }
                title: ["Inbox", "News", "Quick controls"][pager.currentIndex] || "Inbox"
                subtitle: "Notifications"
                glyph: "inbox"
                accent: AppearanceStyle.questAccent("notifications")
                onCloseRequested: centreWindow.close()
            }
            ShellText {
                visible: !AppearanceStyle.pixel && !AppearanceStyle.homeComputer && !AppearanceStyle.paper
                anchors { left: parent.left; right: dnd.left; rightMargin: 8 }
                text: [AppearanceStyle.mac || AppearanceStyle.windows ? "Notifications" : "Inbox",
                    "News", "Quick controls"][pager.currentIndex] || "Notifications"
                heading: true
                font.pixelSize: AppearanceStyle.windows ? 24 : 27
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                color: BarRoles.notifSurfaceFg
            }
            InboxButton {
                id: dnd
                anchors.right: parent.right
                readonly property bool belowTitle: AppearanceStyle.paper || AppearanceStyle.homeComputer || AppearanceStyle.pixel
                anchors.top: belowTitle ? parent.bottom : parent.top
                anchors.topMargin: belowTitle ? -height : 0
                anchors.rightMargin: belowTitle && clearAction.visible ? clearAction.width + 8 : 0
                label: NotifServer.dnd ? "DND on" : "DND off"
                glyph: "do_not_disturb_on"
                selected: NotifServer.dnd
                Accessible.name: "Do Not Disturb " + (selected ? "on" : "off")
                onClicked: NotifServer.toggleDnd()
            }
            ShellText {
                anchors { left: parent.left; bottom: parent.bottom; bottomMargin: 6 }
                width: Math.max(0, (dnd.belowTitle ? dnd.x : clearAction.visible ? clearAction.x : header.width) - 8)
                visible: pager.currentIndex === 0 && !homeRail.visible
                text: NotifServer.history.length + (NotifServer.history.length === 1 ? " notification" : " notifications")
                font.pixelSize: 14
                color: BarRoles.capsuleFg
                elide: Text.ElideRight
            }
            InboxButton {
                id: clearAction
                anchors { right: parent.right; bottom: parent.bottom }
                readonly property bool canUndo: pager.currentIndex === 0 && NotifServer.dismissedEntries.length > 0
                visible: canUndo || (pager.currentIndex === 0 ? NotifServer.history.length > 0 : pager.currentIndex === 1)
                label: canUndo ? "Undo" : pager.currentIndex === 0 ? "Clear all" : "Refresh"
                glyph: canUndo ? "undo" : AppearanceStyle.homeComputer ? (pager.currentIndex === 0 ? "delete" : "refresh") : ""
                enabled: pager.currentIndex === 0 || (!!centreWindow.newsBackend && !centreWindow.newsBackend.requestsInFlight)
                onClicked: {
                    if (canUndo) NotifServer.undoDismissal();
                    else if (pager.currentIndex === 0) NotifServer.clearAll();
                    else centreWindow.newsBackend.refresh(true);
                }
            }
            Rectangle {
                visible: AppearanceStyle.windows
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: -6 }
                height: 1
                color: Colours.outlineVariant
            }
        }
        Connections {
            target: centreWindow
            function onVisibleChanged() {
                if (!centreWindow.visible)
                    return;
                Qt.callLater(function () {
                    pagerList.currentIndex = Qt.binding(function () {
                        return pager.currentIndex;
                    });
                    pagerList.positionViewAtIndex(pager.currentIndex, ListView.Beginning);
                });
            }
        }

        // ── The pager (quick task 260819-6oy) — page 0 is
        //    historyRegion (below, geometry carried up from its own
        //    former anchors, never changed), page 1 is NewsPane. THE
        //    SURFACE ITSELF NEVER RESIZES: only which page is visible
        //    changes; the window's own implicitWidth/margins/
        //    exclusiveZone are untouched (see this file's own
        //    geometry-guarantee note at the top). ────────────────────
        Column {
            id: homeRail
            visible: AppearanceStyle.homeComputer && content.width >= 510
            width: visible ? 130 : 0
            anchors { top: header.bottom; topMargin: Design.spacingSm; left: parent.left; leftMargin: Design.spacingMd }
            spacing: 5
            HomeBevel {
                width: homeRail.width
                height: 25
                face: Colours.secondaryContainer
                ShellText {
                    anchors { left: parent.left; leftMargin: 7; verticalCenter: parent.verticalCenter }
                    text: "Folders"
                    color: Colours.onSecondaryContainer
                    fontRole: "heading"
                    font.pixelSize: 16
                }
            }
            Repeater {
                model: ["Inbox", "News", "Controls"]
                InboxButton {
                    required property int index
                    required property string modelData
                    width: homeRail.width
                    label: modelData
                    glyph: ["inbox", "newspaper", "tune"][index]
                    selected: pager.currentIndex === index
                    onClicked: content.selectFolder(index)
                }
            }
        }
        HomeBevel {
            anchors.fill: pager
            anchors.margins: -3
            visible: homeRail.visible
            inset: true
            face: Colours.surface
        }
        SwipeView {
            id: pager
            interactive: !AppearanceStyle.homeComputer
            anchors.top: header.bottom
            anchors.topMargin: Design.spacingSm
            anchors.left: homeRail.visible ? homeRail.right : parent.left
            anchors.right: parent.right
            // Moved up from historyRegion's own former anchors — the
            // rendered box is byte-identical to before this task, only
            // which element carries the anchor changed.
            anchors.leftMargin: Design.spacingMd
            anchors.rightMargin: Design.spacingMd
            anchors.bottom: navigation.top
            anchors.bottomMargin: Design.spacingLg
            clip: true
            // Zero spacing so the contentItem's scroll offset maps to
            // the tab index with no correction term, matching
            // Dashboard.qml's own pager.
            spacing: 0

            // ── RESEARCH Pitfall 1 (copied from Dashboard.qml,
            //    D-17/D-18) — a custom ListView contentItem
            //    reproducing every property the stock Basic
            //    SwipeView.qml sets, with the same three deliberate
            //    differences: highlightMoveDuration bound to the
            //    motion token instead of a literal; keyNavigationEnabled
            //    and focus both false so arrow keys and `content`'s own
            //    Keys.onEscapePressed (this window's Escape-to-close)
            //    are unaffected — Dashboard.qml:1060-1064 records
            //    exactly that reason, and it is why Escape-to-close is
            //    a NAMED verification step for this task rather than
            //    an assumption.
            //
            //    motion-lint's QML raw-value check is anchored on a
            //    lowercase `duration:` and the camel-cased
            //    `highlightMoveDuration` property name never matches
            //    it — a future edit dropping this back to a literal
            //    would pass every gate in this repo silently. This
            //    binding is a source assertion for exactly that
            //    reason. ─────────────────────────────────────────────
            contentItem: ListView {
                id: pagerList
                model: pager.contentModel
                interactive: pager.interactive
                currentIndex: pager.currentIndex
                focus: false

                spacing: pager.spacing
                orientation: pager.orientation
                snapMode: ListView.SnapOneItem
                boundsBehavior: Flickable.StopAtBounds

                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: 0
                preferredHighlightEnd: 0
                highlightMoveDuration: AppearanceStyle.homeComputer ? 0 : Motion.standardDuration
                maximumFlickVelocity: 4 * (pager.orientation === Qt.Horizontal ? width : height)

                keyNavigationEnabled: false
            }

            Item {
                id: historyRegion

                // Page 0 of the pager above (quick task 260819-6oy). ALL
                // of this Item's own anchors were dropped here — SwipeView
                // sizes its own pages, and leaving anchors on a page
                // fights that sizing. The former leftMargin/rightMargin/
                // bottomMargin/clip moved UP onto the pager itself (see
                // its own declaration above), so the rendered box is
                // byte-identical to before this task. This Item's own
                // children keep their existing anchors.centerIn: parent /
                // anchors.fill: parent and are unaffected by the anchor
                // removal.

                // ── Empty state (D-19-22) — illustration cross-fades in above
                //    the headline, tinted to BarRoles.accent via
                //    QtQuick.Effects.MultiEffect (colorization: 1) — the exact
                //    12-line Colouriser mechanism Caelestia uses, confirmed
                //    installed on this host. The footer stays pinned and
                //    unchanged in this state (it is a sibling of this region,
                //    never nested inside it). ─────────────────────────────────
                Column {
                    id: emptyState
                    anchors.centerIn: parent
                    spacing: Design.spacingMd

                    visible: NotifServer.history.length === 0

                    Item {
                        id: emptyIllustrationHost
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Design.notifCentrePictureHeight
                        height: Design.notifCentrePictureHeight

                        readonly property string _overridePath: Quickshell.env("HOME") + "/.local/state/quickshell/notif-centre-picture.png"
                        // Graceful degradation, unchanged in shape since round
                        // 6: the override counts only once it has genuinely
                        // finished loading (Image.Ready). An absent file
                        // reports Image.Error/Image.Null and this falls
                        // straight through to the bundled glyph — never a
                        // blank gap or a broken-texture flash.
                        readonly property bool _hasOverride: emptyIllustrationOverride.status === Image.Ready

                        Image {
                            id: emptyIllustrationOverride
                            anchors.fill: parent
                            source: "file://" + emptyIllustrationHost._overridePath
                            // Rendered directly — no `layer.enabled`, no
                            // MultiEffect in its path — so the user's own
                            // colours survive (see note 2 above).
                            fillMode: Image.PreserveAspectFit
                            visible: emptyIllustrationHost._hasOverride
                            asynchronous: true
                            cache: false
                            smooth: true
                        }
                        Image {
                            id: emptyIllustrationSource
                            anchors.fill: parent
                            source: "../../assets/notif-empty.svg"
                            fillMode: Image.PreserveAspectFit
                            // See DashboardTab.qml/MediaTab.qml's own recorded
                            // finding: an invisible source item with no
                            // `layer.enabled` produces no paint node at all, so
                            // the MultiEffect below would read an empty texture.
                            visible: false
                            layer.enabled: true
                            smooth: true
                            sourceSize.width: emptyIllustrationHost.width
                            sourceSize.height: emptyIllustrationHost.height
                        }
                        MultiEffect {
                            anchors.fill: parent
                            source: emptyIllustrationSource
                            visible: !emptyIllustrationHost._hasOverride
                            colorization: 1.0
                            colorizationColor: BarStyle.styled ? BarRoles.shapeAccent : BarRoles.accent
                        }
                    }

                    ShellText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "All up to date!"
                        textFormat: Text.PlainText
                        fontRole: "heading"
                        font.pixelSize: Design.fontHeading
                        font.weight: Design.weightEmphasis
                        color: BarRoles.notifSurfaceFg
                    }
                }

                // ── Grouped history list (Task 2) — a ListView over
                //    `centreWindow.groupedHistory`, newest-activity-first
                //    (D-19-27). Each delegate is a pure-view `NotifGroup`,
                //    receiving this window's own expand map and shared clock
                //    and emitting signals back for every mutation, rather than
                //    writing `NotifServer.history` itself. ───────────────────
                //
                // ── Gap-closure fix (GATE-02 crash) ─────────────────────────
                // The window itself is always mounted (D-19-14 — history/DND
                // must not depend on it), but this list's own DELEGATES do not
                // need to exist while the surface is closed. The model below
                // is now gated on `centreWindow.visible`: while closed it is a
                // fixed empty array, so no `NotifGroup` delegate — and none of
                // its own nested per-row/per-action Repeaters — is ever
                // instantiated in the background. Before this fix, a
                // notification arriving at ANY time (the centre need not be
                // open, need not even have been opened once this session)
                // regenerated this ListView's delegates unconditionally,
                // which is what turned an unrelated bell-tooltip hover into a
                // crash: the nested Repeater regeneration this triggered ran
                // concurrently with the tooltip's own incubation. Gating here
                // does not delay content — `visible` already flips true the
                // instant the open animation starts, well before the slide
                // finishes.
                Rectangle {
                    id: mailColumns
                    visible: homeRail.visible
                    height: visible ? 26 : 0
                    width: parent.width
                    color: Colours.surfaceVariant
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 53
                        ShellText {
                            Layout.fillWidth: true
                            text: "From / Subject"
                            fontRole: "heading"
                            font.pixelSize: 15
                            color: Colours.onSurface
                        }
                        ShellText {
                            text: "Received"
                            fontRole: "heading"
                            font.pixelSize: 15
                            color: Colours.onSurface
                        }
                    }
                }
                ListView {
                    id: historyList
                    onMovementEnded: {
                        const i = indexAt(1, contentY + 1);
                        if (i >= 0) NotifServer.historyAnchor = centreWindow.groupedHistory[i].appName;
                    }
                    onCountChanged: if (count && NotifServer.historyAnchor && !restored) Qt.callLater(restoreAnchor)
                    property bool restored: false
                    function restoreAnchor() {
                        if (!count || restored) return;
                        restored = true;
                        const i = centreWindow.groupedHistory.findIndex(g => g.appName === NotifServer.historyAnchor);
                        if (i >= 0) positionViewAtIndex(i, ListView.Beginning);
                    }
                    anchors { top: mailColumns.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
                    model: centreWindow.visible && !centreWindow.recent ? centreWindow.groupedHistory : []
                    spacing: AppearanceStyle.mac ? Design.spacingMd : Design.spacingSm
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: NotifGroup {
                        width: historyList.width
                        groupData: modelData
                        viewportTop: historyList.contentY - y
                        viewportBottom: viewportTop + (pager.currentIndex === 0 ? historyList.height : 0)
                        expanded: !!centreWindow.expandedApps[modelData.appName]
                        nowMs: centreWindow._sharedClockNow
                        onToggleExpandRequested: centreWindow.toggleGroupExpanded(modelData.appName)
                        onClearNotificationRequested: key => NotifServer.clearOne(key)
                        onClearGroupRequested: appName => NotifServer.clearGroup(appName)
                    }
                }
                // Scroll indicator (quick task 260828-pol). Sibling of the view,
                // never a child: a Flickable/ListView appends Item children to its
                // scrolled contentItem, so a bar declared inside scrolls away.
                ThemedScrollBar {
                    flickable: historyList
                }
            }

            // ── News tab — page 1 of the pager (quick task
            //    260819-6oy). Neither page goes behind a Loader,
            //    unlike Dashboard's four tabs: each page's real cost
            //    is already gated at its own data source — the
            //    history ListView's model is gated on
            //    centreWindow.visible, and NewsBackend is gated on
            //    centreOpen. A Loader would add a destroy/recreate
            //    cycle on every tab switch that the list's scroll
            //    position would pay for, and buy nothing.
            //
            //    A horizontal pager is safe over the history page
            //    because the centre's history rows carry NO
            //    horizontal drag gesture — NotifGroup.qml:705-711
            //    records the deliberate choice of an explicit close
            //    glyph over swipe-to-dismiss, precisely because a
            //    swipe "would fight the list's own vertical scroll".
            //    A future reader adding swipe-to-dismiss to the
            //    centre needs to find this note first. ──────────────
            NewsPane {
                newsBackend: centreWindow.newsBackend
            }
            Flickable {
                clip: true
                contentHeight: controlsLoader.height
                boundsBehavior: Flickable.StopAtBounds
                Loader {
                    id: controlsLoader
                    width: parent.width
                    active: centreWindow.visible && pager.currentIndex === 2
                    sourceComponent: CentreFooter {
                        audioBackend: centreWindow.audioBackend
                        wifiBackend: centreWindow.wifiBackend
                        bluetoothBackend: centreWindow.bluetoothBackend
                        onPanelRequested: name => centreWindow.panelRequested(name)
                    }
                }
            }
        }
        Row {
            id: navigation
            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 14 }
            spacing: 6
            HomeBevel {
                visible: homeRail.visible
                width: Math.max(0, content.width - 32)
                height: 27
                inset: true
                face: Colours.surface
                ShellText {
                    anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                    text: pager.currentIndex === 0
                        ? NotifServer.history.length + (NotifServer.history.length === 1 ? " message" : " messages")
                        : pager.currentIndex === 1 ? "News feeds" : "System controls"
                    fontRole: "readout"
                    font.pixelSize: 15
                    color: Colours.onSurfaceVariant
                }
            }
            Repeater {
                model: ["Inbox", "News", "Controls"]
                InboxButton {
                    required property int index
                    required property string modelData
                    visible: !homeRail.visible
                    label: modelData
                    glyph: ["inbox", "newspaper", "tune"][index]
                    selected: pager.currentIndex === index
                    onClicked: content.selectFolder(index)
                }
            }
        }
    }
}
