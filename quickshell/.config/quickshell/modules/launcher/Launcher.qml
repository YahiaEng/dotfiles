// Launcher.qml — the launcher surface tracer (quick task 260822-sht, Task
// 1). One end-to-end path only: Super+Space -> this PanelWindow -> a
// substring-filtered list of installed applications -> Enter launches the
// highlighted one. Task 2 replaces the substring filter with a vendored
// fuzzy matcher and adds the six prefix-routed modes; Task 3 adds the menu
// tree. Both graft onto LauncherState/this file without restructuring it.
//
// Shape is D-1 (Option B, `.planning/notes/launcher-qml-migration-design.md`):
// its own dedicated PanelWindow + LazyLoader, end-4's shape, NOT
// Caelestia's shared window — the one place the house Caelestia-first bias
// points the wrong way here (measured_ground_truth, plan header).
//
// ── Layer posture: FULL-SCREEN surface, panel positioned in QML (quick
//    task 260822-sht, Task 1 REWORK) ─────────────────────────────────────
// The tracer shipped `anchors.top: true` alone plus an `implicitWidth`/
// `implicitHeight` pair — exactly the configuration Dashboard.qml's own
// header documents (see that file's "Layer posture" note) as the root
// cause of the drawer jitter it took three revisions to find: a
// top-anchored-only layer surface is compositor-centred, so ANY width
// change drags the whole surface sideways, and an animating/resizing layer
// surface is re-configured, re-buffered and re-rendered every frame. The
// tracer never resized in Task 1, so the jitter never surfaced live, but
// it was the same latent defect — this rework applies Dashboard's already-
// settled fix pre-emptively rather than waiting to rediscover it the same
// three-revision way.
//
// The fix, mirrored verbatim from Dashboard.qml: all four anchors true, no
// `implicitWidth`/`implicitHeight` at all — the surface spans the output
// and NEVER changes size for its whole lifetime — and every motion (the
// drop-down entrance) happens inside QML, on `panel`, where it is a
// scene-graph transform rather than a Wayland reconfigure.
//
// Focus/dismiss mechanics are copied from Overview.qml's
// HyprlandFocusGrab + WlrKeyboardFocus.OnDemand + Component.onCompleted
// forceActiveFocus() idiom (Overview.qml:54,:1031-1035,:1090) — this
// task's own plan text names those exact lines. The one deliberate
// adaptation: Overview grounds focus on a plain content `Item` because it
// has no text-entry surface; this window's actual interactive target is
// `searchField`, so `forceActiveFocus()` is called on the field itself
// rather than a wrapper Item, which is the literal equivalent for a
// surface whose whole point is receiving typed characters.
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import ".."
import "."
import "../dashboard"
import "../bar"
import "../packages"
import "fuzzy.js" as Fuzzy
import "../"

