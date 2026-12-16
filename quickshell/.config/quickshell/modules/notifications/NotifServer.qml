// NotifServer.qml — the shell's own org.freedesktop.Notifications owner
// (Phase 19 Plan 01 tracer, QNOTIF-01, T-19-02; extended Plan 19-04 for
// gestures/replaces_id, extended Plan 19-05 for history persistence,
// do-not-disturb ownership and the suppression predicate — QNOTIF-07/09).
//
// pragma Singleton (below) + qmldir's `singleton` keyword are BOTH
// required for bare `NotifServer.propertyName`-style access to resolve at
// all — the same binary-verified finding Colours.qml/Motion.qml/Design.qml
// each restate in their own header (12-06). Both are present here.
//
// ── Capability declaration (D-19-38) ─────────────────────────────────────
// Declares exactly the wire-capability set D-19-38 locks: `body`,
// `body-markup`, `body-hyperlinks`, `actions`, `icon-static`,
// `persistence`. `action-icons`, `inline-reply` and `sound` are
// deliberately left at their `false` default — a false capability claim is
// how senders get silently misrendered, and D-19-38's own text is
// "declare only what is actually implemented." `body` and `actions` are
// the two load-bearing flags for blueman's bluetooth-pairing prompt
// (D-19-39) — neither may ever be dropped; see this plan's
// <reversibility> record on Task 2 and register row T-19-02.
//
// `keepOnReload: true` so a QML hot reload during ordinary theming work
// does not drop in-flight notifications — this shell reloads far more
// often than either reference shell's own deployment (RESEARCH.md
// Pitfall 2's framing, applied here to the server itself rather than only
// to persistence).
//
// ── Public surface (RESEARCH.md § Recommended Project Structure) ────────
// `popups` (the in-flight list), `history`, `dnd`, `unreadCount`, and the
// verbs `dismiss(id)`, `clearAll()`, `openCentre()`, `toggleDnd()` — all
// implemented for real as of this plan. `centreOpen`/`fullscreenBlocking`
// are two more inputs to the suppression predicate below, both plain
// externally-writable properties rather than verbs: `fullscreenBlocking`
// is set by shell.qml's own single fullscreen-focus owner via a `Binding`
// (RESEARCH.md Pattern 6 — reused verbatim, never recomputed here), and
// `centreOpen` is left for Plan 19-06's own centre surface to bind off its
// window lifecycle, mirroring the `panelOpen`/`drawerOpen` precedent
// (AudioBackend.panelOpen, MediaBackend.drawerOpen) rather than a second
// verb pair here.
pragma Singleton
import QtQml
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "../dashboard"
import ".."

