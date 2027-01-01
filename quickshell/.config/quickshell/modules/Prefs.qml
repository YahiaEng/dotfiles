// modules/Prefs.qml — the shell-preferences store (quick-260821-6z1 Task 1,
// D-02, R-1). Copies `NotifServer.qml:617-730`'s write-back idiom
// VERBATIM IN SHAPE: `FileView{watchChanges:false; atomicWrites:true}` +
// manual JSON.parse/JSON.stringify + `Component.onCompleted: reload()`.
// Deliberately NOT `JsonAdapter` + `onAdapterUpdated: writeAdapter()` — that
// idiom appears exactly once tree-wide, in Probe.qml (a diagnostic), and
// `Colours.qml:33` records it was deliberately omitted from both of its own
// FileViews. See RESEARCH.md §1 for the full comparison.
//
// ── `watchChanges: false` consequence (MEMORY
//    live-shell-ignores-disk-state-edits) — stated plainly, per this
//    task's own instruction: a LIVE shell will NOT see a hand-edit to this
//    file. Edit it with the shell stopped, or through the settings window
//    (which round-trips through `setValue()` below, same as the `prefs`
//    IPC surface in shell.qml). `FileView` carries no per-write completion
//    token, only `onSaveFailed` — that absence is exactly why this store is
//    NOT also watched: a watched-and-written store risks a self-triggered
//    reload racing an in-flight edit, and nothing else in this repo does
//    both on the SAME FileView. If a future need for external writes ever
//    appears, adopt `NewsBackend.qml:582-603`'s surgical read-modify-write,
//    not a watched whole-object republish.
//
// Schema (PD-01) — flat top-level namespaces, `"version": 1` from the
// first write, path `~/.local/state/quickshell/prefs.json` (mode
// drwxr-xr-x, already holds this shell's other two state files;
// `~/.local/state/theme/` is drwx------ and is the theme engine's own
// render-target dir — not used here). Every value has a HARDCODED default
// declared in `_defaults` below, keyed by the SAME dotted path `getValue`/
// `setValue` use — a missing prefs.json, or a missing individual key
// inside an existing one, both degrade to exactly today's behaviour.
// Do NOT migrate `bar-orientation`, `motion.json`, `idle-overrides.conf`,
// `overrides.json`, `font-choice` or `icon-theme` into this file (D-04) —
// they stay exactly where they are.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "bar"
import "bar/questTerrain.js" as QuestTerrain

