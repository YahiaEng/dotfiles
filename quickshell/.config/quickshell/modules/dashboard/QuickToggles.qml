// QuickToggles.qml — the quick-toggle grid's VIEW (Phase 14 Plan 04,
// D-22..D-27; promoted to a pure view over `ToggleState` by Phase 19
// Plan 05, D-19-19/QNOTIF-07).
//
// ── Phase 19 Plan 05 promotion (D-19-19/QNOTIF-07) ───────────────────────
// Every piece of STATE this file used to own directly — the gaming/dark
// FileViews, the DND subscribe/poll processes, the pending model, the
// three backend-seam properties' truth mirrors, and every press verb —
// moved to `ToggleState.qml`, a `pragma Singleton`. This file now reads
// `ToggleState.chipLitFor(name)`/`ToggleState.pendingChip` and calls
// `ToggleState.pressChipByName(name)`; it owns rendering only (the chip
// visuals, ripple, pending pulse, tooltips, layout) — a second instance
// of this component (Plan 19-06's centre footer) is therefore
// STRUCTURALLY incapable of drifting from this one: both read the exact
// same singleton property at the exact same time, and there is no
// synchronisation code between them to forget or get wrong.
//
// `audioBackend`/`wifiBackend`/`bluetoothBackend` are still accepted as
// properties here (unchanged — still threaded in from
// `shell.qml -> Dashboard.qml -> DashboardTab.qml`, the SAME path 15-07
// already built) and relayed into `ToggleState` via three `Binding`
// elements below (a live relay, not a one-shot assignment, so a second
// QuickToggles instance re-asserting the identical object reference is
// harmless). This reuses the existing threading path rather than adding a
// second one straight from `shell.qml`, so neither `Dashboard.qml` nor
// `DashboardTab.qml` needed an edit for this plan.
//
// The animation selector reads the active preset from Motion.
//
// ── Design constants — NOT read off `dashboardWindow` ───────────────────
// Dashboard.qml's header comment states plans 14-03..14-08 should read its
// spacing/type-scale/icon constants off `dashboardWindow` instead of
// re-declaring them. That mechanism does not actually exist yet: `id`-based
// lookup in QML is lexical to the declaring FILE, and `DashboardTab`/
// `QuickToggles` are separate registered component types instantiated
// inside `dashboardWindow`'s object tree, not textually nested inside
// Dashboard.qml — so a bare `dashboardWindow.spacingLg` reference from this
// file would not resolve. This file declares its own copies of exactly the
// constants it needs, sourced from `Design.qml` (a `pragma Singleton`,
// which DOES resolve this way — see that file's own header for the 12-06
// finding this depends on).
//
// ── D-15-21 — zero vertical growth, and the corrected arithmetic. ────────
// The grid goes from three tiles to six in ONE row (reference lens — end-4
// and Caelestia both scale a toggle grid with more compact tiles, never
// with more rows).
//
// ── The no-acronym constraint is LIFTED for DND (operator, 2026-08-26) ───
// This header used to read: "HARD CONSTRAINT: the Do Not Disturb label wraps
// to two lines inside the 72px height and must NEVER be shortened to an
// acronym — Phase 14's render gate explicitly rejected that acronym."
// The operator has since asked for exactly that acronym, which overrides the
// earlier gate verdict. Recorded rather than deleted so nobody "restores"
// the long label on the strength of a constraint that no longer holds.
//
// Scope of the lift: the DND CHIP LABEL only. Its tooltip still spells "Do
// Not Disturb" in full, so the acronym stays discoverable, and the settings
// page keeps its full "Do not disturb" row label — that one has room, and
// `settings-index-check` requires it to match RowIndex.qml verbatim.
//
// The no-abbreviation reasoning still governs every OTHER label here: the
// `HorizontalFit` note further down rejects "BT" for Bluetooth on it, and
// that rejection stands. One label was overridden, not the principle.
import QtQml
import QtQuick
import QtQuick.Window
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "../"