Singleton {
    id: root

    // ── In-flight popup list — a plain JS array of NotifData wrappers,
    //    reassigned (never mutated in place) so QML's list<QtObject>
    //    change notification fires on every add/remove. New arrivals
    //    prepend, so the ListView they back renders the newest card at
    //    the top of the stack (D-19-01's placement, D-19-02's ordering). ─
    property var popups: []
    property int popupCapacity: Design.notifMaxVisiblePopups
    property int overflowCount: 0

    // ── History (D-19-24/25/26/27/30) — a plain JS array of history-shape
    //    objects (id/appName/summary/body/appIcon/image/urgency/timestamp),
    //    NOT NotifData QtObject wrappers: a suppressed notification is
    //    recorded here directly from the D-Bus arrival (see onNotification
    //    below) with no popup wrapper ever created for it, so history's
    //    own item shape has to stand on its own regardless of whether a
    //    popup ever existed. Newest-first, same ordering convention as
    //    `popups`. Capped at Design.notifHistoryCap, oldest dropped.
    property var historyExpandedApps: ({})
    property string historyAnchor: ""
    property var history: []
    readonly property int historyCapacity: Design.notifHistoryCap
    onHistoryCapacityChanged: trimHistory()

    // ── Do-not-disturb (D-19-36, QNOTIF-09) — persisted to disk through
    //    the SAME file-backed mechanism as `history` below, never the
    //    toolkit's own hot-reload-scoped persistence type (RESEARCH.md
    //    Pitfall 2 — that type's prototype chain ties it to a QML
    //    hot-reload event, not to disk, so it would look like it works
    //    during development and silently reset the first time the
    //    restart wrapper respawns the process).
    property bool dnd: false

    readonly property int unreadCount: root.history.filter(entry => entry.unread === true).length
    property bool historyVisible: false
    onHistoryVisibleChanged: if (historyVisible) markRead()

    // ── The other three suppression inputs (D-19-33..35, QNOTIF-10) ─────
    // `gaming` — read independently off the SAME on-disk truth file
    // ToggleState.qml's gaming tile also reads (~/.cache/gaming-mode).
    // This is a duplicate READ of one fact, not a second source of truth
    // for it: nothing here ever writes this file, and D-19-35's own
    // independence requirement ("gaming mode must not reach in and flip
    // the DND tile's visible state") is about DND's OWN value, which nothing
    // below ever touches from this branch.
    FileView {
        id: gamingFile
        path: Quickshell.env("HOME") + "/.cache/gaming-mode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    readonly property string _gamingRaw: (gamingFile.text() || "").trim()
    readonly property bool gaming: (root._gamingRaw.length > 0 ? root._gamingRaw : "off") === "on"

    property bool centreOpen: false
    property bool fullscreenBlocking: false
    property bool desktopUnavailable: false

    property bool desktopIdle: false
    readonly property string suppressionReason: root.desktopUnavailable ? "desktop unavailable"
        : root.dnd ? "do not disturb" : FocusSession.quiet ? "focus session"
        : root.gaming ? "gaming mode" : root.centreOpen ? "inbox open"
        : root.fullscreenBlocking ? "fullscreen" : ""
    onSuppressionReasonChanged: if (suppressionReason) dismissAllPopups()

    // ── Do-not-disturb toast copy (D-19-36, 19-UI-SPEC.md's Copywriting
    //    Contract, verbatim) — declared here rather than inside the toast
    //    frame itself, so `Toast.qml` (Plan 19-05 Task 3) stays a generic
    //    chrome-only frame with zero DND-specific strings; the frame's own
    //    header records why. Emitted through `dndToggled` below rather
    //    than read directly, so a future caller never needs to know these
    //    property names exist. ─────────────────────────────────────────
    readonly property string dndOnHeading: "Do not disturb enabled"
    readonly property string dndOnBody: "Popup notifications are now disabled"
    readonly property string dndOffHeading: "Do not disturb disabled"
    readonly property string dndOffBody: "Popup notifications are now enabled"

    // Fired ONLY from toggleDnd() below — never from the state file's own
    // initial load — so a toast never fires on shell startup, only on a
    // genuine user-driven toggle (from the tile OR a future keyboard
    // shortcut, per D-19-36's own "especially when driven from Super+N"
    // framing).
    signal inboxRequested(var output)
    signal dndToggled(bool newValue, string heading, string body)

    // ── dismiss(id) — removes the matching wrapper from `popups` (never
    //    mutates the array in place). Called by NotifCard.qml's own D-19-04
    //    auto-dismiss timer AND every gesture path (drag, middle-click,
    //    click-with-no-single-action) — one code path, so "no gesture
    //    destroys data" (this plan's own must_haves) is a property of
    //    THIS function rather than something every caller re-proves.
    //
    //    CORRECTED this plan (Plan 19-05): Plan 19-04's own version of this
    //    function pushed the dismissed wrapper into `history` here — correct
    //    while nothing recorded history any earlier, but this plan's own
    //    onNotification handler below now records EVERY arrival into
    //    history unconditionally, before suppression is even decided. A
    //    second push here would double-record every dismissed notification
    //    and, worse, a genuinely suppressed notification (never popped, so
    //    never dismissed) would have gone unrecorded entirely under the old
    //    scheme — exactly the "silently destroyed" case D-19-33 forbids.
    //    "No gesture destroys data" now holds for a STRONGER reason: the
    //    record exists before any gesture is even possible. ───────────────
    function dismiss(id) {
        removePopupAt(root.popups.findIndex(wrapper => wrapper.notifId === id));
    }

    function removePopupAt(idx) {
        if (idx === -1)
            return;
        var wrapper = root.popups[idx];
        var next = root.popups.slice();
        next.splice(idx, 1);
        root.popups = next;
        retirePopup(wrapper);
    }

    // Save plain history for one undo. Release live notification objects as
    // soon as they are dismissed so reload cannot replay dismissed items.
    property var dismissedEntries: []
    property var previousOrder: []
    Timer {
        id: undoTimeout
        interval: 6500
        onTriggered: root.forgetDismissal()
    }
    function forgetDismissal() {
        undoTimeout.stop();
        dismissedEntries = [];
        previousOrder = [];
    }
    function dismissHistory(appName) {
        const removed = history.filter(item => appName === null || item.appName === appName);
        if (!removed.length) return;
        InterfaceSounds.play("dismiss");
        previousOrder = history.map(item => item.key);
        dismissedEntries = removed.map(item => root._portableEntry(item));
        root._releaseTrackedForEntries(removed);
        history = appName === null ? [] : history.filter(item => item.appName !== appName);
        root._writeState();
        undoTimeout.restart();
    }
    function undoDismissal() {
        if (!dismissedEntries.length) return;
        InterfaceSounds.play("undo");
        const entries = new Map(dismissedEntries.map(item => [item.key, item]));
        const oldKeys = new Set(previousOrder);
        // A sender can arrive again with the same id and text during Undo.
        // Its live entry belongs with the new arrivals, ahead of the snapshot.
        const merged = history.filter(item => !oldKeys.has(item.key) || entries.has(item.key));
        for (const item of history) entries.set(item.key, item);
        for (const item of merged) entries.delete(item.key);
        for (const key of previousOrder)
            if (entries.has(key)) merged.push(entries.get(key));
        root._releaseTrackedForEntries(merged.slice(Design.notifHistoryCap));
        history = merged.slice(0, Design.notifHistoryCap);
        forgetDismissal();
        root._writeState();
    }
    function clearAll() { dismissHistory(null); }

    function trimHistory() {
        if (root.history.length <= root.historyCapacity) return;
        root._releaseTrackedForEntries(root.history.slice(root.historyCapacity));
        root.history = root.history.slice(0, root.historyCapacity);
        root._writeState();
    }

    function markRead() {
        if (!root.unreadCount) return;
        root.history = root.history.map(entry =>
            entry.unread ? Object.assign({}, entry, {unread: false}) : entry);
        root._writeState();
    }

    // The ListView may still paint its removal animation. Once it finishes,
    // release the wrapper and its signal connections to the live notification.
    function retirePopup(wrapper) {
        wrapper.popup = false;
        wrapper.destroy(Motion.emphasizedOutDuration);
    }

    // The newest alerts get the visible slots. Older alerts move straight
    // to the inbox, with a timed summary in the stack.
    function fitPopups(pending) {
        const capacity = Math.max(1, root.popupCapacity);
        const limit = root.overflowCount > 0 || pending.length > capacity
            ? Math.max(1, capacity - 1) : capacity;
        const displaced = pending.splice(limit);
        root.popups = pending;
        if (displaced.length && capacity > 1) {
            root.overflowCount += displaced.length;
            overflowExpiry.restart();
        }
        for (const wrapper of displaced) retirePopup(wrapper);
    }
    onPopupCapacityChanged: {
        if (root.popupCapacity === 1) {
            root.overflowCount = 0;
            overflowExpiry.stop();
        }
        fitPopups(root.popups.slice());
    }

    Timer {
        id: overflowExpiry
        interval: Design.notifPopupTimeoutMs
        onTriggered: root.overflowCount = 0
    }

    function dismissAllPopups() {
        var previous = root.popups;
        root.popups = [];
        overflowExpiry.stop();
        root.overflowCount = 0;
        for (const wrapper of previous) retirePopup(wrapper);
    }

    function openCentre() {
        // Plan 19-06 builds the centre's own PanelWindow/summon mechanism
        // and binds `centreOpen` off its own lifecycle (the panelOpen/
        // drawerOpen precedent, not a second verb here). This verb wires
        // only the suppression-clearing half D-19-37 requires, so a future
        // summon path calling it inherits the correct behaviour for free.
        root.centreOpen = true;
        root.dismissAllPopups();
    }

    property bool _dndTogglePending: false
    property bool _savedDnd: false

    function toggleDnd() {
        root.dnd = !root.dnd;
        root._dndTogglePending = true;
        root._writeState();
    }

    // IDs are unique only for one D-Bus owner. Keep its sequence across
    // QML reloads so replay restores actions without changing history.
    PersistentProperties {
        id: session
        property string epoch: Date.now().toString(36) + "-" + Math.random().toString(36).slice(2)
        property string pendingState: ""
    }

    property var _trackedByKey: ({})

    Component {
        id: notifDataComponent
        NotifData {
            id: popupData
            onNotificationClosed: root.removePopupAt(root.popups.indexOf(popupData))
        }
    }

    Component {
        id: historyWatcher
        Connections {
            required property string key
            function refresh() { root._refreshHistory(key, true); }
            function onSummaryChanged() { Qt.callLater(refresh); }
            function onBodyChanged() { Qt.callLater(refresh); }
            function onAppNameChanged() { Qt.callLater(refresh); }
            function onAppIconChanged() { Qt.callLater(refresh); }
            function onImageChanged() { Qt.callLater(refresh); }
            function onUrgencyChanged() { Qt.callLater(refresh); }
            function onDesktopEntryChanged() { Qt.callLater(refresh); }
            function onActionsChanged() { Qt.callLater(refresh); }
            function onClosed() { root._stopTracking(key, false); }
        }
    }

    function _historyKey(id, appName, summary, body) {
        return String(id) + "|" + String(appName) + "|" + String(summary) + "|" + String(body);
    }

    function _stopTracking(key, dismissLive) {
        const entry = root._trackedByKey[key];
        if (!entry) return;
        delete root._trackedByKey[key];
        entry.watcher.destroy();
        if (dismissLive && entry.notif.tracked) {
            root.dismiss(entry.notif.id);
            entry.notif.tracked = false;
        }
        root._trackedByKeyChanged();
    }

    function _releaseTrackedForEntries(entries) {
        for (const entry of entries) root._stopTracking(entry.key, true);
    }

    function _snapshot(notif, key, timestamp, unread) {
        return {
            key: key, id: notif.id, appName: notif.appName, summary: notif.summary,
            body: notif.body, appIcon: notif.appIcon, image: notif.image,
            desktopEntry: notif.desktopEntry, urgency: notif.urgency, timestamp: timestamp,
            unread: unread
        };
    }

    function _refreshHistory(key, senderUpdate = false) {
        const live = root._trackedByKey[key]?.notif;
        const index = root.history.findIndex(item => item.key === key);
        if (!live || index < 0) return;
        // Quickshell updates the tracked object for replaces_id without
        // emitting another onNotification. Coalesce the field changes and
        // distinguish new content from icon refreshes and reload adoption.
        const previous = root.history[index];
        const changed = senderUpdate && (live.summary !== previous.summary
            || live.body !== previous.body || live.urgency > previous.urgency);
        const entry = root._snapshot(live, key, changed ? Date.now() : previous.timestamp,
            changed ? !root.historyVisible : previous.unread);
        const next = root.history.slice();
        next.splice(index, 1);
        next.splice(changed ? 0 : index, 0, entry);
        root.history = next;
        root._writeState();
        if (changed) root._present(live);
    }

    function _present(notif) {
        if (root.suppressionReason) {
            console.info("NotifServer: id", notif.id, "inbox only:", root.suppressionReason);
            return;
        }
        // A visible card already watches this object and resets its timer.
        if (root.popups.some(wrapper => wrapper.notification === notif)) return;
        const wrapper = notifDataComponent.createObject(root, { notification: notif });
        root.fitPopups([wrapper].concat(root.popups));
        if (!notif.hints["suppress-sound"]) InterfaceSounds.play("notification");
    }

    function _recordHistory(notif) {
        let key = session.epoch + ":" + notif.id;
        // An in-place upgrade may adopt notifications from the old key format.
        if (notif.lastGeneration && !root.history.some(item => item.key === key)) {
            const legacy = root._historyKey(notif.id, notif.appName, notif.summary, notif.body);
            if (root.history.some(item => item.key === legacy)) key = legacy;
            else {
                notif.tracked = false;
                return;
            }
        }

        const watcher = historyWatcher.createObject(root, { key: key, target: notif });
        root._trackedByKey[key] = { notif: notif, watcher: watcher };
        root._trackedByKeyChanged();
        if (notif.lastGeneration) {
            root._refreshHistory(key);
            return;
        }

        const next = [root._snapshot(notif, key, Date.now(), !root.historyVisible)].concat(root.history);
        root._releaseTrackedForEntries(next.slice(Design.notifHistoryCap));
        root.history = next.slice(0, Design.notifHistoryCap);
        root._writeState();
    }

    // History owns the live handle by stable entry key. Give the UI plain
    // values and resolve the action again on click so replaced actions and
    // recycled D-Bus IDs cannot dispatch another notification's action.
    function historyActions(key) {
        const notif = root._trackedByKey[key]?.notif;
        if (!notif || !notif.tracked) return [];
        return Array.from(notif.actions, action => ({identifier: action.identifier, text: action.text}));
    }

    function invokeSessionAction(key, identifier) {
        const notif = root._trackedByKey[key]?.notif;
        if (!notif || !notif.tracked) return;
        for (const action of notif.actions) {
            if (action.identifier === identifier) {
                action.invoke();
                return;
            }
        }
    }

    // Takes the entry's stable `key`, NOT its `id` (quick task 260818-nwo).
    // Keyed on `id` this removed EVERY entry sharing that id, and D-Bus ids
    // are recycled — the live history measured 53 distinct ids across 100
    // entries, so one click could take out up to nine unrelated rows.
    // Falls back to id-matching for entries written before this fix, which
    // have no `key` field.
    function clearOne(key) {
        var removed = root.history.filter(function (item) {
            return item.key === key || (item.key === undefined && String(item.id) === String(key));
        });
        if (removed.length === 0)
            return;
        var next = root.history.filter(function (item) {
            return !(item.key === key || (item.key === undefined && String(item.id) === String(key)));
        });
        root._releaseTrackedForEntries(removed);
        root.history = next;
        root._writeState();
    }

    function clearGroup(appName) { dismissHistory(appName); }

    NotificationServer {
        id: server

        keepOnReload: true

        // ── D-19-38's declared set — see this file's own header table for
        //    the mapping from wire capability to QML property. ───────────
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: notif => {
            // MUST set tracked=true or Quickshell may not retain the
            // object past this handler returning (RESEARCH.md Pattern 1).
            notif.tracked = true;
            if (!root._stateLoaded) root._loadState();

            // D-19-33 — unconditional history record BEFORE the
            // suppression branch: with no soak window and no rollback, a
            // silently destroyed notification leaves no trace at all, so
            // the record has to happen first.
            root._recordHistory(notif);

            if (!notif.lastGeneration) root._present(notif);
        }
    }

    // ── Persistence (D-19-24/25, QNOTIF-09) — one JSON object, one file,
    //    `~/.local/state/quickshell/notifications.json` (XDG state,
    //    deliberately not cache — a cache cleaner would wipe it — and
    //    deliberately not the stow tree, the exact class of mistake Plan
    //    19-03 is in this same phase to undo). Shape: `{ history, dnd }` —
    //    both persisted through the SAME file-backed mechanism, per this
    //    plan's own instruction. `atomicWrites` mirrors WeatherBackend.qml's
    //    own cache-write idiom (T-14-26's write-tearing mitigation). ─────
    property bool _stateLoaded: false
    Timer {
        id: saveTimer
        interval: 25
        onTriggered: root._flushState()
    }

    FileView {
        id: stateFile
        path: Quickshell.env("HOME") + "/.local/state/quickshell/notifications.json"
        watchChanges: false
        blockLoading: true
        blockWrites: true
        atomicWrites: true
        printErrors: false
        onLoaded: root._loadState()
        onLoadFailed: root._loadState()
        onSaved: root._writeFinished(true)
        onSaveFailed: error => {
            console.warn("NotifServer: state write failed: " + error);
            root._writeFinished(false);
        }
    }

    Component.onCompleted: root._loadState()

    // T-19-17 (malformed/hostile state file degrades to empty rather than
    // crashing the shell) — every parse sits inside try/catch behind an
    // explicit shape check, matching Colours.qml/WeatherBackend.qml's own
    // discipline.
    function _loadState() {
        if (root._stateLoaded) return;
        root._stateLoaded = true;
        try {
            const raw = stateFile.text();
            const stored = raw ? JSON.parse(raw) : {};
            root._savedDnd = stored?.dnd === true;
            const obj = session.pendingState ? JSON.parse(session.pendingState) : stored;
            if (Array.isArray(obj)) {
                // A bare array is also a valid history-only shape —
                // tolerated rather than rejected.
                root.history = root._restoredEntries(obj);
            } else if (obj && typeof obj === "object") {
                if (Array.isArray(obj.history))
                    root.history = root._restoredEntries(obj.history);
                if (typeof obj.dnd === "boolean")
                    root.dnd = obj.dnd;
            }
            root._migrateHistoryKeys();
            if (root.historyVisible) root.markRead();
            if (session.pendingState) saveTimer.start();
        } catch (e) {
            console.log("NotifServer: state parse failed, starting empty: " + e);
        }
    }

    // ── One-time migration for pre-260818-nwo state files ───────────────
    // Entries written before the stable-key fix carry no `key`, and the
    // measured live file also carried duplicate rows produced by the replay
    // bug itself (36 of 100 entries recorded in bulk bursts). Backfill the
    // key and drop exact duplicates on the way in, so the very first load
    // after this fix also cleans up the mess the bug left behind — a user
    // should not have to clear a hundred rows by hand to get out of it.
    //
    // Runs on every load and is idempotent: once every entry has a key and
    // no duplicates remain, it makes no change and writes nothing.
    function _migrateHistoryKeys() {
        var seen = {};
        var next = [];
        var changed = false;
        for (var i = 0; i < root.history.length; i++) {
            var item = root.history[i];
            if (!item)
                continue;
            var key = item.key;
            if (key === undefined) {
                key = root._historyKey(item.id, item.appName, item.summary, item.body);
                changed = true;
            }
            if (seen[key]) {
                changed = true;
                continue;
            }
            seen[key] = true;
            if (item.key === undefined) {
                var copy = {};
                for (var f in item)
                    copy[f] = item[f];
                copy.key = key;
                next.push(copy);
            } else {
                next.push(item);
            }
        }
        if (!changed)
            return;
        root.history = next;
        root._writeState();
    }

    // Quickshell's image provider owns these handles for one process only.
    // Icon names and file URLs remain usable across restarts.
    function _portableEntry(entry) {
        if (entry && String(entry.image).startsWith("image://qsimage/"))
            return Object.assign({}, entry, {image: ""});
        return entry;
    }

    function _restoredEntries(entries) {
        return entries.filter(entry => entry && typeof entry === "object").map(entry => {
            var portable = root._portableEntry(entry);
            var live = entry && root._trackedByKey[entry.key]?.notif;
            return live ? Object.assign({}, portable, {image: live.image}) : portable;
        }).slice(0, root.historyCapacity);
    }

    function _writeState() {
        if (!root._stateLoaded) return;
        session.pendingState = JSON.stringify({history: root.history.map(root._portableEntry), dnd: root.dnd});
        if (!saveTimer.running) saveTimer.start();
    }

    // Commit once per short batch. A synchronous atomic commit keeps the
    // FileView completion tied to this snapshot even during a QML reload.
    function _flushState() {
        if (!session.pendingState) return;
        const snapshot = session.pendingState;
        session.pendingState = "";
        stateFile.setText(snapshot);
    }

    function _writeFinished(saved) {
        if (saved) root._savedDnd = root.dnd;
        if (!root._dndTogglePending) return;
        root._dndTogglePending = false;
        if (saved) {
            const dnd = root.dnd;
            root.dndToggled(dnd, dnd ? root.dndOnHeading : root.dndOffHeading,
                           dnd ? root.dndOnBody : root.dndOffBody);
        } else {
            root.dnd = root._savedDnd;
        }
    }
}
