// Dashboard.qml — the dashboard drawer's tracer surface (Phase 14 Plan 01,
// DASH-01/DASH-08), now the pager host (Phase 14 Plan 03, DASH-02). This is
// the whole "Super+D summons the drawer" path's production surface, not a
// prototype: the PanelWindow this file creates is the one plans
// 14-04..14-09 build their tab content inside, `quickshell-dashboard`
// is the namespace Phases 15/16 inherit by naming their own surfaces
// `quickshell-<surface>` (D-42), and the constants declared on this window
// root are read by every later widget rather than re-declared.
//
// Layer posture, focus mechanics and dismiss wiring are reused VERBATIM from
// ScreencopyProbe.qml/Probe.qml's QS-02-proven combination (WlrKeyboardFocus.
// OnDemand + HyprlandFocusGrab bound to this window) — this closes D-12's
// named research item with a live result, not a prediction. Single instance,
// no per-screen `Variants` fan-out: QS-03's per-screen mounting gap is an
// accepted permanent limitation on this quickshell 0.3.0-2 build (D-13,
// PROJECT.md), and D-14 does not ask for a multi-monitor summon here.
//
// Geometry (D-01/D-02/D-03/D-04 — D-02/D-04 SUPERSEDED 2026-07-29 at this
// plan's render gate, see 14-03-SUMMARY.md's Deviations): only anchors.top
// is set, so the compositor centres the window horizontally; exclusiveZone 0
// + ExclusionMode.Normal mean the drawer reserves nothing but still respects
// the bar's own reservation, landing flush below it with zero per-layout
// offset logic.
//
// D-02/D-04 originally locked one uniform 850x860 frame identical on every
// tab. The render gate's human sign-off rejected that outright: the user
// asked for a wider, shorter baseline AND genuine per-tab dynamic
// proportions, following the Caelestia dashboard's content-driven sizing
// convention (D-02's own text already flagged widening as "a one-constant
// change" — this goes further and makes BOTH axes a function of whichever
// tab is current, animated on a resize whenever the tab changes). See the
// `drawerWidth`/`drawerHeight` block below for the mechanism.
//
// ── Pager (Plan 14-03, DASH-02, D-15..D-19) ────────────────────────────
// A header `TabBar` synced one-way FROM a four-pane `SwipeView` — the
// pager is the single source of truth for which tab is showing (D-16);
// every header visual reads `pager.currentIndex`/`swipeProgress`, never a
// `checked` state the header holds independently. `QtQuick.Controls`
// (Basic style) is imported, deliberately NOT
// `QtQuick.Controls.Material` — Qt's Material palette is not
// `Colours.qml`, and this drawer's whole premise is that `Colours.qml` is
// the only colour source, so every pager/header visual below is
// overridden with a token-driven item instead of Qt's stock styling.
// `import "dashboard"` resolves the nine types Plan 14-03's Task 1
// registered in modules/dashboard/qmldir.
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "bar"
import "dashboard"
import "security"

