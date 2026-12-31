// DashboardTab.qml — Dashboard tab layout "column", and as of quick task
// 260827-50i that means plate **D3 "Wide Column"** from
// `.planning/notes/dashboard-perf-studies.html`, NOT the original 400px
// column it used to be.
//
// ── WHAT CHANGED, and why this is an edit rather than a new file ────────
// D3's whole premise is that this layout was never wrong, only badly
// fitted: "same order, same parts — just stop being 400px". Its cost note
// is "one binding + re-proportioning / nothing new in the palette / no new
// backends", and its honest read is that it "removes the actual defect —
// the dead margin" without giving the tab a new point of view.
//
// So it is implemented as a transformation of this file rather than as a
// third sibling. Writing `DashWide.qml` beside this one would have left the
// original selectable, which is exactly what the operator asked to stop.
//
// The changes:
//   1. `contentWidth` 400 → 712. That single number was the defect: the
//      frame is 760 wide for the four-tab header, so a 400px column left
//      ~180px of dead margin on EACH side, permanently. Every band already
//      stretches to `parent.width`, so most of the plate is this line.
//   2. Media and resources pair up on one line — at 400 they each needed
//      the full width, at 712 neither does. Each half keeps its own Prefs
//      visibility, so all three combinations still compose.
//   3. The hero row gains a weather readout opposite the clock, filling a
//      right half that was empty. Same shared `WeatherBackend` the Weather
//      tab and `DashLanes` already read — one more consumer, not a new
//      backend, so the plate's "no new backends" claim still holds.
//   4. Calendar day cells grow 28 → 36 so the grid does not read as sparse
//      inside a card that got much wider.
//
// The VERTICAL ORDER is untouched, deliberately: it was approved at a
// render gate and the plate's own note says it "survives intact".
//
// ── Historical, from when this file WAS the 400px column ───────────────
// Originally: tab 0, composed (Phase 14 Plan 08, DASH-03, D-38).
//
// 14-03 created this file as a stub with a placeholder column; 14-04
// mounted the quick-toggle footer beneath it. This plan fills the space
// above that footer with D-38's identity-first single column: a clock/date
// hero, a display-only calendar month grid, a compact media widget and a
// resources strip — in that fixed order. Originally CPU/Memory/Battery
// (this plan's own scope); round 3's render gate added a fourth Storage
// dial (see the round-3 header note below) — see that note before
// assuming this is still three dials.
//
// Root type Item, filled via anchors.fill: parent by the Loader Dashboard.qml
// places it in — actual rendered geometry is UNCHANGED from every prior
// plan: still anchors.fill: parent, so this item always matches whatever
// size its Loader currently has, including mid-resize-animation.
//
// ── Deviation (Rule 1 — this plan's own "no implicit size" instruction and
//    its `hyprctl -j layers h==860` acceptance check are BOTH stale) ──────
// 14-08-PLAN.md's Task 1 literally instructs "nothing in this file may
// publish an implicit size" and checks for a drawer height of exactly 860
// (D-02/D-04's ORIGINAL uniform 850x860 frame). That frame was SUPERSEDED
// at 14-03's own render gate (Round 2, APPROVED 2026-07-29, see
// 14-03-SUMMARY.md's key-decisions) in favour of PER-TAB DYNAMIC
// proportions: Dashboard.qml's `activeContentWidth`/`activeContentHeight`
// read `dashboardTabLoader.item.implicitWidth`/`implicitHeight` and animate
// the whole window to match. Every sibling tab built since (MediaTab
// 14-05, PerformanceTab 14-06, WeatherTab 14-07) — and this very file's own
// PRE-14-08 stub — already declare their own implicitWidth/implicitHeight
// for exactly this reason; the file this plan's read_first section
// describes ("its deliberate absence of an implicit size") does not match
// what 14-03/14-04 actually shipped. Omitting implicitWidth/implicitHeight
// here would not make this tab "not drive the drawer's height" — it would
// make `activeContentWidth`/`activeContentHeight` read a plain Item's
// default (0) whenever THIS tab is active, collapsing the frame to its
// floor (760x420) and clipping this composed column, which is a real
// regression, not a safer reading of D-04. Kept, not omitted; recorded
// here and in the SUMMARY rather than silently reinterpreted. The two
// specific automated assertions this contradicts (the implicit-size grep
// and the h==860 layers check) are superseded along with D-02/D-04 itself
// — every other check in this plan's verify blocks is still run and still
// holds.
//
// ── Design-constants consolidation verdict: DEFERRED to 14-09 ───────────
// Read 14-03-SUMMARY.md (the as-built property contract), 14-04/14-05/
// 14-06/14-07-SUMMARY.md's own consolidation notes before writing this:
// none of the four sibling plans found or built a shared mechanism by
// which a separate-file tab type reaches `dashboardWindow`'s spacing/type
// scale — QuickToggles.qml, MediaTab.qml, Dial.qml and PerformanceTab.qml
// all independently declare their OWN local copies of the same constants,
// each recording the identical reason: a QML `id` is lexically scoped to
// its declaring FILE, and every tab type here is a separate registered
// component instantiated inside `dashboardWindow`'s object tree, not
// textually nested inside it, so a bare `dashboardWindow.spacingLg`-style
// reference never resolves. This file follows the same precedent below —
// its own local constants, sourced from 14-UI-SPEC.md's tables. No shared
// mechanism exists to consume, so no sibling file is touched to build one:
// a singleton would need a registration line in `modules/dashboard/qmldir`
// (14-03's frozen manifest, nine types, not this plan's to edit), and a
// property contract onto `dashboardWindow` would need edits to
// `Dashboard.qml` and to four sibling tab files, none of which this plan
// may reach. Verdict: consolidation-deferred-to-14-09, with this exact
// rationale — 14-09's gate sweep is the first point where every file's
// real needs are known at once.
//
// ── D-41 widget-state register ────────────────────────────────────────────
// "populated" / "pending" / "empty" — carried on every one of this phase's
// nine modules/dashboard/ files. This tab is the first composition to
// drive the register from MORE than one widget: the compact media band and
// the resources strip each report their own state independently, and this
// file's own top-level `widgetState` is their aggregate.
//
// ── The calendar's viewed-month lifetime (recorded, not hidden) ───────────
// The viewed month resets to the current month every time this item is
// rebuilt — on every drawer summon (the drawer is destroyed on dismiss,
// D-14) and on every swipe away from and back to this tab (14-03's
// per-tab lazy Loader deactivates an off-screen pane, destroying this
// item). Both are locked lifecycle decisions this plan does not change;
// on a glance surface this is arguably correct, and it is carried to the
// render gate rather than assumed acceptable.
//
// ── 14-09 UPDATE — the paragraph above is now historical ─────────────
// The shared constants surface it says does not exist DOES exist as of
// plan 14-09: `Design`, a `pragma Singleton` registered as
// `singleton Design 1.0 Design.qml` in this directory's qmldir. The
// local constant names below are unchanged and every call site still
// reads them off `root`; only their right-hand sides now resolve to
// `Design.*` instead of repeating a literal. The reasoning above about
// id-based lexical scope was correct — it just did not apply to a
// singleton, which is why the consolidation was possible after all.
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
// Relative directory import to modules/ (parent) — the same mechanism
// shell.qml's own `import "modules"` uses, resolving Colours/Motion off
// that directory's checked-in qmldir.
import "../"

