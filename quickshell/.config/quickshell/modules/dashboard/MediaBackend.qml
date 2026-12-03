// MediaBackend.qml — the drawer's single shared reader of media state
// (originally Phase 14 Plan 05, DASH-04, D-35; repointed by Phase 18 Plan
// 08, D-18-05).
//
// ── D-18-05 repoints this file onto Quickshell.Services.Mpris, the
//    toolkit's own native MPRIS singleton, and SUPERSEDES the D-35 fence
//    this header used to carry ("the toolkit's own MPRIS service module is
//    never imported here even though it is installed and importable").
//    That prohibition is lifted by this later decision — the import below
//    is not an accident and not a violation, it is what D-18-05 asks for.
//    (a) What supersedes what: D-18-05 supersedes D-35's import fence.
//        D-35's OTHER half — the tab designs to a fixed contract shape and
//        no consumer re-derives MPRIS state itself — still holds, and
//        still holds structurally: this remains the ONE place in the repo
//        that reads player state, and every field below still flows
//        through named, typed properties rather than a raw player object
//        reaching a view.
//    (b) What changes observably: player-state transitions now arrive as
//        Qt property-change notifications straight off the native D-Bus
//        binding rather than on the next tick of a 1Hz shell-script
//        reader — play/pause, track change and player appearance/
//        disappearance are reflected within one event loop turn instead of
//        within up to one second. With zero players running, this file now
//        starts no process at all, rather than a reader that polled and
//        reported nothing every second. The previous reader's per-tick
//        subprocess churn — roughly ten forks a second while the drawer
//        was open — is gone entirely; the one subprocess that remains
//        (below) is a single-flighted, event-triggered album-art resolve,
//        not a poll.
//    (c) This file remains a READ-ONLY consumer of player state. No MPRIS
//        state is re-derived or cached beyond what the singleton already
//        exposes — `players`/`activePlayer` below are pure projections of
//        `Mpris.players`, recomputed from it, never a second source of
//        truth drifting alongside it.
//    (d) `drawerOpen` is retained by name and still gates the one timer
//        this file keeps (the position-refresh heartbeat below), but 18-05
//        widened what `shell.qml` binds to it (now also
//        `barInstance.requiresMedia`, true from 18-05 onward since the
//        bar's entry list is complete) — so in practice this property is
//        now almost always true. That is this plan's own named always-on
//        charge, measured in `18-BAR-LIVENESS-CHARGE.md`, not an
//        oversight, and the position timer only actually runs while a
//        track is both playing and seekable on top of that.
//
// ── T-14-01's mutator-dispatch discipline, restated for the new dispatch
//    surface. Transport control is now a direct method call on the active
//    `MprisPlayer` object (`togglePlaying()`/`next()`/`previous()`) or a
//    direct, clamped property write (`position =`/`volume =`) rather than
//    an argv handed to a subprocess — the injection surface T-14-01
//    described (a caller-supplied verb reaching a shell) is REDUCED, not
//    merely restated: there is no argv left in this file's mutator path at
//    all. The one remaining subprocess (the album-art resolver) still
//    follows the fixed-argv, no-shell discipline the header used to state
//    for the whole file — see the "Album art" section below.
//
// ── D-41 widget-state register — "populated" | "pending" | "empty" —
//    carried on every one of this phase's modules/dashboard/ files, even
//    the non-visual backends, so the vocabulary is uniform across the
//    whole module surface. "pending" is retained by name here but is now
//    STRUCTURALLY UNREACHABLE: the native singleton is populated at first
//    paint (there is no asynchronous first-line window the old streaming
//    reader had), so this file only ever resolves to "populated" or
//    "empty". The name stays because a switch elsewhere in this repo may
//    compile against all three, not because this file can still produce
//    the middle one.
//
// Root type `Scope` (from `Quickshell`, NOT `Item`) — renders nothing and
// mounts cleanly under `ShellRoot` with no window, unlike an `Item`; kept
// unchanged from the original file.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Scope {
    id: root

    // Lifecycle gate — bound by shell.qml to
    // dashboardLoader.active || barInstance.requiresMedia (18-05). Gates
    // only the position-refresh Timer below; every other read here is a
    // plain reactive binding over the always-present Mpris singleton.
    property bool drawerOpen: false

    // ── Identity ─────────────────────────────────────────────────────────
    // A player's `identity` is a human-readable display name and is NOT
    // guaranteed unique across two instances of the same app — `uniqueId`
    // (falling back to `dbusName` if a build ever leaves it empty) is the
    // stable key every selection, switcher-row and active-player lookup
    // below is keyed on instead.
    // MEASURED against the installed type, not assumed:
    // /usr/lib/qt6/qml/Quickshell/Services/Mpris/quickshell-service-mpris.qmltypes:259-263
    // declares `uniqueId` as **uint** — a NUMBER, not a string. Returning it raw
    // made every id in the `players` model a number, and all three consumers of
    // that id expect a string:
    //   - selectPlayer()        guards `typeof playerId !== "string"` -> returned early
    //   - setVolumeForPlayer()  same guard -> returned early
    //   - _explicitSelectionId  is `property string`, so QML coerced the assigned
    //                           number to a string, which then failed the `===`
    //                           against this function's number in _findCanonicalById()
    // Net effect: switching players from the dropdown AND every per-player volume
    // write were silent no-ops. Both were reported dead at Plan 08's gate — the
    // slider moved under the cursor and nothing happened, because the write was
    // discarded by its own guard one line in.
    //
    // Coerced here, at the single source, rather than by loosening the three
    // guards: the id is a string by contract everywhere it is consumed, and a
    // uint that stringifies is a perfectly good stable identity.
    function _playerIdentity(p) {
        if (!p)
            return "";
        // Explicit typeof test, never truthiness — uniqueId 0 is a legitimate id
        // and would fall through a `p.uniqueId && ...` check to dbusName.
        if (typeof p.uniqueId === "number" && isFinite(p.uniqueId))
            return String(p.uniqueId);
        if (typeof p.uniqueId === "string" && p.uniqueId !== "")
            return p.uniqueId;
        return p.dbusName || "";
    }

    // ── Dedup — collapsing duplicate perceptual sources (D-21-09) ────────
    // Two live model entries are treated as the SAME perceptual source
    // (e.g. one track surfacing twice, once from a browser process and
    // once from the site's own embedded player) when EITHER holds:
    //   (a) one entry's trimmed, case-normalised track title contains the
    //       other's as a substring, checked in both directions; or
    //   (b) their playback positions AND their track lengths are each
    //       within a small proximity window of one another.
    // This is a DISPLAY-LIST-ONLY collapse (21-UI-SPEC.md "Per-Player
    // Volume + Dedup Resolution") — the canonical entry picked below is
    // read/written through the exact same live MprisPlayer object every
    // other function in this file already uses; nothing here builds a
    // second control or a stand-in object for the pair, and no write ever
    // reaches more than the one canonical player.
    readonly property real _dedupPositionWindowSeconds: 2
    readonly property real _dedupLengthWindowSeconds: 2

    function _normalizedTitle(p) {
        if (!p)
            return "";
        return (p.trackTitle || "").trim().toLowerCase().replace(/\s+/g, " ");
    }

    // Guarded both ways: a tight title-substring test (normalised, so
    // punctuation/case/whitespace differences alone don't block a real
    // match) OR a tight position+length proximity test — either alone is
    // enough to collapse a pair, but two entries that share NEITHER stay
    // two entries, so a genuinely distinct second player is never hidden.
    function _isSamePerceptualSource(a, b) {
        if (!a || !b)
            return false;
        const ta = root._normalizedTitle(a);
        const tb = root._normalizedTitle(b);
        if (ta !== "" && tb !== "" && (ta.indexOf(tb) !== -1 || tb.indexOf(ta) !== -1))
            return true;
        const lenA = (a.lengthSupported === true && isFinite(a.length) && a.length > 0) ? a.length : -1;
        const lenB = (b.lengthSupported === true && isFinite(b.length) && b.length > 0) ? b.length : -1;
        if (lenA < 0 || lenB < 0)
            return false;
        const posA = Number(a.position) || 0;
        const posB = Number(b.position) || 0;
        return Math.abs(posA - posB) <= root._dedupPositionWindowSeconds
            && Math.abs(lenA - lenB) <= root._dedupLengthWindowSeconds;
    }

    // Groups the raw model into perceptual-source clusters. Computed once
    // per model change and consumed by every reader below (the switcher
    // list, active-player resolution, selectPlayer, setVolumeForPlayer)
    // so all four agree on exactly the same collapse — never a second,
    // drifting copy of this logic living in a filter applied afterward.
    readonly property var _playerGroups: {
        const list = Mpris.players ? Mpris.players.values : [];
        var groups = [];
        for (var i = 0; i < list.length; i++) {
            const p = list[i];
            if (!p)
                continue;
            var placed = false;
            for (var g = 0; g < groups.length; g++) {
                // Single-linkage: match against ANY member, not just
                // groups[g][0]. _isSamePerceptualSource compares position and
                // length against tolerance WINDOWS, which makes it a
                // non-transitive relation — a third source can sit inside the
                // window of member [1] while falling outside member [0]'s.
                // Testing only the first member would then split one
                // perceptual source into two switcher rows, and which rows
                // you got would depend on the model's arrival order.
                if (groups[g].some(m => root._isSamePerceptualSource(m, p))) {
                    groups[g].push(p);
                    placed = true;
                    break;
                }
            }
            if (!placed)
                groups.push([p]);
        }
        return groups;
    }

    // Picks the one entry a group of duplicates surfaces as. Prefers a
    // volume-supporting member when the group is mixed, so the surviving
    // row keeps its control; otherwise breaks the tie by the identity
    // string's own stable sort order — deliberately NOT "whichever the
    // model happened to yield first" — so an identical pair collapses the
    // same way across a shell restart.
    function _canonicalOf(group) {
        if (!group || group.length === 0)
            return null;
        var members = group.slice().sort(function (a, b) {
            const ia = root._playerIdentity(a);
            const ib = root._playerIdentity(b);
            return ia < ib ? -1 : (ia > ib ? 1 : 0);
        });
        for (var i = 0; i < members.length; i++) {
            if (members[i] && members[i].volumeSupported === true)
                return members[i];
        }
        return members[0];
    }

    // The full ordered list of canonical (post-dedup) player objects —
    // the single list every identifier-accepting function below resolves
    // against, so the active selection can never point at an entry the
    // switcher does not show.
    readonly property var _canonicalPlayers: {
        const groups = root._playerGroups;
        var out = [];
        for (var g = 0; g < groups.length; g++) {
            const c = root._canonicalOf(groups[g]);
            if (c)
                out.push(c);
        }
        return out;
    }

    function _findCanonicalById(playerId) {
        const list = root._canonicalPlayers;
        for (var i = 0; i < list.length; i++) {
            if (list[i] && root._playerIdentity(list[i]) === playerId)
                return list[i];
        }
        return null;
    }

    // ── Active player selection ─────────────────────────────────────────
    // Resolution order, stated here rather than left implicit: (1) the
    // explicitly selected player, if it is still present among the
    // CANONICAL (post-dedup) entries; (2) the first canonical entry
    // reporting isPlaying; (3) the first canonical entry; (4) null. No
    // sort runs over the canonical list itself — `_canonicalPlayers`
    // preserves the model's own first-encountered group order, so two
    // equally-eligible players cannot swap between reads. A selection
    // whose player has vanished falls back through this same rule
    // automatically: `_explicitSelection` simply stops matching
    // anything canonical, it is never explicitly cleared.
    // Holds the selected PLAYER OBJECT, not an id string.
    //
    // Empirical basis, not a preference: per-player volume and player
    // selection were two otherwise-identical call sites differing only in
    // id-vs-object. When the volume write was switched to pass the live
    // object it began working immediately; selection, still resolving an id
    // through _findCanonicalById, remained broken — the operator could not
    // move off the first playing entry ("stuck on spotify") at Plan 08's
    // gate. selectPlayer() failed its lookup, never assigned, and
    // activePlayer fell through to rule (2), the first canonical entry
    // reporting isPlaying. A silent no-op by design, which is what made it
    // invisible until someone tried to switch players with two sources
    // actually playing.
    //
    // Storing the object removes the round-trip rather than auditing it
    // again. Staleness is handled exactly as the id version's own note
    // promised: membership is re-checked against the live canonical list on
    // every read, so a selection whose player has vanished stops matching
    // and the resolution falls through automatically.
    property var _explicitSelection: null
    property var _lastPlayingPlayer: null

    readonly property var activePlayer: {
        const list = root._canonicalPlayers;
        if (root._explicitSelection) {
            // Identity membership against the live list — never an id match,
            // so this cannot reintroduce the resolution failure it replaces.
            for (var k = 0; k < list.length; k++) {
                if (list[k] === root._explicitSelection)
                    return list[k];
            }
        }
        for (var j = 0; j < list.length; j++) {
            if (list[j] && list[j].isPlaying === true)
                return list[j];
        }
        if (root._lastPlayingPlayer && list.includes(root._lastPlayingPlayer))
            return root._lastPlayingPlayer;
        return list.length > 0 ? list[0] : null;
    }

    readonly property string activePlayerId: root._playerIdentity(root.activePlayer)

    // `playerId` is the one argument this surface accepts from a caller
    // rather than reading straight off the active-player resolution above
    // — it is checked against the CANONICAL (post-dedup) entries before
    // being accepted, so a caller can only ever select an identifier the
    // switcher actually displays; an unknown or collapsed-away id is a
    // no-op rather than a blind write.
    // Takes the PLAYER OBJECT — the same live object the switcher row holds
    // and renders from, so the row cannot select a player other than the one
    // it displays. See _explicitSelection's note for why the id round-trip
    // was removed rather than repaired.
    function selectPlayerObject(player) {
        if (!player)
            return;
        const list = root._canonicalPlayers;
        for (var i = 0; i < list.length; i++) {
            if (list[i] === player) {
                root._explicitSelection = player;
                return;
            }
        }
    }

    // Retained id-based wrapper — the name 21-BEHAVIOUR-BASELINE.md's C-13
    // row cites. Delegates to the object path so there is one selection
    // implementation.
    function selectPlayer(playerId) {
        if (typeof playerId !== "string" || playerId === "")
            return;
        root.selectPlayerObject(root._findCanonicalById(playerId));
    }

    // ── The switcher's data source — same element shape MediaTab.qml's
    //    switcher already consumes ({ id, label, active }), extended this
    //    plan with `volumeSupported`/`volume` (D-21-10), read from that
    //    consumer first and matched here rather than exposing raw player
    //    objects and expecting the tab to adapt. One row per CANONICAL
    //    (post-dedup) entry — a collapsed pair contributes exactly one row
    //    here, which is what gates the switcher's own expand affordance
    //    downstream. ───────────────────────────────────────────────────
    readonly property var players: {
        const list = root._canonicalPlayers;
        var out = [];
        for (var i = 0; i < list.length; i++) {
            const p = list[i];
            const pid = root._playerIdentity(p);
            // `volume` is deliberately NOT projected as a snapshot number.
            // Doing so made this whole `players` binding depend on p.volume,
            // so every volume write rebuilt the array — and a Repeater whose
            // model is a JS array destroys and recreates all its delegates
            // when that array is replaced. The consequence was that DRAGGING
            // a switcher row's volume slider killed itself on its first
            // movement: the write rebuilt the model, the delegate holding the
            // slider was destroyed, and the mouse grab went with it. A click
            // or a wheel step survived because each is one discrete event
            // that completes before the rebuild; a drag cannot.
            // Operator-reported at Plan 08's gate ("scrolling works but
            // dragging does not").
            //
            // The live player object is exposed instead, so the consumer
            // binds to `modelData.player.volume` — notifiable through
            // volumeChanged without disturbing this array's identity. Note
            // this array still rebuilds on identity/label/active/
            // volumeSupported changes, which are all rare and none of which
            // can occur mid-drag.
            out.push({
                id: pid,
                label: (p.identity && p.identity !== "") ? p.identity : pid,
                active: p === root.activePlayer,
                volumeSupported: p.volumeSupported === true,
                player: p
            });
        }
        return out;
    }

    // ── Derived display fields — the surface both media views read.
    //    Neither view re-derives presentation logic. ───────────────────
    readonly property bool hasPlayer: !!root.activePlayer

    readonly property bool playing: root.activePlayer?.isPlaying === true

    // Title falls back to the player's own identity, then to nothing —
    // never a raw empty string reaching a text element. Preserves the
    // previous fallback-to-label behaviour precisely.
    readonly property string displayTitle: {
        if (!root.activePlayer)
            return "";
        const t = (root.activePlayer.trackTitle || "").trim();
        if (t !== "")
            return t;
        return (root.activePlayer.identity || "").trim();
    }
    readonly property string displayArtist: (root.activePlayer?.trackArtist || "").trim()
    readonly property string displayAlbum: (root.activePlayer?.trackAlbum || "").trim()

    // ── Seekability latch (GATE-01 Parity Checklist gap C-11, closed here) ─
    // MPRIS does not obligate a source to keep reporting a positive
    // `mpris:length` on every read — this repo's own live session
    // observed a real Firefox/YouTube track transiently report
    // length:0/canSeek:false mid-track (21-BEHAVIOUR-BASELINE.md's own
    // Provenance section). Without a latch, `lengthSeconds`/`canSeek`
    // below would flicker the seek row off and on for exactly that
    // transient condition — the reason the retired standalone media
    // card's own `lib/media.ts` (Phase 10, RETIRE-06-deleted) carried a
    // trackKeyOf/updateSeekLatch pair. Ported
    // here: once a track is confirmed seekable (native canSeek === true
    // AND a positive length observed), that confirmation is held for the
    // SAME track identity even if a later read reports a transient
    // zero-length/false-canSeek — the latch resets only on a genuine
    // track-identity change (a new player+title+artist) or the player
    // disappearing.
    function _trackKeyOf(p) {
        if (!p)
            return "";
        return root._playerIdentity(p) + "|" + (p.trackTitle || "") + "|" + (p.trackArtist || "");
    }

    property string _seekLatchTrackKey: ""
    property bool _seekLatchSeekable: false
    property int _seekLatchLength: 0

    function _updateSeekLatch() {
        if (!root.activePlayer) {
            root._seekLatchTrackKey = "";
            root._seekLatchSeekable = false;
            root._seekLatchLength = 0;
            return;
        }
        const key = root._trackKeyOf(root.activePlayer);
        if (key !== root._seekLatchTrackKey) {
            // A genuine track-identity change (or the very first
            // observation) — start this track's own latch fresh before
            // considering this read's values.
            root._seekLatchTrackKey = key;
            root._seekLatchSeekable = false;
            root._seekLatchLength = 0;
        }
        const rawLength = root.activePlayer.lengthSupported === true ? root.activePlayer.length : 0;
        const rawSeekable = root.activePlayer.canSeek === true && isFinite(rawLength) && rawLength > 0;
        if (rawSeekable) {
            root._seekLatchSeekable = true;
            root._seekLatchLength = Math.floor(rawLength);
        }
    }

    // Guarded against the unsupported case, where the raw value is
    // meaningless, by reporting zero rather than a stale or NaN figure.
    // Falls through to the latched length for THIS exact track when the
    // current read is transiently zero/unsupported (C-11 above).
    readonly property int lengthSeconds: {
        if (!root.activePlayer)
            return 0;
        if (root.activePlayer.lengthSupported === true) {
            const l = root.activePlayer.length;
            if (isFinite(l) && l > 0)
                return Math.floor(l);
        }
        return (root._seekLatchTrackKey === root._trackKeyOf(root.activePlayer)) ? root._seekLatchLength : 0;
    }

    // The native flag is a direct capability test, never a zero test — a
    // real player at zero volume must still show the band, exactly as the
    // previous script-sentinel implementation guaranteed.
    readonly property bool hasVolume: root.activePlayer?.volumeSupported === true

    // ── Transport capability, surfaced so the buttons can reflect it ─────
    // MPRIS players advertise CanGoNext/CanGoPrevious and plenty of them
    // answer false. Measured on this host at Plan 08's gate: Zen/Firefox
    // reports CanGoNext=false and CanGoPrevious=false while Spotify reports
    // true for both — so prev/next genuinely cannot work on the browser,
    // and nextTrack()/previousTrack() below already refuse to dispatch.
    // Until now nothing told the UI that, so the buttons rendered fully
    // enabled and silently did nothing: an affordance promising an action
    // the player has declared it cannot perform.
    //
    // Exposed as present-but-disabled state rather than hiding the buttons,
    // matching the seek band's own treatment of an unseekable track — the
    // controls keep their geometry and drop to disabledOpacity.
    readonly property bool canGoNext: root.activePlayer?.canGoNext === true
    readonly property bool canTogglePlaying: root.activePlayer?.canTogglePlaying === true
    readonly property bool canGoPrevious: root.activePlayer?.canGoPrevious === true
    readonly property real volumeLevel: root.activePlayer?.volumeSupported ? root.activePlayer.volume : 0

    // Belt-and-suspenders guard kept from the previous implementation: the
    // player's own seek capability AND a positive length — OR, per the
    // latch above, this exact track was already confirmed seekable
    // earlier and has not changed identity since (C-11).
    readonly property bool canSeek: {
        if (!root.activePlayer)
            return false;
        if (root.activePlayer.canSeek === true && root.lengthSeconds > 0)
            return true;
        return root._seekLatchTrackKey === root._trackKeyOf(root.activePlayer) && root._seekLatchSeekable;
    }

    // D-41: "populated" | "pending" | "empty" — see the file header for why
    // "pending" is retained by name but is now structurally unreachable
    // from this file; the native singleton has no asynchronous first-line
    // window to be pending in.
    readonly property string widgetState: {
        if (!root.activePlayer)
            return "empty";
        return "populated";
    }

    // ── Position — a Timer-forced heartbeat, not a bare property binding.
    //    `position` carries a Qt change notification (`positionChanged`),
    //    but MPRIS does not obligate a player to emit it every second
    //    during ordinary playback — the spec's own model expects a client
    //    to interpolate, and this session could not live-verify against a
    //    real playing track whether a plain binding already advances (see
    //    SUMMARY for the recorded gap). A one-second heartbeat that reads
    //    `activePlayer.position` fresh on every tick is the conservative
    //    choice: gated on `drawerOpen && playing && canSeek`, in-process,
    //    no fork — it replaces a reader that forked roughly ten processes
    //    a second, and it is the ONLY remaining timer in this file. ──────
    property int _positionTick: 0

    Timer {
        id: positionRefreshTimer
        interval: 1000
        repeat: true
        running: root.drawerOpen && root.playing && root.canSeek
        onTriggered: root._positionTick = root._positionTick + 1
    }

    readonly property int positionSeconds: {
        const _tick = root._positionTick; // dependency: forces re-evaluation every heartbeat
        return Math.max(0, Math.floor(root.activePlayer?.position || 0));
    }

    // ── Album art — the breakable link. `artPath` MUST remain a bare
    //    local filesystem path: MediaTab.qml:613 prefixes it with a
    //    "file://" scheme itself, so a URL-valued artPath here would
    //    produce a doubled scheme and a silently blank art circle. ───────
    readonly property string homeDir: Quickshell.env("HOME")
    readonly property string artResolverPath: root.homeDir + "/.config/hypr/scripts/media-art-resolve.sh"

    // Percent-decodes a file:// URL's path component. No subprocess is
    // needed for this branch, which is the common one.
    function _decodeFileUrl(url) {
        const raw = url.substring("file://".length);
        try {
            return decodeURIComponent(raw);
        } catch (e) {
            return raw;
        }
    }

    // The last-write-wins key: only a resolve whose recorded request URL
    // still equals the CURRENT track's art URL is ever published. A
    // resolve that returns for a track the user has already skipped past
    // is discarded here, not upstream — the process itself is not killed,
    // its result is simply never read into `_resolvedArtPath` consumption.
    readonly property string artworkUrl: root.activePlayer?.trackArtUrl || ""
    property string _artResolveRequestUrl: ""
    property string _resolvedArtPath: ""

    readonly property string artPath: {
        const url = root.artworkUrl;
        if (url === "")
            return "";
        if (url.indexOf("file://") === 0)
            return root._decodeFileUrl(url);
        return (root._artResolveRequestUrl === url) ? root._resolvedArtPath : "";
    }

    // Single-flighted: a track change while a resolve is already in flight
    // does not spawn a second child — it is picked up by the chase in
    // `onExited` below once the in-flight one finishes.
    function _triggerArtResolve() {
        if (artResolveProcess.running)
            return;
        const url = root.artworkUrl;
        if (url === "" || url.indexOf("file://") === 0)
            return;
        if (url === root._artResolveRequestUrl && root._resolvedArtPath !== "")
            return;
        root._resolvedArtPath = "";
        root._artResolveRequestUrl = url;
        artResolveProcess.command = [root.artResolverPath, url];
        artResolveProcess.running = true;
    }

    // The URL is handed to the resolver unmodified, as a single argv
    // element — never fetched in-process, never re-parsed as code, never
    // concatenated into a command line. The resolver's own scheme
    // allowlist and its pre-flight rejection of loopback and RFC1918
    // hosts are the mitigation for a request-forgery sink pointed at this
    // machine, and re-implementing the fetch here would discard both.
    Process {
        id: artResolveProcess
        running: false
        stdout: StdioCollector {
            id: artResolveCollector
        }
        onExited: (exitCode, exitStatus) => {
            root._resolvedArtPath = (exitCode === 0) ? (artResolveCollector.text || "").trim() : "";
            // Chase a track that moved on while this resolve was in
            // flight — single-flighted (this process just cleared
            // `running`), never queued, never a second concurrent child.
            if (root.artworkUrl !== root._artResolveRequestUrl)
                root._triggerArtResolve();
        }
    }

    onArtworkUrlChanged: root._triggerArtResolve()

    onPlayingChanged: if (root.activePlayer?.isPlaying) root._lastPlayingPlayer = root.activePlayer
    onActivePlayerChanged: {
        if (root.activePlayer?.isPlaying) root._lastPlayingPlayer = root.activePlayer;
        root._updateSeekLatch();
    }

    Connections {
        target: root.activePlayer
        // Seekability-latch inputs (C-11) — any of these can carry the
        // transient zero-length/false-canSeek report the latch exists to
        // survive, and a genuine track change also arrives on this same
        // target via trackTitle/trackArtist.
        function onCanSeekChanged() {
            root._updateSeekLatch();
        }
        function onLengthChanged() {
            root._updateSeekLatch();
        }
        function onLengthSupportedChanged() {
            root._updateSeekLatch();
        }
        function onTrackTitleChanged() {
            root._updateSeekLatch();
        }
        function onTrackArtistChanged() {
            root._updateSeekLatch();
        }
    }

    Component.onCompleted: {
        root._triggerArtResolve();
        root._updateSeekLatch();
    }

    // ── Transport and volume — direct method calls / clamped property
    //    writes on the active player, each guarded on there being an
    //    active player AND on the corresponding capability flag, so this
    //    file never asks a player to do something it has declared it
    //    cannot. One function per verb; no generic caller-supplied-verb
    //    passthrough — the reason the old header gave still applies: a
    //    passthrough is how an allowlist stops being an allowlist. ───────
    function playPause() {
        if (root.activePlayer?.canTogglePlaying !== true)
            return;
        root.activePlayer.togglePlaying();
    }
    function nextTrack() {
        if (root.activePlayer?.canGoNext !== true)
            return;
        root.activePlayer.next();
    }
    function previousTrack() {
        if (root.activePlayer?.canGoPrevious !== true)
            return;
        root.activePlayer.previous();
    }
    // Absolute seek via the position property's own writer (`position =`
    // calls the native setPosition), never the relative `seek(offset)`
    // method — MediaTab's slider hands this an absolute second count.
    function seekTo(seconds) {
        if (root.activePlayer?.canSeek !== true)
            return;
        const clamped = Math.max(0, Math.min(root.lengthSeconds, Number(seconds) || 0));
        root.activePlayer.position = clamped;
    }
    function setVolume(fraction) {
        if (root.activePlayer?.volumeSupported !== true)
            return;
        const clamped = Math.max(0, Math.min(1, Number(fraction) || 0));
        root.activePlayer.volume = clamped;
    }

    // Identifier-scoped clamped write (D-21-10) — the SAME clamped-write
    // pattern as setVolume() above, except its target is resolved from
    // the CANONICAL (post-dedup) entries by identifier, never from the
    // active-player resolution. Applies the identical identifier-
    // validation guard selectPlayer() above uses: an id that does not
    // match a canonical entry is a silent no-op, never a throw and never
    // a write to some other player. setVolume() itself is UNCHANGED — it
    // stays the bottom volumeRow's active-player-only path (21-UI-SPEC.md
    // "Per-Player Volume + Dedup Resolution").
    // Takes the PLAYER OBJECT, not an id string. The switcher row already
    // holds the live object (the `player` field of the `players` projection)
    // and binds its slider and percentage readout straight to
    // `player.volume`, so passing that same object here makes the row's
    // DISPLAY and its WRITE share one source by construction — they cannot
    // disagree about which player the row is for.
    //
    // The previous signature took an id string and re-resolved it through
    // _findCanonicalById. That round-trip has already produced one silent
    // defect in this phase (uniqueId is a uint, so the `typeof playerId
    // !== "string"` guard rejected every call), and an operator then
    // reported a volume write landing on the WRONG player at Plan 08's
    // gate. Rather than keep auditing the round-trip, the round-trip is
    // gone: there is no id to mis-resolve.
    //
    // Membership is still validated — a delegate holding a stale object
    // from a player that has since left the list must not be able to write
    // to it. Identity comparison against the canonical list, not an id
    // match, so this check cannot itself reintroduce the failure it guards.
    function setVolumeForPlayerObject(player, fraction) {
        if (!player || player.volumeSupported !== true)
            return;
        const list = root._canonicalPlayers;
        var member = false;
        for (var i = 0; i < list.length; i++) {
            if (list[i] === player) {
                member = true;
                break;
            }
        }
        if (!member)
            return;
        player.volume = Math.max(0, Math.min(1, Number(fraction) || 0));
    }

    // Retained id-based wrapper — the name 21-BEHAVIOUR-BASELINE.md's C-12
    // row cites. Delegates to the object path above so there is exactly one
    // write implementation.
    function setVolumeForPlayer(playerId, fraction) {
        if (typeof playerId !== "string" || playerId === "")
            return;
        root.setVolumeForPlayerObject(root._findCanonicalById(playerId), fraction);
    }
}