PanelWindow {
    id: dashboardWindow
    property bool transferringOutput: false

    // Emitted on every dismissal path (Super+D toggle, Esc, click-outside,
    // focus-loss). shell.qml's dashboardLoader listens for this to
    // deactivate itself, which destroys the wl_surface (D-14) rather than
    // merely hiding it.
    signal dismissRequested()
    // 15-07 — the relay-up half of the tile chevron's summon path. The
    // drawer inspects nothing and decides nothing here; it only forwards
    // what dashboardTabLoader's own onPanelRequested handler re-emits.
    // shell.qml's handler on this Dashboard {} instance is the ONLY place
    // this becomes a summon (see <binding_corrections> / Flagged
    // Assumption 2).
    signal panelRequested(string name)
    property int questDetailsTab: -1
    property var questRail: null
    readonly property bool questAttached: AppearanceStyle.pixel
    readonly property bool fromBottom: BarStyle.bottomBar || questAttached

    // ── Animated dismiss (quick task 260818-nwo) ────────────────────────
    // Reported: the dismiss reads as too slow. Measured: the surface itself
    // unmaps in ~40ms, so the lag is not the teardown — it is that the panel
    // sat perfectly still while the compositor faded it. The layer rule had
    // to become `fade` (a full-screen surface has no edge to slide from), and
    // a fade with no motion under it always reads slower than the slide it
    // replaced, at any duration.
    //
    // So the exit gets real motion, as the mirror of the entrance: the panel
    // travels back up and fades while the compositor fades the surface out
    // underneath it. Same shape as PowerMenu._beginDismiss (:420) — guard,
    // run the exit, and only emit the real dismissRequested() once the
    // animation has finished, so shell.qml never destroys the drawer with a
    // frame of exit still on screen.
    //
    // SUPERSEDED BY OPERATOR ROUND 9 (quick task 260823-9ak). This used to
    // read: "Timed on `emphasized-out`, not `emphasized-in`: exits are meant
    // to be quicker than entrances, which is the whole reason the motion
    // language carries two separate token pairs." The operator asked
    // instead that the dismiss be a REVERSE of the spawn, so the exit now
    // runs the entrance's own duration on the entrance's own easing
    // MIRRORED — see the `Behavior on y`/`Behavior on opacity` pair below
    // and Motion.qml's `spatialInReverseEasing` note. The out pair is still
    // the right default for surfaces that have not been asked to mirror;
    // it is simply no longer what this drawer uses.
    // ── Constant-speed tab resize (quick task 260818-nwo) ───────────────
    // Reported and then MEASURED: tab transitions were not uniform in speed.
    // Every transition animated over the same fixed Motion.standardDuration
    // (250ms) while the distances differ enormously — settled sizes are
    // Dashboard 760x826, Media 760x439, Performance 1040x448, Weather 760x502,
    // so adjacent transitions travel 387px, ~280px and ~285px, and the height
    // alone ranges from 387px down to 9px. Fixed duration over variable
    // distance means speed varies by up to 43x (1548 px/s vs 36 px/s), which
    // is exactly what "some tabs fall faster than others" looks like.
    //
    // The duration is now derived from the distance, so px/ms is constant.
    // CLAMPED to the motion language's own emphasized-out..emphasized-in range
    // (187..375ms) rather than left unbounded: a strictly constant speed would
    // render the 9px Media->Performance height change in ~7ms (indistinguish-
    // able from a jump) and let a large change run past any duration the token
    // set sanctions. Within the clamp the speed is constant; at the extremes
    // it is bounded, which is the deliberate trade.
    //
    // The reference speed is expressed as a distance PER TOKEN, not as a
    // literal ms figure, so the motion-scale axis (off/reduced/normal/lively)
    // still governs it: at scale 'lively' standardDuration is 250ms and a
    // 320px move takes exactly that; halve the scale and every transition
    // speeds up with everything else in the shell.
    readonly property real _resizeReferenceDistance: 320
    readonly property real _resizeSpeedPxPerMs: _resizeReferenceDistance / Motion.standardDuration

    // `_resizeFrom*` is the size the CURRENT animation started from. It is
    // committed only when an animation finishes, which is what keeps
    // `_resizeDuration` constant for the whole flight: during the animation
    // neither the target nor the origin changes, so the binding does not
    // re-evaluate and the running NumberAnimation is never re-timed
    // mid-flight (which would distort its easing).
    property real _resizeFromW: 0
    property real _resizeFromH: 0
    function _commitResizeOrigin() {
        dashboardWindow._resizeFromW = panel.width;
        dashboardWindow._resizeFromH = panel.height;
    }
    readonly property int _resizeDuration: {
        var dw = dashboardWindow.drawerWidth - dashboardWindow._resizeFromW;
        var dh = dashboardWindow.drawerHeight - dashboardWindow._resizeFromH;
        var dist = Math.sqrt(dw * dw + dh * dh);
        var raw = dist / dashboardWindow._resizeSpeedPxPerMs;
        return Math.round(Math.max(Motion.emphasizedOutDuration,
                                   Math.min(Motion.emphasizedInDuration, raw)));
    }

    // ── HOVER-SUMMON DISMISSAL (operator round 12) ──────────────────────
    // Set by shell.qml immediately BEFORE this drawer's loader is
    // activated, so the value is already correct by the time the component
    // is constructed. Only the bulge-hover path sets it true; every
    // keyboard and IPC summon leaves it false, which is the operator's
    // decision — Super+D with the pointer parked mid-screen opens a panel
    // the pointer is already outside of, and an unconditional rule would
    // close it inside the grace period.
    property bool hoverSummoned: false

    // SNAPSHOT, not the live property. The drawer is built fresh on every
    // summon (D-14), so construction IS the open event and this captures
    // the summon's own provenance. A live read could be flipped later by an
    // unrelated summon of the OTHER panel and retro-arm this one.
    property bool _hoverArmEligible: false

    // Arm-on-entry: nothing dismisses until the pointer has actually been
    // inside the drawer once, so travelling toward it can never close it —
    // including across the wide gap Brackets leaves between a corner and
    // the floating panel.
    property bool _pointerHasEntered: false

    // The snapshot and the idle timer are started from the shell root's
    // SINGLE Component.onCompleted further down — a second handler on the
    // same object is a duplicate signal handler and QML rejects it.

    // Leaving after at least one entry.
    Timer {
        id: hoverLeaveTimer
        interval: Design.drawerHoverLeaveGraceMs
        repeat: false
        onTriggered: dashboardWindow._beginDismiss()
    }

    // The abandoned peek: hover-summoned, never entered, pointer elsewhere.
    Timer {
        id: hoverIdleTimer
        interval: Design.drawerHoverIdleDismissMs
        repeat: false
        onTriggered: dashboardWindow._beginDismiss()
    }

    function _onDrawerHoverChanged(inside: bool): void {
        if (!dashboardWindow._hoverArmEligible)
            return;
        if (inside) {
            dashboardWindow._pointerHasEntered = true;
            hoverIdleTimer.stop();
            hoverLeaveTimer.stop();
            return;
        }
        // Only a genuine exit AFTER an entry arms the dismissal; an exit
        // that happens before the pointer ever arrived is the travel case
        // and the idle timer already covers it.
        if (dashboardWindow._pointerHasEntered)
            hoverLeaveTimer.restart();
    }

    property bool _dismissing: false
    function _beginDismiss() {
        // Whatever dismisses this drawer, stop both timers first — a
        // pending one firing into an already-dismissing window would call
        // through a second time. `_beginDismiss` guards itself, but the
        // timers are cheaper to stop than to reason about.
        hoverLeaveTimer.stop();
        hoverIdleTimer.stop();
        if (dashboardWindow._dismissing)
            return;
        dashboardWindow._dismissing = true;
        panel.opened = false;
        exitTimer.start();
    }
    // Teardown timer — must OUTLAST the exit animation, or the loader
    // destroys the wl_surface mid-slide. A time-reversed exit runs for
    // exactly as long as the entrance it reverses, so this is the max of
    // the two ENTRANCE durations (operator round 9). It read
    // `emphasizedOutDuration` — 150ms — which would now sever the 450ms
    // reversed slide at a third of its travel.
    Timer {
        id: exitTimer
        interval: Motion.motionEnabled ? Motion.spatialOutDuration : 0
        repeat: false
        onTriggered: dashboardWindow.dismissRequested()
    }

    // ── Layer posture: FULL-SCREEN surface, panel positioned in QML ─────
    // (quick task 260818-nwo — the weather-tab jitter root cause.)
    //
    // This used to be `anchors.top: true` alone, which makes the compositor
    // horizontally centre the surface. That is what caused the jitter, and
    // it took three attempts to find because the first two looked inside the
    // tab: with a compositor-centred surface, ANY width change drags the
    // whole surface sideways, and every pixel painted inside it goes along.
    //
    // Measured on the live session (7210 samples of `hyprctl layers`,
    // committed as drawer-geometry-trace.txt): Performance is 1040 wide and
    // Weather is 760, so switching between them moved the surface
    // x = 875 -> 735. That is exactly 140px = the 280px width delta halved,
    // confirming compositor centring rather than anything in the QML. Worse,
    // the centring is not applied atomically: the invariant `2x + w` (which
    // must equal the 2510px available span) held at rest but swung
    // 2416..2599 mid-animation, with the per-frame off-centre error
    // oscillating +5.5, 0, +11, +9.5, +8, -0.5, ... — a back-and-forth
    // wobble on top of the slide. That oscillation IS the reported jitter,
    // which is why it only ever appeared on the Performance<->Weather pair:
    // every other tab pair shares the 760 floor width, so the surface never
    // resizes and never moves.
    //
    // The fix is the reference-shell convention (research/FEATURES.md:97 —
    // end-4 uses "a true full-screen overlay, PanelWindow spanning the
    // output, not an inline popout") and is already shipped once in this
    // repo: PowerMenu.qml:184-207. The surface now spans the output and
    // NEVER resizes, so the compositor has nothing to re-centre; the drawer
    // rectangle is a plain QML Item (`panel` below) that carries the size
    // animation and is centred by QML, which moves position and size in the
    // same frame.
    //
    // `exclusionMode` stays Normal (NOT PowerMenu's Ignore): this drawer
    // must still sit clear of the bar's reserved zone, and Normal is what
    // makes the compositor hand back the 2510px span the panel centres in —
    // so the panel's resting x is unchanged at 875.
    // ── REVISION (same task, after the first full-screen attempt) ───────
    // The first cut anchored all four edges. That fixed the jitter but cost
    // three things, all reported back immediately:
    //   1. `animation = "slide"` (windowrules.lua) slid the drawer up from
    //      the BOTTOM. A slide needs an unambiguous anchored edge to slide
    //      from; with all four anchored there is none, so the compositor
    //      picked one — not the top-edge dropdown this drawer is supposed to
    //      have.
    //   2. The surface grew from 760x439 to 2510x1430, so the compositor was
    //      blurring and compositing a full-screen surface every frame while
    //      the drawer was open. Worst on the heaviest tab.
    //   3. (Separately: nothing clipped the pager any more — see `panel`.)
    //
    // Anchoring top+left+right instead keeps the property that actually
    // fixed the jitter — the surface's WIDTH never changes, so the compositor
    // never re-centres it — while giving back both of the above:
    //   * a real top edge to slide from, so "slide" is a dropdown again;
    //   * a surface only as tall as the drawer, not the whole screen.
    // The height still animates, which is harmless: `anchors.top` pins the
    // top edge, so growth extends downward and nothing moves sideways or up.
    // ── REVISION 2 — the surface must never resize AT ALL ───────────────
    // Revision 1 anchored top+left+right so `slide` would have a top edge to
    // drop from. Width stayed fixed (verified: w=2510, x=0 on every tab), so
    // the compositor never re-centred — but the jitter came straight back,
    // because HEIGHT then animated, and an animating layer surface is
    // re-configured, re-buffered and re-rendered every single frame.
    //
    // Measured: revision 1 gave w=2510 constant with h=502 vs 439 per tab —
    // so the returning jitter was NOT re-centring (x never moved). The one
    // property the jitter-free version had and revision 1 gave up is simply:
    // the surface never changed size on any axis.
    //
    // So: all four edges, fixed extent, zero resizes for the surface's whole
    // lifetime. EVERY motion — the drop-down entrance and the per-tab resize
    // — happens inside QML, on `panel`, where it is a scene-graph transform
    // rather than a Wayland reconfigure. That is what the reference shells do
    // and what PowerMenu.qml already does here.
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    property Bar hostBar: null
    property Item paperButton: null
    property bool edgeBarPanelsAttach: false

    readonly property bool pacmanAttached: !AppearanceStyle.paper && !BarStyle.styled && edgeBarPanelsAttach
    readonly property bool spineJoined: !!hostBar?.spine && hostBar.barRendered
    readonly property bool sideSpine: spineJoined && hostBar.vertical && !hoverSummoned

    readonly property bool shortQuest: AppearanceStyle.pixel && (screen?.height ?? 720) < 460
    readonly property int drawerInset: AppearanceStyle.pixel ? 14 : spacingLg

    margins.bottom: questAttached ? AppearanceStyle.questRailPopupMargin(Prefs.getValue("bar.rpgBottomBar"),
        exclusionMode === ExclusionMode.Ignore ? 0 : (questRail?.exclusiveZone ?? 0))
        : BarStyle.bottomBar ? BarStyle.bottomGap : 0
    margins.right: BarStyle.windows ? 10 : 0
    margins.top: hostBar?.railMenus || spineJoined ? 0 : paperButton ? 0 : shortQuest ? (hostBar?.barRendered ? hostBar.reservedZoneExtent + hostBar.margins.top + 8 : 8)
        : AppearanceStyle.pixel ? 12 : BarStyle.bottomBar ? 0 : BarStyle.styled ? BarStyle.topMenuMargin(hostBar, spineJoined) : (pacmanAttached ? 0 : 10)

    // ── Dynamic per-tab geometry (D-02/D-04 SUPERSEDED, render-gate
    //    checkpoint feedback 2026-07-29) ───────────────────────────────────
    // `drawerMinWidth`/`drawerMinHeight` are floors, not targets: the
    // header's four icon+label tabs need a minimum width regardless of tab
    // content, and the frame should never collapse below a usable minimum
    // even if some future tab's content turns out tiny.
    // Shared with the top strip's bulge (operator round 7) — see
    // Design.dashboardMinWidth.
    readonly property int drawerMinWidth: AppearanceStyle.homeComputer ? 680 : AppearanceStyle.pixel ? 720 : Design.dashboardMinWidth
    readonly property int drawerMinHeight: AppearanceStyle.pixel ? (pager.currentIndex === 0 ? 440 : 332) : 420

    // Reads whichever tab's Loader is currently active — RESEARCH Pattern 4
    // guarantees exactly one of the four ever holds a live `item` at a time,
    // so there is no ambiguity about which implicit size is "the" active
    // one. Falls back to the floor before the very first Loader has
    // settled. This is metadata-only: it never touches a tab item's own
    // actual rendered geometry — every tab still fills whatever space its
    // Loader gives it via anchors.fill: parent (unchanged from Task 2), so
    // content always matches the frame exactly, including mid-resize.
    // `implicitWidth`/`implicitHeight` on the four tab types is the D-04
    // prohibition deliberately reversed: 14-04..14-07 will replace today's
    // placeholder numbers with a value derived from each tab's own real
    // layout once built.
    readonly property real activeContentWidth: {
        if (dashboardTabLoader.item) return dashboardTabLoader.item.implicitWidth;
        if (mediaTabLoader.item) return mediaTabLoader.item.implicitWidth;
        if (performanceTabLoader.item) return performanceTabLoader.item.implicitWidth;
        if (weatherTabLoader.item) return weatherTabLoader.item.implicitWidth;
        if (securityTabLoader.item) return securityTabLoader.item.implicitWidth;
        return drawerMinWidth;
    }
    readonly property real activeContentHeight: {
        if (dashboardTabLoader.item) return dashboardTabLoader.item.implicitHeight;
        if (mediaTabLoader.item) return mediaTabLoader.item.implicitHeight;
        if (performanceTabLoader.item) return performanceTabLoader.item.implicitHeight;
        if (weatherTabLoader.item) return weatherTabLoader.item.implicitHeight;
        if (securityTabLoader.item) return securityTabLoader.item.implicitHeight;
        return drawerMinHeight - tabBarHeight;
    }

    // `content`'s anchors.margins (spacingLg on all four sides) plus the
    // fixed tabBarHeight header are added back on top of the active tab's
    // own desired content size to get the WHOLE window's target size — this
    // is exactly why the pager (anchored top: header.bottom, bottom:
    // parent.bottom, inside content) always ends up exactly
    // activeContentHeight tall: window height minus 2*spacingLg minus
    // tabBarHeight equals activeContentHeight by construction, and every
    // header-derived measurement (tab button width, indicator geometry)
    // already reads off `header.width` reactively, so nothing downstream
    // needed a change to follow this resize.
    readonly property real drawerWidth: Math.min(
        Math.max(280, (screen?.width || Quickshell.screens[0]?.width || drawerMinWidth) - drawerInset * 2
            - (spineJoined && hostBar.vertical ? hostBar.reservedZoneExtent + hostBar.frameInset : 0)),
        Math.max(drawerMinWidth, activeContentWidth + drawerInset * 2))
    readonly property real drawerHeight: Math.max(drawerMinHeight, tabBarHeight + activeContentHeight + drawerInset * 2)
    // No implicitWidth/implicitHeight: the surface takes its extent from the
    // four anchors and never resizes. `panel` carries both size animations.

    // The width a tab's own root WILL have once the frame settles, published
    // for tabs that must lay their content out at the destination size rather
    // than at whatever the frame happens to be mid-animation.
    //
    // `drawerWidth` is the un-animated TARGET (`implicitWidth` is the animated
    // follower of it), and `activeContentWidth` switches to the incoming tab's
    // hint the instant `currentIndex` changes — so this value is already
    // correct on the transition's first frame. The `- spacingLg * 2` mirrors
    // the `content` item's own margins, which is the single inset between this
    // window and the pager the tab loaders sit in.
    //
    // Added for the Weather tab's entrance jitter; see WeatherTab.qml's
    // `contentColumn` note for the failure it fixes. Any tab may opt in, but
    // only WeatherTab does today — a tab that ignores it keeps the previous
    // fill-the-animating-frame behaviour unchanged.
    readonly property real settledPaneWidth: drawerWidth - drawerInset * 2

    // The height counterpart, added by quick task 260818-nwo — the axis
    // WeatherTab.qml's own entrance-jitter note deliberately left tracking
    // the animating frame ("changing one axis at a time keeps this
    // reviewable"). Same derivation as `settledPaneWidth`, from the same
    // un-animated target: the pager sits below the fixed-height header and
    // inside `content`'s margins, so this is exactly the height a tab's root
    // will have once the frame settles.
    //
    // No binding loop: every band in WeatherTab self-sizes from its own
    // content (`heroInner.height`, `hourColumnsRow.height`,
    // `dayColumnsRow.height`, `root.separatorHeight`) and none reads
    // `parent.height`, so a tab's `implicitHeight` — which feeds
    // `activeContentHeight` -> `drawerHeight` -> this value — never depends
    // on the height handed back to it. Verified by reading every band's
    // height binding before adding this, not assumed from the width case.
    readonly property real settledPaneHeight: drawerHeight - tabBarHeight - drawerInset * 2

    // Animated on the SAME token pair, triggered by the SAME event
    // (pager.currentIndex changing), as the pager's own highlightMoveDuration
    // content transition below — so the frame and the content it holds
    // settle together rather than reading as two separate motions. Respects
    // the motion-scale axis exactly like every other Behavior in this file
    // (off/reduced/normal/lively via Motion.motionEnabled/standardDuration/
    // standardEasing).

    // Reserve nothing (D-03/D-08/D-43): the drawer holds zero exclusive
    // zone on any edge the bar reserves, but ExclusionMode.Normal means it
    // still respects what the bar already reserves, so the compositor
    // places the drawer flush below the bar automatically.
    exclusiveZone: 0
    exclusionMode: shortQuest ? ExclusionMode.Ignore : ExclusionMode.Normal
    mask: questRail ? questInputMask : null
    QuestMenuMask {
        id: questInputMask
        surface: dashboardWindow
        rail: dashboardWindow.questRail
    }

    // ── Layer posture (D-42/D-43) — the namespace scheme Phases 15/16
    //    inherit by naming their own surfaces `quickshell-<surface>`. ─────
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-dashboard"
    WlrLayershell.keyboardFocus: (AppearanceStyle.pixel || AppearanceStyle.paper || Compositor.externalWorkspaces || BarStyle.bottomBar) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

    // Leave the desktop visible around the drawer.
    color: "transparent"

    // ── Drawer-family constants (D-06 8dp spacing scale + 14-UI-SPEC.md's
    //    four-role type scale), declared exactly once here — plans
    //    14-03..14-08 read them off `dashboardWindow` instead of
    //    re-declaring their own. ──────────────────────────────────────────
    readonly property int spacingXs: Design.spacingXs
    readonly property int spacingSm: Design.spacingSm
    readonly property int spacingMd: Design.spacingMd
    readonly property int spacingLg: Design.spacingLg
    readonly property int spacingXl: Design.spacingXl

    readonly property int fontDisplay: Design.fontDisplay
    readonly property int fontHeading: Design.fontHeading
    readonly property int fontBody: Design.fontBody
    readonly property int fontLabel: Design.fontLabel
    readonly property int weightDisplay: Design.weightDisplay
    readonly property int weightEmphasis: Design.weightEmphasis
    readonly property int weightBody: Design.weightBody
    readonly property real lineHeightTight: 1.2
    readonly property real lineHeightNormal: 1.5

    readonly property int pacmanTopRadius: pacmanAttached ? 0 : Design.popoutCornerRadius
    readonly property color tabAccent: BarStyle.styled ? BarRoles.shapeAccent : Colours.primary

    // ── Pager & tab constants (D-15..D-19, Task 2) — declared beside the
    //    constants above so wave-3/wave-4 plans read them from one place.
    //    ─────────────────────────────────────────────────────────────────
    // Derived, NOT a literal (quick task 260827-np1): the Security tab
    // (plate D1) is added/removed at runtime from `security.showDashboardTab`,
    // and this feeds swipe clamping, keyboard nav and the header's
    // per-cell width math. A hardcoded 4 would leave a fifth tab
    // unreachable by swipe and half-width in the header.
    readonly property int tabCount: tabModel.count
    // D-15's fixed order: Dashboard, Media, Performance, Weather.
    readonly property int tabIndexDashboard: 0
    readonly property int tabIndexMedia: 1
    readonly property int tabIndexPerformance: 2
    readonly property int tabIndexWeather: 3
    // Appended last on purpose: inserting Security anywhere else would
    // renumber Media/Performance/Weather and silently repoint every
    // `pager.currentIndex === tabIndexX` comparison in this file.
    readonly property int tabIndexSecurity: 4

    // Reactive pref mirror (quick task 260827-np1). Prefs exposes NO
    // change signal: `getValue()` reads `_data`, which `setValue()`
    // reassigns wholesale rather than mutating in place, so a BINDING
    // over getValue re-evaluates on every write while a `Connections`
    // on an invented `valuesChanged` would silently never fire. This is
    // the same shape Screensaver.qml uses for `screensaver.style`.
    readonly property bool showSecurityTab: Prefs.getValue("security.showDashboardTab") === true
    onShowSecurityTabChanged: tabModel._syncSecurityTab()
    // MD3 primary-tab height for an icon-plus-label tab.
    // ── Per-tab layout selection (quick task 260826-rfy) ────────────────
    // The Dashboard and Performance panes each have more than one layout;
    // these two read the operator's pick. Resolved HERE, at the Loaders,
    // rather than inside the tab files, so a layout file knows nothing about
    // being one of several and can be added or dropped without editing its
    // siblings.
    //
    // An unrecognised value falls through to the `default:` branch below
    // rather than leaving `sourceComponent` undefined — a hand-edited
    // prefs.json therefore cannot blank a pane.
    readonly property string dashLayout: AppearanceStyle.pixel ? "lanes" : Prefs.getValue("dashboard.layout.dash")
    readonly property string performanceLayout: Prefs.getValue("dashboard.layout.performance")

    readonly property int tabBarHeight: shortQuest ? 76 : AppearanceStyle.pixel ? 100 : AppearanceStyle.homeComputer ? 87 : AppearanceStyle.paper ? 114 : 64
    // MD3 primary-tab active-indicator thickness.
    readonly property int tabIndicatorHeight: 3
    readonly property int iconSizeMd: Design.iconSizeMd
    // Exact installed family string per 14-02-SUMMARY.md's Material
    // Symbols Rounded registration.
    readonly property string symbolFontFamily: Design.symbolFontFamily

    // Continuous swipe position across the four tabs (0..tabCount-1) —
    // derived from pagerList's own contentX/width so it tracks a drag AND
    // an animated tap/arrow move for free, since both animate the same
    // contentX. This is what lets the header indicator track the drag
    // continuously instead of jumping on commit (D-16).
    readonly property real swipeProgress: {
        if (pagerList.width <= 0)
            return 0;
        var raw = pagerList.contentX / pagerList.width;
        return Math.max(0, Math.min(dashboardWindow.tabCount - 1, raw));
    }

    // ── Shell-root tab memory + shared backend contract (D-14) ──────────
    // Seeded once from shell.qml's own dashboardTabIndex on summon (an
    // assignment in Component.onCompleted below, never a binding, so a
    // user's swipe is never fought by the seed); tabSelected is emitted on
    // every change so shell.qml can write the index back for the NEXT
    // summon, since the LazyLoader destroys this surface on dismiss.
    property int initialTabIndex: 0
    readonly property alias currentTabIndex: pager.currentIndex
    readonly property bool showsResourceMetrics: currentTabIndex === tabIndexDashboard || currentTabIndex === tabIndexPerformance
    signal tabSelected(int index)

    // ── D-21's entrance cascade (Phase 14 Plan 09) ──────────────────────
    // True for the surface's whole lifetime until consumed once — the
    // drawer is destroyed on dismiss (D-14), so this is re-created true on
    // every summon and the runner below consumes it exactly once. No
    // second guard keyed on tab index or elapsed time: this one flag,
    // cleared before any animation starts (Cascade.qml's own run()), is
    // the entire tab-switch fence.
    property bool cascadeArmed: true

    readonly property Cascade entranceCascade: Cascade {}

    // Wired off each pane's Loader.onLoaded below via Qt.callLater — NOT
    // read synchronously inside onLoaded itself. `pager`'s default
    // currentIndex is 0, so `dashboardTabLoader` (tab 0) always loads
    // synchronously FIRST, during the window's own initial construction,
    // BEFORE `Component.onCompleted` below reassigns `pager.currentIndex`
    // to the remembered `initialTabIndex` — a live-reproduced race: acting
    // inside `onLoaded` itself cascaded tab 0 even when the drawer reopened
    // on a different remembered tab. Deferring the actual read to the next
    // idle tick (`Qt.callLater`) lets `onCompleted`'s reassignment settle
    // first, so this function always inspects `pager.currentIndex` at
    // call time and reads whichever loader is active THEN — the pane
    // that is actually showing, exactly what D-21 asks the cascade to
    // animate. A later real tab switch also fires its own Loader's
    // onLoaded (deferred the same way), but by then `cascadeArmed` (and
    // the runner's own mirrored `armed`) is already false, so `run()` is
    // a no-op — the fence, not a second branch of it.
    function runCascadeForActivePane() {
        if (AppearanceStyle.pixel || AppearanceStyle.paper)
            return;
        var item = null;
        if (pager.currentIndex === dashboardWindow.tabIndexDashboard)
            item = dashboardTabLoader.item;
        else if (pager.currentIndex === dashboardWindow.tabIndexMedia)
            item = mediaTabLoader.item;
        else if (pager.currentIndex === dashboardWindow.tabIndexPerformance)
            item = performanceTabLoader.item;
        else if (pager.currentIndex === dashboardWindow.tabIndexWeather)
            item = weatherTabLoader.item;

        if (!item || !item.cascadeBands)
            return;

        dashboardWindow.entranceCascade.tabIndex = pager.currentIndex;
        dashboardWindow.entranceCascade.bands = item.cascadeBands;
        dashboardWindow.entranceCascade.armed = dashboardWindow.cascadeArmed;
        dashboardWindow.entranceCascade.run();
        dashboardWindow.cascadeArmed = false;
    }

    // Shared instances mounted once at the shell root (shell.qml) and
    // passed in here — declaring them there (not in each wave-3 plan's own
    // file) is what leaves 14-05/14-07 with exactly one file each to touch
    // (see 14-03-PLAN.md's "Scope correction carried by this plan").
    property var mediaBackend: null
    property var weatherBackend: null
    // Round-3 render-gate correction (14-06, defect B): moved here from a
    // local instantiation below — see shell.qml's own `systemResourcesInstance`
    // for why. Same passed-in-property shape as `mediaBackend`/`weatherBackend`
    // immediately above.
    property var systemResources: null
    // 15-07 — the same passed-in-instance shape, threaded straight through
    // to DashboardTab's own toggle-footer. This file never reads any of
    // the three itself; it is the middle of the mount chain.
    property var audioBackend: null
    property var wifiBackend: null
    property var bluetoothBackend: null

    Component.onCompleted: {
        pager.setCurrentIndex(dashboardWindow.initialTabIndex);
        // Operator round 12 — construction IS the open event for this
        // drawer (it is built fresh on every summon, D-14), so this is
        // where the summon's provenance is captured and the abandoned-peek
        // timer starts.
        dashboardWindow._hoverArmEligible = dashboardWindow.hoverSummoned;
        if (dashboardWindow._hoverArmEligible)
            hoverIdleTimer.start();
    }

    SurfaceFocusGrab {
        surface: dashboardWindow
        companion: dashboardWindow.paperButton?.paperBar ?? dashboardWindow.questRail
        onDismissed: dashboardWindow._beginDismiss()
    }

    // ── Dismiss scrim (quick task 260818-nwo) ───────────────────────────
    // Required by the full-screen surface above, and lifted straight from
    // PowerMenu.qml:59-70, which hit and documented this exact regression on
    // 2026-08-15: once the surface spans the output, a click "outside the
    // drawer" lands INSIDE this window, so HyprlandFocusGrab's onCleared —
    // which fires on a focus CHANGE — never sees it and the drawer stops
    // dismissing. An explicit full-surface MouseArea behind the panel closes
    // it deterministically. The grab above is kept for the different case of
    // focus genuinely moving to another surface.
    //
    // Transparent and unpainted: this is an input target only. The drawer is
    // deliberately scrim-less (D-08) and that is unchanged — nothing here
    // dims anything.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: dashboardWindow._beginDismiss()
    }

    // ── The drawer rectangle itself ─────────────────────────────────────
    // Everything that used to fill the window now fills THIS, which is the
    // only thing that resizes. Centred in QML rather than by the compositor,
    // so position and size always update in the same frame — the property
    // the compositor could not give us (see the layer-posture note above).
    SpineJoin {
        visible: dashboardWindow.spineJoined
        vertical: dashboardWindow.sideSpine
        onLeft: !!dashboardWindow.hostBar?.onLeft
        radius: dashboardWindow.hostBar?.dimensions.radius ?? 0
        width: vertical ? panel.width * panel.displayedProgress : panel.width
        height: vertical ? panel.height : panel.height * panel.displayedProgress
        x: vertical && onLeft ? 0 : panel.x
        y: vertical ? panel.y : 0
        flushEnd: vertical
    }
    PaperScroll {
        id: panel
        edge: dashboardWindow.fromBottom ? Qt.BottomEdge : Qt.TopEdge
        width: dashboardWindow.hostBar?.railMenus && parent.width > 0
            ? Math.min(dashboardWindow.drawerWidth, parent.width - 8) : dashboardWindow.drawerWidth
        height: dashboardWindow.height > 0
            ? Math.min(dashboardWindow.drawerHeight, dashboardWindow.height - 8) : dashboardWindow.drawerHeight
        readonly property var placement: dashboardWindow.hostBar?.menuPosition(false, width, height, parent.width, parent.height) ?? null
        anchors.horizontalCenter: placement || dashboardWindow.sideSpine || dashboardWindow.paperButton || BarStyle.windows ? undefined : parent.horizontalCenter
        anchors.left: dashboardWindow.paperButton ? parent.left : undefined
        anchors.leftMargin: dashboardWindow.paperButton
            ? AppearanceStyle.paperPanelLeft(dashboardWindow.paperButton, width, parent.width) : 0
        anchors.right: BarStyle.windows ? parent.right : undefined
        anchors.bottom: dashboardWindow.fromBottom ? parent.bottom : undefined

        // ── Drop-down entrance, in QML (reported: Super+D slid up from the
        //    bottom) ────────────────────────────────────────────────────────
        // With a full-screen surface the compositor's own `slide` has no
        // unambiguous edge to slide from and picked the bottom. Rather than
        // fight it, the layer rule is now `animation = "fade"` — exactly what
        // the equally full-screen PowerMenu uses (windowrules.lua:579) — and
        // the directional motion is done here, where the edge is explicit.
        //
        // The drawer is created fresh by a LazyLoader on every summon (D-14),
        // so `Component.onCompleted` IS the open event; there is no reopen
        // case to reset.
        // ── Hover-summon dismissal probe (operator round 12) ────────────
        // On `panel`, NOT on the window: the surface spans the whole output
        // (x=0 w=2510 measured), so a window-level handler would report
        // "inside" across the entire desktop and never fire. The drawer
        // rectangle is what the operator means by "their bounds".
        //
        // A HoverHandler and nothing else — no TapHandler, no MouseArea, no
        // `acceptedButtons`. The existing full-surface click-to-dismiss
        // MouseArea sits BEHIND this panel and is untouched, and a
        // HoverHandler does not accept presses, so click behaviour inside
        // the drawer is unchanged.
        HoverHandler {
            id: drawerHover
            onHoveredChanged: dashboardWindow._onDrawerHoverChanged(drawerHover.hovered)
        }

        property bool opened: false
        property real revealProgress: opened ? 1 : 0
        readonly property real displayedProgress: Motion.panelProgress(revealProgress)
        progress: displayedProgress
        opacity: scrollEnabled ? 1 : displayedProgress
        Behavior on revealProgress {
            enabled: Motion.motionEnabled
            NumberAnimation {
                duration: dashboardWindow._dismissing ? Motion.spatialOutDuration : Motion.spatialInDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: dashboardWindow._dismissing ? Motion.spatialOutReverseEasing : Motion.spatialInEasing
            }
        }

        readonly property real slideOffset: scrollEnabled ? 0 : Motion.panelOffset(displayedProgress, dashboardWindow.fromBottom ? 1 : -1)
        anchors.bottomMargin: dashboardWindow.fromBottom ? -slideOffset : 0
        x: placement ? placement.x + (dashboardWindow.hostBar.vertical ? slideOffset * (dashboardWindow.hostBar.onLeft ? 1 : -1) : 0)
            : dashboardWindow.sideSpine ? (dashboardWindow.hostBar.onLeft ? -width * (1 - displayedProgress)
            : parent.width - width * displayedProgress) : 0
        y: placement ? placement.y + (!dashboardWindow.hostBar.vertical ? slideOffset * (dashboardWindow.hostBar.bottom ? -1 : 1) : 0)
            : dashboardWindow.sideSpine ? parent.height - height : dashboardWindow.spineJoined ? -height * (1 - displayedProgress)
            : dashboardWindow.fromBottom ? 0 : slideOffset
        Component.onCompleted: {
            dashboardWindow._commitResizeOrigin();
            panel.opened = true;
        }

        // clip — MOVED to `content` below (quick task 260823-9ak, Task 2).
        // See that item's own comment for why: this file's own AttachedCorner
        // instances need to paint OUTSIDE `panel`'s own bounds (R7/GT-7), and
        // a clip set here would silently hide them.

        // quick-260821-swp (R-2): width/height are spatial (size) properties
        // — retargeted onto spatial-move, the same name windowsMove uses on
        // the compositor side for an already-open window's own resize.
        Behavior on width {
            enabled: Motion.motionEnabled
            NumberAnimation {
                duration: dashboardWindow._resizeDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.spatialMoveEasing
                onRunningChanged: if (!running) dashboardWindow._commitResizeOrigin()
            }
        }
        Behavior on height {
            enabled: Motion.motionEnabled
            NumberAnimation {
                duration: dashboardWindow._resizeDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.spatialMoveEasing
                onRunningChanged: if (!running) dashboardWindow._commitResizeOrigin()
            }
        }

    HomeBevel { anchors.fill: parent; visible: AppearanceStyle.homeComputer }
    PaperFrame {
        anchors.fill: parent
        visible: AppearanceStyle.paper
    }

    QuestFrame {
        anchors.fill: parent
        visible: AppearanceStyle.pixel
    }

    Loader {
        anchors.fill: parent
        active: BarStyle.styled && !dashboardWindow.spineJoined && !AppearanceStyle.pixel
        sourceComponent: BarPlate {
            railMenu: !!panel.placement
            openEdge: dashboardWindow.spineJoined
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !AppearanceStyle.pixel && !AppearanceStyle.homeComputer && !AppearanceStyle.paper && !BarStyle.styled
        radius: Design.popoutCornerRadius
        topLeftRadius: dashboardWindow.pacmanTopRadius
        topRightRadius: dashboardWindow.pacmanTopRadius
        border.width: BarStyle.bottomBar ? 1 : 0
        border.color: Qt.alpha(Colours.onSurface, 0.22)
        color: AppearanceStyle.windows && Prefs.getValue("appearance.windowMaterial") !== "liquid-glass"
            ? Colours.surfaceContainer : BarRoles.popoutFill

        Behavior on color {
            enabled: Motion.motionEnabled
            ColorAnimation {
                duration: Motion.colourDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.colourEasing
            }
        }
    }

    // Clip the rim where the Pacman flares connect to the top rail.
    Item {
        id: dashboardBorderClip
        anchors.fill: parent
        anchors.topMargin: dashboardWindow.pacmanAttached ? Design.attachedCornerRadius : 0
        visible: !AppearanceStyle.pixel && !AppearanceStyle.paper && !BarStyle.styled && !BarStyle.bottomBar
        clip: true

        GradientBorder {
            id: dashboardGradientBorder
            active: visible
            y: -dashboardBorderClip.anchors.topMargin
            width: panel.width
            height: panel.height
            borderWidth: Design.borderWidth
            topLeftRadius: dashboardWindow.pacmanTopRadius
            topRightRadius: dashboardWindow.pacmanTopRadius
            bottomLeftRadius: Design.popoutCornerRadius
            bottomRightRadius: Design.popoutCornerRadius
        }
    }

    Repeater {
        model: dashboardWindow.pacmanAttached ? 2 : 0

        delegate: AttachedCorner {
            required property int index
            readonly property bool first: index === 0

            edge: "top"
            side: first ? "left" : "right"
            flareRadius: Design.attachedCornerRadius
            anchors.right: first ? parent.left : undefined
            anchors.left: first ? undefined : parent.right
            anchors.top: parent.top
            fillColour: BarRoles.popoutFill
            borderWidth: Design.borderWidth
            angle: dashboardGradientBorder.startAngle + dashboardGradientBorder.angle
            gradientCentre: Qt.point(panel.width / 2 - x, panel.height / 2 - y)
            gradientHalfDiagonal: Math.sqrt(panel.width * panel.width + panel.height * panel.height) / 2
        }
    }

    // One shared resource reader for PerformanceTab's dials (14-06) and
    // DashboardTab's resources strip (14-08).
    //
    // Round-3 render-gate correction (defect B, "warm cache across opens"):
    // this used to be instantiated HERE, gated on `dashboardWindow.visible`
    // — but this whole window is itself destroyed and rebuilt by shell.qml's
    // LazyLoader on every dismiss (D-14), so an instance mounted here can
    // never hold a "last known reading" across a close/reopen: there is no
    // surviving instance to hold it in. The reader now lives in shell.qml,
    // a sibling of `dashboardLoader` exactly like `MediaBackend`/
    // `WeatherBackend` already are (for the identical reason, stated there),
    // and is threaded in below as the `systemResources` property beside
    // `mediaBackend`/`weatherBackend` — same passed-in-instance shape, no
    // new pattern invented. `drawerOpen` still gates every timer/process in
    // `SystemResources.qml` itself, so D-36's "polling only while the
    // drawer is open" zero-idle doctrine is completely unaffected: only the
    // VALUES now survive dismissal, not the polling.
    //
    // The previous local id was deliberately `sharedSystemResources`, NOT
    // `systemResources` — both DashboardTab.qml and PerformanceTab.qml
    // declare their own `property var systemResources`, and a same-named
    // `systemResources: systemResources` binding below would resolve its RHS
    // to THAT tab's own not-yet-assigned property first (QML's innermost-
    // scope-wins lookup) rather than reaching out to an outer id — a silent
    // self-referencing no-op (live-reproduced once already: PerformanceTab's
    // `hasReader` read `false` forever until fixed). The same hazard applies
    // to `dashboardWindow.systemResources` below just as much as it would to
    // a same-named local id, which is why every reference below is written
    // fully qualified as `dashboardWindow.systemResources`, never a bare
    // `systemResources`.

    // ── Dismiss wiring (D-12/D-13) — Probe.qml/ScreencopyProbe.qml's
    //    existing, QS-02-proven combination reused verbatim: click-outside
    //    and focus-loss both land on the same signal, D-13's
    //    deprecated-blind coexistence rule with zero edits to the (now-
    //    retired) external launcher or the (now-retired) GTK4 power-menu
    //    surface.

    // ── Content root (D-10 Esc dismiss, D-18 clamped arrows) ────────────
    Item {
        id: content
        anchors.fill: parent
        anchors.margins: dashboardWindow.drawerInset
        focus: true

        // clip — moved here from `panel` (quick task 260823-9ak, Task 2,
        // deviation: Rule 1/3). The original comment's own reasoning still
        // holds exactly, unchanged: the pager's off-screen SwipeView pages
        // need clipping to their content bounds, or an incoming page renders
        // outside the drawer before sliding into place. But that reasoning
        // only ever needed THIS item clipped, not the whole `panel` — and
        // clipping `panel` also clips `background`'s own siblings, which is
        // exactly where Task 2's AttachedCorner instances live (R7/GT-7:
        // they must paint outside `panel`'s own bounds). Moving the clip one
        // level down, onto the item that actually owns the pager, keeps the
        // pager's own clipping byte-identical while unblocking the flares.
        clip: true

        Keys.onEscapePressed: {
            if (dashboardWindow.questDetailsTab >= 0) dashboardWindow.questDetailsTab = -1;
            else dashboardWindow._beginDismiss();
        }

        // D-18: arrow keys are keyboard swipes — one spatial model for
        // both inputs — so they route through the same setCurrentIndex
        // the taps/drags do, clamped totally at both ends. At index 0 a
        // Left press and at index 3 a Right press change nothing and wrap
        // nothing.
        Keys.onLeftPressed: pager.setCurrentIndex(Math.max(0, pager.currentIndex - 1))
        Keys.onRightPressed: pager.setCurrentIndex(Math.min(dashboardWindow.tabCount - 1, pager.currentIndex + 1))

        // forceActiveFocus() is required for the key handlers above to
        // actually receive events under WlrKeyboardFocus.OnDemand.
        Component.onCompleted: content.forceActiveFocus()

        // ── Header row (D-16) — the tab bar + active indicator ─────────
        Item {
            id: header
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: dashboardWindow.tabBarHeight

            // Fixed 4-entry model in D-15's order — labels stay short by
            // construction (UI-SPEC dismisses long-text handling for the
            // tab bar precisely because these are fixed and short).
            // Ligature names resolve through Material Symbols' glyph
            // lookup by text (D-28).
            ListModel {
                id: tabModel
                ListElement { label: "Dashboard"; symbol: "dashboard" }
                ListElement { label: "Media"; symbol: "music_note" }
                ListElement { label: "Performance"; symbol: "speed" }
                ListElement { label: "Weather"; symbol: "partly_cloudy_day" }

                // Security (plate D1, quick task 260827-np1) is appended
                // and removed at runtime rather than declared: a
                // ListElement cannot be conditional, and this tab is
                // opt-in via `security.showDashboardTab`. Appended LAST
                // so the four fixed indices above never move.
                function _syncSecurityTab() {
                    var want = !AppearanceStyle.pixel && Prefs.getValue("security.showDashboardTab");
                    var hasIt = tabModel.count > 4;
                    if (want && !hasIt) {
                        tabModel.append({
                            label: "Security",
                            symbol: "security"
                        });
                    } else if (!want && hasIt) {
                        // Leaving the pager parked on a tab that no
                        // longer exists would clamp to a blank pane, so
                        // step back onto the last surviving tab first.
                        if (pager.currentIndex >= 4)
                            pager.setCurrentIndex(3);
                        tabModel.remove(4);
                    }
                }

                Component.onCompleted: tabModel._syncSecurityTab()
            }

            PaperTitle {
                id: paperHeader
                anchors { top: parent.top; left: parent.left; right: parent.right }
                visible: AppearanceStyle.paper
                height: visible ? implicitHeight : 0
                title: "Dashboard"
                onCloseRequested: dashboardWindow._beginDismiss()
            }
            HomeTitle {
                id: homeHeader
                anchors { top: parent.top; left: parent.left; right: parent.right }
                visible: AppearanceStyle.homeComputer
                height: visible ? implicitHeight : 0
                title: "System Console"
                glyph: "terminal"
                closable: true
                onCloseRequested: dashboardWindow._beginDismiss()
            }

            QuestTitleBar {
                id: questHeader
                visible: AppearanceStyle.pixel
                height: visible ? (dashboardWindow.shortQuest ? 40 : implicitHeight) : 0
                anchors { top: parent.top; left: parent.left; right: parent.right }
                title: "Dashboard"
                glyph: "quest_journal"
                onCloseRequested: dashboardWindow._beginDismiss()
            }

            Rectangle {
                visible: AppearanceStyle.pixel
                anchors { left: parent.left; right: parent.right; bottom: questTabs.bottom }
                height: 1
                color: AppearanceStyle.questSeam
            }

            Row {
                id: questTabs
                visible: AppearanceStyle.pixel
                anchors { top: questHeader.bottom; left: parent.left; topMargin: 4 }
                spacing: 4

                Repeater {
                    model: AppearanceStyle.pixel ? tabModel : null
                    delegate: AbstractButton {
                        id: questTab
                        required property int index
                        required property string label
                        required property string symbol
                        readonly property bool selected: index === pager.currentIndex
                        width: Math.min(tabLabel.implicitWidth + 16
                            + (tabIcon.visible ? tabIcon.implicitWidth + titleLine.spacing : 0),
                            (header.width - (dashboardWindow.tabCount - 1) * questTabs.spacing
                                - (questDetails.visible ? questDetails.width + 8 : 0)) / dashboardWindow.tabCount)
                        height: 32
                        Accessible.name: index === 0 ? "Activity" : label
                        Accessible.selected: selected
                        onClicked: pager.setCurrentIndex(index)
                        background: ShellTile {
                            color: questTab.selected ? AppearanceStyle.questFace(AppearanceStyle.questWell, Colours.primary, 0.25)
                                : questTab.hovered ? AppearanceStyle.questCase : AppearanceStyle.questHeader
                            accent: questTab.selected || questTab.visualFocus ? Colours.primary : AppearanceStyle.questSeam
                            Rectangle {
                                visible: questTab.selected
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                anchors.margins: 4
                                anchors.bottomMargin: 1
                                height: 2
                                color: Colours.primary
                            }
                        }
                        contentItem: Item {
                            Row {
                                id: titleLine
                                anchors.centerIn: parent
                                spacing: 5
                                ShellText {
                                    id: tabIcon
                                    visible: header.width >= 480
                                    anchors.verticalCenter: parent.verticalCenter
                                    symbol: questTab.index === 0 ? "quest_journal" : questTab.symbol
                                    font.pixelSize: 18
                                    color: questTab.selected ? Colours.primary : Colours.secondary
                                }
                                ShellText {
                                    id: tabLabel
                                    width: Math.min(implicitWidth, Math.max(0, questTab.width - 12
                                        - (tabIcon.visible ? tabIcon.width + titleLine.spacing : 0)))
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: questTab.index === 0 ? "Activity" : questTab.label
                                    font.pixelSize: header.width < 350 ? 12 : Design.fontLabel
                                    color: questTab.selected ? Colours.primary : Colours.onSurface
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }
            AtlasButton {
                id: questDetails
                visible: AppearanceStyle.pixel && pager.currentIndex > 0 && header.width > 510
                anchors { right: parent.right; verticalCenter: questTabs.verticalCenter }
                text: dashboardWindow.questDetailsTab === pager.currentIndex ? "Summary" : "Details"
                onClicked: dashboardWindow.questDetailsTab = dashboardWindow.questDetailsTab === pager.currentIndex
                    ? -1 : pager.currentIndex
            }

            TabBar {
                id: tabBar
                visible: !AppearanceStyle.pixel
                anchors.fill: parent
                anchors.topMargin: questHeader.height + homeHeader.height + paperHeader.height

                // Render-gate regression fix (checkpoint feedback
                // 2026-07-29): once the frame's width/height became per-tab
                // dynamic (see dashboardWindow's drawerWidth/drawerHeight
                // above), `header.width` ticks every animation frame during
                // a resize instead of staying a one-shot constant. Control's
                // own default `implicitWidth` (Math.max(...,
                // implicitContentWidth + padding)) reads back through this
                // Row's/TabButton's own implicit-size machinery, and now
                // that it re-evaluates every frame instead of once, Qt's
                // binding-loop detector trips on it — a warning that never
                // fired against the old static width. TabBar's implicitWidth
                // is not consumed anywhere (actual geometry always comes
                // from `anchors.fill: parent` above), so it is overridden
                // here with a direct, non-cyclical mirror of `header.width`
                // that never round-trips through the content machinery,
                // eliminating the loop without changing anything visible.
                implicitWidth: header.width
                implicitHeight: dashboardWindow.tabBarHeight

                // One-way sync target (D-16): this binding holds until a
                // TabButton click imperatively re-assigns currentIndex
                // (Container's own internal click handling) — the
                // Connections block below on `pager` re-asserts it on
                // every pager change so the flow stays one-way for the
                // surface's whole lifetime, not just until the first tap.
                currentIndex: pager.currentIndex

                background: Item {}

                // RESEARCH/plan-mandated override: a plain non-flickable
                // Row over control.contentModel, NOT the stock (Fusion
                // style, on this build) ListView-based contentItem. A
                // flickable header inside a horizontal pager is a second
                // horizontal drag surface competing with the pager for the
                // same gesture (the same collision class D-37 rejects for
                // the weather hour strip) — and empirically, leaving the
                // stock ListView-based contentItem in place while also
                // binding each button's own width explicitly produced a
                // genuine QML binding-loop warning (the ListView's own
                // item-sizing fighting this file's width binding), not
                // merely a cosmetic implicitWidth churn. Overriding
                // contentItem removes both the gesture collision and the
                // loop in one move. This also removes the stock header's
                // own hardcoded highlightMoveDuration/Material.accentColor
                // highlight, neither of which this drawer wants.
                contentItem: Row {
                    anchors.fill: parent
                    Repeater {
                        model: tabBar.contentModel
                    }
                }

                // Populated via Repeater over tabModel rather than four
                // static TabButton children — TabBar's own contentModel
                // picks up Repeater-generated children the same as
                // statically-declared ones (documented QQC2 pattern). This
                // Repeater GENERATES the four TabButton objects (thus
                // populating contentModel); the Row+Repeater above merely
                // POSITIONS whatever contentModel already holds — two
                // different Repeaters serving two different jobs.
                Repeater {
                    model: tabModel

                    delegate: TabButton {
                        id: tabButtonDelegate

                        required property int index
                        required property string label
                        required property string symbol

                        // Derived from `header.width` (the wrapping Item,
                        // anchored directly to the content root), NOT
                        // `tabBar.width` — binding to the control's own
                        // width here would feed back into TabBar's
                        // Control.implicitWidth (which reads
                        // implicitContentWidth off this Row's own implicit
                        // size, itself a function of every button's width)
                        // and trip QML's binding-loop detector, even though
                        // tabBar's actual `width` is fixed by its own
                        // anchors.fill and never truly unstable. `header`
                        // has no such feedback path.
                        width: header.width / dashboardWindow.tabCount

                        // No ripple rectangle paints an untokenised colour.
                        background: Rectangle {
                            visible: AppearanceStyle.paper || AppearanceStyle.homeComputer || AppearanceStyle.windows || AppearanceStyle.mac
                            anchors.margins: 2
                            radius: AppearanceStyle.mac ? 14 : 5
                            color: AppearanceStyle.paper ? "transparent" : tabButtonDelegate.checked ? Colours.secondaryContainer
                                : tabButtonDelegate.hovered ? Colours.surfaceContainerHighest : "transparent"
                            border.width: !AppearanceStyle.paper && tabButtonDelegate.visualFocus ? 2 : 0
                            border.color: Colours.primary
                            PaperFrame {
                                anchors.fill: parent
                                anchors.margins: 3
                                visible: AppearanceStyle.paper
                                    && (tabButtonDelegate.checked || tabButtonDelegate.hovered || tabButtonDelegate.visualFocus)
                                folded: tabButtonDelegate.checked && width >= 55
                                foldSize: 12
                                face: tabButtonDelegate.checked ? Colours.secondaryContainer : Colours.surfaceVariant
                                edge: tabButtonDelegate.visualFocus ? Colours.primary : Colours.outline
                                stroke: tabButtonDelegate.visualFocus ? 2 : 1
                            }
                            HomeBevel {
                                anchors.fill: parent
                                visible: AppearanceStyle.homeComputer
                                face: tabButtonDelegate.checked ? Colours.primaryContainer : Colours.surfaceVariant
                                inset: tabButtonDelegate.checked
                                focused: tabButtonDelegate.visualFocus
                            }
                        }

                        contentItem: Column {
                            spacing: dashboardWindow.spacingXs

                            HomeIcon {
                                visible: AppearanceStyle.homeComputer
                                anchors.horizontalCenter: parent.horizontalCenter
                                glyph: tabButtonDelegate.symbol
                                width: 19
                                height: 19
                            }
                            ShellText {
                                id: iconGlyph
                                visible: !AppearanceStyle.homeComputer
                                anchors.horizontalCenter: parent.horizontalCenter
                                symbol: tabButtonDelegate.symbol
                                font.pixelSize: dashboardWindow.iconSizeMd
                                // D-25/D-26's outlined-to-filled lit-state
                                // language, applied to tabs — 14-02-SUMMARY.md
                                // recorded the fill-axis-renders verdict on
                                // this build, so the FILL axis is bound (not
                                // left static).
                                property real iconFill: tabButtonDelegate.index === pager.currentIndex ? 1 : 0
                                font.variableAxes: { "FILL": iconFill }
                                Behavior on iconFill {
                                    enabled: Motion.motionEnabled
                                    NumberAnimation {
                                        duration: Motion.standardDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Motion.standardEasing
                                    }
                                }
                                // Colour reads the pager, never this
                                // button's own `checked` state (D-16) — the
                                // two can never disagree.
                                color: tabButtonDelegate.checked && (AppearanceStyle.windows || AppearanceStyle.mac)
                                    ? Colours.onSecondaryContainer
                                    : tabButtonDelegate.index === pager.currentIndex ? Colours.onSurface : Colours.onSurfaceVariant
                                Behavior on color {
                                    enabled: Motion.motionEnabled
                                    ColorAnimation {
                                        duration: Motion.colourDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Motion.colourEasing
                                    }
                                }
                            }

                            ShellText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: AppearanceStyle.homeComputer && tabButtonDelegate.index === 0 ? "System" : tabButtonDelegate.label
                                font.pixelSize: dashboardWindow.fontLabel
                                font.weight: dashboardWindow.weightBody
                                color: tabButtonDelegate.index === pager.currentIndex ? Colours.onSurface : Colours.onSurfaceVariant
                                Behavior on color {
                                    enabled: Motion.motionEnabled
                                    ColorAnimation {
                                        duration: Motion.colourDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Motion.colourEasing
                                    }
                                }
                            }
                        }

                        // D-16's direct tap-to-jump — animates over
                        // Motion.standardDuration because it moves the
                        // same contentX highlightMoveDuration animates.
                        onClicked: pager.setCurrentIndex(tabButtonDelegate.index)
                    }
                }
            }

            // MD3 primary-tab active indicator (D-16) — its x is derived
            // from swipeProgress alone, so it tracks the drag continuously
            // rather than jumping on commit. No Behavior/animation on x:
            // the value already moves with highlightMoveDuration's own
            // animation of contentX: a second animation on top would make
            // the indicator lag the content it reports.
            Rectangle {
                id: tabIndicator
                height: AppearanceStyle.pixel ? 0 : dashboardWindow.tabIndicatorHeight
                // header.width, not tabBar.width — same binding-loop
                // avoidance rationale as the TabButton width above.
                width: (header.width / dashboardWindow.tabCount) / 2
                y: header.height - height
                topLeftRadius: AppearanceStyle.controlRadius(4)
                topRightRadius: AppearanceStyle.controlRadius(4)
                bottomLeftRadius: 0
                bottomRightRadius: 0
                color: dashboardWindow.tabAccent
                x: {
                    var cellWidth = header.width / dashboardWindow.tabCount;
                    return cellWidth * dashboardWindow.swipeProgress + (cellWidth - width) / 2;
                }
            }
        }

        // Re-asserts the header's currentIndex on every pager change —
        // TabBar writes its own currentIndex imperatively when a button is
        // clicked (Container's internal click handling), which breaks a
        // plain binding; this Connections block is what makes the one-way
        // flow (pager holds selection, header reports it) hold for the
        // surface's whole lifetime rather than until the first tap.
        Connections {
            target: pager
            function onCurrentIndexChanged() {
                dashboardWindow.questDetailsTab = -1;
                pageViewport.contentY = 0;
                tabBar.setCurrentIndex(pager.currentIndex);
                dashboardWindow.tabSelected(pager.currentIndex);
            }
        }

        // ── The pager (D-17/D-18, RESEARCH Pattern 3/4) ─────────────────
        Flickable {
            id: pageViewport
            anchors { top: header.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
            contentWidth: width
            contentHeight: pager.height
            flickableDirection: Flickable.VerticalFlick
            interactive: contentHeight > height && !mediaTabLoader.item?.controlDragActive
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            ScrollBar.vertical: ScrollBar { policy: pageViewport.interactive ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
        }

        SwipeView {
            id: pager
            parent: pageViewport.contentItem
            width: pageViewport.width
            height: Math.max(pageViewport.height, dashboardWindow.settledPaneHeight)
            // Zero spacing so the contentItem's scroll offset maps to the
            // tab index with no correction term (swipeProgress relies on
            // this).
            spacing: 0

            // ── Yield the swipe while a page's slider is being dragged ────
            // This pager's contentItem is a horizontal ListView (below), and
            // a Flickable ancestor steals a drag from a child control once
            // the drag threshold is exceeded. That made every slider on the
            // Media tab click-only: the press landed and the value jumped,
            // but a drag was grabbed by the flick and became a tab swipe.
            // Reported at Phase 21 Plan 08's gate for the switcher's
            // per-player volume rows; it applied equally to the seek band
            // (C-10, drag-to-position) and the main volume slider.
            //
            // MediaTab publishes `controlDragActive` for exactly this, held
            // for as long as any of its sliders is pressed. Only the media
            // page is consulted because it is the only page that owns drag
            // controls today; a future page with its own sliders declares
            // the same property and gets added to this expression. The
            // `=== true` keeps an undefined property (a page that does not
            // declare it, or a Loader whose item has not been created yet)
            // from reading as truthy and disabling the swipe outright.
            interactive: !(mediaTabLoader.item && mediaTabLoader.item.controlDragActive === true)

            // RESEARCH Pattern 4 (borrowed from Caelestia, not its pager
            // mechanism): one Loader per tab, active only when it is the
            // current tab, so an off-screen Performance/Weather tab runs
            // no timers or fetches. asynchronous:false so a tab is present
            // the instant the swipe reaches it.
            Loader {
                id: dashboardTabLoader
                active: pager.currentIndex === dashboardWindow.tabIndexDashboard
                asynchronous: false
                // 260826-rfy: "lanes" (D2) is the default; "column" is the
                // pre-260826-rfy single-column layout, kept selectable so
                // there is always a known-good pane to return to.
                // 260827-50i adds "bento" (D1). Same fall-through discipline
                // as the Performance loader below: the chain ends on the
                // default so an unrecognised value in a hand-edited
                // prefs.json cannot blank the pane.
                sourceComponent: AppearanceStyle.homeComputer ? homeConsoleComponent
                    : dashboardWindow.dashLayout === "column"
                    ? dashColumnComponent
                    : dashboardWindow.dashLayout === "bento"
                    ? dashBentoComponent
                    : dashLanesComponent
                onLoaded: Qt.callLater(dashboardWindow.runCascadeForActivePane)
            }

            // 15-07 — fully qualified `dashboardWindow.` on every right-hand
            // side in both components below: the tab types declare
            // identically named properties, and a bare RHS would resolve to
            // the tab's own not-yet-assigned property under QML's
            // innermost-scope-wins lookup (the live-reproduced shadowing bug
            // this file's own header records for systemResources).
            Component {
                id: homeConsoleComponent
                HomeSystemPanel {
                    resources: dashboardWindow.systemResources
                    player: dashboardWindow.mediaBackend
                    sound: dashboardWindow.audioBackend
                    wifi: dashboardWindow.wifiBackend
                    bluetooth: dashboardWindow.bluetoothBackend
                    mediaIndex: dashboardWindow.tabIndexMedia
                    performanceIndex: dashboardWindow.tabIndexPerformance
                    onTabRequested: index => pager.setCurrentIndex(index)
                    onPanelRequested: name => dashboardWindow.panelRequested(name)
                }
            }

            Component {
                id: dashColumnComponent

                DashboardTab {
                    mediaBackend: dashboardWindow.mediaBackend
                    systemResources: dashboardWindow.systemResources
                    // 260827-50i: this layout is plate D3 now, and D3's hero
                    // row carries a weather readout opposite the clock — so
                    // it reads the same shared backend the Weather tab and
                    // DashLanes do. Not a new backend, one more consumer.
                    weatherBackend: dashboardWindow.weatherBackend
                    audioBackend: dashboardWindow.audioBackend
                    wifiBackend: dashboardWindow.wifiBackend
                    bluetoothBackend: dashboardWindow.bluetoothBackend
                    mediaTabIndex: dashboardWindow.tabIndexMedia
                    performanceTabIndex: dashboardWindow.tabIndexPerformance
                    // D-39/D-40's compact-widget → its-full-tab deep-link
                    // convention, answered here once so the tab only emits.
                    onTabRequested: (index) => pager.setCurrentIndex(index)
                    // 15-07 — the exact analog for the tile chevron's relay:
                    // a tab-level signal answered once at the drawer level,
                    // forwarded unchanged.
                    onPanelRequested: (name) => dashboardWindow.panelRequested(name)
                }
            }

            Component {
                id: dashLanesComponent

                DashLanes {
                    mediaBackend: dashboardWindow.mediaBackend
                    systemResources: dashboardWindow.systemResources
                    // The one property the column layout does not take: D2
                    // puts a weather card in its right lane, so this layout
                    // reads the same backend the Weather tab does.
                    weatherBackend: dashboardWindow.weatherBackend
                    audioBackend: dashboardWindow.audioBackend
                    wifiBackend: dashboardWindow.wifiBackend
                    bluetoothBackend: dashboardWindow.bluetoothBackend
                    mediaTabIndex: dashboardWindow.tabIndexMedia
                    performanceTabIndex: dashboardWindow.tabIndexPerformance
                    weatherTabIndex: dashboardWindow.tabIndexWeather
                    onTabRequested: (index) => pager.setCurrentIndex(index)
                    onPanelRequested: (name) => dashboardWindow.panelRequested(name)
                }
            }

            Component {
                id: dashBentoComponent

                DashBento {
                    mediaBackend: dashboardWindow.mediaBackend
                    systemResources: dashboardWindow.systemResources
                    weatherBackend: dashboardWindow.weatherBackend
                    audioBackend: dashboardWindow.audioBackend
                    wifiBackend: dashboardWindow.wifiBackend
                    bluetoothBackend: dashboardWindow.bluetoothBackend
                    mediaTabIndex: dashboardWindow.tabIndexMedia
                    performanceTabIndex: dashboardWindow.tabIndexPerformance
                    onTabRequested: (index) => pager.setCurrentIndex(index)
                    onPanelRequested: (name) => dashboardWindow.panelRequested(name)
                }
            }

            Loader {
                id: mediaTabLoader
                active: pager.currentIndex === dashboardWindow.tabIndexMedia
                asynchronous: false
                sourceComponent: AppearanceStyle.pixel && dashboardWindow.questDetailsTab !== dashboardWindow.tabIndexMedia
                    ? questMediaComponent : fullMediaComponent
                onLoaded: Qt.callLater(dashboardWindow.runCascadeForActivePane)
            }

            Component {
                id: questMediaComponent
                QuestMedia {
                    backend: dashboardWindow.mediaBackend
                    audioBackend: dashboardWindow.audioBackend
                    onDetailsRequested: dashboardWindow.questDetailsTab = dashboardWindow.tabIndexMedia
                }
            }
            Component {
                id: fullMediaComponent
                MediaTab {
                    mediaBackend: dashboardWindow.mediaBackend
                }
            }

            Loader {
                id: performanceTabLoader
                active: pager.currentIndex === dashboardWindow.tabIndexPerformance
                asynchronous: false
                // 260826-rfy: "telemetry" (P3) is the default; "dials" is
                // the pre-260826-rfy five-dial row, kept selectable.
                // 260827-50i adds "arcs" (P2) and "cards" (P1). The chain
                // ends on telemetry rather than on a lookup table so an
                // unrecognised value in a hand-edited prefs.json falls back
                // to the default instead of leaving an empty pane.
                sourceComponent: AppearanceStyle.pixel && dashboardWindow.questDetailsTab !== dashboardWindow.tabIndexPerformance
                    ? questPerformanceComponent
                    : dashboardWindow.performanceLayout === "dials"
                    ? perfDialsComponent
                    : dashboardWindow.performanceLayout === "arcs"
                    ? perfArcsComponent
                    : dashboardWindow.performanceLayout === "cards"
                    ? perfCardsComponent
                    : perfTelemetryComponent
                onLoaded: Qt.callLater(dashboardWindow.runCascadeForActivePane)
            }

            Component {
                id: questPerformanceComponent
                QuestPerformance {
                    resources: dashboardWindow.systemResources
                    onDetailsRequested: dashboardWindow.questDetailsTab = dashboardWindow.tabIndexPerformance
                }
            }
            Component {
                id: perfDialsComponent

                PerformanceTab {
                    systemResources: dashboardWindow.systemResources
                }
            }

            Component {
                id: perfTelemetryComponent

                PerfTelemetry {
                    systemResources: dashboardWindow.systemResources
                }
            }

            Component {
                id: perfArcsComponent

                PerfArcs {
                    systemResources: dashboardWindow.systemResources
                }
            }

            Component {
                id: perfCardsComponent

                PerfCards {
                    systemResources: dashboardWindow.systemResources
                }
            }

            Loader {
                id: weatherTabLoader
                active: pager.currentIndex === dashboardWindow.tabIndexWeather
                asynchronous: false
                sourceComponent: AppearanceStyle.pixel && dashboardWindow.questDetailsTab !== dashboardWindow.tabIndexWeather
                    ? questWeatherComponent : fullWeatherComponent
                onLoaded: Qt.callLater(dashboardWindow.runCascadeForActivePane)
            }
            Component {
                id: questWeatherComponent
                QuestWeather {
                    backend: dashboardWindow.weatherBackend
                    onDetailsRequested: dashboardWindow.questDetailsTab = dashboardWindow.tabIndexWeather
                }
            }
            Component {
                id: fullWeatherComponent
                WeatherTab {
                    weatherBackend: dashboardWindow.weatherBackend
                    settledPaneWidth: dashboardWindow.settledPaneWidth
                    settledPaneHeight: dashboardWindow.settledPaneHeight
                }
            }

            // Plate D1 (quick task 260827-np1). `active` also gates on
            // the pref, so an off-by-default tab costs nothing: with the
            // pref false the tab is not in tabModel, currentIndex can
            // never reach 4, and this Loader never instantiates.
            Loader {
                id: securityTabLoader
                active: pager.currentIndex === dashboardWindow.tabIndexSecurity && Prefs.getValue("security.showDashboardTab")
                asynchronous: false
                sourceComponent: Component {
                    SecurityTab {
                        settledPaneWidth: dashboardWindow.settledPaneWidth
                        settledPaneHeight: dashboardWindow.settledPaneHeight
                    }
                }
                onLoaded: Qt.callLater(dashboardWindow.runCascadeForActivePane)
            }

            // ── RESEARCH Pitfall 1 — the whole point of this override:
            //    a custom ListView contentItem reproducing every property
            //    the stock Basic SwipeView.qml sets, with three deliberate
            //    differences (highlightMoveDuration bound to the motion
            //    token instead of Qt's literal 250; keyNavigationEnabled
            //    and focus both false so arrow keys and the content root's
            //    Escape handler are unaffected). Ship the stock drag
            //    physics with no custom threshold override — RESEARCH
            //    assumption A5/Open Question 5 defer that judgement to
            //    Task 3's render gate.
            //
            //    motion-lint's QML raw-value check is anchored on a
            //    lowercase `duration:` and the camel-cased
            //    `highlightMoveDuration` property name never matches it —
            //    a future edit dropping this back to a literal would pass
            //    every gate in the repo silently. This binding is a source
            //    assertion for exactly that reason (see 14-03-PLAN.md's
            //    acceptance criteria).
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
                highlightMoveDuration: Motion.standardDuration
                maximumFlickVelocity: 4 * (pager.orientation === Qt.Horizontal ? width : height)

                keyNavigationEnabled: false
            }
        }
    }
    }
}