// ── Render-gate round 2 fixes (2026-07-30) ─────────────────────────────
// Round 1 was NOT approved. Four concrete points, fixed below:
//
//   1. Calendar width — "lots of empty space to its sides." The month
//      grid's per-cell WIDTH now derives from the calendar card's own real
//      (wider-than-planned, D-02 superseded) width divided across 7
//      columns (`calendarCard.cellWidth`), instead of sitting at the fixed
//      `calendarCellSize` centered with large side margins. Per-row HEIGHT
//      stays `calendarCellSize` unchanged, so Task 1's six-row D-05 budget
//      arithmetic is untouched — only the horizontal fill changes.
//
//   2. Media card cover art — "the album art should use the same circular
//      dotted look as the media panel." The compact art slot is redrawn
//      against MediaTab.qml's own round-3/round-4 art treatment: a genuine
//      circle (not a rounded square) with a static dashed ring drawn via
//      QtQuick.Shapes, and a QtQuick.Effects MultiEffect alpha mask for a
//      true circular crop (a plain `clip: true` Rectangle only clips to
//      its bounding box, never to the rounded shape — 14-05's own
//      round-4 finding, reused here rather than rediscovered). Scaled down
//      for this compact card; `compactArtSize` stays the slot's outer
//      bounding box so the band-height arithmetic is unaffected.
//
//   3. Media card transport — "play/pause looks awkward... add next/prev
//      too." `previousTrack()`/`nextTrack()` are added alongside
//      play/pause, grouped as one cluster seated directly after the
//      title/artist stack (not stranded at the card's far edge with a
//      wide dead gap after the text). NOTE — this is a deliberate reversal
//      of 14-08-PLAN.md's own must_haves ("play/pause control and nothing
//      else") and its explicit fence ("any transport verb on the compact
//      widget beyond play/pause... adding them here deletes the reason
//      the deep-link exists"). The render gate is the authoritative
//      arbiter over a plan's frozen must_haves per this workflow's own
//      rules, and the human's literal, direct instruction this round was
//      to add both buttons — recorded here as a deviation carried to the
//      NEXT gate round for explicit re-confirmation, not silently
//      absorbed as if the plan always said this.
//
//   4. Quick-toggle footer affordance — the human's feedback ("a fresh
//      user will not know what their function is") is fixed in
//      QuickToggles.qml itself (14-04's file, outside this plan's declared
//      files_modified) — see that file's own round-2 header note. Recorded
//      here too since it is a deviation from this plan's ownership fence.
// ────────────────────────────────────────────────────────────────────────
//
// ── Render-gate round 3 fixes (2026-07-30) ─────────────────────────────
// Round 2 was APPROVED, including item 3's scope reversal (next/prev
// transport stays permanently). Four more concrete points, fixed below:
//
//   1. Calendar — Friday theme-colored. This locale's own weekend
//      convention (per the human's direct statement) treats FRIDAY as the
//      weekend day, not Saturday/Sunday — matched on the JavaScript Date
//      type's own `getDay() === 5` (0=Sunday..6=Saturday, the ECMA-262
//      standard numbering; Friday is always index 5 regardless of locale,
//      since `getDay()` numbers actual weekdays, not a locale's display
//      order) rather than any hardcoded Saturday/Sunday assumption. Both
//      the weekday header glyph ("Fri") and every Friday day-number cell
//      (in-month and adjacent-month alike) take `Colours.tertiary` — not
//      `primary`, which 14-UI-SPEC.md's Color section reserves to an
//      enumerated list that does not include this. Today's own cell still
//      wins over Friday when the two coincide (today is `primary`,
//      reserved and unconditional).
//
//   2. Hero — current day number theme-colored. The date line under the
//      time now renders as three text runs (prefix / day-number / suffix)
//      instead of one opaque locale string, so only the day-of-month
//      NUMBER itself can be tinted `Colours.tertiary` (matching Friday's
//      own tertiary choice above and Storage's tertiary ring below — one
//      consistent "notable, not primary" accent this round) without
//      hardcoding the locale's own format structure: the split point is
//      found by searching the already-locale-formatted string for the day
//      number as a standalone digit token (word-bounded), never by
//      assuming a fixed position — a locale whose long-date format omits
//      the day as a bare number, or repeats the same digits inside a
//      four-digit year with no separating punctuation, degrades quietly
//      to the whole string in the un-tinted colour rather than mis-
//      colouring an unrelated substring.
//
//   3. Media card — controls placement/stretch. The transport cluster
//      moves back to a right-edge anchor (round 2 moved it to hug the
//      text stack instead; the human's own round-3 wording, "move ... a
//      bit to the right", asks for exactly the position round 2 moved
//      away from) and every button grows — prev/next from 32px to 40px,
//      play/pause from 40px to 56px, and the gap between all three from
//      `spacingXs` to `spacingMd` — so the cluster itself now reads as a
//      deliberate, generously-spaced control group rather than a small
//      huddle of buttons.
//
//   4. Resources strip — spacing + a fourth dial. `dialSpacing` widens
//      (`spacingXl` alone to `spacingXl + spacingMd`) and a Storage mini-
//      dial joins CPU/Memory/Battery, reusing `SystemResources`'
//      `storageFraction`/`storageUsedBytes`/`storageTotalBytes`/
//      `storageState` — the SAME shared instance and the SAME `formatBytes`
//      helper PerformanceTab.qml's own Storage dial already reads, never a
//      second reader. Icon (`storage`) and accent (`Colours.tertiary`) are
//      copied verbatim from PerformanceTab.qml's own per-ring convention
//      (14-06 round 2: primary/secondary/tertiary/error across its four
//      dials) so the mini strip reads as the same dial family, not a
//      second dialect. NOTE — this is a deliberate reversal of
//      14-08-PLAN.md's own explicit fence ("storage and network stay
//      Performance-only... paying glance-rent for two more is exactly
//      what D-39 rejected"), on the human's direct render-gate
//      instruction this round — recorded here as a deviation, same
//      precedent as round 2's transport-cluster reversal. Network is NOT
//      added — the human asked only for storage.
//
// Still open from round 1, not yet explicitly answered by the human and
// re-listed at every gate since: fit/width at the live 2560x1440 monitor
// (D-02 assumed 2160x1440); the calendar's month-reset-on-rebuild
// consequence's acceptability; and the compact widget/resources strip's
// deep-link discoverability (no visual hint either card is tappable).
// ────────────────────────────────────────────────────────────────────────

