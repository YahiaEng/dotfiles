// Atlas uses a theme-owned default plus output-specific overrides. Only use
// the legacy orientation file when there is no selection in the theme snapshot.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../"

Singleton {
    id: root

    // ── Orientation ──────────────────────────────────────────────────────
    readonly property string orientationHorizontal: "horizontal"
    readonly property var orientations: [
        { value: "horizontal", display: "Horizontal" },
        { value: "vertical-left", display: "Vertical left" },
        { value: "vertical-right", display: "Vertical right" }
    ]
    readonly property string orientationStatePath: Quickshell.env("HOME") + "/.local/state/quickshell/bar-orientation"

    // Plain-text scalar idiom (Probe.qml's currentThemeFile/modeFile,
    // copied verbatim): a bare FileView, watchChanges + onFileChanged:
    // reload(), read via .text(). No JsonAdapter — this file is one word,
    // not JSON. watchChanges is what makes the flip live with no shell
    // restart.
    FileView {
        id: orientationFile
        path: root.orientationStatePath
        watchChanges: true
        onFileChanged: reload()
    }

    readonly property string orientation: {
        if (AppearanceStyle.desktop !== "atlas") return orientationHorizontal;
        const raw = AppearanceStyle.selection.desktops?.atlas?.orientation || (orientationFile.text() || "").trim();
        if (raw === "vertical") return "vertical-right";
        return orientations.some(option => option.value === raw) ? raw : orientationHorizontal;
    }
    readonly property var overrides: Prefs.getValue("bar.outputOrientations")
    function orientationFor(screen) {
        if (AppearanceStyle.desktop !== "atlas") return orientationHorizontal;
        return overrides?.[screen?.name] || orientation;
    }
    function setOrientation(screen, value) {
        const choices = Object.assign({}, overrides);
        if (value === "inherit") delete choices[screen.name];
        else choices[screen.name] = value;
        Prefs.setValue("bar.outputOrientations", choices);
    }
    readonly property bool isVertical: orientation !== orientationHorizontal

    // One three-name vocabulary shared by BOTH orientations. This is what
    // keeps D-18-13 exactly true while using ONE vocabulary instead of two:
    // start means the left edge horizontally and the top edge vertically;
    // end means the right edge horizontally and the bottom edge
    // vertically; center is used horizontally only (a column has no
    // visual-balance reason to centre-band a group, per UI-SPEC's
    // Orientation Transform Rules) and is simply empty in the other
    // orientation.
    //
    // CORRECTED 2026-08-12 after measurement. `end` was mapped to `start` in
    // vertical for every capsule, so ALL six sections landed in the top zone
    // and the column stopped dead at y=1004 of 1420 available — 416px of unused
    // bar, which the operator reported as "it does not utilize the entire
    // vertical space". Measured with a temporary BARPROBE walking the zone
    // containers: zone:start held every capsule (ih=1004) while zone:center and
    // zone:end were both 0x0.
    //
    // AMENDED AGAIN 2026-08-12 on the operator's repeated call: workspaces and
    // idleInhibitor ARE centre-banded in vertical. Measured at y=184-572 in a
    // 1420 column when top-packed, which the operator reported as "positioned too
    // far to the top". This is a DELIBERATE deviation from UI-SPEC's Orientation
    // Transform Rules, which say vertical has "no center-banding (a column has no
    // visual-balance reason to center one group the way workspaces are centered
    // horizontally)". Recorded as a deviation, not an oversight: the operator
    // asked for the horizontal arrangement mirrored, was shown the spec rule, and
    // chose the mirror anyway. UI-SPEC should be amended or this re-litigated
    // before GATE-02 judges A-rows against it.
    //
    // The paragraph below describes the earlier spec-literal reading, kept
    // because the end-at-bottom half of it still stands:
    // The fix follows UI-SPEC's Orientation Transform Rules literally rather
    // than mirroring the horizontal map wholesale. That section says vertical is
    // "top->bottom, in the same canonical order, NO center-banding" AND that the
    // end-of-bar group "stays fixed at the bottom". So `end` now means the bottom
    // in vertical too (media+connectivity, clock+actions), while `center`'s two
    // members stay in `start` — centre-banding a column is the one thing that
    // rule explicitly forbids. The slack now falls BETWEEN the two groups,
    // which is exactly how the horizontal bar reads between its left and right
    // groups.
    // A single three-name vocabulary is what makes the
    // forked-arrangement failure structurally unrepresentable: Bar.qml
    // builds three zone containers in both orientations and only the
    // per-capsule zone VALUES differ.
    readonly property string zoneStart: "start"
    readonly property string zoneCenter: "center"
    readonly property string zoneEnd: "end"

    // ── The one entry list ───────────────────────────────────────────────
    // One ordered array, six elements, UI-SPEC's canonical group order.
    // Every element carries a zone object with BOTH a horizontal and a
    // vertical key (D-18-13). No second arrangement array exists anywhere
    // in this repo, and adding one would fail QBAR-02 even if it rendered
    // correctly.
    //
    // Two membership calls recorded here because CONTEXT grants the exact
    // capsule split as Claude's Discretion and a later reader would
    // otherwise assume a mistake:
    // First — `updates` sits in `system` as a readout (UI-SPEC's canonical
    // order places it there) while `idleInhibitor` sits in its OWN
    // capsule, `idleInhibitor`, in the centre zone beside `workspaces`
    // (GATE-02 operator fix, item (b) — upstream Athena's own
    // modules-center placement, ATHENA-UPSTREAM-SPEC.md), even though
    // D-18-03 names "updates count + idle inhibitor" as one extra and this
    // capsule started life folded into `clockActions` — they are split by
    // kind (readout vs action) and now also by zone, and GATE-02 A.5 still
    // finds all four extras visibly present.
    // Second — `network` and `bluetooth` declare NO gated backend, which
    // is deliberate and is explained beside the aggregates below.
    readonly property var capsules: [
        {
            id: "launcher",
            zone: { horizontal: root.zoneStart, vertical: root.zoneStart },
            entries: [
                { id: "apps", backends: [], textBearing: false }
            ]
        },
        {
            id: "system",
            zone: { horizontal: root.zoneStart, vertical: root.zoneStart },
            entries: [
                { id: "cpu", backends: ["resources"], textBearing: true },
                { id: "ram", backends: ["resources"], textBearing: true },
                { id: "disk", backends: ["resources"], textBearing: true },
                // gpu (operator request, 2026-08-12) — declared alongside its
                // three siblings and on the SAME "resources" backend, which is
                // why it widens no gate: requiresResources is already true
                // from cpu/ram/disk, so this row changes no aggregate. The
                // entry renders only where SystemResources reports
                // gpuAvailable, so a machine with no NVIDIA GPU is unaffected.
                { id: "gpu", backends: ["resources"], textBearing: true },
                { id: "updates", backends: [], textBearing: true }
            ]
        },
        {
            id: "workspaces",
            zone: { horizontal: root.zoneCenter, vertical: root.zoneCenter },
            entries: [
                { id: "workspaces", backends: [], textBearing: true }
            ]
        },
        {
            // GATE-02 operator fix, item (b): the idle-inhibitor bulb's own
            // capsule, immediately after `workspaces` in this array so
            // declaration order (== render order, see capsulesForZone()
            // below) places it right of workspaces in the centre zone.
            // Same zone shape as `workspaces` above: centre horizontally,
            // start vertically (the vertical column has no centre band —
            // see zoneCenter's own header note). No power-profiles-daemon
            // capsule exists beside it — the operator explicitly does not
            // want one, even though upstream Athena places one there too.
            id: "idleInhibitor",
            zone: { horizontal: root.zoneCenter, vertical: root.zoneCenter },
            entries: [
                { id: "idleInhibitor", backends: [], textBearing: false }
            ]
        },
        {
            id: "mediaConnectivity",
            zone: { horizontal: root.zoneEnd, vertical: root.zoneEnd },
            entries: [
                { id: "media", backends: ["media"], textBearing: true },
                { id: "audio", backends: ["audio"], textBearing: true },
                // brightness (Phase 18 Plan 12, QBAR-04, D-18-39) sits
                // immediately after audio because they are the bar's only
                // two scroll-adjustable entries — adjacency makes them one
                // contiguous scroll zone. It has no shell-mounted backend
                // (it reads BrightnessBackend, a bar-local singleton) so it
                // carries no name in `backends` here, and it renders
                // nothing when no device is present exactly as `battery`
                // does below — one entry list, one shape, no conditional
                // arrangement.
                { id: "brightness", backends: [], textBearing: true },
                { id: "network", backends: [], textBearing: false },
                { id: "bluetooth", backends: [], textBearing: false },
                { id: "battery", backends: ["power"], textBearing: true }
            ]
        },
        {
            // systemTray (quick task 260823-65s, D-1..D-4) — declared
            // between mediaConnectivity and clockActions so it renders
            // immediately left of the clock (declaration order IS render
            // order, see capsulesForZone() below). No per-entry toggles:
            // unlike every other capsule's children, a tray item's set is
            // dynamic — it comes and goes with running apps — so there is
            // no static bar.entries.* row to back, and the parent
            // bar.capsules.systemTray toggle (Prefs.qml) is the only way
            // to hide it (D-4's rationale).
            id: "systemTray",
            zone: { horizontal: root.zoneEnd, vertical: root.zoneEnd },
            entries: [
                { id: "systemTray", backends: [], textBearing: false }
            ]
        },
        {
            id: "clockActions",
            zone: { horizontal: root.zoneEnd, vertical: root.zoneEnd },
            entries: [
                { id: "clock", backends: [], textBearing: true },
                { id: "gaming", backends: [], textBearing: false },
                { id: "notifications", backends: [], textBearing: false },
                // Security (quick task 260827-np1, operator round 2:
                // "place properly next to notification pill"). An ENTRY
                // here, not its own capsule — the bell, gaming, settings
                // and power glyphs are this bar's status/action cluster,
                // and a lone security capsule elsewhere in endZone was
                // both mispositioned and a second thing changing
                // endZone's height. Sits immediately after the bell so
                // the two status glyphs are adjacent.
                { id: "security", backends: [], textBearing: false },
                { id: "settings", backends: [], textBearing: false },
                { id: "power", backends: [], textBearing: false }
            ]
        }
    ]

    // ── Resolution functions ────────────────────────────────────────────
    // Overview.qml's pure-resolution-function convention. No sort runs
    // anywhere in this file: declaration order IS render order and is
    // therefore stable — two capsules comparing equal on zone cannot swap
    // positions between reloads or between orientations, and that is the
    // ordering contract in must_haves.
    // ── Task 8 (quick-260821-6z1, D-01 bundle 2/D-02, PD-04) — the ONE
    //    filter point for `Prefs.bar.capsules.<id>`. Deliberately inlined
    //    HERE rather than factored into a helper: this is the single
    //    resolution function every zone renders through, in both
    //    orientations, so filtering here covers all six zones/both
    //    orientations in one edit. `requiresBackend()` and the
    //    `requiresResources`/`requiresMedia`/`requiresAudio` aggregates
    //    below walk `root.capsules` directly, NEVER through this
    //    function — hiding a capsule from the bar must never stop a
    //    backend the dashboard also reads, so those aggregates stay
    //    permanently unfiltered by construction, not by convention.
    //    `typeof visible !== "boolean"` (never `||`/truthiness) is the
    //    false-is-falsy footgun guard: a capsule the operator explicitly
    //    turned OFF (`false`) must not be silently read as "unset,
    //    default to visible".
    function capsulesForZone(zoneName, vertical = root.isVertical) {
        var result = [];
        for (var i = 0; i < root.capsules.length; i++) {
            var capsule = root.capsules[i];
            if (AppearanceStyle.pixel && zoneName === root.zoneEnd && capsule.id === "clockActions"
                    && Prefs.getValue("bar.capsules.system") !== false && root.entryVisible("updates"))
                result.push({ id: "questUpdates" });
            if (AppearanceStyle.pixel && ["idleInhibitor", "systemTray"].includes(capsule.id))
                continue;
            var visible = Prefs.getValue("bar.capsules." + capsule.id);
            if (typeof visible !== "boolean")
                visible = true;
            if (!visible)
                continue;
            var zoneValue = vertical ? capsule.zone.vertical : capsule.zone.horizontal;
            if (zoneValue === zoneName)
                result.push(capsule);
        }
        return result;
    }

    // ── Operator fix wave finding 3 (quick-260821-6z1) — the ONE filter
    //    point for `Prefs.bar.entries.<id>`, one level below
    //    capsulesForZone() above. Same false-is-falsy guard: an entry the
    //    operator explicitly turned OFF must not be silently read as
    //    "unset, default to visible". Deliberately NOT consulted by
    //    requiresBackend()/the three aggregates below, for the identical
    //    reason capsule-level hiding already isn't — hiding a single
    //    readout must never stop a backend the dashboard also reads.
    function entryVisible(entryId) {
        if (Compositor.isNiri && entryId === "gaming")
            return false;
        var visible = Prefs.getValue("bar.entries." + entryId);
        if (typeof visible !== "boolean")
            visible = true;
        return visible;
    }

    function zoneFor(capsuleId) {
        var capsule = root.capsuleById(capsuleId);
        if (!capsule)
            return null;
        return root.isVertical ? capsule.zone.vertical : capsule.zone.horizontal;
    }

    function capsuleById(capsuleId) {
        for (var i = 0; i < root.capsules.length; i++) {
            if (root.capsules[i].id === capsuleId)
                return root.capsules[i];
        }
        return null;
    }

    // The accessor every wave-3 capsule file reads, so none of them needs
    // to know the array's internal shape.
    function entriesFor(capsuleId) {
        var capsule = root.capsuleById(capsuleId);
        return capsule ? capsule.entries : [];
    }

    function requiresBackend(backendName) {
        for (var i = 0; i < root.capsules.length; i++) {
            var entries = root.capsules[i].entries;
            for (var j = 0; j < entries.length; j++) {
                if (entries[j].backends.indexOf(backendName) !== -1)
                    return true;
            }
        }
        return false;
    }

    // ── Backend aggregates ───────────────────────────────────────────────
    // Exactly three exist. Deliberately absent: an aggregate for the
    // network entry's backend and one for the bluetooth entry's backend.
    // The two services those entries read gate their own scanning and
    // discovery behind a SEPARATE, ungated-here property
    // (`panelOpen`-shaped on each of those two backend singletons), which
    // D-15-15/D-15-18 forbid running always-on — shell.qml's own comment
    // block already states this in full. The bar reads only those two
    // backends' ungated connection-state bindings, so it needs no gate
    // widening from them, and minting an unconsumed aggregate here would
    // invite a later reader to wire it and silently start a permanent
    // scan.
    //
    // These three are true from THIS plan onward because the entry list is
    // complete from this plan onward — the deliberate cost of
    // pre-declaring the whole list one wave before wave 3 fills it.
    // 18-18's soak diffs this against 18-BAR-IDLE-BASELINE.md: a named
    // charge against QBAR-11, not an incidental widening.
    readonly property bool requiresResources: root.requiresBackend("resources")
    readonly property bool requiresMedia: root.requiresBackend("media")
    readonly property bool requiresAudio: root.requiresBackend("audio")
}