PanelWindow {
    id: launcherWindow
    property bool transferringOutput: false

    // shell.qml's launcherLoader listens for this to deactivate itself,
    // which destroys the wl_surface (D-14's zero-idle doctrine) rather
    // than merely hiding it — same contract as Dashboard.qml/Overview.qml.
    signal dismissRequested()
    signal settingsRowRequested(var row)

    // Threaded in from shell.qml's single resolution point (quick task
    // 260823-9ak Task 6 D-5, split into two predicates by quick task
    // 260824-ns3 Task 1, Q2) — this file has no `root` id of its own to
    // read (a separate document's ids are not visible here), so both
    // values are passed in as properties rather than re-resolved via a
    // second `Prefs.getValue` call.
    //
    // `edgeBarRailPresent` answers "is any rail present" — DIRECTION
    // (bottom-anchored when true, top-anchored — today's exact behaviour
    // — when false) branches on THIS one, never on the style string
    // (Q2b, the load-bearing detail).
    property real startCenter: width / 2
    property bool edgeBarRailPresent: false
    // `edgeBarPanelsAttach` is a SEPARATE predicate (Q3-brackets): rails
    // can be present while panels do not weld to them (Brackets). The
    // welded/square-round corner shape, the flare and the rim clip below
    // branch on THIS one.
    property bool edgeBarPanelsAttach: false
    readonly property bool wallpaperGallery: LauncherState.mode === "wallpaper"
    readonly property bool themeBrowser: LauncherState.mode === "theme" || LauncherState.mode === "palette"
    property var desktopPickerReturn: null

    // Prepare the palette list while browsing desktops and keep it through
    // Back. Other launcher modes never start a renderer.
    Process {
        id: paletteCatalog
        property var entries: []
        running: launcherWindow.themeBrowser && entries.length === 0
        command: [Quickshell.env("HOME") + "/.config/theme-engine/theme-preview"]
        stdout: StdioCollector { id: paletteOutput }
        onExited: code => {
            if (code !== 0) return;
            try {
                entries = JSON.parse(paletteOutput.text).map(entry => ({
                    name: entry.name, palette: entry.palette,
                    label: entry.name === "materialyou" ? "Material You"
                        : entry.name === "materialyou-light" ? "Material You Light"
                        : entry.name.split("-").map(word => word.charAt(0).toUpperCase()+word.slice(1)).join(" ")
                }));
            } catch (error) {
                console.warn("Could not read the theme preview catalog",error);
            }
        }
    }

    function openPaletteCustomization() {
        desktopPickerReturn = {
            query: LauncherState.query,
            desktop: resultsLoader.item?.selected?.id || AppearanceStyle.desktop
        };
        LauncherState.mode = "palette";
        LauncherState.query = "";
        searchField.forceActiveFocus();
    }

    function backToDesktopPicker() {
        LauncherState.query = desktopPickerReturn.query;
        LauncherState.mode = "theme";
        searchField.forceActiveFocus();
    }

    function escapeLauncher() {
        InterfaceSounds.play("dismiss");
        if (LauncherState.mode === "palette" && desktopPickerReturn)
            backToDesktopPicker();
        else
            _beginDismiss();
    }
    property bool wallpaperSearch: false
    property Bar hostBar: null
    property var questRail: null
    readonly property bool questAttached: AppearanceStyle.pixel
        && (LauncherState.mode === LauncherState.modeApps || LauncherState.mode === LauncherState.modeMenu)
    readonly property bool spineJoined: !!hostBar?.spine && hostBar.barRendered && !themeBrowser && !wallpaperGallery
    readonly property bool bottomSpine: spineJoined && hoverSummoned
    readonly property bool sideSpine: spineJoined && hostBar.vertical && !bottomSpine
    readonly property color menuAccent: BarStyle.styled ? BarRoles.shapeAccent : Colours.primary

    // ── Animated dismiss (quick task 260822-sht, Task 1 REWORK) ─────────
    // Mirrors Dashboard.qml's own `_dismissing`/`_beginDismiss` shape: the
    // real `dismissRequested()` (which shell.qml's loader answers by
    // destroying the surface) is deferred until the panel's own out
    // animation has actually played, so Escape/Enter/click-outside never
    // cut the drop-down off mid-flight.
    // ── HOVER-SUMMON DISMISSAL (operator round 12) ──────────────────────
    // The twin of Dashboard.qml's block; see it for the full derivation.
    // Set by shell.qml immediately BEFORE this loader is activated, so it
    // is already correct at construction. Only the bottom bulge's hover
    // path sets it true — Super+Space and Super-tap leave it false.
    //
    // WORTH KNOWING: the bottom bulge's hover opens MENU mode, not apps
    // mode (shell.qml routes it through `launcherMenuShortcut._toggleMenu`,
    // R6), so in practice this arms the MENU surface rather than the app
    // launcher. Both live in this one component.
    property bool hoverSummoned: false
    property bool _hoverArmEligible: false
    property bool _pointerHasEntered: false

    Timer {
        id: hoverLeaveTimer
        interval: Design.drawerHoverLeaveGraceMs
        repeat: false
        onTriggered: launcherWindow._beginDismiss()
    }
    Timer {
        id: hoverIdleTimer
        interval: Design.drawerHoverIdleDismissMs
        repeat: false
        onTriggered: launcherWindow._beginDismiss()
    }

    function _onDrawerHoverChanged(inside: bool): void {
        if (!launcherWindow._hoverArmEligible)
            return;
        if (inside) {
            launcherWindow._pointerHasEntered = true;
            hoverIdleTimer.stop();
            hoverLeaveTimer.stop();
            return;
        }
        if (launcherWindow._pointerHasEntered)
            hoverLeaveTimer.restart();
    }

    property var afterDismissCommand: null
    readonly property string renderedMode: resultsLoader.item?.recording === true && LauncherState.mode === "capture"
        ? "capture-recording" : resultsLoader.item ? LauncherState.mode : ""
    property bool _dismissing: false
    function _beginDismiss() {
        hoverLeaveTimer.stop();
        hoverIdleTimer.stop();
        if (launcherWindow._dismissing)
            return;
        launcherWindow._dismissing = true;
        panel.opened = false;
        exitTimer.start();
    }
    // Teardown timer — must OUTLAST the exit animation, or shell.qml's
    // loader destroys the wl_surface mid-slide. A time-reversed exit runs
    // for exactly as long as the entrance it reverses, so this is the max
    // of the two ENTRANCE durations (operator round 9). It read
    // `emphasizedOutDuration` — 150ms — which would now sever the 450ms
    // reversed slide at a third of its travel.
    Timer {
        id: exitTimer
        interval: Motion.motionEnabled ? Motion.spatialOutDuration : 0
        repeat: false
        onTriggered: launcherWindow.dismissRequested()
    }

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    property Item paperButton: null
    property real homeAnchorX: 0
    readonly property int paperInset: Math.round(Math.max(12, Math.min(82, width * 0.052)))
    readonly property int drawerTopMargin: 10
    readonly property bool shortQuest: AppearanceStyle.pixel && (screen?.height ?? 720) < 460
    readonly property bool fromBottom: bottomSpine || questAttached || !AppearanceStyle.pixel && (BarStyle.bottomBar || edgeBarRailPresent)
    margins.top: spineJoined ? 0 : AppearanceStyle.paper && !wallpaperGallery ? (paperButton && !themeBrowser ? 0 : 25)
        : shortQuest && questAttached && hostBar?.barRendered ? hostBar.reservedZoneExtent + hostBar.margins.top + 8
        : AppearanceStyle.pixel && !wallpaperGallery ? 12 : fromBottom ? 0
        : (BarStyle.styled ? BarStyle.topMenuMargin(hostBar, spineJoined) : drawerTopMargin)
    margins.bottom: {
        if (AppearanceStyle.pixel) return wallpaperGallery ? 0
            : questAttached ? AppearanceStyle.questRailPopupMargin(Prefs.getValue("bar.rpgBottomBar"),
                exclusionMode === ExclusionMode.Ignore ? 0 : (questRail?.exclusiveZone ?? 0)) : 7;
        if (BarStyle.bottomBar) return wallpaperGallery ? 0 : AppearanceStyle.homeComputer ? HomeComputer.popoutGap : BarStyle.bottomGap;
        if (!edgeBarRailPresent)
            return 0;
        if (BarStyle.styled)
            return BarStyle.menuGap + BarStyle.railOverhang(hostBar?.edgeBarStyle);
        return edgeBarPanelsAttach ? 0 : drawerTopMargin;
    }

    // Reserve nothing — the launcher never displaces the bar's own
    // reservation, matching Dashboard.qml's own exclusiveZone/exclusionMode
    // pair verbatim.
    exclusiveZone: 0
    exclusionMode: wallpaperGallery || themeBrowser || shortQuest ? ExclusionMode.Ignore : ExclusionMode.Normal
    mask: questRail && !wallpaperGallery && !themeBrowser ? questInputMask : null
    QuestMenuMask {
        id: questInputMask
        surface: launcherWindow
        rail: launcherWindow.questRail
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.keyboardFocus: (AppearanceStyle.paper || Compositor.externalWorkspaces || BarStyle.bottomBar) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

    color: "transparent"

    readonly property int pacmanTopRadius: fromBottom ? Design.popoutCornerRadius : 0
    readonly property int pacmanBottomRadius: edgeBarPanelsAttach ? 0 : Design.popoutCornerRadius

    // ── Sort mode (quick task 260822-sht, Task 1 REWORK ROUND 3, operator
    //    tracer-gate feedback) — A→Z vs most-launched-first. Persisted via
    //    Prefs (`launcher.sortMode`); read once at construction, same as
    //    every other Prefs-backed toggle in this shell reads its default —
    //    Prefs is a shell-wide singleton loaded well before this
    //    LazyLoaded panel is ever constructed, so this is never a stale
    //    read. ────────────────────────────────────────────────────────────
    property string sortMode: Prefs.getValue("launcher.sortMode")
    readonly property string sortModeAlpha: "alpha"
    readonly property string sortModeFrecency: "frecency"

    function toggleSortMode() {
        const next = launcherWindow.sortMode === launcherWindow.sortModeFrecency ? launcherWindow.sortModeAlpha : launcherWindow.sortModeFrecency;
        launcherWindow.sortMode = next;
        Prefs.setValue("launcher.sortMode", next);
    }

    // Favourite apps lead each category. Ties in launch count use the
    // same alphabetical order as the unweighted list.
    function _compareApps(a, b, counts, favSet) {
        if (favSet) {
            const favA = favSet[a.id] ? 1 : 0;
            const favB = favSet[b.id] ? 1 : 0;
            if (favA !== favB)
                return favB - favA;
        }
        if (launcherWindow.sortMode === launcherWindow.sortModeFrecency) {
            const countA = counts[a.id] || 0;
            const countB = counts[b.id] || 0;
            if (countA !== countB)
                return countB - countA;
        }
        const nameA = (a.name || "").toLowerCase();
        const nameB = (b.name || "").toLowerCase();
        if (nameA < nameB)
            return -1;
        if (nameA > nameB)
            return 1;
        return 0;
    }

    // Menu, wallpaper and utility searches have their own models. Build and
    // sort the application catalog only while a view actually consumes it.
    readonly property var sortedApps: {
        if (resultsLoader.sourceComponent !== appsComponent && resultsLoader.sourceComponent !== appGridComponent
                && !(resultsLoader.sourceComponent === commandComponent && LauncherState.mode !== LauncherState.modeCommands))
            return [];
        const hidden = new Set(Prefs.getValue("launcher.hiddenApps"));
        const favourites = {};
        for (const id of Prefs.getValue("launcher.favouriteApps")) favourites[id] = true;
        const counts = sortMode === sortModeFrecency ? Prefs.getValue("launcher.launchCounts") : undefined;
        return DesktopEntries.applications.values.filter(e => !e.noDisplay && !hidden.has(e.id))
            .sort((a, b) => launcherWindow._compareApps(a, b, counts, favourites));
    }

    readonly property var filteredApps: {
        const all = sortedApps;
        const q = LauncherState.query.trim();
        if (!q || !all.length) return all;
        const scored = [];
        for (let i = 0; i < all.length; i++) {
            const entry = all[i];
            const s = Fuzzy.score(q, entry.name || "");
            if (s >= 0)
                scored.push({
                    entry: entry,
                    _score: s,
                    rank: i
                });
        }
        scored.sort(function (a, b) {
            if (a._score !== b._score)
                return b._score - a._score;
            return a.rank - b.rank;
        });
        return scored.map(function (s) {
            return s.entry;
        });
    }

    // ── Generic mode nav glue (quick task 260822-sht, Task 2) ────────────
    // Every mode result view (the apps ListView below, CalcMode,
    // WebSearchMode, FilesMode, the inline providerlist/placeholder
    // Components further down) exposes the same duck-typed trio:
    // `currentIndex`, `count`, `activate()`. `searchField`'s Up/Down/Enter
    // handlers call these three functions instead of reaching into a
    // fixed `resultsList` id directly, so the same three key handlers work
    // unmodified across every mode the results Loader below can show.
    function _activeItem() {
        return resultsLoader.item;
    }

    // Item 3 fix (quick task 260822-sht) — grid-aware row step. A mode
    // that is a grid (EmojiMode) exposes a `columns` property alongside
    // the duck-typed trio above; a plain list (every other mode) does
    // not, so `step` falls back to `1` and this function's behaviour for
    // every existing mode is byte-identical to before this fix — `delta`
    // is still `±1` at both call sites below, only the multiplier
    // changes for a mode that opts in. Reads `item.columns` (the SAME
    // value the grid itself renders with — EmojiMode.qml's `root.columns`
    // — never a second hardcoded `4` here), so navigation stays correct
    // if that column count ever becomes width-responsive.
    // Up/Down. WRAPS at both ends rather than stopping on the last item
    // (operator request): past the bottom returns to the top and vice
    // versa, so a long app list is reachable from either direction.
    function moveSelection(delta) {
        const item = launcherWindow._activeItem();
        // CalcMode/WebSearchMode declare `currentIndex` READONLY (a
        // single-result view is always "row 0") — their `count` is never
        // above 1, so this guard keeps the writes below from ever
        // targeting a readonly property; it is not merely defensive.
        if (!item || item.count === undefined || item.count <= 1)
            return;
        const count = item.count;
        const columns = item.columns !== undefined && item.columns > 0 ? item.columns : 1;

        // Flat list: plain modular wrap. The double-modulo keeps a
        // negative intermediate (index 0 moving up) positive.
        if (columns === 1 || (LauncherState.mode === "theme" && count <= columns)) {
            item.currentIndex = ((item.currentIndex + delta) % count + count) % count;
            InterfaceSounds.play("tick");
            return;
        }

        // Grid (EmojiMode): move a whole row, holding the column, and wrap
        // around the row count. The final row is usually PARTIAL — 160
        // emoji over 4 columns is exact today, but `columns` is a real
        // property and the tsv is operator-editable, so a hole in the last
        // row must not select an index past `count`. Stepping again in the
        // same direction skips the hole; the loop is bounded by `rows`, so
        // a grid with no valid landing simply leaves the selection alone
        // rather than spinning.
        const rows = Math.ceil(count / columns);
        const col = item.currentIndex % columns;
        let row = Math.floor(item.currentIndex / columns);
        for (let i = 0; i < rows; i++) {
            row = ((row + delta) % rows + rows) % rows;
            const candidate = row * columns + col;
            if (candidate < count) {
                if (candidate !== item.currentIndex) InterfaceSounds.play("tick");
                item.currentIndex = candidate;
                return;
            }
        }
    }

    // Item 3 fix (quick task 260822-sht) — Left/Right tile-within-row
    // navigation, grid-only. Returns `false` for every mode that does not
    // expose `item.columns` (every mode except EmojiMode), so the
    // searchField's `Keys.onLeftPressed`/`onRightPressed` handlers below
    // leave `event.accepted` unset and the TextField's own default cursor
    // movement runs unchanged while filtering — this function is never
    // reached with intent to move a text cursor.
    //
    // WRAPS WITHIN THE ROW (operator request). Left/Right still never spill
    // into the row above or below — Up/Down own that axis, and that split is
    // what makes the two directions predictable — so wrapping here means
    // running off the right edge returns to that same row's first tile.
    // `rowLength` is computed from `count`, not from `columns`, so a partial
    // final row wraps across the tiles it actually has instead of through
    // empty cells.
    function moveSelectionColumn(delta) {
        const item = launcherWindow._activeItem();
        if (!item || item.columns === undefined || item.columns <= 0 || item.count === undefined || item.count <= 1)
            return false;
        const columns = item.columns;
        const rowStart = Math.floor(item.currentIndex / columns) * columns;
        const rowLength = Math.min(columns, item.count - rowStart);
        if (rowLength <= 1)
            return true;
        const col = item.currentIndex - rowStart;
        const newCol = ((col + delta) % rowLength + rowLength) % rowLength;
        item.currentIndex = rowStart + newCol;
        InterfaceSounds.play("tick");
        return true;
    }

    function activateCurrent() {
        const item = launcherWindow._activeItem();
        if (item && typeof item.activate === "function")
            item.activate();
    }

    // Apps mode's own `activate()` implementation, called via the apps
    // ListView's `activate()` below (never called directly by a key
    // handler any more — see `activateCurrent()` above). Reads the
    // CURRENTLY LOADED item's `currentIndex` via `resultsLoader.item`
    // rather than a fixed `resultsList` id, because `resultsList` is now
    // declared INSIDE `appsComponent` below — a `Component` boundary,
    // which is its own id scope (ids inside a `Component` are not visible
    // to bindings/functions declared outside it, the same rule this file's
    // own delegate already relies on in reverse: `resultDelegate` can see
    // `resultsList` because BOTH live inside the same Component).
    // Pass the desktop ID so UWSM resolves the entry and puts the app in
    // its own scope, independent of the shell service.
    function launchCurrent() {
        const item = resultsLoader.item;
        const idx = item ? item.currentIndex : 0;
        launcherWindow.launchEntry(launcherWindow.filteredApps[idx]);
    }

    function launchEntry(entry) {
        if (entry && entry.id && entry.id.length > 0) {
            InterfaceSounds.play("launch");
            AppLaunch.launchDesktop(entry.id + ".desktop");
            launcherWindow._bumpLaunchCount(entry);
        }
        launcherWindow._beginDismiss();
    }

    // The verified counter key is `entry.id` (quickshell-core.qmltypes'
    // `DesktopEntry.id: QString`) — never `name` or a synthesised slug, so
    // the keyspace can't mix. `Prefs.setValue()` refuses every write until
    // its own load has settled (returns false, per its own contract) —
    // that's fine here: `AppLaunch.launchDesktop()` above already fired
    // (fire-and-forget, independent of this surface's own lifetime — see
    // the Item 1 fix comment above), so the launch itself never depends on
    // this succeeding, only the tally can drop.
    function _bumpLaunchCount(entry) {
        if (!entry.id || entry.id.length === 0)
            return;
        const counts = Prefs.getValue("launcher.launchCounts");
        const next = {};
        for (const k in counts)
            next[k] = counts[k];
        next[entry.id] = (next[entry.id] || 0) + 1;
        Prefs.setValue("launcher.launchCounts", next);
    }

    // ── Result-row icon resolution (quick task 260822-sht, Task 1 REWORK
    //    ROUND 2, defect 2) — the same chain NotifGroup.qml:121-158 proved
    //    for app_icon: `Quickshell.iconPath(name, "")` alone is unsafe
    //    because an unresolvable THEME NAME can still come back as a
    //    resolvable "missing icon" placeholder pixmap (NotifCard.qml:196-
    //    215's live diagnosis), which then renders as a broken-texture
    //    glyph rather than failing. `Quickshell.hasThemeIcon(name)` is the
    //    real existence check, but only for a bare theme name — a
    //    DesktopEntry's `icon` field can also be a path/URI (kitty's own
    //    real example), which `hasThemeIcon()` correctly reports false for
    //    since it isn't a theme lookup at all. `_looksLikeThemeName` is the
    //    same trust boundary NotifGroup.qml draws: only a bare name goes
    //    through `hasThemeIcon()`; a path/URI is trusted straight to
    //    `iconPath()`, with the Image element's own `status !== Image.Error`
    //    below as the runtime safety net.
    function _looksLikeThemeName(name) {
        return name.indexOf("/") === -1 && name.indexOf("://") === -1;
    }
    function resolveAppIconSource(iconName) {
        if (!iconName || iconName.length === 0)
            return "";
        if (!launcherWindow._looksLikeThemeName(iconName) || Quickshell.hasThemeIcon(iconName)) {
            const p = Quickshell.iconPath(iconName, "");
            if (p.length > 0)
                return p;
        }
        return "";
    }

    // ── Dismiss scrim (quick task 260822-sht, Task 1 REWORK ROUND 2,
    //    defect 1) ──────────────────────────────────────────────────────
    // Root cause, already documented twice in this repo — PowerMenu.qml:
    // 59-70 (2026-08-15) and Dashboard.qml:533-550 (quick task 260818-nwo):
    // once the surface spans the output, a click "outside the drawer"
    // still lands INSIDE this window, so HyprlandFocusGrab's `onCleared` —
    // which fires on a focus CHANGE, never a plain click — never sees it,
    // and the drawer stops dismissing. The launcher inherited this the
    // moment its surface went full-screen. Fix, mirrored from
    // Dashboard.qml:546-550 verbatim: an explicit full-surface MouseArea
    // closes it deterministically, independent of compositor focus-grab
    // semantics. The grab below is kept for the different case of focus
    // genuinely moving to another surface — both routes call the same
    // idempotent `_beginDismiss()`, so there is no double-fire hazard.
    //
    // Declared BEFORE `panel` below, so `panel` (and its search field,
    // result rows, and their own MouseAreas) stacks on top and keeps
    // receiving its own clicks. The theme browser dims the backdrop to keep
    // the preview images readable beside bright windows.
    Rectangle {
        anchors.fill: parent
        visible: launcherWindow.themeBrowser
        opacity: panel.opacity
        color: Qt.alpha(Colours.scrim, 0.24)
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: launcherWindow._beginDismiss()
    }

    // ── The drawer rectangle itself (quick task 260822-sht, Task 1
    //    REWORK) ──────────────────────────────────────────────────────
    // Everything that used to fill the window now fills THIS, which is
    // the only thing sized to the launcher's content. Centred in QML
    // rather than by the compositor, so position and size always update
    // in the same frame — the property the compositor could not give us
    // (see the layer-posture note above). Mirrors Dashboard.qml:557-601.
    Item {
        id: galleryStage
        anchors.fill: parent
        visible: launcherWindow.wallpaperGallery
        opacity: launcherWindow._dismissing ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Motion.emphasizedOutDuration } }
    }
    SpineJoin {
        visible: launcherWindow.spineJoined
        vertical: launcherWindow.sideSpine
        onLeft: !!launcherWindow.hostBar?.onLeft
        radius: launcherWindow.hostBar?.dimensions.radius ?? 0
        width: vertical ? panel.width * panel.displayedProgress : panel.width
        height: vertical ? panel.height : panel.height * panel.displayedProgress
        x: vertical && onLeft ? 0 : panel.x
        y: vertical || launcherWindow.bottomSpine ? panel.y : 0
        transform: Scale { origin.y: panel.height * panel.displayedProgress / 2; yScale: launcherWindow.bottomSpine ? -1 : 1 }
        flushStart: vertical
    }
    PaperScroll {
        id: panel
        scrollEnabled: AppearanceStyle.paper && !launcherWindow.wallpaperGallery
        edge: launcherWindow.fromBottom ? Qt.BottomEdge : Qt.TopEdge
        visible: !launcherWindow.wallpaperGallery

        // Hover-summon dismissal probe — on `panel`, not the window, which
        // spans the whole output. See Dashboard.qml's twin for why.
        HoverHandler {
            id: drawerHover
            onHoveredChanged: launcherWindow._onDrawerHoverChanged(drawerHover.hovered)
        }

        // Shared with the bottom strip's bulge so the two cannot drift
        // (operator round 7) — see Design.launcherPanelWidth.
        width: launcherWindow.themeBrowser ? Math.min(1000, Math.max(1, launcherWindow.width - 24))
            : AppearanceStyle.paper ? Math.min(Math.max(1, launcherWindow.width - 2 * launcherWindow.paperInset), 705) : AppearanceStyle.pixel
            ? Math.min(LauncherState.mode === LauncherState.modeMenu || LauncherState.mode === LauncherState.modeApps
                ? 640 : 500, launcherWindow.width - 24)
            : Math.min(launcherWindow.width - 24, BarStyle.bottomBar && LauncherState.mode === LauncherState.modeApps
            ? (BarStyle.mac ? 690 : 620) : Design.launcherPanelWidth)
        height: (launcherWindow.questAttached || launcherWindow.spineJoined) && launcherWindow.height > 0
            ? Math.min(launcherWindow.height, contentColumn.implicitHeight + 32) : contentColumn.implicitHeight + 32
        anchors.horizontalCenter: launcherWindow.sideSpine ? undefined : parent.horizontalCenter
        x: launcherWindow.sideSpine ? (launcherWindow.hostBar.onLeft ? -width * (1 - displayedProgress)
            : parent.width - width * displayedProgress) : 0
        anchors.horizontalCenterOffset: launcherWindow.themeBrowser ? 0 : AppearanceStyle.paper
            ? (width - parent.width) / 2 + (launcherWindow.paperButton
                ? AppearanceStyle.paperPanelLeft(launcherWindow.paperButton, width, parent.width) : launcherWindow.paperInset)
            : AppearanceStyle.homeComputer ? (width - parent.width) / 2 + HomeComputer.popoutLeft(launcherWindow.homeAnchorX, width, parent.width)
            : BarStyle.windows && LauncherState.mode === LauncherState.modeApps
            ? Math.max(width / 2 + 8, Math.min(parent.width - width / 2 - 8, launcherWindow.startCenter)) - parent.width / 2 : 0
        readonly property bool spotlight: BarStyle.mac && LauncherState.mode === LauncherState.modeApps
        // The layout sets the resting position. Translate animates independently.
        y: launcherWindow.bottomSpine ? parent.height - height * displayedProgress
            : launcherWindow.spineJoined ? (launcherWindow.sideSpine ? 0 : -height * (1 - displayedProgress)) : launcherWindow.questAttached ? Math.max(0, parent.height - height)
            : launcherWindow.themeBrowser || AppearanceStyle.pixel || spotlight ? Math.max(0, (parent.height - height) / 2)
            : launcherWindow.fromBottom ? parent.height - height : 0

        // ── Drop-down/rise entrance, in QML (quick task 260823-9ak,
        //    Task 6, D-5) ────────────────────────────────────────────
        // The LazyLoader creates this surface fresh on every summon
        // (D-14), so `Component.onCompleted` IS the open event; there is
        // no reopen case to reset. Direction branches on
        // `edgeBarRailPresent` (D-5, renamed by quick task 260824-ns3):
        // no rail is `opened ? 0 : -height` unchanged (today's exact
        // drop from the top); a rail present rises from the bottom
        // instead, flush against `launcherWindow.height` (the window's
        // own local
        // content height, already net of the flush margins above).
        property bool opened: false

        // ── Deferred arm+open (OPERATOR FEEDBACK ROUND 5, 2026-08-23) ────
        // The operator reported the panel "starts from the middle of the
        // screen then slides down" in edge-bar mode — the exact reverse of
        // the intended rise. Measured by diffing 30 frames against a
        // closed-state baseline: top ran 466 -> 750 -> 879 -> 957 -> 975,
        // i.e. it DESCENDED into place.
        //
        // Cause, and it is a construction-order bug, not a direction bug.
        // The closed position in edge-bar mode is `launcherWindow.height`,
        // which is 0 until the layer surface is configured; `panel.height`
        // is likewise 0 until `contentColumn` lays out. `Component.
        // onCompleted` fired with BOTH still 0, so open (`height - height`)
        // and closed (`height`) evaluated to the same 0 and there was
        // nothing to travel. The real geometry then arrived, the binding
        // re-evaluated to ~974, and the Behavior animated y from 0 to 974
        // — a slide DOWN from the top, which is precisely what was seen.
        //
        // Dashboard.qml never had this: its open position is the constant
        // 0 and never reads the window height, so its own zero-geometry
        // window is harmless. Only this file's bottom-anchored branch
        // depends on a value that starts at 0, which is why the operator
        // saw the dashboard behave and the launcher not.
        //
        // So opening waits for real geometry, and the Behaviors stay
        // ── Entrance slide (OPERATOR FEEDBACK ROUNDS 5-6, 2026-08-23) ───
        // The operator reported the panel "starts from the middle of the
        // screen then slides down" in edge-bar mode — the reverse of the
        // intended rise. Two wrong fixes preceded this one; what finally
        // settled it was console.log instrumentation read out of
        // ~/.cache/quickshell.log, not reasoning about the file:
        //
        //   winH=100   panelH=32   -> "ready", opened flipped here
        //   winH=500   panelH=444  -> y=7.2
        //   winH=1424  panelH=444  -> y 173 -> 298 -> 389 ... -> 927 ...
        //
        // `launcherWindow.height` is NEVER 0. The layer surface is
        // configured in STAGES — 100, then 500, then 1424 — so the old
        // open position `launcherWindow.height - height` tracked a value
        // that kept growing, and dragged the panel steadily DOWNWARD long
        // after it had opened. Any "wait for a non-zero height" guard
        // passes at winH=100 and cannot help; the first two attempts here
        // failed for exactly that reason. (Qt.callLater retry loops also
        // cannot help, and are worse: callLater COALESCES into the end of
        // the current event-loop iteration, so a self-rescheduling retry
        // spins inside ONE frame and never waits for a configure at all.)
        //
        // Dashboard.qml is immune because its open position is the
        // constant 0 and never reads the window height — which is why the
        // operator saw the drawer behave and only the launcher invert.
        //
        // THE RULE THIS ENCODES: never derive a layer-shell surface's
        // entrance geometry from that surface's own height. Anchor to the
        // edge and animate a TRANSLATION whose distance depends only on
        // the panel's own height. Staged configures then move the anchor,
        // which is free, instead of retargeting a running animation.
        property bool _armed: false

        // Debounced open: `panel.height` also arrives in stages (32 -> 72
        // -> 444), and flipping at the first non-zero value would slide
        // the panel a token 32px instead of its full height. Each height
        // change restarts the timer, so the slide starts once the size has
        // held still for one interval.
        function _armAndOpen() {
            if (panel.opened || panel.height <= 0)
                return;
            // Arm one tick BEFORE the flip so `Behavior.enabled` has
            // already re-evaluated true when `opened` changes; doing both
            // in one tick leaves that ordering to chance. While disarmed,
            // the closed offset tracks `panel.height` instantly rather
            // than animating, so the panel simply waits off-screen.
            panel._armed = true;
            Qt.callLater(function () {
                panel.opened = true;
            });
        }

        Timer {
            id: settleTimer
            interval: 60
            repeat: false
            onTriggered: panel._armAndOpen()
        }
        onHeightChanged: if (!panel.opened)
            settleTimer.restart()

        // Hard stop: never leave the panel invisible if the size never
        // settles. Routed through the same path so the arm/flip ordering
        // holds here too.
        Timer {
            interval: 500
            running: !panel.opened
            repeat: false
            onTriggered: panel._armAndOpen()
        }

        property real revealProgress: opened ? 1 : 0
        readonly property real displayedProgress: Motion.panelProgress(revealProgress)
        progress: displayedProgress
        opacity: scrollEnabled ? 1 : displayedProgress
        Behavior on revealProgress {
            enabled: Motion.motionEnabled && panel._armed
            NumberAnimation {
                duration: launcherWindow._dismissing ? Motion.spatialOutDuration : Motion.spatialInDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: launcherWindow._dismissing ? Motion.spatialOutReverseEasing : Motion.spatialInEasing
            }
        }

        Component.onCompleted: settleTimer.restart()

        transform: [
            Translate {
                y: launcherWindow.spineJoined || panel.scrollEnabled || launcherWindow.wallpaperGallery ? 0
                    : Motion.panelOffset(panel.displayedProgress, launcherWindow.fromBottom || AppearanceStyle.pixel ? 1 : -1)
            },
            Scale {
                origin.x: panel.width / 2
                origin.y: panel.spotlight ? panel.height / 2 : launcherWindow.fromBottom ? panel.height : 0
                xScale: launcherWindow.spineJoined || panel.scrollEnabled || launcherWindow.wallpaperGallery ? 1 : Motion.panelScale(panel.displayedProgress)
                yScale: xScale
            }
        ]

        MouseArea {
            anchors.fill: parent
            enabled: launcherWindow.themeBrowser
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        }

        PaperFrame {
            anchors.fill: parent
            visible: AppearanceStyle.paper && !launcherWindow.wallpaperGallery
        }
        HomeBevel {
            anchors.fill: parent
            visible: AppearanceStyle.homeComputer && !launcherWindow.wallpaperGallery
        }

        QuestFrame {
            anchors.fill: parent
            visible: AppearanceStyle.pixel && !launcherWindow.wallpaperGallery
        }

        Loader {
            id: styledFrame
            anchors.fill: parent
            active: BarStyle.styled && !launcherWindow.spineJoined && !AppearanceStyle.pixel && !launcherWindow.wallpaperGallery && !launcherWindow.themeBrowser
            sourceComponent: BarPlate {
                openEdge: launcherWindow.spineJoined
                transform: Scale {
                    origin.y: styledFrame.height / 2
                    yScale: launcherWindow.edgeBarRailPresent ? -1 : 1
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: !AppearanceStyle.pixel && !AppearanceStyle.homeComputer && !AppearanceStyle.paper
                && !launcherWindow.wallpaperGallery && (launcherWindow.themeBrowser || !BarStyle.styled)
            topLeftRadius: panel.spotlight ? 26 : launcherWindow.themeBrowser ? Design.popoutCornerRadius : launcherWindow.pacmanTopRadius
            topRightRadius: topLeftRadius
            bottomLeftRadius: panel.spotlight ? 26 : launcherWindow.themeBrowser ? Design.popoutCornerRadius : launcherWindow.pacmanBottomRadius
            bottomRightRadius: bottomLeftRadius
            border.width: BarStyle.bottomBar || launcherWindow.themeBrowser ? 1 : 0
            border.color: Qt.alpha(Colours.onSurface, 0.22)
            color: panel.spotlight ? Qt.alpha(Colours.surface, 0.92) : launcherWindow.themeBrowser ? Colours.surface : BarRoles.popoutFill
            GlassRim { anchors.fill: parent; visible: panel.spotlight; cornerRadius: 26 }
        }

        // Keep the gradient rim clear of the Pacman flares.
        Item {
            id: launcherBorderClip
            anchors.fill: parent
            anchors.topMargin: launcherWindow.fromBottom ? 0 : Design.attachedCornerRadius
            anchors.bottomMargin: launcherWindow.edgeBarPanelsAttach ? Design.attachedCornerRadius : 0
            visible: !AppearanceStyle.pixel && !AppearanceStyle.paper && !BarStyle.styled && !BarStyle.bottomBar
                && !launcherWindow.wallpaperGallery && !launcherWindow.themeBrowser
            clip: true

            GradientBorder {
                id: launcherGradientBorder
                active: visible
                y: -launcherBorderClip.anchors.topMargin
                width: panel.width
                height: panel.height
                borderWidth: Design.borderWidth
                topLeftRadius: launcherWindow.pacmanTopRadius
                topRightRadius: launcherWindow.pacmanTopRadius
                bottomLeftRadius: launcherWindow.pacmanBottomRadius
                bottomRightRadius: launcherWindow.pacmanBottomRadius
            }
        }

        Repeater {
            model: !AppearanceStyle.paper && !BarStyle.bottomBar && !launcherWindow.wallpaperGallery && !launcherWindow.themeBrowser
                && !BarStyle.styled && (!launcherWindow.edgeBarRailPresent || launcherWindow.edgeBarPanelsAttach) ? 2 : 0

            delegate: AttachedCorner {
                required property int index
                readonly property bool first: index === 0

                edge: launcherWindow.edgeBarPanelsAttach ? "bottom" : "top"
                side: first ? "left" : "right"
                flareRadius: Design.attachedCornerRadius
                anchors.right: first ? parent.left : undefined
                anchors.left: first ? undefined : parent.right
                y: launcherWindow.edgeBarPanelsAttach ? panel.height - flareRadius : 0
                fillColour: BarRoles.popoutFill
                borderWidth: Design.borderWidth
                angle: launcherGradientBorder.startAngle + launcherGradientBorder.angle
                gradientCentre: Qt.point(panel.width / 2 - x, panel.height / 2 - y)
                gradientHalfDiagonal: Math.sqrt(panel.width * panel.width + panel.height * panel.height) / 2
            }
        }

        Column {
            id: contentColumn
            parent: launcherWindow.wallpaperGallery ? galleryStage : panel.page
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: launcherWindow.wallpaperGallery ? 0 : 16
            anchors.topMargin: launcherWindow.wallpaperGallery ? Math.max(0, (galleryStage.height - contentColumn.implicitHeight) / 2) : 16
            spacing: launcherWindow.wallpaperGallery ? 0 : 12

            PaperTitle {
                id: paperTitle
                visible: AppearanceStyle.paper && !launcherWindow.wallpaperGallery && !launcherWindow.themeBrowser
                width: parent.width
                title: LauncherState.mode === LauncherState.modeMenu ? "Menu"
                    : LauncherState.mode === LauncherState.modeApps ? "Applications" : "Atlas Shell"
                onCloseRequested: launcherWindow._beginDismiss()
            }
            HomeTitle {
                id: homeTitle
                visible: AppearanceStyle.homeComputer && !launcherWindow.wallpaperGallery && !launcherWindow.themeBrowser
                width: parent.width
                title: LauncherState.mode === LauncherState.modeMenu ? "Super menu"
                    : LauncherState.mode === LauncherState.modeApps ? "Applications" : "Atlas Shell"
                glyph: LauncherState.mode === LauncherState.modeMenu ? "folder" : "apps"
                closable: true
                onCloseRequested: launcherWindow._beginDismiss()
            }

            Item {
                id: themeHeader
                visible: launcherWindow.themeBrowser
                width: parent.width
                height: customize.visible ? customize.height : 34

                AtlasButton {
                    id: themesBack
                    visible: LauncherState.mode === "palette" && launcherWindow.desktopPickerReturn !== null
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    width: 30
                    height: 30
                    Accessible.name: "Back to desktop themes"
                    contentItem: ShellText {
                        symbol: "arrow_back"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.pixelSize: 20
                        color: Colours.onSurface
                    }
                    onClicked: launcherWindow.backToDesktopPicker()
                }
                ShellText {
                    anchors {
                        left: themesBack.visible ? themesBack.right : parent.left
                        leftMargin: themesBack.visible ? 8 : 0
                        right: customize.visible ? customize.left : parent.right
                        rightMargin: customize.visible ? 10 : 0
                        verticalCenter: parent.verticalCenter
                    }
                    text: LauncherState.mode === "theme" ? "Desktop themes"
                        : "Colors for " + (AppearanceStyle.manifest.name || "Atlas")
                    heading: true
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                    color: Colours.onSurface
                    elide: Text.ElideRight
                }
                SurfaceAction {
                    id: customize
                    visible: LauncherState.mode === "theme"
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    height: 38
                    emphasized: true
                    glyph: "palette"
                    text: "Customize colors"
                    hint: "Customize colors for " + (AppearanceStyle.manifest.name || "Atlas")
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: AppearanceStyle.controlRadius(height / 2)
                        color: "transparent"
                        border.width: 1
                        border.color: customize.ink
                        visible: customize.visualFocus
                    }
                    onClicked: launcherWindow.openPaletteCustomization()
                }
            }

            Shortcut {
                enabled: launcherWindow.themeBrowser && !searchField.activeFocus
                sequence: "Escape"
                onActivated: launcherWindow.escapeLauncher()
            }

            QuestTitleBar {
                id: questTitle
                visible: AppearanceStyle.pixel && !launcherWindow.wallpaperGallery
                    && (LauncherState.mode === LauncherState.modeMenu || LauncherState.mode === LauncherState.modeApps)
                width: parent.width
                title: LauncherState.mode === LauncherState.modeMenu ? "Main menu" : "Apps"
                glyph: LauncherState.mode === LauncherState.modeMenu ? "quest_compass" : "apps"
                onCloseRequested: launcherWindow._beginDismiss()
            }

            // ── Search row (quick task 260822-sht, Task 1 REWORK ROUND 3)
            //    ─ the field plus the sort toggle at its right edge, wrapped
            //    in one Item so the field's own width shrinks to make room
            //    rather than the button overlapping it. ────────────────────
            Item {
                id: searchRow
                anchors.horizontalCenter: parent.horizontalCenter
                width: launcherWindow.wallpaperGallery ? Math.min(340, parent.width - 24) : parent.width
                opacity: height > 0 ? 1 : 0
                clip: true
                height: launcherWindow.wallpaperGallery && !launcherWindow.wallpaperSearch && !searchField.text ? 0 : Math.max(searchField.implicitHeight, sortToggle.height)

                ShellText {
                    visible: panel.spotlight
                    symbol: "search"
                    color: Colours.onSurfaceVariant
                    font.pixelSize: 30
                    anchors.verticalCenter: parent.verticalCenter
                    x: 3
                }
                AtlasTextField {
                    id: searchField
                    anchors.left: parent.left
                    anchors.right: sortToggle.visible ? sortToggle.left : parent.right
                    anchors.rightMargin: sortToggle.visible ? Design.spacingSm : 0
                    anchors.verticalCenter: parent.verticalCenter
                    // Mode-aware: a sticky mode filters ITSELF, so promising
                    // "apps" while the panel shows a wallpaper strip is a lie
                    // about what typing will do.
                    placeholderText: LauncherState.mode === "fastfetchlogo" ? "Search text logos…"
                        : LauncherState.mode === "keybinds" ? "Search shortcuts…"
                        : LauncherState.mode === "wallpaper" ? "Search wallpapers…"
                        : LauncherState.mode === "theme" ? "Search desktop themes…" : LauncherState.mode === "palette" ? "Search color palettes…" : BarStyle.mac ? "Spotlight Search" : AppearanceStyle.pixel && LauncherState.mode === LauncherState.modeMenu ? "Search applications…" : "Search..."
                    color: Colours.onSurface
                    font.pixelSize: panel.spotlight ? 23 : 18
                    leftPadding: panel.spotlight ? 41 : 8
                    selectByMouse: true
                    background: Rectangle {
                        radius: AppearanceStyle.controlRadius(10)
                        color: panel.spotlight ? "transparent" : AppearanceStyle.pixel ? AppearanceStyle.questWell : Colours.surfaceVariant
                        border.width: panel.spotlight ? 0 : 1
                        border.color: AppearanceStyle.pixel
                            ? (searchField.activeFocus ? AppearanceStyle.questBronze : AppearanceStyle.questSeam) : Colours.outline
                    }

                    // Two-way with LauncherState.query so a future mode can seed
                    // or read the same buffer (Task 2's prefix router reads this
                    // field to pick a mode).
                    //
                    // The per-mode "reset selection to row 0 on a new
                    // filter" reset moved OUT of this handler in Task 2 —
                    // it now lives inside each mode's own result view
                    // (apps ListView's `onModelChanged` below, FilesMode's
                    // own `_search()`), since this field can no longer
                    // reach a single fixed `resultsList` id: which result
                    // view is even loaded now depends on `LauncherState.mode`.
                    text: LauncherState.query
                    onTextChanged: {
                        if (LauncherState.query !== searchField.text)
                            LauncherState.query = searchField.text;
                    }

                    // ── Route prefix painted as a command (quick task
                    //    260828-75k, operator round 3) ──────────────────
                    // An overlay Text drawn over the field's own first
                    // glyphs, not a contentItem replacement: this tree
                    // already records that anchoring a QQC2 Control's
                    // contentItem shrinks its background below its content,
                    // and the field's sizing is not worth risking for a
                    // colour.
                    //
                    // It aligns because it is the SAME string, font and
                    // origin: the shell's family is FiraCode Nerd Font
                    // (monospace) and the position is read from the field's
                    // own leftPadding/topPadding rather than assumed. Only
                    // the prefix span is drawn, so the rest of the query is
                    // the field's own untouched rendering.
                    ShellText {
                        id: routeToken
                        x: searchField.leftPadding
                        y: searchField.topPadding
                        width: searchField.width - searchField.leftPadding - searchField.rightPadding
                        height: searchField.height - searchField.topPadding - searchField.bottomPadding
                        verticalAlignment: Text.AlignVCenter
                        visible: text.length > 0
                        // A resolved route paints its whole prefix; a
                        // partial one ("p", "pk") paints what has been typed
                        // so far, so the feedback starts on keystroke one.
                        text: LauncherState.routePrefix.length > 0 ? LauncherState.routePrefix : (LauncherState.routePartial ? LauncherState.query : "")
                        font: searchField.font
                        color: LauncherState.routePrefix.length > 0 ? launcherWindow.menuAccent : Colours.tertiary
                        textFormat: Text.PlainText

                        Behavior on color {
                            enabled: Motion.motionEnabled
                            ColorAnimation {
                                duration: Motion.colourDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Motion.colourEasing
                            }
                        }
                    }

                    Keys.onEscapePressed: function (event) {
                        launcherWindow.escapeLauncher();
                        event.accepted = true;
                    }
                    Keys.onReturnPressed: function (event) {
                        if ((event.modifiers & Qt.ControlModifier) && resultsLoader.item?.unified)
                            resultsLoader.item.searchWeb();
                        else
                            launcherWindow.activateCurrent();
                        event.accepted = true;
                    }
                    Keys.onEnterPressed: function (event) {
                        if ((event.modifiers & Qt.ControlModifier) && resultsLoader.item?.unified)
                            resultsLoader.item.searchWeb();
                        else
                            launcherWindow.activateCurrent();
                        event.accepted = true;
                    }
                    Keys.onDownPressed: function (event) {
                        launcherWindow.moveSelection(1);
                        event.accepted = true;
                    }
                    Keys.onUpPressed: function (event) {
                        launcherWindow.moveSelection(-1);
                        event.accepted = true;
                    }

                    // ── Grid Left/Right (quick task 260822-sht, Item 3,
                    //    operator-requested arrow-key nav) — routed through
                    //    the same searchField key-handler arrangement as
                    //    Up/Down/Enter/Escape above, not a competing
                    //    handler elsewhere. `moveSelectionColumn()` returns
                    //    `false` for every mode except EmojiMode (the only
                    //    one exposing `columns`), so `event.accepted` is
                    //    only ever set true in grid mode — every other
                    //    mode's searchField keeps the TextField's own
                    //    default Left/Right cursor movement while the
                    //    operator is typing a filter query, exactly as
                    //    before this fix.
                    Keys.onLeftPressed: function (event) {
                        if (launcherWindow.moveSelectionColumn(-1))
                            event.accepted = true;
                    }
                    Keys.onRightPressed: function (event) {
                        if (launcherWindow.moveSelectionColumn(1))
                            event.accepted = true;
                    }

                    // ── Backspace-goes-back (quick task 260822-sht,
                    //    feature 2) ─────────────────────────────────────
                    // No dedicated `Keys.onBackspacePressed` compatibility
                    // signal exists (unlike Up/Down/Return/Escape above),
                    // so this reads the raw key. Only ever acts when the
                    // query is ALREADY empty — with any text still in the
                    // field this returns immediately on the first line and
                    // the TextField's own default handling deletes a
                    // character exactly as it always has, which is the one
                    // hazard this feature exists to avoid. Every
                    // prefix-routed mode (calc/files/websearch/clipboard/
                    // symbols/providerlist) already reverts to apps mode
                    // via LauncherState's own `_routeQuery()` the moment
                    // its OWN prefix character is itself backspaced away,
                    // through that same default path — so by the time the
                    // branches below ever run, that transition has already
                    // happened.
                    Keys.onPressed: function (event) {
                        if (event.key !== Qt.Key_Backspace)
                            return;
                        if (searchField.text.length > 0)
                            return;

                        if (LauncherState.mode === LauncherState.modeMenu) {
                            // Reuses MenuMode.qml's own `_goBack()` rather
                            // than duplicating its navStack-pop logic here
                            // — `resultsLoader.item` IS the live MenuMode
                            // instance whenever `mode === modeMenu`.
                            // Empty navStack (menu root): no-op, per this
                            // feature's own explicit requirement — Escape
                            // remains the one way out from there.
                            if (LauncherState.navStack.length > 0) {
                                const item = launcherWindow._activeItem();
                                if (item && typeof item._goBack === "function")
                                    item._goBack();
                            }
                            event.accepted = true;
                            return;
                        }

                        // Leaf mode. MenuMode.qml's own `activate()` never
                        // touches `navStack` when handing off to a `mode:`
                        // leaf (Style ▸ Theme, Tools ▸ Clipboard, etc.), so
                        // a non-empty `navStack` IS the "reached via the
                        // menu" signal here — independent of which mode
                        // name this is, since the SAME mode name (e.g.
                        // "clipboard"/"symbols") is also reachable directly
                        // by typing `:`/`.`, where navStack stays empty the
                        // whole time. A leaf reached via the menu returns
                        // to it at the exact level it was drilled from.
                        if (LauncherState.navStack.length > 0) {
                            LauncherState.mode = LauncherState.modeMenu;
                            event.accepted = true;
                            return;
                        }

                        // Not reached from the menu (apps mode, a typed
                        // prefix route, or recordaudio's mid-flow IPC
                        // entry) — least-surprising choice, mirroring the
                        // menu-root rule two branches up: do nothing.
                        // Escape stays the one way to dismiss from here.
                        event.accepted = true;
                    }
                }

                // ── Sort toggle — cycles alpha/frecency on click and
                //    re-sorts immediately (filteredApps above reads
                //    launcherWindow.sortMode inside its own binding
                //    evaluation, so it re-runs automatically). The glyph
                //    and ThemedToolTip both reflect the ACTIVE mode so it's
                //    discoverable without clicking. A plain MouseArea never
                //    takes keyboard focus in QML — only an explicit
                //    forceActiveFocus() call would — so this can never
                //    steal focus from searchField; this is a static fact
                //    about the type, not something interactively probed
                //    (no click-injection tool exists on this host). Sits
                //    inside `panel`, so — like searchField and every result
                //    row — it stacks above the full-surface dismiss scrim
                //    declared before `panel` and never triggers it.
                Item {
                    id: sortToggle
                    visible: !launcherWindow.themeBrowser && !launcherWindow.wallpaperGallery
                        && LauncherState.mode !== "keybinds" && LauncherState.mode !== "fastfetchlogo"
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: Design.iconSizeMd + Design.spacingSm * 2
                    height: Design.iconSizeMd + Design.spacingSm * 2

                    ShellText {
                        anchors.centerIn: parent
                        symbol: launcherWindow.sortMode === launcherWindow.sortModeFrecency ? "trending_up" : "sort_by_alpha"
                        font.pixelSize: Design.iconSizeMd
                        textFormat: Text.PlainText
                        color: sortToggleMouseArea.containsMouse ? Colours.onSurface : Colours.onSurfaceVariant

                        Behavior on color {
                            enabled: Motion.motionEnabled
                            ColorAnimation {
                                duration: Motion.colourDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Motion.colourEasing
                            }
                        }
                    }

                    MouseArea {
                        id: sortToggleMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: launcherWindow.toggleSortMode()
                    }

                    ThemedToolTip {
                        visible: sortToggleMouseArea.containsMouse
                        text: launcherWindow.sortMode === launcherWindow.sortModeFrecency ? "Sort: Most used" : "Sort: A→Z"
                    }
                }
            }

            // ── Results area — mode Loader (quick task 260822-sht, Task 2)
            //    ──────────────────────────────────────────────────────────
            // Task 1 shipped a single fixed apps ListView here; Task 2
            // replaces it with a Loader whose `sourceComponent` switches on
            // `LauncherState.mode`, per D-1 Option B's own "one frame,
            // shared search field and chrome, results area swaps component
            // per content type" shape. Every Component below instantiates
            // an item exposing the same duck-typed trio `_activeItem()` /
            // `moveSelection()` / `activateCurrent()` read: `currentIndex`,
            // `count`, `activate()`.
            //
            // No explicit `height:` here — a `Loader` with only `width` set
            // auto-sizes its own height to the loaded item's height (Qt's
            // documented default), so `contentColumn`'s `Column` layout
            // keeps reflowing correctly as the loaded item's own height
            // varies mode to mode, exactly as it did when `resultsList` was
            // this Column's direct child.
            Flickable {
                id: resultsViewport
                width: parent.width
                readonly property real naturalHeight: resultsLoader.item?.implicitHeight ?? 0
                readonly property real homeTitleHeight: AppearanceStyle.homeComputer && homeTitle.visible ? homeTitle.height + contentColumn.spacing : 0
                readonly property real paperTitleHeight: paperTitle.visible ? paperTitle.height + contentColumn.spacing : 0
                readonly property real heightLimit: Math.max(1, launcherWindow.height - searchRow.height - contentColumn.spacing - 32
                        - homeTitleHeight - paperTitleHeight
                        - (questTitle.visible ? questTitle.height + contentColumn.spacing : 0)
                        - (questHint.visible ? questHint.height + contentColumn.spacing : 0)
                        - (themeHeader.visible ? themeHeader.height + contentColumn.spacing : 0))
                height: launcherWindow.wallpaperGallery ? naturalHeight : Math.min(naturalHeight, heightLimit)
                contentWidth: width
                contentHeight: resultsLoader.height
                clip: interactive
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds
            }
            ShellText {
                id: questHint
                visible: questTitle.visible && !launcherWindow.shortQuest
                text: LauncherState.mode === "keybinds" ? "↑ ↓ Select     Enter Copy     Esc Close" : "↑ ↓ Select     Enter Open     Esc Close"
                font.pixelSize: Design.fontLabel
                color: Colours.onSurfaceVariant
            }
            Loader {
                id: resultsLoader
                parent: resultsViewport.contentItem
                width: resultsViewport.width
                // Lists scroll their own selection. Fixed compositions scroll as a unit.
                height: sourceComponent === captureComponent || sourceComponent === themePickerComponent || sourceComponent === desktopPickerComponent
                    || sourceComponent === iconModeComponent || sourceComponent === appGridComponent
                    || sourceComponent === clipboardWipeConfirmComponent
                    ? resultsViewport.naturalHeight : resultsViewport.height
                onSourceComponentChanged: resultsViewport.contentY = 0
                sourceComponent: {
                    if (LauncherState.query.trim() && (LauncherState.mode === LauncherState.modeApps
                        || (LauncherState.mode === LauncherState.modeMenu && !LauncherState.navStack.length)))
                        return commandComponent;
                    if (LauncherState.mode === "capture" || LauncherState.mode.startsWith("capture-result-"))
                        return captureComponent;
                    switch (LauncherState.mode) {
                    case LauncherState.modeCalc:
                        return calcComponent;
                    case LauncherState.modeFiles:
                        return filesComponent;
                    case LauncherState.modePkg:
                        return pkgComponent;
                    case LauncherState.modeIcon:
                        return iconModeComponent;
                    case LauncherState.modeFont:
                        return fontModeComponent;
                    case LauncherState.modeCommands:
                        return commandComponent;
                    case LauncherState.modeWebSearch:
                        return webSearchComponent;
                    case LauncherState.modeProviderList:
                        return providerListComponent;
                    case LauncherState.modeClipboard:
                        return clipboardComponent;
                    case LauncherState.modeSymbols:
                        return emojiComponent;
                    case LauncherState.modeMenu:
                        return menuComponent;
                    // "updates"/"systeminfo" (R-1/R-2, quick task
                    // 260822-sht, Task 4) are raw string literals rather
                    // than LauncherState.mode* constants — these two modes
                    // are reachable ONLY via MenuTree.qml's own `mode:
                    // "updates"`/`mode: "systeminfo"` leaf fields (System ▸
                    // Updates, System ▸ System info), never via a typed
                    // route prefix, so they have no reason to live in
                    // LauncherState.qml's prefix-routing table — the exact
                    // same reasoning Tools ▸ Clipboard's `mode: "clipboard"`
                    // already established for a mode value written as a
                    // literal in MenuTree.qml. Task 4 does not touch
                    // LauncherState.qml.
                    // "wallpaper" (quick task 260826-wl3) — same
                    // literal-mode precedent as "updates"/"systeminfo"
                    // below: reachable only via `qs ipc call launcher open
                    // wallpaper` (which Super+W and Style > Wallpaper both
                    // go through) and never via a typed route prefix, so it
                    // stays out of LauncherState's prefix table too.
                    case "wallpaper":
                        return wallpaperComponent;
                    case "systeminfo":
                        return systemInfoComponent;
                    case "theme": return desktopPickerComponent;
                    case "palette":
                        return themePickerComponent;
                    case "barorientation":
                        return barOrientationPickerComponent;
                    // "recordaudio"/"clipboardwipe" (quick task
                    // 260822-sht, Task 6, consumers 4 and 5) — same
                    // raw-literal shape. "recordaudio" is reached via the
                    // launcher IPC directly from `record-toggle.sh`'s own
                    // `pick_audio()`, not a MenuTree leaf — the one
                    // exception to "MenuTree-only-reachable" the comment
                    // above names, because this mode fires mid-flow from
                    // a running script, not from browsing the menu.
                    case "recordaudio":
                        return recordAudioPickerComponent;
                    case "clipboardwipe":
                        return clipboardWipeConfirmComponent;
                    // "keybinds" (quick task 260822-sht, Task 9) — same
                    // raw-literal, MenuTree-only-reachable shape.
                    case "keybinds":
                        return keybindsComponent;
                    case "fastfetchlogo":
                        return fastfetchLogoComponent;
                    default:
                        return BarStyle.windows && !AppearanceStyle.homeComputer && !LauncherState.query.trim() ? appGridComponent : appsComponent;
                    }
                }
            }

            // ── Apps mode (Task 1's original view, now Loader-hosted) ────
            Component {
                id: appGridComponent
                AppGrid {
                    apps: launcherWindow.filteredApps
                    maxHeight: Math.max(72, launcherWindow.height - 170)
                    onLaunchRequested: entry => launcherWindow.launchEntry(entry)
                    onMenuRequested: { LauncherState.mode = LauncherState.modeMenu; searchField.forceActiveFocus(); }
                }
            }

            Component {
                id: appsComponent

                ListView {
                    id: resultsList
                    width: resultsLoader.width
                    implicitHeight: Math.min(BarStyle.mac ? 240 : 360, count * 48)
                    clip: true
                    model: launcherWindow.filteredApps
                    currentIndex: 0
                    // Replaces the reset that used to live in searchField's
                    // own onTextChanged — `filteredApps` (and therefore
                    // `model`) changes on every query keystroke, so resetting
                    // here keeps the highlighted row from pointing at a
                    // now-unrelated app after a refilter.
                    onModelChanged: currentIndex = 0

                    // Duck-typed `activate()` Launcher.qml's `activateCurrent()`
                    // reads — delegates to `launchCurrent()`, which is only
                    // ever called while THIS item is the loaded one.
                    function activate() {
                        launcherWindow.launchCurrent();
                    }

                    delegate: Rectangle {
                        id: resultDelegate
                        required property var modelData
                        required property int index

                        width: resultsList.width
                        height: 48
                        radius: AppearanceStyle.controlRadius(8)
                        readonly property bool paperSelected: AppearanceStyle.paper && resultsList.currentIndex === resultDelegate.index
                        color: paperSelected || (panel.spotlight && resultsList.currentIndex === resultDelegate.index) ? Colours.primaryContainer
                            : resultsList.currentIndex === resultDelegate.index ? Colours.surfaceVariant : "transparent"
                        Rectangle {
                            visible: AppearanceStyle.paper
                            width: 2
                            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                            color: resultDelegate.paperSelected ? Colours.primary : Colours.outline
                        }

                        // ── App icon (quick task 260822-sht, Task 1 REWORK
                        //    ROUND 2, defect 2) — sized from Design.iconSizeMd,
                        //    the same 24px token NotifGroup.qml's own row icon
                        //    slot settled on after its round-11 measured gate
                        //    (dashboard/Design.qml:539); no new token needed.
                        //    Two tiers only (no "picture" tier — a DesktopEntry
                        //    has just one `icon` field): the resolved icon, or
                        //    a generic glyph placeholder so a row with no
                        //    resolvable icon still renders cleanly and stays
                        //    aligned with rows that do have one.
                        HomeBevel {
                            visible: AppearanceStyle.homeComputer
                            anchors.fill: parent
                            anchors.margins: 1
                            face: resultsList.currentIndex === resultDelegate.index ? Colours.primaryContainer : Colours.surface
                            inset: resultsList.currentIndex === resultDelegate.index
                            focused: inset
                        }
                        Item {
                            id: iconSlot
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: panel.spotlight ? 32 : Design.iconSizeMd
                            height: width

                            readonly property string artwork: panel.spotlight ? DockApps.artwork(resultDelegate.modelData.id) : ""
                            readonly property string _iconSrc: artwork ? Qt.resolvedUrl("../../assets/macos/" + artwork + ".svg") : launcherWindow.resolveAppIconSource(resultDelegate.modelData.icon || "")

                            HomeIcon {
                                anchors.fill: parent
                                visible: AppearanceStyle.homeComputer
                                glyph: HomeComputer.glyphFor(resultDelegate.modelData)
                            }
                            Image {
                                id: iconImage
                                anchors.fill: parent
                                visible: !AppearanceStyle.homeComputer && !AppearanceStyle.paper && iconSlot._iconSrc.length > 0 && status !== Image.Error
                                sourceSize: Qt.size(iconSlot.width, iconSlot.height)
                                source: iconSlot._iconSrc
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                            }

                            ShellText {
                                anchors.centerIn: parent
                                visible: !AppearanceStyle.homeComputer && !iconImage.visible
                                symbol: "apps"
                                font.pixelSize: Design.iconSizeMd
                                textFormat: Text.PlainText
                                color: resultDelegate.paperSelected ? Colours.onPrimaryContainer : Colours.onSurfaceVariant
                            }
                        }

                        Column {
                            anchors.left: iconSlot.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: Design.spacingSm
                            spacing: 0

                            ShellText {
                                text: resultDelegate.modelData.name || ""
                                color: resultDelegate.paperSelected ? Colours.onPrimaryContainer : Colours.onSurface
                                font.pixelSize: 15
                            }
                            ShellText {
                                visible: (resultDelegate.modelData.comment || "") !== ""
                                text: resultDelegate.modelData.comment || ""
                                color: resultDelegate.paperSelected ? Colours.onPrimaryContainer : Colours.onSurfaceVariant
                                font.pixelSize: 11
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                resultsList.currentIndex = resultDelegate.index;
                                launcherWindow.launchCurrent();
                            }
                        }
                    }
                }
                // NO scroll indicator here, deliberately: this ListView is the ROOT of
                // a Component, which may hold exactly one item, so a sibling bar is a
                // hard parse error (measured: 'Invalid component body specification').
                // Wrapping it in an Item would change what resultsLoader.item IS, and
                // Launcher duck-types that object's activate()/currentIndex — not worth
                // breaking a working contract for an indicator on a keyboard-driven list.
            }

            // ── `=` calc, `@` websearch, `/` files — thin wrappers around
            //    the three standalone mode files (quick task 260822-sht,
            //    Task 2). ───────────────────────────────────────────────
            Component {
                id: calcComponent

                CalcMode {
                }
            }

            Component {
                id: webSearchComponent

                WebSearchMode {
                }
            }

            Component {
                id: filesComponent

                FilesMode {
                }
            }

            // `pkg` packages (quick task 260828-75k). Activating a row opens
            // the workbench on that package rather than installing or
            // removing it — a launcher row is a lookup, and a transaction
            // started from a fuzzy match on a half-typed name is exactly
            // the accident this shell should not make easy.
            Component {
                id: pkgComponent

                PkgMode {
                }
            }

            // `icon`/`font` word routes (quick task 260828-ah9, D-01) —
            // Specimen's typed half, `dismissCallback` resolved in THIS
            // document's scope exactly like `wallpaperComponent` below.
            Component {
                id: iconModeComponent

                IconMode {
                    dismissCallback: launcherWindow._beginDismiss
                }
            }

            Component {
                id: fontModeComponent

                FontMode {
                    dismissCallback: launcherWindow._beginDismiss
                }
            }

            // ── Menu mode — the 9 D-2 verb-based roots (quick task
            //    260822-sht, Task 3). `dismissCallback` is evaluated in
            //    THIS Component's own enclosing scope (Launcher.qml's own
            //    document), where `launcherWindow` is a visible id, then
            //    handed to MenuMode.qml as a plain function-valued
            //    property — MenuMode.qml lives in a separate file and has
            //    no other way to close the surface it's hosted in. ──────
            Component {
                id: menuComponent

                MenuMode {
                    dismissCallback: launcherWindow._beginDismiss
                }
            }

            // ── `cmd` commands — the same 9 roots' LEAVES, flattened into
            //    one searchable list (quick task 260829-2ov). Same
            //    `dismissCallback` shape as `menuComponent` above and for
            //    the same reason: CommandMode.qml is a separate document
            //    and has no other way to close the surface hosting it. ────
            Component {
                id: commandComponent

                CommandMode {
                    unified: LauncherState.mode !== LauncherState.modeCommands
                    apps: unified ? launcherWindow.sortedApps : []
                    onAppRequested: entry => launcherWindow.launchEntry(entry)
                    onSettingsRequested: row => launcherWindow.settingsRowRequested(row)
                    dismissCallback: launcherWindow._beginDismiss
                }
            }

            // ── System ▸ Updates / System ▸ System info (quick task
            //    260822-sht, Task 4 — R-1/R-2). Read-only report views;
            //    neither dismisses on activate() since there is nothing to
            //    "pick" — the user reads the list and closes the launcher
            //    themselves (Escape/click-outside), same as leaving apps
            //    mode open after a search that didn't launch anything. ────
            // ── Style > Wallpaper (quick task 260826-wl3) — the
            //    horizontal carousel with live preview. `dismissCallback`
            //    is resolved in THIS document's scope, where
            //    `launcherWindow` is visible, then handed over as a plain
            //    function-valued property, exactly as menuComponent does.
            //    `query` is bound so the search field filters the strip.
            Component {
                id: wallpaperComponent

                WallpaperMode {
                    stageHeight: launcherWindow.height
                    onFilterChosen: Qt.callLater(() => searchField.forceActiveFocus())
                    onSearchRequested: { launcherWindow.wallpaperSearch = !launcherWindow.wallpaperSearch; searchField.forceActiveFocus(); }
                    dismissCallback: launcherWindow._beginDismiss
                    query: LauncherState.query
                }
            }

            Component {
                id: systemInfoComponent

                SystemInfoMode {
                }
            }

            Component {
                id: desktopPickerComponent
                DesktopPicker {
                    query: LauncherState.query
                    preferredDesktop: launcherWindow.desktopPickerReturn?.desktop || AppearanceStyle.desktop
                    availableHeight: resultsViewport.heightLimit
                    onDesktopRequested: desktop => {
                        AppearanceStyle.apply("--desktop", desktop);
                        launcherWindow._beginDismiss();
                    }
                }
            }

            Component {
                id: themePickerComponent

                ThemeMode {
                    entries: paletteCatalog.entries
                    loading: paletteCatalog.running
                    query: LauncherState.query
                    previewEnabled: !launcherWindow._dismissing
                    returnToDesktopThemes: launcherWindow.desktopPickerReturn !== null
                    dismissCallback: launcherWindow._beginDismiss
                }
            }

            Component {
                id: barOrientationPickerComponent

                PickerMode {
                    pickerId: "barorientation"
                    dismissCallback: launcherWindow._beginDismiss
                }
            }

            // ── Capture ▸ Record toggle audio / Tools ▸ Clipboard wipe
            //    (quick task 260822-sht, Task 6, consumers 4 and 5). Same
            //    dismiss-on-Enter shape as the two Components above. ────
            Component {
                id: captureComponent
                CaptureMode {
                    onChosen: command => {
                        launcherWindow.afterDismissCommand = command;
                        launcherWindow._beginDismiss();
                    }
                }
            }
            Component {
                id: recordAudioPickerComponent

                PickerMode {
                    pickerId: "recordaudio"
                    dismissCallback: launcherWindow._beginDismiss
                }
            }

            Component {
                id: clipboardWipeConfirmComponent

                ConfirmMode {
                    confirmId: "clipboardwipe"
                    dismissCallback: launcherWindow._beginDismiss
                }
            }

            Component {
                id: fastfetchLogoComponent

                PickerMode {
                    pickerId: "fastfetchlogo"
                    dismissCallback: launcherWindow._beginDismiss
                }
            }

            // Learn → Keybinds opens the full shortcut catalogue.
            Component {
                id: keybindsComponent

                KeybindsMode {
                    dismissCallback: launcherWindow._beginDismiss
                }
            }

            // ── `;` providerlist — rows listing the other five routable
            //    prefixes (quick task 260822-sht, Task 2). Like-for-like
            //    with the retired `providerlist` provider, not net-new
            //    (this task's own plan text). Selecting a row sets
            //    `LauncherState.query` to that provider's bare prefix
            //    character and does NOT dismiss the surface — the point is
            //    to keep typing inside the chosen mode, exactly like typing
            //    the prefix character directly would. ────────────────────
            Component {
                id: providerListComponent

                Item {
                    id: providerListRoot
                    width: resultsLoader.width
                    implicitHeight: Math.min(320, Math.max(providerListRoot._entries.length, 1) * 40)

                    readonly property var _entries: [
                        {
                            prefix: "=",
                            label: "Calculator"
                        },
                        {
                            prefix: "/",
                            label: "Files"
                        },
                        {
                            prefix: ":",
                            label: "Clipboard"
                        },
                        {
                            prefix: ".",
                            label: "Symbols"
                        },
                        {
                            prefix: "@",
                            label: "Web search"
                        },
                        {
                            prefix: "pkg ",
                            label: "Packages"
                        },
                        // `cmd` (quick task 260829-2ov). `icon`/`font` are
                        // still absent from this list — they were never
                        // added when 260828-ah9 introduced them, and
                        // closing that gap is a separate change from
                        // opening this one.
                        {
                            prefix: "cmd ",
                            label: "Commands"
                        }
                    ]
                    property int currentIndex: 0
                    readonly property int count: providerListRoot._entries.length

                    function activate() {
                        const entry = providerListRoot._entries[providerListRoot.currentIndex];
                        if (entry)
                            LauncherState.query = entry.prefix;
                    }

                    ListView {
                        id: providerListView
                        anchors.fill: parent
                        clip: true
                        interactive: false
                        model: providerListRoot._entries
                        currentIndex: providerListRoot.currentIndex

                        delegate: Rectangle {
                            id: providerDelegate
                            required property var modelData
                            required property int index

                            width: providerListView.width
                            height: 40
                            radius: 8
                            color: providerListRoot.currentIndex === providerDelegate.index ? Colours.surfaceVariant : "transparent"

                            Row {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 12
                                spacing: Design.spacingSm

                                ShellText {
                                    text: providerDelegate.modelData.prefix
                                    color: launcherWindow.menuAccent
                                    font.pixelSize: 15
                                    font.bold: true
                                }
                                ShellText {
                                    text: providerDelegate.modelData.label
                                    color: Colours.onSurface
                                    font.pixelSize: 15
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    providerListRoot.currentIndex = providerDelegate.index;
                                    providerListRoot.activate();
                                }
                            }
                        }
                    }
                    // Scroll indicator (quick task 260828-pol). Sibling of the view,
                    // never a child: a Flickable/ListView appends Item children to its
                    // scrolled contentItem, so a bar declared inside scrolls away.
                    ThemedScrollBar {
                        flickable: providerListView
                    }
                }
            }

            // ── `.` symbols / Tools ▸ Emoji (quick task 260822-sht, Task
            //    7). `dismissCallback` is evaluated in THIS Component's own
            //    enclosing scope, same reasoning as `menuComponent` above —
            //    picking a glyph is a decisive one-shot action, same shape
            //    as a PickerMode pick. ─────────────────────────────────────
            Component {
                id: emojiComponent

                EmojiMode {
                    dismissCallback: launcherWindow._beginDismiss
                }
            }

            // ── `:` clipboard / Tools ▸ Clipboard (quick task 260822-sht,
            //    Task 8) — the last of the six prefix routes to get its
            //    real component; no placeholder remains in this Loader.
            //    `dismissCallback` fires on restore-pick, same one-shot
            //    shape as EmojiMode above (wipe-all instead switches
            //    `LauncherState.mode` without dismissing, same as any
            //    other mode handoff). ─────────────────────────────────────
            Component {
                id: clipboardComponent

                ClipboardMode {
                    dismissCallback: launcherWindow._beginDismiss
                }
            }
        }
    }

    // ── Click-outside dismiss — Overview.qml's proven grab shape,
    //    reused verbatim (this task's own plan text names this line). ────
    SurfaceFocusGrab {
        requested: !BarStyle.bottomBar
        surface: launcherWindow
        companion: launcherWindow.wallpaperGallery || launcherWindow.themeBrowser ? null
            : launcherWindow.paperButton?.paperBar ?? launcherWindow.questRail
        onDismissed: launcherWindow._beginDismiss()
    }

    // forceActiveFocus() is required for the field above to actually
    // receive typed input under WlrKeyboardFocus.OnDemand — Overview.qml's
    // own content Item ships the identical mechanism one level up; here
    // the field itself is the equivalent target (see header note).
    Component.onCompleted: {
        MenuTree.refreshApps();
        LauncherState.reset();
        if (!launcherWindow.hoverSummoned) InterfaceSounds.play("launch");
        searchField.forceActiveFocus();
        // Operator round 12 — construction IS the open event (the surface
        // is built fresh on every summon), so the summon's provenance is
        // captured here and the abandoned-peek timer starts.
        launcherWindow._hoverArmEligible = launcherWindow.hoverSummoned;
        if (launcherWindow._hoverArmEligible)
            hoverIdleTimer.start();
    }
}