Item {
    id: root
    property var scheme: Colours

    anchors.fill: parent

    // ── Property contract (14-03) — unchanged ───────────────────────────
    property var mediaBackend: null
    property var systemResources: null
    // 260827-50i (plate D3): the hero row gains a weather readout opposite
    // the clock. NOT a new backend — this is the same shared
    // `WeatherBackend` instance the Weather tab and `DashLanes` already
    // read, mounted once at the shell root and threaded in by
    // `Dashboard.qml`. One more consumer, no second fetch, no second timer.
    property var weatherBackend: null
    // Loader-timing guard, same shape every sibling layout carries: this
    // property arrives after construction and an unguarded read is a type
    // error in the log plus a blank pane on screen.
    readonly property bool hasWeather: root.weatherBackend !== null && root.weatherBackend !== undefined
    // 15-07 — same passed-in-instance shape, threaded straight through to
    // the toggle-block footer at the bottom of this file.
    property var audioBackend: null
    property var wifiBackend: null
    property var bluetoothBackend: null
    property int mediaTabIndex: -1
    property int performanceTabIndex: -1

    // Deep-link signal — the compact media widget and resources strip
    // (Task 2) emit this with a named tab index; Dashboard.qml's Task 2
    // answers it with pager.setCurrentIndex(index).
    signal tabRequested(int index)
    // 15-07 — the relay-middle half of the tile chevron's summon path,
    // shaped exactly like tabRequested above. This tab inspects nothing,
    // maps nothing, decides nothing — it forwards.
    signal panelRequested(string name)

    // D-41: "populated" | "pending" | "empty" — this tab's own aggregate
    // self-report, comparisons written out explicitly (register
    // consistency; every one of this phase's nine files carries the same
    // three literal strings).
    readonly property string widgetState: {
        var mediaState = root.mediaBackend ? root.mediaBackend.widgetState : "empty";
        var resourceState = root.systemResources ? root.systemResources.widgetState : "empty";
        if (mediaState === "populated" || resourceState === "populated")
            return "populated";
        if (mediaState === "pending" || resourceState === "pending")
            return "pending";
        return "empty";
    }

    // ── D-21's cascade band list (Phase 14 Plan 09) — D-38 read order:
    //    hero, calendar, compact media, resources strip, toggle footer.
    //    Top-level bands only, never the items inside them (cascading a
    //    band's own internals turns a 550ms entrance into a shimmer).
    //    Dashboard.qml's cascade runner reads this off the active pane.
    // 260827-50i (plate D3): media and resources share one band now, so they
    // cascade as one step rather than two — staggering two halves of the
    // same line against each other would read as a stutter, not a sweep.
    readonly property var cascadeBands: [heroRow, calendarCard, mediaResourcesRow, toggles]

    // ── Design constants (see header — consolidation deferred) ──────────
    readonly property int panelPadding: Design.panelPadding // 14-UI-SPEC.md Spacing Scale "lg"
    readonly property int spacingXs: Design.spacingXs
    readonly property int spacingSm: Design.spacingSm
    readonly property int spacingMd: Design.spacingMd
    readonly property int spacingXl: Design.spacingXl
    // Vertical gap between this column's four bands and the footer below
    // them — the "one band gap" the plan names distinctly from
    // panelPadding. Reuses the already-named "md" scale token (14-UI-SPEC's
    // "card gaps"), not an invented value.
    readonly property int bandGap: root.spacingMd

    readonly property int fontDisplay: Design.fontDisplay
    readonly property int fontHeading: Design.fontHeading
    readonly property int fontBody: Design.fontBody
    readonly property int fontLabel: Design.fontLabel
    readonly property int weightDisplay: Design.weightDisplay
    readonly property int weightEmphasis: Design.weightEmphasis
    readonly property int weightBody: Design.weightBody

    readonly property int iconSizeMd: Design.iconSizeMd
    readonly property string symbolFontFamily: Design.symbolFontFamily
    readonly property int cardRadius: 16

    // Independent natural-width hint (see header deviation note) — NEVER
    // read from any reactive/actual-geometry property, so implicitWidth
    // below cannot become the self-referential loop PerformanceTab's own
    // round-2 fix found and closed. The bands themselves stretch to
    // whatever width the actual frame gives this tab (anchors-driven,
    // below); this constant only feeds the advisory implicitWidth metadata
    // Dashboard.qml reads.
    //
    // ── 260827-50i UPDATE (plate D3 "Wide Column") ─────────────────────
    // This was 400, and that number WAS the defect the study measured:
    // `Design.dashboardMinWidth` is 760, so a 400px content column inside it
    // left ~180px of dead margin on each side, permanently. The frame was
    // correctly wide for the four-tab header; the content just never grew
    // into it.
    //
    // 712 is the NARROW family's shared width — the same value `DashLanes`,
    // `PerfTelemetry` and `PerfArcs` declare — so the drawer lands at 808 and
    // crossing between any of them does not animate the window's width. Do
    // not change it in one file only.
    //
    // Everything downstream already stretches: every band is `width:
    // parent.width` inside the column, so this one number is most of the
    // plate. That is why the study's cost note reads "one binding +
    // re-proportioning".
    readonly property int contentWidth: 712

    // ── Band heights (D-05 budget, computed once here per the plan's own
    //    instruction — Task 2 fills the last two bands' CONTENT; their
    //    HEIGHT is fixed now so the whole column's arithmetic is final at
    //    this task). ───────────────────────────────────────────────────
    readonly property int heroHeight: 64
    readonly property int calendarHeaderHeight: 28
    readonly property int calendarWeekdayRowHeight: 18
    // 260827-50i (plate D3): the day cells breathe. At 400 the column was
    // 7 x ~50px wide and a 28px cell was already the ceiling; at 712 each
    // column is ~95px, so the cells grow to match rather than leaving the
    // grid looking sparse inside a card that got much wider. Height only —
    // cell WIDTH has always come from the card's own width divided by 7.
    readonly property int calendarCellSize: 36
    readonly property int calendarCardPadding: root.spacingSm
    readonly property int calendarCardHeight: root.calendarHeaderHeight + root.spacingXs
        + root.calendarWeekdayRowHeight + root.spacingXs
        + (6 * root.calendarCellSize) + root.calendarCardPadding * 2

    readonly property int compactArtSize: 56
    // Round-2 fix — circular dotted-ring cover art (see file header). This
    // stays the SLOT's outer bounding box, unchanged, so the band-height
    // arithmetic Task 1 fixed still reads off it; the ring sits inside
    // that same box rather than growing it.
    readonly property int compactRingGap: 3
    readonly property int compactRingStrokeWidth: 2
    readonly property int compactArtCircleSize: root.compactArtSize - (root.compactRingGap + root.compactRingStrokeWidth) * 2
    readonly property real compactRingRadius: root.compactArtCircleSize / 2 + root.compactRingGap
    readonly property int compactMediaPadding: root.spacingSm
    readonly property int compactMediaHeight: root.compactArtSize + root.compactMediaPadding * 2
    // Deliberately bounded, NOT bound to the band's actual stretched
    // width — the compact-width elide backstop (14-UI-SPEC.md) needs a
    // genuinely narrow text column so a long real title/artist actually
    // elides, rather than a wide band that never triggers it.
    readonly property int compactTextWidth: 220
    // Round-3 fix (see file header point 3) — prev/next + play/pause
    // transport cluster sizes, grown from round 2's 32/40px and
    // `spacingXs` gap ("move the media control buttons a bit to the
    // right, and stretch them"). Bigger than round 2, still well inside
    // the unchanged 72px `compactMediaHeight` band with room to spare.
    readonly property int compactTransportSize: 40
    readonly property int compactPlayPauseSize: 56
    readonly property int compactTransportSpacing: root.spacingMd

    readonly property int miniDialDiameter: 44
    readonly property int miniRingThickness: 5
    readonly property int resourcesStripPadding: root.spacingSm
    // 40 = Dial.qml's own fixed footprint beyond the ring: spacingXs(4) +
    // captionLine.height(18) + detailLine.height(18) — read directly off
    // Dial.qml's implicitHeight formula, not guessed.
    // 260827-50i (plate D3): 40 was `spacingXs(4) + captionLine(18) +
    // detailLine(18)` — Dial's own fixed footprint beyond the ring. The
    // detail line is collapsed in this strip now (see the dials below for
    // the measured reason), so only the caption's 18 and its 4px gap remain.
    // Still read off Dial.qml's implicitHeight formula, not guessed.
    readonly property int resourcesStripHeight: root.miniDialDiameter
        + root.spacingXs + 18 + root.resourcesStripPadding * 2

    // ── 260827-50i (plate D3): the strip is half a line now, not a column ─
    // It sits beside the media widget, so its width is DERIVED from what it
    // actually contains rather than hand-picked — and it has to follow the
    // battery dial appearing on a laptop and vanishing on a desktop.
    //
    // The pitch is governed by the dial's CAPTION, not its ring: Dial centres
    // icon+label UNDER the 44px diameter, and that caption is the wider of
    // the two. This is the same overflow the round-3 note further down
    // records — it is why the labels here are "CPU"/"RAM"/"Disk"/"Batt" and
    // not the Performance tab's fuller ones. At fontLabel plus the glyph they
    // land around 52px, so a 56px pitch leaves 2px of air on each side and
    // the outer captions still finish inside the strip's own padding.
    // Dial's DEFAULT track is `Colours.surfaceVariant`, and this strip's own
    // card fill is also `Colours.surfaceVariant` — so every ring here has
    // been drawing its unfilled remainder invisibly, showing a bare arc
    // floating with nothing behind it. Caught on a live capture during
    // 260827-50i; the same mechanism as 14-10's invisible GPU ring, and the
    // fourth time this class has been hit. Alpha over onSurface, matching
    // what `DashLanes`' MiniResource and `PerfTelemetry`'s BarTile already do.
    readonly property color miniDialTrackColour:
        Qt.alpha(root.scheme.onSurface, 0.14)

    readonly property int miniDialPitch: 56
    readonly property int miniDialGap: root.miniDialPitch - root.miniDialDiameter
    readonly property int miniDialCount: root.batteryPresent ? 4 : 3
    readonly property int resourcesStripWidth: root.miniDialDiameter * root.miniDialCount
        + root.miniDialGap * (root.miniDialCount - 1)
        + root.resourcesStripPadding * 2

    // Battery presence, on the same affirmative-`empty` test every other
    // layout uses — see the strip's own battery dial for why "not populated"
    // is deliberately NOT the test.
    readonly property bool batteryPresent: root.systemResources === null
        || root.systemResources === undefined
        || root.systemResources.batteryState !== "empty"

    // 260827-50i (plate D3): media and resources now share ONE band, so the
    // body is three rows, not four — and that shared row is as tall as the
    // taller of the two, not the sum.
    readonly property int bodyHeight: root.heroHeight + root.bandGap
        + root.calendarCardHeight + root.bandGap
        + Math.max(root.compactMediaHeight, root.resourcesStripHeight)

    implicitWidth: root.contentWidth + root.panelPadding * 2
    implicitHeight: root.panelPadding * 2 + root.bodyHeight + root.bandGap + toggles.implicitHeight

    // ── The clock/date hero's toolkit clock source (D-38) ────────────────
    // Minute precision: a glance clock shows hours and minutes, and this
    // means one wake a minute instead of sixty. `enabled` is bound to this
    // tab's own visibility — 14-03's lazy pane Loader already makes that
    // nearly redundant (this item only exists while it IS the active tab),
    // which is exactly why it costs one line and is worth having as the
    // explicit expression of the zero-idle doctrine. No repeating Timer of
    // any kind is declared in this file.
    SystemClock {
        id: systemClock
        precision: SystemClock.Minutes
        enabled: root.visible
    }

    // ── The composed column ──────────────────────────────────────────────
    // Anchored to the tab's top/left/right edges inset by panelPadding, and
    // to the top edge of the footer below (referenced by its own id) less
    // one band gap. The footer's own instance, anchors and inset are
    // unchanged from 14-04 — only an `id` was needed, and it already had one.
    Item {
        id: contentColumn
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: root.panelPadding
        anchors.bottom: toggles.top
        anchors.bottomMargin: root.bandGap

        Column {
            anchors.fill: parent
            spacing: root.bandGap

            // ── 1. Clock/date hero ──────────────────────────────────────
            Item {
                id: heroRow
                width: parent.width
                height: root.heroHeight
                // quick-260821-6z1 Task 9 (D-01 bundle 2/D-02) — Prefs-backed
                // panel visibility, default true. An Item with visible:false
                // is excluded from a Column's layout automatically, so hiding
                // a band collapses its space rather than leaving a gap.
                visible: Prefs.getValue("dashboard.panels.clock")

                // ── 260827-50i (plate D3): weather, opposite the clock ────
                // The hero row was clock-only and left the whole right half
                // of a now-712-wide band empty. The plate fills it with the
                // reading the Weather tab already fetches.
                //
                // Every colour property on ConditionGlyph defaults to
                // "transparent", so a call site that sets only `symbolName`/
                // `pixelSize` renders an INVISIBLE glyph. The four bindings
                // below are WeatherTab.qml's own, reused verbatim rather
                // than re-derived — this exact mistake shipped once on the
                // "lanes" weather card and had to be fixed on 2026-08-27.
                Row {
                    id: heroWeather
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: root.spacingSm
                    visible: root.hasWeather

                    readonly property var current: root.hasWeather ? root.weatherBackend.current : null

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: root.spacingXs

                        ShellText {
                            anchors.right: parent.right
                            text: heroWeather.current && root.hasWeather
                                ? root.weatherBackend.formatTemperature(heroWeather.current.temperature)
                                : "—"
                            font.pixelSize: root.fontHeading
                            font.weight: root.weightEmphasis
                            color: root.scheme.primary
                        }

                        ShellText {
                            anchors.right: parent.right
                            text: {
                                if (!root.hasWeather)
                                    return "";
                                if (!heroWeather.current)
                                    return "No reading yet";
                                return heroWeather.current.label;
                            }
                            font.pixelSize: root.fontLabel
                            font.weight: root.weightBody
                            color: root.scheme.onSurfaceVariant
                        }
                    }

                    ConditionGlyph {
                        anchors.verticalCenter: parent.verticalCenter
                        symbolName: heroWeather.current ? heroWeather.current.symbol : "help"
                        pixelSize: root.fontDisplay
                        baseFillAxis: 1
                        singleToneColor: heroWeather.current
                            ? (WeatherPalette.forSymbol(heroWeather.current.symbol) || root.scheme.primary)
                            : root.scheme.primary
                        sunColor: WeatherPalette.sun
                        moonColor: WeatherPalette.night
                        cloudColor: WeatherPalette.cloudLit
                        conditionLabel: heroWeather.current ? heroWeather.current.label : ""
                        tooltipDelay: Design.tooltipDelayMs
                    }
                }

                Column {
                    id: heroTextColumn
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: root.spacingXs

                    // Locale-derived long date format — same reasoning,
                    // no hardcoded English month name. Kept as its own
                    // property (rather than inline in a Text.text binding)
                    // so the day-number split logic below reads from one
                    // settled value.
                    readonly property string dateFull: Qt.locale().toString(systemClock.date, Qt.locale().dateFormat(Locale.LongFormat))
                    // Round-3 fix — "the current day number ... should also
                    // be theme colored to make it easier to notice." The
                    // day-of-month number, as plain decimal digits, never
                    // the locale's own possibly-padded rendering of it.
                    readonly property string dayNumberText: String(systemClock.date.getDate())
                    // Locates the day number as a STANDALONE digit token
                    // (word-bounded on both sides) inside the already
                    // locale-formatted string, rather than assuming any
                    // fixed position — every locale's long-date format puts
                    // the day number somewhere different (leading, mid,
                    // trailing), and this never hardcodes which. `-1` (not
                    // found — an exotic locale that never renders the day
                    // as a bare digit run, or a false-negative from the
                    // boundary check) degrades quietly to the whole string
                    // in one colour below, never a mis-highlighted
                    // substring.
                    readonly property int dayNumberIndex: {
                        var re = new RegExp("(^|[^0-9])(" + heroTextColumn.dayNumberText + ")([^0-9]|$)");
                        var m = heroTextColumn.dateFull.match(re);
                        return m ? m.index + m[1].length : -1;
                    }
                    readonly property string datePrefix: heroTextColumn.dayNumberIndex >= 0 ? heroTextColumn.dateFull.substring(0, heroTextColumn.dayNumberIndex) : heroTextColumn.dateFull
                    readonly property string dateSuffix: heroTextColumn.dayNumberIndex >= 0 ? heroTextColumn.dateFull.substring(heroTextColumn.dayNumberIndex + heroTextColumn.dayNumberText.length) : ""

                    ShellText {
                        id: timeLabel
                        // Locale-derived short time format — follows the
                        // machine's own locale rather than hardcoding a
                        // twelve- or twenty-four-hour convention.
                        text: Qt.locale().toString(systemClock.date, Qt.locale().timeFormat(Locale.ShortFormat))
                        font.pixelSize: root.fontDisplay
                        font.weight: root.weightDisplay
                        color: root.scheme.onSurface
                    }
                    // Round-3 fix — three runs (prefix / day-number /
                    // suffix) instead of one opaque Text, so only the
                    // day-of-month NUMBER takes the tertiary accent
                    // (matching Friday's own tertiary choice in the
                    // calendar below and Storage's tertiary ring in the
                    // resources strip — one consistent accent this round).
                    Row {
                        id: dateLabel
                        spacing: 0

                        ShellText {
                            text: heroTextColumn.datePrefix
                            font.pixelSize: root.fontBody
                            font.weight: root.weightBody
                            color: root.scheme.onSurfaceVariant
                        }
                        ShellText {
                            visible: heroTextColumn.dayNumberIndex >= 0
                            text: heroTextColumn.dayNumberText
                            font.pixelSize: root.fontBody
                            font.weight: root.weightEmphasis
                            color: root.scheme.tertiary
                        }
                        ShellText {
                            text: heroTextColumn.dateSuffix
                            font.pixelSize: root.fontBody
                            font.weight: root.weightBody
                            color: root.scheme.onSurfaceVariant
                        }
                    }
                }
            }

            // ── 2. Calendar month grid (D-34, D-18) ──────────────────────
            ShellTile {
                scheme: root.scheme
                id: calendarCard
                width: parent.width
                height: root.calendarCardHeight
                radius: root.cardRadius
                visible: Prefs.getValue("dashboard.panels.calendar")
                color: root.scheme.surfaceVariant

                property int viewYear: systemClock.date.getFullYear()
                property int viewMonth: systemClock.date.getMonth()

                function stepMonth(delta) {
                    var d = new Date(calendarCard.viewYear, calendarCard.viewMonth + delta, 1);
                    calendarCard.viewYear = d.getFullYear();
                    calendarCard.viewMonth = d.getMonth();
                }

                readonly property var localeObj: Qt.locale()
                // Locale.firstDayOfWeek uses ITS OWN 0-6 (Sunday=0)
                // numbering — verified live via a throwaway qml6 harness
                // (en_US.UTF-8 on this machine resolves 0, i.e. Sunday) —
                // distinct from Locale.dayName's 1-7 (Monday=1..Sunday=7)
                // numbering used just below. Two different conventions on
                // the same type; confirmed rather than assumed.
                readonly property int firstDayOfWeek: calendarCard.localeObj.firstDayOfWeek

                // Round-2 fix (render gate) — the grid's per-cell WIDTH now
                // fills the card's own real width instead of sitting at a
                // fixed `calendarCellSize` centered with large side
                // margins (the human's literal complaint: "lots of empty
                // space to its sides"). Height per row stays
                // `calendarCellSize` unchanged so the D-05 six-row budget
                // Task 1 already fixed is untouched — only the horizontal
                // dimension grows to use the tab's actual width.
                readonly property real cellWidth: (calendarCard.width - root.calendarCardPadding * 2) / 7

                readonly property string monthLabel: calendarCard.localeObj.monthName(calendarCard.viewMonth, Locale.LongFormat) + " " + calendarCard.viewYear

                // Seven short day-name labels, ordered from the locale's
                // own first day of the week — never assumed Monday or
                // Sunday. dayNameIdx converts firstDayOfWeek's 0-6
                // (Sun-based) numbering to dayName's 1-7 (Mon=1..Sun=7).
                // Round-3 fix — each entry also carries `isFriday`: this
                // locale's own weekend day (per the human's direct
                // statement), matched on `dow === 5` — `dow` is the SAME
                // 0=Sunday..6=Saturday ECMA-262 `Date.getDay()` numbering
                // used below for `calendarDays`, so Friday is always index
                // 5 regardless of the locale's own DISPLAY order (never a
                // hardcoded Saturday/Sunday assumption).
                readonly property var weekdayLabels: {
                    var arr = [];
                    for (var i = 0; i < 7; i++) {
                        var dow = (calendarCard.firstDayOfWeek + i) % 7;
                        var dayNameIdx = dow === 0 ? 7 : dow;
                        arr.push({
                            text: calendarCard.localeObj.dayName(dayNameIdx, Locale.ShortFormat),
                            isFriday: dow === 5
                        });
                    }
                    return arr;
                }

                // Leading cells from the previous month — pure date-math,
                // no backend, no state file, no timer, no dependency of
                // any kind.
                readonly property int leadingCount: {
                    var firstOfMonth = new Date(calendarCard.viewYear, calendarCard.viewMonth, 1);
                    var fw = firstOfMonth.getDay(); // 0..6, Sunday-based — same numbering as firstDayOfWeek above
                    return (fw - calendarCard.firstDayOfWeek + 7) % 7;
                }

                // Exactly forty-two cells every time (6 rows x 7 columns) —
                // fixing six rows is the whole of the overflow answer: a
                // five-week month and a six-week month occupy identical
                // space, so nothing below the calendar ever moves.
                readonly property var calendarDays: {
                    var arr = [];
                    for (var i = 0; i < 42; i++) {
                        var dayOffset = i - calendarCard.leadingCount + 1;
                        var cellDate = new Date(calendarCard.viewYear, calendarCard.viewMonth, dayOffset);
                        arr.push({
                            date: cellDate,
                            day: cellDate.getDate(),
                            inMonth: cellDate.getMonth() === calendarCard.viewMonth,
                            // Matched against the clock's own live date, on
                            // year/month/day — never a cached value.
                            isToday: cellDate.getFullYear() === systemClock.date.getFullYear()
                                && cellDate.getMonth() === systemClock.date.getMonth()
                                && cellDate.getDate() === systemClock.date.getDate(),
                            // Round-3 fix — this locale's own weekend day
                            // (Friday, per the human's direct statement),
                            // matched on the actual weekday regardless of
                            // month/leading/trailing status, same `getDay()
                            // === 5` numbering `weekdayLabels` above uses.
                            isFriday: cellDate.getDay() === 5
                        });
                    }
                    return arr;
                }

                // ── Month navigation, and why it is not arrow keys (D-18) ─
                // D-18 made bare arrow keys the tab-cycling gesture — this
                // card installs no key handler of any kind. The wheel is
                // scoped to this card alone (see the MouseArea below).
                property real wheelAccumulator: 0
                // Input-tuning value, deliberately NOT a motion token — one
                // physical wheel notch's angleDelta.y on this hardware.
                readonly property int wheelStepThreshold: 120

                // ── Header row: month label + chevrons ───────────────────
                Item {
                    id: calendarHeaderRow
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: root.calendarCardPadding
                    height: root.calendarHeaderHeight

                    ShellText {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: calendarCard.monthLabel
                        font.pixelSize: root.fontHeading
                        font.weight: root.weightEmphasis
                        color: root.scheme.onSurface
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: root.spacingXs

                        // One inline component — the same MD3 state-layer
                        // ripple treatment the rest of the drawer uses,
                        // gated on Motion.motionEnabled and the emphasized
                        // motion pair, same shape as ToggleChip/
                        // TransportButton's own ripple.
                        component CalendarChevron: Item {
                            id: chevron
                            width: root.calendarHeaderHeight
                            height: root.calendarHeaderHeight
                            property string glyph: ""
                            signal activated()

                            Rectangle {
                                id: chevronCircle
                                anchors.fill: parent
                                radius: AppearanceStyle.controlRadius(width / 2)
                                color: "transparent"
                                clip: true

                                Rectangle {
                                    id: rippleCircle
                                    width: 0
                                    height: 0
                                    radius: AppearanceStyle.controlRadius(width / 2)
                                    color: root.scheme.onSurfaceVariant
                                    opacity: 0
                                }
                            }

                            ShellText {
                                anchors.centerIn: parent
                                symbol: chevron.glyph
                                font.pixelSize: root.iconSizeMd
                                color: root.scheme.onSurfaceVariant
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: (mouse) => {
                                    if (!Motion.motionEnabled)
                                        return;
                                    var d = Math.max(chevronCircle.width, chevronCircle.height) * 2;
                                    rippleCircle.x = mouse.x - d / 2;
                                    rippleCircle.y = mouse.y - d / 2;
                                    rippleCircle.width = 0;
                                    rippleCircle.height = 0;
                                    rippleCircle.opacity = 0.16;
                                    rippleGrowAnim.stop();
                                    rippleFadeAnim.stop();
                                    rippleGrowAnim.to = d;
                                    rippleGrowAnim.start();
                                }
                                onClicked: chevron.activated()

                                NumberAnimation {
                                    id: rippleGrowAnim
                                    target: rippleCircle
                                    properties: "width,height"
                                    duration: Motion.spatialInDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Motion.spatialInEasing
                                    onFinished: rippleFadeAnim.start()
                                }
                                NumberAnimation {
                                    id: rippleFadeAnim
                                    target: rippleCircle
                                    property: "opacity"
                                    to: 0
                                    duration: Motion.emphasizedOutDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Motion.emphasizedOutEasing
                                }
                            }
                        }

                        AgendaSetup { anchors.verticalCenter: parent.verticalCenter }
                        CalendarChevron {
                            glyph: "chevron_left"
                            onActivated: calendarCard.stepMonth(-1)
                        }
                        CalendarChevron {
                            glyph: "chevron_right"
                            onActivated: calendarCard.stepMonth(1)
                        }
                    }
                }

                // ── Weekday header + day grid — filling the card's real
                //    width, inset the same amount as the header row above
                //    (round-2 fix; see file header point 1). ────────────
                Column {
                    // Round-2 fix — left/right-anchored to fill the card's
                    // real width (matching calendarHeaderRow's own inset)
                    // instead of centering at the grid's old fixed natural
                    // width, which is what left the large side margins.
                    anchors.top: calendarHeaderRow.bottom
                    anchors.topMargin: root.spacingXs
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: root.calendarCardPadding
                    anchors.rightMargin: root.calendarCardPadding
                    spacing: root.spacingXs

                    Row {
                        id: weekdayRow
                        width: parent.width
                        height: root.calendarWeekdayRowHeight

                        Repeater {
                            model: calendarCard.weekdayLabels
                            delegate: ShellText {
                                width: calendarCard.cellWidth
                                height: weekdayRow.height
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: modelData.text
                                font.pixelSize: root.fontLabel
                                // Round-3 fix — Friday (this locale's own
                                // weekend day) takes the tertiary accent.
                                color: modelData.isFriday ? root.scheme.tertiary : root.scheme.onSurfaceVariant
                            }
                        }
                    }

                    Grid {
                        id: dayGrid
                        width: parent.width
                        columns: 7

                        // One inline component — three branches: a day in
                        // the viewed month, a leading/trailing day from an
                        // adjacent month (reduced opacity), and today
                        // (filled primary circle) — the one reserved use of
                        // the accent colour in this card.
                        component DayCell: Item {
                            id: dayCell
                            // Round-2 fix — width now takes the
                            // per-instance `cellWidth` (the card's real
                            // width divided across 7 columns) instead of
                            // the fixed `calendarCellSize`; height stays
                            // `calendarCellSize` so the six-row budget is
                            // unaffected — only the grid's horizontal fill
                            // changes. The today circle below sizes off
                            // `Math.min(width, height)`, so it stays the
                            // same diameter it always was (bounded by the
                            // unchanged height), just repositioned across
                            // a wider cell.
                            property real cellWidth: root.calendarCellSize
                            width: dayCell.cellWidth
                            height: root.calendarCellSize
                            property int dayNumber: 1
                            property bool inMonth: true
                            property bool isToday: false
                            // Round-3 fix — this locale's own weekend day
                            // (Friday). Today's own primary highlight still
                            // wins when the two coincide (see the Text
                            // color branch below) — primary stays the one
                            // reserved accent for "today" per 14-UI-SPEC.md.
                            property bool isFriday: false

                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.min(parent.width, parent.height) - 4
                                height: width
                                radius: AppearanceStyle.controlRadius(width / 2)
                                color: dayCell.isToday ? root.scheme.primary : Qt.alpha(root.scheme.primary, 0)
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
                                anchors.centerIn: parent
                                text: dayCell.dayNumber
                                font.pixelSize: root.fontBody
                                // Round-3 fix — Friday takes the tertiary
                                // accent, but only when today's own primary
                                // highlight does not already claim the cell
                                // (today wins; primary is the one reserved
                                // accent for it per 14-UI-SPEC.md).
                                color: dayCell.isToday ? root.scheme.onPrimary
                                    : dayCell.isFriday ? root.scheme.tertiary
                                    : dayCell.inMonth ? root.scheme.onSurface
                                    : root.scheme.onSurfaceVariant
                                opacity: dayCell.inMonth ? 1 : 0.5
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

                        Repeater {
                            model: calendarCard.calendarDays
                            delegate: DayCell {
                                AgendaDate { scheme: root.scheme; date: modelData.date }
                                dayNumber: modelData.day
                                inMonth: modelData.inMonth
                                isToday: modelData.isToday
                                isFriday: modelData.isFriday
                                cellWidth: calendarCard.cellWidth
                            }
                        }
                    }
}

                // Wheel handler scoped to this card alone: a wheel event over
                // any part of the card (including the plain Rectangle/Text
                // cells, which install no handler of their own) falls through
                // to this MouseArea's onWheel.
                //
                // `acceptedButtons: Qt.NoButton` is load-bearing, not tidiness.
                // This MouseArea anchors.fill's the whole card and is declared
                // LAST among calendarCard's children, so QtQuick stacks it on
                // top of the header row's prev/next chevrons. A MouseArea grabs
                // presses for every button in acceptedButtons whether or not a
                // handler is connected, so with the default (Qt.LeftButton) it
                // swallowed every click meant for those chevrons and month
                // navigation by click did nothing — only the wheel worked.
                //
                // An earlier comment here claimed this was "declared FIRST
                // (paint order)" so the chevrons would still get their presses.
                // It never was declared first, so that protection never existed.
                // Ordering would have worked, but it is fragile — any sibling
                // added after it silently re-breaks the chevrons. Qt.NoButton
                // makes the MouseArea transparent to button presses outright,
                // independent of declaration order, while onWheel still fires.
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: (wheel) => {
                        calendarCard.wheelAccumulator += wheel.angleDelta.y;
                        if (calendarCard.wheelAccumulator >= calendarCard.wheelStepThreshold) {
                            calendarCard.stepMonth(-1);
                            calendarCard.wheelAccumulator = 0;
                        } else if (calendarCard.wheelAccumulator <= -calendarCard.wheelStepThreshold) {
                            calendarCard.stepMonth(1);
                            calendarCard.wheelAccumulator = 0;
                        }
                    }
                }
            }

            // ── One reusable tap target, used twice (D-39/D-40) ──────────
            // A rounded surface in the surface-variant role, a pointing-
            // hand hover cursor, an MD3 state-layer ripple clipped to the
            // container, and one deep-link on tap that emits THIS tab's
            // own `tabRequested` signal with the named index — never a
            // bare integer. Writing it once, used by both the compact
            // media band and the resources strip below, is what makes
            // this the deep-link convention Phase 15 inherits rather than
            // two similar widgets.
            component DeepLinkSurface: ShellTile {
                scheme: root.scheme
                id: linkSurface
                radius: root.cardRadius
                color: root.scheme.surfaceVariant
                clip: true

                property int targetTabIndex: -1

                Rectangle {
                    id: linkRippleCircle
                    width: 0
                    height: 0
                    radius: AppearanceStyle.controlRadius(width / 2)
                    color: root.scheme.onSurfaceVariant
                    opacity: 0
                }

                // Declared here, FIRST in this component's own body, so
                // any child added at instantiation (the art slot, the text
                // stack, the play/pause control, the mini dials) paints on
                // top of it and is checked first for input — exactly the
                // nested-target rule the compact widget's play/pause
                // control below depends on.
                MouseArea {
                    id: linkMouseArea
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onPressed: (mouse) => {
                        if (!Motion.motionEnabled)
                            return;
                        var d = Math.max(linkSurface.width, linkSurface.height) * 2;
                        linkRippleCircle.x = mouse.x - d / 2;
                        linkRippleCircle.y = mouse.y - d / 2;
                        linkRippleCircle.width = 0;
                        linkRippleCircle.height = 0;
                        linkRippleCircle.opacity = 0.1;
                        linkRippleGrowAnim.stop();
                        linkRippleFadeAnim.stop();
                        linkRippleGrowAnim.to = d;
                        linkRippleGrowAnim.start();
                    }
                    onClicked: {
                        if (linkSurface.targetTabIndex >= 0)
                            root.tabRequested(linkSurface.targetTabIndex);
                    }

                    NumberAnimation {
                        id: linkRippleGrowAnim
                        target: linkRippleCircle
                        properties: "width,height"
                        duration: Motion.spatialInDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.spatialInEasing
                        onFinished: linkRippleFadeAnim.start()
                    }
                    NumberAnimation {
                        id: linkRippleFadeAnim
                        target: linkRippleCircle
                        property: "opacity"
                        to: 0
                        duration: Motion.emphasizedOutDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.emphasizedOutEasing
                    }
                }
            }

            // ── 3+4. Media and resources, PAIRED ON ONE LINE ────────────
            // 260827-50i (plate D3 "Wide Column"): the study's one structural
            // change to this layout — "media + resources pair up on one line
            // since neither needs full width". At the old 400px content width
            // they genuinely did need it; at 712 they do not.
            //
            // Each half still governs its own Prefs visibility independently,
            // so the three states all compose: both shown (media grows,
            // resources fixed), one shown (it takes the whole line), neither
            // shown (the row collapses out of the Column entirely, exactly as
            // the individual bands used to).
            Item {
                id: mediaResourcesRow
                width: parent.width
                height: Math.max(compactMedia.visible ? root.compactMediaHeight : 0,
                                 resourcesStrip.visible ? root.resourcesStripHeight : 0)
                visible: compactMedia.visible || resourcesStrip.visible

                // ── 3. The compact media widget (D-40, round-2 revised) ──────
                // Reads the ONE shared `mediaBackend` instance's already-
                // derived display fields — no second instance, no process, no
                // MPRIS access, no fallback re-derived here. Art + a title/
                // artist stack + a play/pause + prev/next transport cluster
                // (round-2 addition, see file header point 3); every other
                // part of the widget still deep-links to the Media tab.
                DeepLinkSurface {
                    id: compactMedia
                    anchors.left: parent.left
                    anchors.top: parent.top
                    // Takes the whole line when the resources strip is hidden,
                    // rather than leaving a 212px hole where it would have been.
                    width: resourcesStrip.visible
                        ? parent.width - root.resourcesStripWidth - root.bandGap
                        : parent.width
                    height: root.compactMediaHeight
                    targetTabIndex: root.mediaTabIndex
                    visible: Prefs.getValue("dashboard.panels.media")

                    readonly property string mediaState: root.mediaBackend ? root.mediaBackend.widgetState : "empty"
                    readonly property bool isPopulated: compactMedia.mediaState === "populated"
                    readonly property bool isPending: compactMedia.mediaState === "pending"

                    // ── 1. Cover art — circular with a dotted ring (round-2
                    //      fix, see file header point 2): the same static
                    //      idle-silhouette look MediaTab.qml's own art slot
                    //      uses (14-05 rounds 3/4) — a genuine circle with a
                    //      static dashed ring drawn via QtQuick.Shapes, and a
                    //      QtQuick.Effects MultiEffect alpha mask for a true
                    //      circular crop (a plain `clip: true` Rectangle only
                    //      clips to its bounding box, never to the rounded
                    //      shape — 14-05's own round-4 finding). No
                    //      cava/audio-analysis service exists in this repo's
                    //      backend, so the ring is deliberately static, same
                    //      as the Media tab's own. The quiet placeholder still
                    //      shows in all three non-ready cases: loading, empty
                    //      art path, and a load failure — one visual, zero
                    //      layout shift. ───────────────────────────────────
                    Item {
                        id: compactArtSlot
                        anchors.left: parent.left
                        anchors.leftMargin: root.compactMediaPadding
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.compactArtSize
                        height: root.compactArtSize

                        // Static dashed ring — declared first so it paints
                        // behind the art circle (MediaTab.qml's own order).
                        Shape {
                            id: compactArtRing
                            anchors.fill: parent
                            asynchronous: true
                            preferredRendererType: Shape.CurveRenderer

                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: root.scheme.outline
                                strokeWidth: root.compactRingStrokeWidth
                                capStyle: ShapePath.RoundCap
                                strokeStyle: ShapePath.DashLine
                                dashPattern: [1, 3]

                                startX: compactArtSlot.width / 2 + root.compactRingRadius
                                startY: compactArtSlot.height / 2

                                PathAngleArc {
                                    centerX: compactArtSlot.width / 2
                                    centerY: compactArtSlot.height / 2
                                    radiusX: root.compactRingRadius
                                    radiusY: root.compactRingRadius
                                    startAngle: 0
                                    sweepAngle: 360
                                }

                                Behavior on strokeColor {
                                    enabled: Motion.motionEnabled
                                    ColorAnimation {
                                        duration: Motion.colourDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Motion.colourEasing
                                    }
                                }
                            }
                        }

                        Item {
                            id: compactArtContainer
                            anchors.centerIn: parent
                            width: root.compactArtCircleSize
                            height: root.compactArtCircleSize

                            Rectangle {
                                id: compactArtBackground
                                anchors.fill: parent
                                radius: AppearanceStyle.controlRadius(width / 2)
                                color: root.scheme.surfaceVariant
                            }

                            Image {
                                id: compactArtImage
                                anchors.fill: parent
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                // Same reasoning 14-05 recorded for the Media
                                // tab's own art resolver: the http(s) cache
                                // path is stable per-track, but the file://
                                // branch passes the player's own path straight
                                // through with no repo-owned cache guarantee —
                                // caching here could show the previous
                                // track's art under a reused path.
                                cache: false
                                source: (compactMedia.isPopulated && root.mediaBackend.artPath) ? ("file://" + root.mediaBackend.artPath) : ""
                                // Rendered only through the MultiEffect mask
                                // below — painting itself here too would
                                // double-draw an unmasked square underneath
                                // the masked circle (14-05 round-4 precedent).
                                visible: false
                            }

                            // Mask shape for MultiEffect below — never painted
                            // itself; `layer.enabled: true` is load-bearing
                            // (14-05 round-4's own finding: an invisible item
                            // with no layer.enabled produces no paint node at
                            // all, so maskSource would read an empty alpha
                            // texture and the masked image would render
                            // nothing).
                            Rectangle {
                                id: compactArtMaskShape
                                anchors.fill: parent
                                radius: AppearanceStyle.controlRadius(width / 2)
                                visible: false
                                layer.enabled: true
                            }

                            MultiEffect {
                                id: compactArtMaskedImage
                                anchors.fill: parent
                                source: compactArtImage
                                maskEnabled: true
                                maskSource: compactArtMaskShape
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1.0
                                visible: compactArtImage.status === Image.Ready
                            }

                            ShellText {
                                id: compactArtPlaceholder
                                anchors.centerIn: parent
                                visible: compactArtImage.status !== Image.Ready
                                symbol: "music_note"
                                font.pixelSize: root.compactArtCircleSize * 0.42
                                color: root.scheme.onSurfaceVariant
                            }
                        }
                    }

                    // ── 2. Title/artist stack — unchanged from Task 2, still
                    //      deliberately bounded to `compactTextWidth`, not the
                    //      band's own stretched width, so a genuinely long
                    //      title/artist elides rather than never triggering
                    //      the compact-width backstop. Both texts are set to
                    //      plain text explicitly (T-14-27): third-party player
                    //      metadata must never be interpreted as markup. ────
                    Column {
                        id: compactTextStack
                        anchors.left: compactArtSlot.right
                        anchors.leftMargin: root.spacingSm
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.compactTextWidth
                        spacing: root.spacingXs

                        ShellText {
                            id: compactTitle
                            width: parent.width
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: compactMedia.isPopulated ? (root.mediaBackend.displayTitle || "")
                                : (compactMedia.isPending ? "—" : "Nothing playing")
                            font.pixelSize: root.fontBody
                            font.weight: compactMedia.isPopulated ? root.weightEmphasis : root.weightBody
                            color: compactMedia.isPopulated ? root.scheme.onSurface : root.scheme.onSurfaceVariant
                        }
                        // Structurally present at every state (default
                        // visible: true) rather than toggled — an empty
                        // `text` renders nothing but keeps its reserved line
                        // height, which is D-41's "hidden without collapsing"
                        // rule, not a Column exclusion.
                        ShellText {
                            id: compactArtist
                            width: parent.width
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: (compactMedia.isPopulated && root.mediaBackend.displayArtist !== "") ? root.mediaBackend.displayArtist : ""
                            font.pixelSize: root.fontLabel
                            color: root.scheme.onSurfaceVariant
                        }
                    }

                    // ── 3. Transport cluster (round-2 built it, round-3
                    //      repositioned + enlarged it — see file header point
                    //      3): previous / play-pause / next, grouped together.
                    //      Round 2 seated this cluster directly after the text
                    //      stack; round 3's human feedback ("move the media
                    //      control buttons a bit to the right, and stretch
                    //      them") asks for the opposite direction — anchored
                    //      back to the card's own trailing edge, with every
                    //      button grown (see `compactTransportSize`/
                    //      `compactPlayPauseSize`/`compactTransportSpacing`
                    //      above) so the cluster itself reads as a deliberate,
                    //      generously-spaced control group rather than a small
                    //      huddle of buttons. `previousTrack()`/`nextTrack()`
                    //      are the same two dispatches the Media tab already
                    //      exposes — no new backend capability invented here.
                    //      Play/pause's glyph is still read from the backend's
                    //      playing predicate and never assigned by the press
                    //      (D-22): a command that fails or is refused leaves
                    //      the button showing what the player is actually
                    //      doing. Each button carries its own MouseArea
                    //      declared as a later sibling than `compactMedia`'s
                    //      own background MouseArea (inside DeepLinkSurface),
                    //      so a press is consumed HERE and never reaches the
                    //      outer deep-link surface — the same nested-target
                    //      rule Task 2 proved on the single play/pause
                    //      control. Proven live by pressing each button
                    //      repeatedly and confirming the pager never leaves
                    //      the Dashboard tab. ─────────────────────────────
                    Row {
                        id: compactTransportRow
                        anchors.right: parent.right
                        anchors.rightMargin: root.compactMediaPadding
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: root.compactTransportSpacing

                        Item {
                            id: compactPrevButton
                            width: root.compactTransportSize
                            height: root.compactTransportSize
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                anchors.fill: parent
                                radius: AppearanceStyle.controlRadius(width / 2)
                                color: root.scheme.surfaceVariant
                                opacity: compactMedia.isPopulated ? 1 : 0.5

                                ShellText {
                                    anchors.centerIn: parent
                                    symbol: "skip_previous"
                                    font.pixelSize: root.iconSizeMd - 4
                                    color: root.scheme.onSurfaceVariant
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: compactMedia.isPopulated
                                onClicked: root.mediaBackend.previousTrack()
                            }
                        }

                        Item {
                            id: compactPlayPause
                            width: root.compactPlayPauseSize
                            height: root.compactPlayPauseSize
                            anchors.verticalCenter: parent.verticalCenter

                            readonly property bool playing: compactMedia.isPopulated && root.mediaBackend.playing

                            Rectangle {
                                id: compactPlayPauseCircle
                                anchors.fill: parent
                                radius: AppearanceStyle.controlRadius(width / 2)
                                color: compactMedia.isPopulated ? root.scheme.primary : root.scheme.surfaceVariant
                                opacity: compactMedia.isPopulated ? 1 : 0.5
                                Behavior on color {
                                    enabled: Motion.motionEnabled
                                    ColorAnimation {
                                        duration: Motion.colourDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Motion.colourEasing
                                    }
                                }

                                ShellText {
                                    anchors.centerIn: parent
                                    symbol: compactPlayPause.playing ? "pause" : "play_arrow"
                                    font.pixelSize: root.iconSizeMd
                                    color: compactMedia.isPopulated ? root.scheme.onPrimary : root.scheme.onSurfaceVariant
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: compactMedia.isPopulated
                                onClicked: root.mediaBackend.playPause()
                            }
                        }

                        Item {
                            id: compactNextButton
                            width: root.compactTransportSize
                            height: root.compactTransportSize
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                anchors.fill: parent
                                radius: AppearanceStyle.controlRadius(width / 2)
                                color: root.scheme.surfaceVariant
                                opacity: compactMedia.isPopulated ? 1 : 0.5

                                ShellText {
                                    anchors.centerIn: parent
                                    symbol: "skip_next"
                                    font.pixelSize: root.iconSizeMd - 4
                                    color: root.scheme.onSurfaceVariant
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: compactMedia.isPopulated
                                onClicked: root.mediaBackend.nextTrack()
                            }
                        }
                    }
                }

                // ── 4. The resources strip (D-39, round-3 revised) ───────────
                // Four mini-dials — CPU, Memory, Storage, Battery — instances
                // of 14-06's own Dial type at a smaller diameter; no arc
                // geometry is written here. Network stays Performance-only.
                // Reads the ONE shared `systemResources` instance's published
                // fractions, per-metric state registers and shared formatters
                // — no second reader, no second poll timer, no metric
                // re-derived here. Storage is a round-3 addition (see file
                // header point 4) — a deliberate reversal of this plan's own
                // "storage and network stay Performance-only" fence, on the
                // human's direct render-gate instruction.
                DeepLinkSurface {
                    id: resourcesStrip
                    anchors.right: parent.right
                    anchors.top: parent.top
                    // Mirror of the media half: takes the whole line if media
                    // is hidden, otherwise its own fixed width.
                    width: compactMedia.visible ? root.resourcesStripWidth : parent.width
                    height: root.resourcesStripHeight
                    targetTabIndex: root.performanceTabIndex
                    visible: Prefs.getValue("dashboard.panels.resources")

                    readonly property bool hasResources: root.systemResources !== null && root.systemResources !== undefined
                    // A fixed, modest gap rather than a computed edge-to-edge
                    // spread: Dial.qml's own caption Row centers icon+label
                    // text UNDER each dial's fixed diameter and can overflow
                    // that diameter on either side (its own frozen file, not
                    // ours to edit) — "Battery" is the widest label, and a
                    // wide computed spacing pushed the rightmost dial's
                    // caption past this strip's own clipped right edge,
                    // truncating "No battery" to "No batter" (caught live,
                    // fixed here rather than left for the render gate to
                    // catch). Round-3 fix — widened further ("space the dials
                    // more") from `spacingXl` alone to `spacingXl + spacingMd +
                    // spacingSm`; still a tight, centered cluster with
                    // generous side margin (the card is far wider than the
                    // four-dial cluster even at this spacing), so every
                    // caption's overflow stays well inside the clip boundary
                    // regardless of which label is longest.
                    readonly property int dialSpacing: root.spacingXl + root.spacingMd + root.spacingSm

                    // Round-3 bug found live (Rule 1 — auto-fixed): adding a
                    // populated Storage detail line right next to Memory's own
                    // populated detail line exposed that `Dial.qml`'s own
                    // `detailLine` Text (frozen sibling file, not ours to
                    // edit) publishes NO width constraint of its own — it just
                    // centers at its natural content width under the dial's
                    // diameter. At this strip's small `miniDialDiameter`
                    // (44px) two full "X.X GiB / Y.Y GiB" strings side by side
                    // are each far wider than the per-dial pitch and visibly
                    // collide/overlap. Shortens the string from the CALLER
                    // side instead (the only side this plan may touch):
                    // "<used>/<total> <unit>" when both figures share a unit
                    // suffix (the overwhelmingly common case — a
                    // used/total pair rarely straddles a GiB/TiB boundary),
                    // falling back to the full two-unit form only when they
                    // genuinely differ, which is meaningfully narrower than
                    // repeating the unit twice with " / " between.
                    function formatCompactUsedTotal(usedBytes, totalBytes) {
                        if (!root.systemResources)
                            return "";
                        var usedStr = root.systemResources.formatBytes(usedBytes);
                        var totalStr = root.systemResources.formatBytes(totalBytes);
                        var usedParts = usedStr.split(" ");
                        var totalParts = totalStr.split(" ");
                        if (usedParts.length === 2 && totalParts.length === 2 && usedParts[1] === totalParts[1])
                            return usedParts[0] + "/" + totalParts[0] + " " + totalParts[1];
                        return usedStr + " / " + totalStr;
                    }

                    // 260827-50i (plate D3): `dialSpacing` above was sized for
                    // a strip that spanned the whole 400px column. This strip
                    // is now half of a shared line, so the pitch comes from
                    // the dials themselves.
                    Row {
                        anchors.centerIn: parent
                        spacing: root.miniDialGap

                        Dial {
                            scheme: root.scheme
                            diameter: root.miniDialDiameter
                            ringThickness: root.miniRingThickness
                            label: "CPU"
                            icon: "memory"
                            collapseEmptyLines: true
                            centerFontSize: root.fontLabel
                            trackColor: root.miniDialTrackColour
                            accentColor: root.scheme.primary
                            widgetState: resourcesStrip.hasResources ? root.systemResources.cpuState : "pending"
                            value: resourcesStrip.hasResources ? root.systemResources.cpuFraction : 0
                            valueText: resourcesStrip.hasResources ? root.systemResources.formatPercent(root.systemResources.cpuFraction) : ""
                            emptySymbol: "help"
                            emptyText: "Unavailable"
                        }
                        Dial {
                            scheme: root.scheme
                            diameter: root.miniDialDiameter
                            ringThickness: root.miniRingThickness
                            // "RAM", not "Memory" — the plate's own labels are
                            // CPU / RAM / Disk, and at this pitch a caption
                            // wider than its dial overflows into its neighbour.
                            label: "RAM"
                            icon: "developer_board"
                            collapseEmptyLines: true
                            centerFontSize: root.fontLabel
                            trackColor: root.miniDialTrackColour
                            accentColor: root.scheme.secondary
                            widgetState: resourcesStrip.hasResources ? root.systemResources.memoryState : "pending"
                            value: resourcesStrip.hasResources ? root.systemResources.memoryFraction : 0
                            valueText: resourcesStrip.hasResources ? root.systemResources.formatPercent(root.systemResources.memoryFraction) : ""
                            // 260827-50i (plate D3): the detail line is GONE.
                            // The plate draws this cell as ring + short label
                            // only, and that is not a cosmetic preference —
                            // round 3 already had to compact these strings
                            // because two used-of-total figures collide at the
                            // 44px dial pitch. At half the column's width they
                            // collide outright; measured on a live capture,
                            // "5.5/31.3 GiB" ran straight through
                            // "10.3 GiB / 1.8 TiB". The full figures are one
                            // click away on the Performance tab, which this
                            // whole strip already deep-links to.
                            detailText: ""
                            emptySymbol: "help"
                            emptyText: "Unavailable"
                        }
                        // Round-3 addition (file header point 4) — reads the
                        // SAME `systemResources.storageFraction`/
                        // `storageUsedBytes`/`storageTotalBytes`/`storageState`
                        // PerformanceTab.qml's own Storage dial already reads;
                        // icon (`storage`) and accent (`Colours.tertiary`) are
                        // copied verbatim from that dial's own convention (14-06
                        // round 2's primary/secondary/tertiary/error mapping)
                        // so this mini strip reads as the same dial family.
                        Dial {
                            scheme: root.scheme
                            diameter: root.miniDialDiameter
                            ringThickness: root.miniRingThickness
                            label: "Disk"
                            icon: "storage"
                            collapseEmptyLines: true
                            centerFontSize: root.fontLabel
                            trackColor: root.miniDialTrackColour
                            accentColor: root.scheme.tertiary
                            widgetState: resourcesStrip.hasResources ? root.systemResources.storageState : "pending"
                            value: resourcesStrip.hasResources ? root.systemResources.storageFraction : 0
                            valueText: resourcesStrip.hasResources ? root.systemResources.formatPercent(root.systemResources.storageFraction) : ""
                            // Gone for the same measured reason as RAM's, above.
                            detailText: ""
                            emptySymbol: "help"
                            emptyText: "Unavailable"
                        }
                        // 260827-50i (plate D3): battery now follows the
                        // 2026-08-26 D-41 overturn — hidden outright when no
                        // battery is detected, rather than rendering "No
                        // battery" at a full dial's footprint for ever. On a
                        // laptop the strip is four dials and widens to suit;
                        // on this desktop it is the three the plate draws.
                        //
                        // The absence test is the reader's affirmative
                        // `empty`, never merely "not populated": a battery
                        // still on its first poll reads `pending`, and hiding
                        // then unhiding it would be the exact layout jump D-41
                        // exists to prevent.
                        Dial {
                            scheme: root.scheme
                            visible: root.batteryPresent
                            diameter: root.miniDialDiameter
                            ringThickness: root.miniRingThickness
                            label: "Batt"
                            icon: "battery_full"
                            accentColor: root.scheme.error
                            collapseEmptyLines: true
                            centerFontSize: root.fontLabel
                            trackColor: root.miniDialTrackColour
                            widgetState: resourcesStrip.hasResources ? root.systemResources.batteryState : "pending"
                            value: resourcesStrip.hasResources ? root.systemResources.batteryFraction : 0
                            valueText: resourcesStrip.hasResources ? root.systemResources.formatPercent(root.systemResources.batteryFraction) : ""
                            detailText: ""
                            emptySymbol: "battery_unknown"
                            emptyText: "No battery"
                        }
                    }
                }
            }
        }
    }

    // ── Toggle-block footer (D-38, 14-04) — the tab's base line, unchanged
    //    apart from nothing: it already carried an id. ───────────────────
    QuickToggles {
        scheme: root.scheme
        id: toggles
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: root.panelPadding
        // 15-07 — fully qualified `root.` on every right-hand side: this
        // file and QuickToggles both declare `audioBackend`/`wifiBackend`/
        // `bluetoothBackend`, so a bare RHS would resolve to QuickToggles'
        // own not-yet-assigned property under QML's innermost-scope-wins
        // lookup (the same live-reproduced shadowing bug Dashboard.qml's
        // header records for `systemResources`).
        audioBackend: root.audioBackend
        wifiBackend: root.wifiBackend
        bluetoothBackend: root.bluetoothBackend
        onPanelRequested: (name) => root.panelRequested(name)
        height: implicitHeight
    }
}