Item {
    id: root

    // ── Constants mirrored from 14-UI-SPEC.md / dashboardWindow (see header
    //    comment above — this file cannot reach dashboardWindow's copies). ─
    readonly property int spacingXs: Design.spacingXs
    readonly property int spacingSm: Design.spacingSm
    readonly property int spacingMd: Design.spacingMd
    readonly property int fontLabel: Design.fontLabel
    readonly property int iconSizeMd: Design.iconSizeMd
    // Exact installed family string, per 14-02-SUMMARY.md's registration.
    readonly property string symbolFontFamily: Design.symbolFontFamily
    // 14-02-SUMMARY.md's live-measured verdict: `fill-axis-renders` — Qt
    // 6.11.1 genuinely drives this font's FILL variable axis on this build.
    readonly property bool fillAxisAvailable: true
    readonly property int tooltipDelayMs: Design.tooltipDelayMs

    readonly property int chipHeight: 72
    readonly property int chipRadius: 16
    readonly property int presetHeight: 48
    // 15-07 — tile-geometry constants for the chevron split affordance and
    // the six-across label wrap. Fixed component dimensions (15-UI-SPEC.md's
    // sense of the term), not gap tokens, so named here rather than forced
    // onto the 4/8/16/24/32 spacing scale.
    readonly property int chevronHitSize: 32
    readonly property int chevronGlyphSize: 16
    readonly property int chipLabelInset: root.spacingXs
    // Phase 19 Plan 05 — the established disabled-opacity value this
    // repo already carries in four other files (SectionPopout.qml,
    // ClockActionsCapsule.qml, PanelDialog.qml, BluetoothPanel.qml), never
    // yet a Design token — reused here at the identical literal rather
    // than invented afresh.
    readonly property real disabledOpacity: 0.38

    property string homeDir: Quickshell.env("HOME")

    // ── Backend seams — still threaded in from DashboardTab on the same
    //    path 15-07 built, and relayed into ToggleState once below. This
    //    file no longer READS them directly (ToggleState does), only
    //    forwards them. ────────────────────────────────────────────────
    property var audioBackend: null // AudioBackend instance
    property var wifiBackend: null // WifiBackend instance
    property var bluetoothBackend: null // BluetoothBackend instance

    // Relay (see header): ToggleState is a singleton and cannot receive
    // these through ordinary instantiation property-passing, so this is
    // the one place the existing threaded properties cross over. Live
    // `Binding` elements (not a one-shot assignment) so a second
    // QuickToggles instance (Plan 19-06) re-asserting the identical
    // backend references is harmless — same objects, not a second source.
    Binding {
        target: ToggleState
        property: "audioBackend"
        value: root.audioBackend
    }
    Binding {
        target: ToggleState
        property: "wifiBackend"
        value: root.wifiBackend
    }
    Binding {
        target: ToggleState
        property: "bluetoothBackend"
        value: root.bluetoothBackend
    }

    // D-41 widget-state register — the shared three-name vocabulary every
    // modules/dashboard/ file carries. "empty" is structurally
    // inapplicable to this widget (14-UI-SPEC.md's Dismissed section:
    // "Toggle grid — empty: chips always render, D-05 audit").
    readonly property var widgetStateVocabulary: ["populated", "pending", "empty"]
    readonly property string widgetState: ToggleState.pendingChip !== "" ? "pending" : "populated"

    implicitHeight: chipsRow.height + spacingSm + presetRow.height
    implicitWidth: 0 // no meaningful own width — the mounting parent (14-08) sizes this via anchors

    // ── 15-07 chevron relay origin — the drawer-side half of the split
    //    affordance's summon path. `panelRequested` is relayed unchanged by
    //    DashboardTab.qml and Dashboard.qml up to shell.qml, whose handler
    //    on the existing Dashboard {} instance is the ONLY place it becomes
    //    a summon, by calling the single guarded openPanel(name) 15-02
    //    wrote.
    signal panelRequested(string name)
    function openPanel(name) {
        root.panelRequested(name);
    }

    // ── Chips (D-25) — the retired daemon's own order: Gaming, DND, Dark. Glyph picks
    //    are discretion (all Material Symbols Rounded ligature names,
    //    live-confirmed to render as real glyphs, not tofu). ─────────────
    readonly property var order: Prefs.getValue("quick.controls")
    readonly property var catalog: [
        { name: "output", label: "Audio output", glyph: "speaker", tooltip: "Choose a playback device", panel: "audio", chevronTooltip: "" },
        { name: "gaming", label: "Gaming", glyph: "sports_esports", tooltip: "Toggle gaming mode — disables idle timeout and notification popups while you play", panel: "", chevronTooltip: "" },
        { name: "dnd", label: "DND", glyph: "do_not_disturb_on", tooltip: "Toggle Do Not Disturb — silences notifications", panel: "", chevronTooltip: "" },
        { name: "dark", label: "Dark", glyph: "dark_mode", tooltip: "Open the theme picker to switch the desktop's colour palette", panel: "", chevronTooltip: "" },
        { name: "volume", label: "Volume", glyph: "volume_up", tooltip: "Mute or unmute the default audio output — open the arrow for the full mixer", panel: "audio", chevronTooltip: "Open the audio mixer" },
        { name: "wifi", label: "Wi-Fi", glyph: "wifi", tooltip: "Turn the Wi-Fi radio on or off — open the arrow for networks and saved connections", panel: "wifi", chevronTooltip: "Open the Wi-Fi panel" },
        { name: "bluetooth", label: "Bluetooth", glyph: "bluetooth", tooltip: "Turn the Bluetooth adapter on or off — open the arrow for devices", panel: "bluetooth", chevronTooltip: "Open the Bluetooth panel" }
    ].filter(chip => !Compositor.isNiri || chip.name !== "gaming")

    readonly property var chipModel: order.map(id => catalog.find(c => c.name === id)).filter(Boolean)
    readonly property string sinkName: audioBackend?.defaultSink?.name ?? ""
    property string portLabel: ""
    readonly property string outputLabel: portLabel || audioBackend?.deviceLabel(audioBackend.defaultSink) || "Audio output"
    readonly property bool needsPort: !!root.Window.window?.visible && visible && order.includes("output") && !!sinkName
    function refreshPort() {
        portLabel = "";
        if (needsPort && !portProbe.running) portProbe.running = true;
    }
    onNeedsPortChanged: Qt.callLater(refreshPort)
    onSinkNameChanged: Qt.callLater(refreshPort)
    Process {
        id: portProbe
        command: ["pactl", "-f", "json", "list", "sinks"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const sink = JSON.parse(text).find(s => s.name === root.sinkName);
                    root.portLabel = sink?.ports?.find(p => p.name === sink.active_port)?.description || "";
                } catch (_) { root.portLabel = ""; }
            }
        }
    }
    function moveChip(name, step) {
        const next = order.slice();
        const i = next.indexOf(name);
        if (i < 0 || i + step < 0 || i + step >= next.length) return;
        next.splice(i, 1);
        next.splice(i + step, 0, name);
        Prefs.setValue("quick.controls", next);
    }

    // One inline component definition — all six chips are the same
    // object with different data (name/label/glyph), per the original
    // plan's own "one inline component defining a chip" instruction.
    component ToggleChip: Item {
        id: chipItem

        property string chipName: ""
        property string chipLabel: ""
        property string chipGlyph: ""
        property string chipTooltip: ""
        property string chipPanel: ""
        property string chipChevronTooltip: ""
        readonly property bool lit: ToggleState.chipLitFor(chipName)
        readonly property bool pending: ToggleState.pendingChip === chipName
        // Phase 19 Plan 05 — the unreachable-backend affordance (this
        // plan's new behaviour): a tile whose backend seam is still null
        // renders disabled with an explanatory tooltip rather than a
        // default value that reads as real truth.
        readonly property bool reachable: chipName === "output" ? !!root.audioBackend : ToggleState.chipReachable(chipName)
        readonly property string unavailableReason: ToggleState.chipUnavailableReason(chipName)

        // Smoothly interpolated 0..1 lit progress — drives both the
        // container's tonal fill (via the Behavior below) and, when the
        // FILL axis is available, the glyph's own outline-to-filled
        // interpolation.
        property real litProgress: lit ? 1 : 0
        Behavior on litProgress {
            enabled: Motion.motionEnabled
            NumberAnimation {
                duration: Motion.standardDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.standardEasing
            }
        }

        opacity: chipItem.reachable ? 1 : root.disabledOpacity
        Behavior on opacity {
            enabled: Motion.motionEnabled
            NumberAnimation {
                duration: Motion.standardDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.standardEasing
            }
        }

        Rectangle {
            id: container
            anchors.fill: parent
            radius: root.chipRadius
            clip: true
            color: chipItem.lit ? Colours.primary : Colours.surfaceVariant
            Behavior on color {
                enabled: Motion.motionEnabled
                ColorAnimation {
                    duration: Motion.colourDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Motion.colourEasing
                }
            }

            // ── MD3 state layer — ripple + pending pulse, both clipped to
            //    the container's rounded shape. ─────────────────────────
            Rectangle {
                id: rippleCircle
                width: 0
                height: 0
                radius: width / 2
                color: chipItem.lit ? Colours.onPrimary : Colours.onSurfaceVariant
                opacity: 0
            }

            Rectangle {
                id: pendingPulseLayer
                anchors.fill: parent
                radius: parent.radius
                color: chipItem.lit ? Colours.onPrimary : Colours.onSurfaceVariant
                opacity: 0
                visible: chipItem.pending

                SequentialAnimation {
                    id: pendingPulseAnim
                    running: chipItem.pending && Motion.motionEnabled
                    loops: Animation.Infinite
                    NumberAnimation {
                        target: pendingPulseLayer
                        property: "opacity"
                        from: 0.0
                        to: 0.16
                        duration: Motion.emphasizedInDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.emphasizedInEasing
                    }
                    NumberAnimation {
                        target: pendingPulseLayer
                        property: "opacity"
                        from: 0.16
                        to: 0.0
                        duration: Motion.emphasizedOutDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.emphasizedOutEasing
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: root.spacingXs

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: chipItem.chipGlyph
                    font.family: root.symbolFontFamily
                    font.pixelSize: root.iconSizeMd
                    property real iconFill: chipItem.litProgress
                    font.variableAxes: root.fillAxisAvailable ? { "FILL": chipItem.litProgress } : ({})
                    color: chipItem.lit ? Colours.onPrimary : Colours.onSurfaceVariant
                    Behavior on color {
                        enabled: Motion.motionEnabled
                        ColorAnimation {
                            duration: Motion.colourDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Motion.colourEasing
                        }
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: chipItem.chipLabel
                    font.pixelSize: root.fontLabel
                    width: chipItem.width - root.chipLabelInset * 2
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    // GATE-02 round 12 — "Bluetooth" was clipped in the
                    // notification centre. MEASURED, not estimated: the
                    // centre is 430 wide, CentreFooter insets this grid by
                    // spacingMd (16) each side, and tile width is computed
                    // at line ~401 as an even division of what's left, so
                    // (430 - 32 - spacingSm*5) / 6 = ~59px per tile and
                    // 59 - chipLabelInset*2 = ~51px of label room. At
                    // fontLabel (12) "Bluetooth" needs ~58px. The tiles
                    // themselves are NOT overflowing — they divide the
                    // available width exactly — it is this label that
                    // exceeds its own `width`, and with no elide set it
                    // simply painted past the tile and off the frame.
                    //
                    // WordWrap cannot rescue it: "Bluetooth" is a single
                    // word with no break opportunity. (The two-word "Do Not
                    // Disturb" used to wrap happily on this same grid and was
                    // the counter-example here; it is "DND" as of 2026-08-26
                    // — see the header — so Bluetooth is now the longest
                    // label on the row and this note is the only thing
                    // keeping it legible.)
                    //
                    // HorizontalFit shrinks ONLY labels that don't fit,
                    // down to minimumPixelSize, leaving every label that
                    // already fits at full fontLabel. Chosen over the two
                    // alternatives deliberately: eliding gives "Bluetoot…"
                    // (worse than the clip), and shortening to "BT" fights
                    // the same no-abbreviation principle this grid still
                    // applies to every label but DND. The wider
                    // dashboard drawer is unaffected, since nothing needs
                    // shrinking at that width.
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: root.fontLabel - 3
                    color: chipItem.lit ? Colours.onPrimary : Colours.onSurfaceVariant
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

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                // Non-interactive while pending (D-22) OR while the
                // backend is unreachable (Phase 19 Plan 05) — a press on
                // an unreachable tile has nowhere real to go.
                enabled: !chipItem.pending && chipItem.reachable
                hoverEnabled: true
                onPressed: (mouse) => {
                    if (!Motion.motionEnabled)
                        return;
                    const d = Math.max(container.width, container.height) * 2;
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
                onClicked: {
                    InterfaceSounds.play(chipItem.chipName === "output" || chipItem.chipName === "dark" ? "launch" : chipItem.lit ? "off" : "on");
                    if (chipItem.chipName === "output") root.openPanel("audio");
                    else ToggleState.pressChipByName(chipItem.chipName);
                }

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
            // ThemedToolTip (quick-260821-6z1 fix wave) — replaces the
            // bare attached ToolTip shorthand; see ThemedToolTip.qml.
            ThemedToolTip {
                visible: mouseArea.containsMouse && (chipItem.reachable ? chipItem.chipTooltip !== "" : chipItem.unavailableReason !== "")
                text: chipItem.reachable ? chipItem.chipTooltip : chipItem.unavailableReason
                delay: root.tooltipDelayMs
            }

            // ── 15-07 chevron split affordance ──────────────────────────
            Text {
                id: chevronGlyph
                visible: chipItem.chipPanel !== ""
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: root.spacingXs
                text: "chevron_right"
                font.family: root.symbolFontFamily
                font.pixelSize: root.chevronGlyphSize
                color: chipItem.lit ? Colours.onPrimary : Colours.onSurfaceVariant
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
                id: chevronMouseArea
                visible: chipItem.chipPanel !== ""
                enabled: chipItem.chipPanel !== ""
                anchors.top: parent.top
                anchors.right: parent.right
                width: root.chevronHitSize
                height: root.chevronHitSize
                hoverEnabled: true
                onClicked: root.openPanel(chipItem.chipPanel)
            }
            // ThemedToolTip (quick-260821-6z1 fix wave) — replaces the
            // bare attached ToolTip shorthand; see ThemedToolTip.qml.
            ThemedToolTip {
                visible: chevronMouseArea.containsMouse && chipItem.chipChevronTooltip !== ""
                text: chipItem.chipChevronTooltip
                delay: root.tooltipDelayMs
            }
        }
    }

    Grid {
        id: chipsRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        columns: Math.max(1, Math.min(root.chipModel.length, Math.floor((width + spacing) / (68 + spacing))))
        height: implicitHeight
        spacing: root.spacingSm

        Repeater {
            model: root.chipModel
            delegate: ToggleChip {
                width: Math.max(1, (chipsRow.width - root.spacingSm * (chipsRow.columns - 1)) / chipsRow.columns)
                height: root.chipHeight
                chipName: modelData.name
                chipLabel: modelData.name === "output" ? root.outputLabel : modelData.label
                chipGlyph: modelData.glyph
                chipTooltip: modelData.tooltip
                chipPanel: modelData.name === "output" ? "" : modelData.panel
                chipChevronTooltip: modelData.chevronTooltip
            }
        }
    }

    // Use rendered motion state so migrated styles and failed renders are
    // reflected consistently in the dashboard and Settings.
    readonly property string motionStyleState: Motion.motionStyle
    property var presetModel: []

    Process {
        command: [root.homeDir + "/.config/hypr/scripts/motion-switch.sh", "--list-details"]
        stdout: StdioCollector { id: presetListCollector }
        onExited: (exitCode) => {
            if (exitCode === 0)
                root.presetModel = JSON.parse(presetListCollector.text);
        }
        Component.onCompleted: running = true
    }

    property bool presetPending: false
    readonly property int presetTimeoutMs: 8000

    Timer {
        id: presetWatchdogTimer
        interval: root.presetTimeoutMs
        repeat: false
        onTriggered: root.presetPending = false
    }
    onMotionStyleStateChanged: if (root.presetPending) { root.presetPending = false; presetWatchdogTimer.stop(); }

    Process {
        id: presetProcess
        running: false
        command: []
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.presetPending = false;
                presetWatchdogTimer.stop();
            }
        }
    }
    function pressPreset(value) {
        if (root.presetPending || presetProcess.running || value === root.motionStyleState)
            return;
        root.presetPending = true;
        presetWatchdogTimer.restart();
        presetProcess.command = [root.homeDir + "/.config/hypr/scripts/motion-switch.sh", value];
        presetProcess.running = true;
    }

    // One inline component — an MD3 segmented-button segment.
    component PresetSegment: Item {
        id: segItem

        property int segIndex: 0
        property int segCount: 0
        property string segValue: ""
        property string segLabel: ""
        property string segTooltip: ""
        readonly property bool selected: root.motionStyleState === segValue

        Rectangle {
            id: segFill
            anchors.fill: parent
            color: segItem.selected ? Colours.primary : Qt.alpha(Colours.primary, 0)
            topLeftRadius: segItem.segIndex === 0 ? height / 2 : 0
            bottomLeftRadius: segItem.segIndex === 0 ? height / 2 : 0
            topRightRadius: segItem.segIndex === segItem.segCount - 1 ? height / 2 : 0
            bottomRightRadius: segItem.segIndex === segItem.segCount - 1 ? height / 2 : 0
            Behavior on color {
                enabled: Motion.motionEnabled
                ColorAnimation {
                    duration: Motion.colourDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Motion.colourEasing
                }
            }

            Row {
                anchors.centerIn: parent
                spacing: root.spacingXs

                // The row divides its width by the model length, so moving
                // from three values to five made each segment ~40% narrower.
                // Rather than assume the tick still fits beside the label,
                // it is shown only when the segment can actually hold both —
                // measured off the label's own implicitWidth, not a guessed
                // pixel budget. The filled background remains the primary
                // selection cue either way.
                Text {
                    id: segCheck
                    visible: segItem.selected
                        && segItem.width >= segLabelText.implicitWidth + implicitWidth + root.spacingXs + root.spacingSm
                    text: "check"
                    font.family: root.symbolFontFamily
                    font.pixelSize: root.fontLabel + 2
                    color: Colours.onPrimary
                }
                Text {
                    id: segLabelText
                    text: segItem.segLabel
                    font.pixelSize: root.fontLabel
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, Math.max(0, segItem.width - root.spacingSm))
                    horizontalAlignment: Text.AlignHCenter
                    color: segItem.selected ? Colours.onPrimary : Colours.onSurfaceVariant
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

            MouseArea {
                id: presetMouseArea
                anchors.fill: parent
                enabled: !root.presetPending
                hoverEnabled: true
                onClicked: root.pressPreset(segItem.segValue)
            }
            // ThemedToolTip (quick-260821-6z1 fix wave) — replaces the
            // bare attached ToolTip shorthand; see ThemedToolTip.qml.
            ThemedToolTip {
                visible: presetMouseArea.containsMouse && segItem.segTooltip !== ""
                text: segItem.segTooltip
                delay: root.tooltipDelayMs
            }
        }
    }

    Item {
        id: presetContainer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: chipsRow.bottom
        anchors.topMargin: root.spacingSm
        height: root.presetHeight

        Rectangle {
            id: presetOutline
            anchors.fill: presetRow
            radius: height / 2
            color: "transparent"
            border.width: 1
            border.color: Colours.outline
        }

        Row {
            id: presetRow
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: editButton.left; rightMargin: 6 }

            Repeater {
                model: root.presetModel
                delegate: PresetSegment {
                    width: presetRow.width / root.presetModel.length
                    height: presetRow.height
                    segIndex: index
                    segCount: root.presetModel.length
                    segValue: modelData.value
                    segLabel: modelData.display
                    segTooltip: modelData.description
                }
            }
        }
        AtlasButton {
            id: editButton
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 42; height: 38
            text: "tune"
            font.family: Design.symbolFontFamily
            Accessible.name: "Edit Quick Controls"
            onClicked: controlsEditor.open()
            Popup {
                id: controlsEditor
                popupType: Popup.Window
                palette: AtlasPalette {}
                padding: 12
                x: editButton.width - width
                y: -height - 4
                width: 290
                background: Rectangle { color: Colours.surfaceContainerHigh; border.color: Colours.outline; radius: 12 }
                contentItem: Column {
                    spacing: 3
                    ShellText { text: "Quick Controls"; font.bold: true; font.pixelSize: 17; color: Colours.onSurface }
                    Repeater {
                        model: root.chipModel.concat(root.catalog.filter(c => !root.order.includes(c.name)))
                        Row {
                            id: editorRow
                            required property var modelData
                            readonly property int slot: root.order.indexOf(modelData.name)
                            width: parent.width
                            AtlasButton {
                                width: 180; height: 32
                                text: (editorRow.slot >= 0 ? "✓  " : "+  ") + editorRow.modelData.label
                                onClicked: {
                                    const id = editorRow.modelData.name;
                                    Prefs.setValue("quick.controls", editorRow.slot >= 0 ? root.order.filter(n => n !== id) : root.order.concat(id));
                                }
                            }
                            AtlasButton { width: 40; height: 32; text: "↑"; Accessible.name: "Move earlier"; enabled: editorRow.slot > 0; onClicked: root.moveChip(editorRow.modelData.name, -1) }
                            AtlasButton { width: 40; height: 32; text: "↓"; Accessible.name: "Move later"; enabled: editorRow.slot >= 0 && editorRow.slot < root.order.length - 1; onClicked: root.moveChip(editorRow.modelData.name, 1) }
                        }
                    }
                    Row {
                        AtlasButton { text: "Reset"; onClicked: Prefs.setValue("quick.controls", ["gaming","dnd","dark","volume","wifi","bluetooth"]) }
                        AtlasButton { text: "Done"; onClicked: controlsEditor.close() }
                    }
                }
            }
        }
    }
}