Singleton {
    id: root

    // True once the first load attempt (success OR "never persisted") has
    // settled — `setValue` refuses to write before this, so a first-run
    // write can never race the first read (NotifServer.qml's own
    // `_stateLoaded` guard, same shape).
    property bool _loaded: false

    // The live in-memory tree. Always a plain object (never null/array) —
    // `_loadPrefs()` below enforces that on every load, including the
    // malformed-file path. Reassigned wholesale (never mutated in place)
    // on every `setValue()` call, so the `readonly property` bindings in
    // `getValue()` callers correctly re-evaluate: QML change notification
    // for a `property var` fires on REASSIGNMENT, not on in-place mutation
    // of the object it currently holds.
    property var _data: ({})

    // ── Closed key allowlist (D-02's own instruction) — the ONLY dotted
    //    paths `setValue()` will accept. Every task that adds a new
    //    operator-facing knob extends this array, and `_defaults` below,
    //    in the SAME commit that adds the knob's row. An unknown path is
    //    refused with `console.warn` and no write — a typo cannot grow
    //    junk in the operator's own file. Starts with exactly the three
    //    keys Task 1 wires into Design.qml; later tasks extend it. ───────
    readonly property var _allowedKeys: [
        "notifs.historyCap",
        "notifs.maxVisiblePopups",
        "osd.hideDelayMs",
        // Task 7 (D-08/F-03) — Input page's "Show all devices" toggle.
        "input.showAllDevices",
        // Task 8 (D-01 bundle 2/D-02) — Bar page: idle auto-hide and the
        // six per-capsule visibility toggles, consumed at
        // BarEntryModel.capsulesForZone()'s own single filter point.
        "bar.autoHideOnIdle",
        "bar.rpgBottomBar",
        "bar.questRailDesign",
        "bar.animateBottomBar",
        "bar.shape",
        "bar.outputOrientations",
        "bar.spineFrame",
        "bar.capsules.launcher",
        "bar.capsules.workspaces",
        "bar.capsules.idleInhibitor",
        // bar.capsules.mediaConnectivity RETIRED 2026-08-25 (operator, quick
        // task 260825-v3u), on exactly the precedent clockActions/system set
        // below: its six children (media/audio/brightness/network/bluetooth/
        // battery) all gained per-entry toggles in the same commit, so the
        // parent row became a redundant second way to hide the same six
        // things. Off the allowlist deliberately — setValue() refuses
        // unlisted keys, so no stale write can strand the capsule hidden
        // with no UI left to restore it, and capsulesForZone()'s
        // `typeof visible !== "boolean" -> true` guard reads the now-absent
        // key as visible.
        // bar.capsules.systemTray (quick task 260823-65s, D-4) — kept as a
        // PARENT row, unlike clockActions/system below, because a tray
        // item's children are dynamic (they come and go with running
        // apps) and have no per-entry bar.entries.* toggle of their own;
        // this parent row is the only way to hide the capsule.
        "bar.capsules.systemTray",
        // bar.tray.iconTint (quick task 260823-65s, operator round-3
        // feedback) — how the tray's app-supplied icon bitmaps are tinted
        // toward the active palette. Three-way, never a bool: "monochrome"
        // (full flatten to one content colour), "desaturate" (default —
        // strip hue, tint toward the palette, keep luminance detail so the
        // artwork stays readable), "off" (raw icon, untouched). Consumed
        // by TrayCapsule.qml AND TrayPopout.qml identically so the two
        // surfaces never disagree.
        "bar.tray.iconTint",
        // "bar.capsules.clockActions" and "bar.capsules.system" RETIRED 2026-08-21
        // (operator): their
        // children all have per-entry toggles, so both parent rows were removed.
        // Off the allowlist deliberately — setValue() refuses unlisted keys, so
        // no future write can strand either capsule hidden with no UI to restore it.
        // Task 9 (D-01 bundle 2/D-02) — Notifications page: popup timeout
        // (per urgency), position, OSD position, dashboard panel toggles.
        // History limit and max visible popups reuse the notifs.historyCap/
        // notifs.maxVisiblePopups keys Task 1 already declared.
        "notifs.popupTimeoutMs",
        "notifs.lowPriorityTimeoutMs",
        "notifs.position",
        "osd.position",
        "focus.session",
        "focus.quiet",
        "calendar.path",
        "dashboard.panels.clock",
        "dashboard.panels.calendar",
        "dashboard.panels.media",
        "dashboard.panels.resources",
        // Quick task 260826-rfy — which LAYOUT each of the two composed tabs
        // draws. Both are plain strings resolved by a Loader in the tab's own
        // host file (DashboardTab.qml / PerformanceTab.qml); an unrecognised
        // value falls back to the default rather than leaving an empty pane,
        // so a hand-edited prefs.json cannot blank the drawer.
        "dashboard.layout.dash",
        "dashboard.layout.performance",
        // Task 12 (D-01 bundle 3) — Session page: power-menu behaviour.
        "session.warnWhenBusy",
        "session.defaultAction",
        // Operator fix wave (quick-260821-6z1, finding 3) — per-ENTRY bar
        // visibility, one level below the six bar.capsules.* keys above.
        // Consumed at BarEntryModel.entryVisible()'s own single filter
        // point, the same "one resolution function, never re-derived at
        // the call site" discipline bar.capsules.* already established.
        // `power` included deliberately: Super+Shift+Q
        // (hypr/config/keybinds.lua:68, `hl.dsp.global("quickshell:power-menu")`)
        // is an equally real route to the same power menu, so hiding this
        // bar entry removes no capability, matching the plan's own
        // instruction to ship it unless a concrete blocker exists.
        "bar.entries.cpu",
        "bar.entries.ram",
        "bar.entries.disk",
        "bar.entries.gpu",
        "bar.entries.updates",
        "bar.entries.clock",
        "bar.entries.gaming",
        "bar.entries.notifications",
        // Security (quick task 260827-np1, operator round 2). An ENTRY on
        // the clockActions capsule beside the bell, not a capsule of its
        // own — so it is hidden the same way every other action glyph is.
        "bar.entries.security",
        "bar.entries.settings",
        "bar.entries.power",
        // Quick task 260825-v3u — the six mediaConnectivity children, which
        // is what let its parent capsule row retire above. Same append-only
        // discipline and the same single filter point
        // (BarEntryModel.entryVisible()) as the ten keys above.
        //
        // `network` and `bluetooth` are separate keys even though the bar
        // renders bluetooth inside the network glyph's own hover drawer
        // (MediaConnectivityCapsule.qml's connectionsStripHost): they are two
        // independent capabilities and the operator asked for one toggle per
        // capsule, not one per rendering container. Turning `network` off
        // while leaving `bluetooth` on removes the glyph you hover to reveal
        // bluetooth, so bluetooth then renders on its own — hidden behind
        // nothing rather than hidden entirely, which is the honest result of
        // that combination rather than a defect.
        "bar.entries.media",
        "bar.entries.audio",
        "bar.entries.brightness",
        "bar.entries.network",
        "bar.entries.bluetooth",
        "bar.entries.battery",
        // Task 1 REWORK ROUND 3 (quick task 260822-sht, operator tracer-gate
        // feedback) — the launcher's A→Z / most-used sort toggle. sortMode
        // is which of the two modes is active; launchCounts is the
        // per-desktop-entry-id launch tally the "most used" mode ranks by.
        "launcher.sortMode",
        "launcher.launchCounts",
        // edgeBar.style (quick task 260824-ns3, Task 1) — REPLACES the
        // retired edgeBar.enabled bool (Q2). One string, five values:
        // "off" | "continuous" | "brackets" | "segmented" | "halo".
        // Resolved ONCE in shell.qml into edgeBarStyle plus two derived
        // predicates (edgeBarRailPresent, edgeBarPanelsAttach) — never
        // re-read as a raw string anywhere else in the tree.
        "edgeBar.style",
        // edgeBar.animatedBulge (operator round 11) — REVERSES D-3, which
        // locked the centre bulge as a permanent landmark. ON rests the
        // strip flat and swells the bulge on hover, holding while the
        // surface it summons is open; OFF is round 10's static bulge,
        // unchanged. Default ON because the operator asked to try it —
        // flip this row in Settings > Bar to compare, no restart needed.
        "edgeBar.animatedBulge",
        // edgeBar.restoreBorderSize (operator round 12) — NOT a settings
        // row and deliberately not one. Every style except "off" now makes
        // Hyprland's windows rimless, so this remembers the border size to
        // put BACK when the edge bar is switched off. It is captured from
        // the LIVE value immediately before the shell zeroes it, which is
        // what keeps this cooperating with the Window Manager page's own
        // border-size slider instead of overwriting whatever that set.
        "edgeBar.restoreBorderSize",
        // Quick task 260825-wj2 Task 2 — Apps page. Favourite/hidden are
        // plain per-id string arrays (D-6, no regex authoring path — this
        // store is written only by this settings UI). apps.terminal/
        // apps.audio are the two measured default-app consumers this tree
        // actually has (SystemCapsule.qml's update action, SessionPage.qml's
        // idle-overrides editor, MenuTree.qml's Setup ▸ Audio entry);
        // Media playback/File manager stay InfoRows (D-6) and never get a
        // Prefs key.
        "launcher.favouriteApps",
        "launcher.hiddenApps",
        "apps.terminal",
        "apps.audio",
        // Quick task 260825-wj2 Task 6 — Services page's four poll-interval
        // steppers, each stored in the unit its own consumer already uses
        // (the unit conversion happens at the row, not at any consumer
        // site), and Language & region's three unit pickers.
        "services.weatherRefreshMs",
        "services.newsTtlMinutes",
        "services.resourcesPollMs",
        "services.updatesPollMs",
        // Quick task 260828-75k — the package workbench. Two keys only:
        // the update-check interval already exists above as
        // services.updatesPollMs (its row MOVED from the Services page to
        // Settings > Packages rather than being duplicated), and the bar
        // capsule's visibility already exists as bar.entries.updates.
        "packages.includeAur",
        "packages.warnOrphans",
        "packages.sidebarWidth",
        "packages.detailWidth",
        "region.unitsTemp",
        "region.unitsWind",
        "region.unitsPrecip",
        // Quick task 260827-np1 — Security Center. The operator picked
        // "all plates", so all four surfaces ship and these three keys
        // choose between them: one layout pick for the settings page
        // one visibility toggle for the dashboard tab (D1). The two
        // settings layouts were MERGED in operator round 3, so there is
        // no layout pref any more.
        //
        // There is deliberately NO security-side key for the bar glyph:
        // after operator round 2 it is an ENTRY on the clockActions
        // capsule beside the notification bell, so it hides through the
        // same `bar.entries.security` key every other action glyph uses.
        // Settings -> Security's row writes THAT key — one switch, not
        // two, avoiding the redundant-parent-row shape mediaConnectivity
        // was retired for on 2026-08-25.
        "security.showDashboardTab",
        // Which tree a virus scan covers. A key, not a free-form path:
        // the value is resolved to a real directory by SecurityBackend,
        // so a hand-edited prefs.json cannot point a root-capable scan at
        // an arbitrary location.
        "security.scanTarget",
        // Quick task 260826-1n9 Task 7 — the weather location's
        // automatic/manual toggle and its three data fields. Consumer:
        // WeatherBackend.qml's computed `lat`/`lon`/`cityOverride`
        // (Prefs-first, then weather.json — the same fallback shape
        // `region.units*` above already established). `weatherLat`/
        // `weatherLon` are written ONLY by WeatherBackend itself, from
        // GeocodeBackend's forward-geocode `located` signal — never
        // typed directly.
        "region.weatherMode",
        "region.weatherCity",
        "region.weatherLat",
        "region.weatherLon",
        // Quick task 260827-833 Task 1 (LOCK-01) — which of the five
        // operator-approved lock-screen layouts LockSurface.qml's own
        // switch resolves. An unrecognised value falls back to
        // "continuity" at the READ site (LockSurface.qml's own
        // `layoutKey`), not here — this allowlist entry only gates the
        // WRITE.
        "lock.layout",
        // Quick task 260827-b52 — which of the four operator-picked
        // screensaver styles ScreensaverSurface.qml's own switch resolves,
        // plus the fifth value "off". "off" is a first-class style rather
        // than a separate `screensaver.enabled` boolean, so the settings
        // picker is its own kill switch (the same shape `edgeBarStyle`
        // already uses). An unrecognised value falls back to "terminal" at
        // the READ site (Screensaver.qml's own `style`), not here — this
        // allowlist entry only gates the WRITE.
        "screensaver.style",
        // Quick task 260828-ah9 — which of the Atelier's three tabs
        // (Icons/Fonts/Catalogue) it reopens on. Written by
        // `Atelier.qml`'s own `setTab()` every time the tab changes, so
        // the tab you left on is the tab you return to.
        "weather.rotate",
        "sound.controls",
        "sound.notifications",
        "sound.profile",
        "desktop.grid",
        "sound.volume",
        "quick.controls",
        "desktop.widgets",
        "desktop.cabinetPins",
        "desktop.paperNotes",
        "weather.pin",
        "weather.corners",
        "appearance.staticArtwork",
        "wallpaper.grid",
        "wallpaper.favorites",
        "bar.layout",
        "bar.hiddenDockApps",
        "bar.autohideDock",
        "media.radial",
        "appearance.windowMaterial",
        "appearance.atelierTab",
        // Operator round 1 (260828-ah9) — defect 4: the Atelier's own
        // window size, watched off `win.width`/`win.height` and restored
        // on the next open. `0` is the "unset" sentinel — a first run (or
        // a value from an era before these keys existed) reads 0 and
        // falls back to the same screen-derived formula the window
        // already used, exactly mirroring `packages.sidebarWidth`'s own
        // "hardcoded default is the pre-existing literal" rule.
        "appearance.atelierWidth",
        "appearance.atelierHeight",
        // Defect 2c/2e — the three tabs' own resizable rails, one key
        // each so widening the Fonts rail never touches the Icons or
        // Catalogue rail. Same clamp shape as `packages.sidebarWidth`.
        "appearance.iconsRailWidth",
        "appearance.fontsRailWidth",
        "appearance.catalogueLeftWidth",
        "settings.layout",
        "settings.sidebarWidth",
        "settings.foldedGroups"
    ]

    // Hardcoded default per allowlisted key, keyed by the identical dotted
    // path — the literal every consumer used before this store existed.
    // `getValue()` falls back to this when the key is absent OR present
    // with the wrong JS type (the false-is-falsy-footgun guard, done via
    // an explicit `typeof` comparison rather than `||`/`or`, matching
    // `NotifServer.qml:666`'s own discipline — see `getValue()` below).
    readonly property var _defaults: ({
        "notifs.historyCap": 100,
        "notifs.maxVisiblePopups": 3,
        "osd.hideDelayMs": 1200,
        "input.showAllDevices": false,
        "bar.autoHideOnIdle": true,
        "bar.rpgBottomBar": false,
        "bar.questRailDesign": "canopy-road",
        "bar.animateBottomBar": false,
        "bar.shape": "pacman",
        "bar.outputOrientations": {},
        "bar.spineFrame": "auto",
        "bar.capsules.launcher": true,
        "bar.capsules.workspaces": true,
        "bar.capsules.idleInhibitor": true,
        "bar.capsules.systemTray": true,
        "bar.tray.iconTint": "desaturate",
        "notifs.popupTimeoutMs": 10000,
        "notifs.lowPriorityTimeoutMs": 5000,
        "notifs.position": "top-right",
        "osd.position": "bottom",
        "focus.session": {},
        "focus.quiet": false,
        "calendar.path": "",
        "dashboard.panels.clock": true,
        "dashboard.panels.calendar": true,
        "dashboard.panels.media": true,
        "dashboard.panels.resources": true,
        // 260826-rfy. Operator's picks from the design study: "lanes" (D2) and
        // "telemetry" (P3). "column" is the pre-260826-rfy single-column dash,
        // kept selectable as the fallback the operator can always return to —
        // a layout Loader that fails to load leaves an empty pane, not a dead
        // shell, and this key is how you get back out of one.
        "dashboard.layout.dash": "lanes",
        "dashboard.layout.performance": "telemetry",
        "session.warnWhenBusy": true,
        "session.defaultAction": "Lock",
        "bar.entries.cpu": true,
        "bar.entries.ram": true,
        "bar.entries.disk": true,
        "bar.entries.gpu": true,
        "bar.entries.updates": true,
        "bar.entries.clock": true,
        "bar.entries.gaming": true,
        "bar.entries.notifications": true,
        "bar.entries.security": true,
        "bar.entries.settings": true,
        "bar.entries.power": true,
        // Quick task 260825-v3u — the six mediaConnectivity children.
        // All default true, so an install that has never opened the Bar page
        // renders exactly the capsule it rendered before the split.
        "bar.entries.media": true,
        "bar.entries.audio": true,
        "bar.entries.brightness": true,
        "bar.entries.network": true,
        "bar.entries.bluetooth": true,
        "bar.entries.battery": true,
        "launcher.sortMode": "alpha",
        "launcher.launchCounts": ({}),
        "edgeBar.style": "continuous",
        "edgeBar.animatedBulge": true,
        // Hyprland's own compositor default for this host, and the literal
        // hyprland.lua falls back to (`overrides.general.border_size or 3`).
        "edgeBar.restoreBorderSize": 3,
        // Quick task 260825-wj2 Task 2 — an install that never opens the
        // Apps page behaves exactly as today: empty favourite/hidden lists,
        // and the two literals every measured consumer already hardcoded.
        "launcher.favouriteApps": ([]),
        "launcher.hiddenApps": ([]),
        "apps.terminal": "foot",
        "apps.audio": "pavucontrol",
        // Quick task 260825-wj2 Task 6 — the four literals each consumer
        // already hardcoded, so an install that never opens Services
        // behaves exactly as today. "auto" for the units keeps an existing
        // hand-edited weather.json authoritative instead of silently
        // overwriting it.
        "services.weatherRefreshMs": 900000,
        "services.newsTtlMinutes": 0,
        "services.resourcesPollMs": 2000,
        "services.updatesPollMs": 1800000,
        // Quick task 260828-75k. Both default ON: the AUR blindness this
        // task fixed was a defect, not a preference, so the corrected
        // behaviour is the default and the toggle exists to opt OUT of a
        // network call rather than to opt IN to correctness.
        "packages.includeAur": true,
        "packages.warnOrphans": true,
        "packages.sidebarWidth": 200,
        "packages.detailWidth": 320,
        "region.unitsTemp": "auto",
        "region.unitsWind": "auto",
        "region.unitsPrecip": "auto",
        // Quick task 260827-np1 — Security Center defaults.
        //
        // The bar glyph is a fixed-pitch ActionCell beside the bell, with
        // NO badge: ActionCell grows when `badgeVisible` flips, and a
        // count that comes and goes would reflow the bar — the defect
        // operator round 2 reported. The count lives in its tooltip.
        //
        // The dashboard tab defaults OFF. It is the one plate that
        // WORSENS an existing defect: each drawer tab declares its own
        // contentWidth and the drawer animates between them, so a fifth
        // width makes that jump worse. Shipped because the operator
        // asked for all four, defaulted off because it costs something.
        "security.showDashboardTab": false,
        // Home, not "/": a whole-filesystem clamscan takes hours and
        // mostly reads package-managed files that pacman already
        // verifies. Home is where anything you downloaded actually lives.
        "security.scanTarget": "home",
        // Quick task 260826-1n9 Task 7 — "auto" keeps an existing
        // hand-edited weather.json fully authoritative (D-8), exactly the
        // same reasoning "auto" already carries for the three units keys
        // above. weatherLat/weatherLon default to 0 — a REAL latitude/
        // longitude, deliberately never treated as an "unresolved"
        // sentinel anywhere validity is decided (mode + non-empty city
        // decides that, not a comparison against 0).
        "region.weatherMode": "auto",
        "region.weatherCity": "",
        "region.weatherLat": 0,
        "region.weatherLon": 0,
        // Quick task 260827-833 Task 1 — shipped as "continuity"
        // because it was the layout whose composition was mechanical to
        // compare against the old lock config during the migration. That
        // config is gone (260827-ar3); this is now just the default, and
        // the operator can flip it freely.
        "lock.layout": "continuity",
        // Quick task 260827-b52 — S1 "Terminal Effects" is the operator's
        // stated default style (brief: "1. S1 Terminal Effects (default
        // style)"), and it is the one that carries the Omarchy lineage
        // this feature was asked for.
        "screensaver.style": "terminal",
        // Quick task 260828-ah9 — the Atelier opens on Icons by default,
        // the D-01 "Ctrl-A browse" precedent's own primary surface.
        "weather.rotate": false,
        "sound.controls": false,
        "sound.notifications": false,
        "sound.profile": "atlas",
        "desktop.grid": false,
        "sound.volume": 0.5,
        "quick.controls": ["gaming", "dnd", "dark", "volume", "wifi", "bluetooth"],
        "desktop.widgets": {},
        "desktop.cabinetPins": {},
        "desktop.paperNotes": {},
        "weather.pin": false,
        "weather.corners": {},
        "appearance.staticArtwork": false,
        "wallpaper.grid": false,
        "wallpaper.favorites": [],
        "bar.layout": "rails",
        "bar.hiddenDockApps": ([]),
        "bar.autohideDock": false,
        "media.radial": false,
        "appearance.windowMaterial": "blur",
        "appearance.atelierTab": "icons",
        // Operator round 1 — 0 is the "unset" sentinel (see the allowlist
        // comment above); `Atelier.qml` treats a non-positive read as
        // "compute the screen-derived default instead".
        "appearance.atelierWidth": 0,
        "appearance.atelierHeight": 0,
        // 220 mirrors the design study's own `.fontsplit` rail column
        // (210px) rounded to this shell's spacing grid.
        "appearance.iconsRailWidth": 220,
        "appearance.fontsRailWidth": 220,
        "appearance.catalogueLeftWidth": 420,
        "settings.layout": "b-side",
        "settings.sidebarWidth": 0,
        "settings.foldedGroups": []
    })

    // ── Helper functions — ALL declared here, above the FileView and
    //    above Component.onCompleted below (MEMORY
    //    qml-declare-before-construction-time-use: a later-declared
    //    member throws "is not a function" and a fallback chain converts
    //    that into a plausible wrong answer; SettingsState.qml:22-30 and
    //    NewsBackend.qml:85-88 both carry the same standing note). ───────

    // Read a dotted path out of a plain-object tree. Returns `undefined`
    // if any segment along the way is missing or non-object.
    function _lookup(obj, path) {
        var parts = path.split(".");
        var cur = obj;
        for (var i = 0; i < parts.length; i++) {
            if (cur === undefined || cur === null || typeof cur !== "object")
                return undefined;
            cur = cur[parts[i]];
        }
        return cur;
    }

    // Immutable nested set: returns a NEW top-level object with `value`
    // written at `parts`, shallow-copying every object along the path so
    // sibling keys are preserved and the reassignment above (`_data = ...`)
    // is a real reference change QML's change notification can see.
    function _setPath(obj, parts, value) {
        var key = parts[0];
        var rest = parts.slice(1);
        var out = {};
        if (obj && typeof obj === "object") {
            for (var k in obj)
                out[k] = obj[k];
        }
        if (rest.length === 0) {
            out[key] = value;
        } else {
            var child = (obj && typeof obj[key] === "object" && obj[key] !== null && !Array.isArray(obj[key])) ? obj[key] : {};
            out[key] = root._setPath(child, rest, value);
        }
        return out;
    }

    // Public read. Every consumer — Design.qml's readonly properties, a
    // settings row's `currentValue:`, the `prefs` IPC `get()` verb — goes
    // through this one function, never `_data` directly.
    //
    // The false-is-falsy footgun (260820-sqd deviation 6 shipped this bug
    // TWICE in one commit, through Lua's `and/or` and jq's `//`): an
    // explicit `typeof v !== typeof def` type-mismatch guard is used
    // instead of a truthiness test, so a genuinely-stored `false` is
    // returned as `false`, never silently replaced by a truthy default.
    function getValue(path) {
        if (path === "bar.layout" && AppearanceStyle.manifest.layout) return AppearanceStyle.manifest.layout;
        const options = AppearanceStyle.selection.desktops?.[AppearanceStyle.desktop];
        if (path === "bar.autohideDock" && options?.autoHide !== undefined) return options.autoHide;
        if (path === "bar.shape" && options?.shape) return options.shape;
        if (path === "appearance.windowMaterial" && options?.material) return options.material;
        if (path === "sound.profile" && AppearanceStyle.selection.sound) return AppearanceStyle.selection.sound;
        var def = root._defaults.hasOwnProperty(path) ? root._defaults[path] : undefined;
        var v = root._lookup(root._data, path);
        if (v === undefined)
            return def;
        if (def !== undefined && typeof v !== typeof def)
            return def;
        if (!validDesktopPreference(path, v)) return def;
        if (path === "appearance.windowMaterial" && !validWindowMaterial(v))
            return def;
        return v;
    }

    function validDesktopPreference(path, value) {
        if (path === "bar.outputOrientations")
            return value && typeof value === "object" && !Array.isArray(value)
                && Object.values(value).every(item => ["horizontal", "vertical-left", "vertical-right"].includes(item));
        if (path === "bar.spineFrame") return ["auto", "exact", "slim"].includes(value);
        if (path === "bar.questRailDesign")
            return QuestTerrain.designs.some(design => design.value === value);
        if (path === "focus.session") {
            if (!value || Array.isArray(value) || typeof value !== "object") return false;
            if (value.duration !== undefined && (!Number.isSafeInteger(value.duration) || value.duration <= 0)) return false;
            const keys = Object.keys(value).filter(key => key !== "duration");
            return (!keys.length && value.duration === undefined) || (keys.length === 1 && ["deadline","remainder"].includes(keys[0])
                && Number.isSafeInteger(value[keys[0]]) && value[keys[0]] > 0);
        }
        if (path === "desktop.cabinetPins")
            return value && typeof value === "object" && !Array.isArray(value)
                && Object.entries(value).every(([workspace, apps]) => /^[1-9][0-9]*$/.test(workspace)
                    && Array.isArray(apps) && apps.every(id => typeof id === "string" && id.length > 0)
                    && new Set(apps).size === apps.length);
        if (path === "desktop.paperNotes")
            return value && typeof value === "object" && !Array.isArray(value)
                && Object.entries(value).every(([workspace, notes]) => /^(?:[^/]+\/)?[1-9][0-9]*$/.test(workspace)
                    && Array.isArray(notes) && notes.length <= 12
                    && notes.every(note => note && typeof note.title === "string" && note.title.length <= 64
                        && typeof note.text === "string" && note.text.length <= 660 && typeof note.pinned === "boolean"));
        if (path === "desktop.widgets") {
            const record = obj => obj && typeof obj === "object" && !Array.isArray(obj);
            return record(value) && Object.values(value).every(display => record(display) && Object.entries(display).every(([id, card]) =>
                ["weather", "clock", "media", "calendar", "uptime", "dial", "landscape", "atlas", "rain", "terrain", "train", "monitor", "focus", "brass-clock", "brass-weather", "brass-focus", "skyline"].includes(id) && record(card) && Object.entries(card).every(([key, v]) =>
                    key === "enabled" || key === "large" ? typeof v === "boolean" :
                    key === "width" || key === "height" ? Number.isFinite(v) && v > 0 :
                    (key === "x" || key === "y") && Number.isFinite(v) && v >= 0 && v <= 1)));
        }
        if (path === "quick.controls") return Array.isArray(value) && value.length <= 7
            && new Set(value).size === value.length && value.every(id => ["gaming","dnd","dark","volume","wifi","bluetooth","output"].includes(id));
        if (path === "sound.profile") return (AppearanceStyle.manifest.sounds || ["atlas", "felt", "prism", "oxygen", "yaru"]).includes(value);
        if (path === "sound.volume") return Number.isFinite(value) && value >= 0 && value <= 1;
        if (path === "bar.layout") return ["rails", "taskbar", "dock"].includes(value);
        if (path === "settings.layout") return ["b-side", "workbench", "orrery"].includes(value);
        if (path === "settings.foldedGroups")
            return Array.isArray(value) && value.every(key => typeof key === "string");
        if (path === "wallpaper.favorites" || path === "bar.hiddenDockApps") return Array.isArray(value) && value.every(entry => typeof entry === "string");
        if (path === "weather.corners")
            return value !== null && typeof value === "object" && !Array.isArray(value)
                && Object.keys(value).every(key => ["top-left", "top-right", "bottom-left", "bottom-right"].includes(value[key]));
        return true;
    }

    function validWindowMaterial(value) {
        return value === "blur" || value === "liquid-glass";
    }

    // Public write. Validates against the closed allowlist AND the value's
    // own shape, refuses any write before the first read has settled, then
    // reassigns `_data` wholesale (never an in-place mutation — see
    // `_data`'s own comment) and persists. Returns true on a real write,
    // false on a refusal — callers (the `prefs` IPC verb, a settings row's
    // error path) can surface the refusal rather than silently doing
    // nothing.
    //
    // ── Fix WR-05 (quick-260821-6z1 code review) — this used to validate
    //    the KEY (the allowlist check just below) but never the VALUE's
    //    own type, so a wrong-typed write (e.g. the `prefs` IPC's
    //    `set(key, value)` verb passing a bare string that its own
    //    `_coerce()` heuristic failed to convert) was accepted, returned
    //    `true` (misrepresenting the write as fully valid), and persisted
    //    permanently to `prefs.json` with no way for the operator to
    //    notice. `getValue()`'s existing `typeof v !== typeof def` guard
    //    meant the bad value was never READ back incorrectly — it just
    //    sat as silent junk on disk forever. Reusing that exact guard here
    //    (mirroring the unknown-key refusal immediately below) closes the
    //    write side the same way the read side was already closed. ──────
    function setValue(path, value) {
        if (root._allowedKeys.indexOf(path) === -1) {
            console.warn("Prefs: refusing to set unknown key: " + path);
            return false;
        }
        var def = root._defaults.hasOwnProperty(path) ? root._defaults[path] : undefined;
        if (def !== undefined && typeof value !== typeof def) {
            console.warn("Prefs: refusing to set " + path + " — expected " + typeof def + ", got " + typeof value + " (" + JSON.stringify(value) + ")");
            return false;
        }
        if (path === "bar.shape" && AppearanceStyle.desktop !== "atlas")
            return AppearanceStyle.refuse("Bar shape belongs to Atlas");
        const setting = {"bar.shape": "shape", "appearance.windowMaterial": "material", "sound.profile": "sound"}[path];
        if (setting && !AppearanceStyle.permits(setting, value)) return false;
        if (!validDesktopPreference(path, value)) return false;
        if (path === "bar.layout") {
            const owners = AppearanceStyle.catalog.filter(spec => spec.layout === value).map(spec => spec.name);
            return AppearanceStyle.refuse("This layout belongs to " + owners.join(" and "));
        }
        if (path.startsWith("edgeBar.") && AppearanceStyle.desktop !== "atlas")
            return AppearanceStyle.refuse("Edge bar settings belong to Atlas");
        if (!root._loaded) return false;
        if (path === "bar.autohideDock") {
            if (!["windows", "macos"].includes(AppearanceStyle.desktop))
                return AppearanceStyle.refuse("Bottom bar auto-hide belongs to Windows and macOS");
            if (AppearanceStyle.busy) return false;
            AppearanceStyle.apply("--autohide", String(value));
            return true;
        }
        if (setting) {
            if (AppearanceStyle.busy) return false;
            AppearanceStyle.apply("--" + setting, value);
            return true;
        }
        root._data = root._setPath(root._data, path.split("."), value);
        root._persist();
        return true;
    }

    // List of every allowlisted key, for the `prefs` IPC `keys()` verb.
    function listKeys() {
        return root._allowedKeys.join(",");
    }

    // ── edgeBar.enabled -> edgeBar.style migration (quick task 260824-ns3,
    //    Task 1, Q4) — declared ABOVE `_loadPrefs` per this file's own
    //    declare-before-construction-time-use discipline (header comment,
    //    MEMORY qml-declare-before-construction-time-use). Runs once, right
    //    after `_loadPrefs()` installs the parsed tree into `_data` and
    //    before it returns. If the loaded tree has a boolean at
    //    `edgeBar.enabled` and no string at `edgeBar.style`, writes the
    //    Q4-decided mapping (`true` -> `"continuous"`, `false` -> `"off"`),
    //    deletes the retired `edgeBar.enabled` key from the tree, and
    //    persists so the retired key does not linger as junk on disk.
    //    `_loaded` is already true by the time this runs (`_loadPrefs`
    //    sets it on its first line), so `_persist()` is legal here.
    //    `watchChanges: false` means a LIVE shell does not observe a
    //    hand-edit to prefs.json — this migration runs at shell start, and
    //    its effect is only observable after
    //    `systemctl --user restart quickshell.service`.
    function _migrate() {
        var enabledRaw = root._lookup(root._data, "edgeBar.enabled");
        var styleRaw = root._lookup(root._data, "edgeBar.style");
        if (typeof enabledRaw === "boolean" && typeof styleRaw !== "string") {
            var newStyle = enabledRaw ? "continuous" : "off";
            console.log("Prefs: migrating edgeBar.enabled=" + enabledRaw + " -> edgeBar.style=\"" + newStyle + "\"");
            var out = {};
            for (var k in root._data) {
                if (k === "edgeBar") {
                    var edgeBarOut = {};
                    for (var ek in root._data[k]) {
                        if (ek === "enabled")
                            continue;
                        edgeBarOut[ek] = root._data[k][ek];
                    }
                    edgeBarOut.style = newStyle;
                    out[k] = edgeBarOut;
                } else {
                    out[k] = root._data[k];
                }
            }
            root._data = out;
            root._persist();
        }
    }

    // T-6z1-05 (malformed/hand-edited prefs.json degrades to defaults, not
    // a crash) — parse sits inside try/catch behind an explicit shape
    // check (`typeof obj === "object"`), matching
    // NotifServer.qml/WeatherBackend.qml's own discipline. A non-object
    // (bare array, a scalar, or a JSON.parse failure) all fall through to
    // an empty `_data`, which makes every `getValue()` call return its
    // hardcoded default — exactly today's behaviour.
    function _loadPrefs() {
        root._loaded = true;
        try {
            var raw = prefsFile.text();
            if (!raw || raw.trim().length === 0) {
                root._data = {};
                root._migrate();
                return;
            }
            var obj = JSON.parse(raw);
            if (obj && typeof obj === "object" && !Array.isArray(obj)) {
                root._data = obj;
            } else {
                console.warn("Prefs: prefs.json is not a JSON object — ignoring, using defaults");
                root._data = {};
            }
        } catch (e) {
            console.warn("Prefs: prefs.json parse failed, using defaults: " + e);
            root._data = {};
        }
        root._migrate();
    }

    function _persist() {
        if (!root._loaded)
            return;
        var out = {};
        for (var k in root._data)
            out[k] = root._data[k];
        out.version = 1;
        prefsFile.setText(JSON.stringify(out, null, 2));
    }

    // Recover the terminal choice used by older XDG-aware launchers.
    FileView {
        id: legacyTerminalPrefs
        path: {
            const state = Quickshell.env("XDG_STATE_HOME");
            const legacy = state ? state.replace(/\/+$/, "") + "/quickshell/prefs.json" : "";
            return legacy !== prefsFile.path ? legacy : "";
        }
        preload: false
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: prefsFile
        path: Quickshell.env("HOME") + "/.local/state/quickshell/prefs.json"
        watchChanges: false
        atomicWrites: true
        printErrors: true
        onLoaded: root._loadPrefs()
        onLoadFailed: (error) => {
            // Never-persisted / first run is the expected state, not an
            // error (WeatherBackend.qml's own cache-miss framing) — every
            // `getValue()` call returns its hardcoded default until the
            // first real write.
            root._data = {};
            if (error === FileViewError.FileNotFound && legacyTerminalPrefs.path) {
                try {
                    const terminal = JSON.parse(legacyTerminalPrefs.text())?.apps?.terminal;
                    if (typeof terminal === "string" && terminal.length > 0)
                        root._data = { apps: { terminal } };
                } catch (_) {}
            }
            root._loaded = true;
        }
        onSaveFailed: (error) => {
            console.log("Prefs: state write failed: " + error);
        }
    }

    Component.onCompleted: prefsFile.reload()
}
