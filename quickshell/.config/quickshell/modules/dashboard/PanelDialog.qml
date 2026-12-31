// PanelDialog.qml — Phase 15's shared standalone-panel frame (PANEL-06,
// D-15-02, D-15-03). Every panel this phase and Phase 16 add (audio, wifi,
// bluetooth) is constructed FROM this type, never a bespoke `PanelWindow`:
// this is the one place a panel's layer posture, header band, Advanced
// button, focus grab, Esc handling and entrance cascade are declared.
//
// ── add-alongside (assumption-delta record, land verbatim per 15-02-PLAN.md
//    <decision_records>) ─────────────────────────────────────────────────
// The QML shell's surface identity is pluralizing: `Dashboard.qml` was the
// only summonable layer surface, and this phase adds three more. The
// generalized noun is **summonable layer surface** and `PanelDialog` is its
// promoted representation — but only for **new** surfaces. `Dashboard.qml`
// is deliberately **not** refolded onto `PanelDialog` this phase: it is
// Phase-14 render-gate-passed with an open UAT item, the milestone's
// additive-only constraint forbids the churn, and D-15-02 already rejected
// drawer restructuring for exactly this reason. **Accepted debt.** What
// would force a later promote: any change that must land identically on
// all four surfaces — a shared dismissal-semantics change, a focus-grab
// model change, or a second surface wanting the drawer's tab chrome.
//
// Layer posture is copied from Dashboard.qml and parameterized (D-15-03
// inherits D-03 verbatim): anchors.top only, exclusiveZone 0, bottom-only
// rounding, WlrKeyboardFocus.OnDemand, HyprlandFocusGrab dismiss. Height and
// width are FIXED (D-15-07) — no content-derived sizing, no Behavior on
// implicitWidth/implicitHeight — because all three panels this phase adds
// have unbounded scrollable content (audio streams / visible networks /
// paired plus discovered devices).
//
// ── D-15-07 — the D-05 scroll exemption is WIDER than Phase 14 predicted
//    (land verbatim per 15-02-PLAN.md <decision_records>, quoted again in
//    the SUMMARY) ────────────────────────────────────────────────────────
// D-05 anticipated "Phase 15's per-app mixer list is the expected first
// legitimate exemption" — but the exemption recorded here is wider: **all
// three** panels scroll, because all three have unbounded content (audio
// streams / visible networks / paired plus discovered devices), unlike the
// drawer's four tabs, which D-05 audited as bounded. The exemption
// therefore covers `PanelDialog`'s body slot for every instance, not just
// the audio one, and the fixed frame height that makes it necessary is
// D-15-07's own decisive argument: a wifi scan populates progressively, so
// a content-sized panel would grow under the cursor mid-scan, moving the
// blur region and the click-outside hit zone.
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../"
import "../bar"

PanelWindow {
    id: panelWindow
    property bool transferringOutput: false

    // ── Public contract surface (15-02-PLAN.md <artifacts_produced>) ────
    // Renamed or removed only with an explicit decision — 15-03..15-09 and
    // Phase 16 all consume this surface by name.
    signal dismissRequested()
    property string panelTitle: ""
    property string panelGlyph: ""
    readonly property color questAccent: AppearanceStyle.questAccent(panelGlyph === "volume_up" ? "audio" : panelGlyph)
    property string namespaceSuffix: ""
    property string advancedPage: ""
    signal advancedRequested(string page)
    default property alias body: bodyContent.data
    property int panelWidth: Math.min(850, (screen?.width || 900) - 40 - (sideSpine ? hostBar.reservedZoneExtent + hostBar.frameInset : spineJoined ? 40 : 0))
    property int panelHeight: Math.min(620, (screen?.height || 720) - 90)
    readonly property var panelStates: ["populated", "pending", "empty", "failed"]

    // ── Noted additions (15-02-PLAN.md <artifacts_produced> "Additions to
    //    that surface") ──────────────────────────────────────────────────
    property var bodyCascadeBands: []
    readonly property int headerHeight: 72

    // ── D-15-09 fourth-state vocabulary — only `populated` and `empty` are
    //    exercised this plan; `pending`/`failed` are declared in
    //    `panelStates` and mapped in `stateColour()` but render nowhere
    //    yet (15-04/05/06's job). `readonly` because this tracer never
    //    needs to flip it — every panel this plan ships stays `populated`.
    readonly property string bodyState: "populated"
    // Generic placeholder copy/glyph, overridable per-instance by a later
    // panel file (plain `property`, not `readonly`) so 15-04/05/06 can
    // supply their own "no networks found" / "no paired devices" copy
    // without restructuring this block — the mechanism is generic, only
    // this plan's default text is.
    property string emptyStateGlyph: "info"
    property string emptyStateText: "Nothing to show"
    // D-15-06's adjacency truth, made explicit rather than incidental: a
    // 72px header band and a 40px Advanced button vertically centre to
    // exactly 16px (Design.spacingMd) of non-interactive header band above
    // the button's hit region. Anyone retuning headerHeight or the
    // button's own height must re-derive this and keep it >= spacingMd, or
    // a press aimed at the frame's top-right corner (where a close button
    // would sit on another surface) can land on the Advanced button
    // instead of doing nothing.
    readonly property int advancedTopInset: (headerHeight - advancedButton.height) / 2

    function stateColour(state) {
        switch (state) {
        case "populated": return Colours.onSurface;
        case "pending": return Colours.primary;
        case "empty": return Colours.onSurfaceVariant;
        case "failed": return Colours.error;
        default: return Colours.onSurface;
        }
    }

    // Emitted once the exit has actually played. The three loaders in
    // shell.qml deactivate on THIS, not on `dismissRequested`, so the
    // surface is never destroyed with a frame of exit still on screen.
    signal dismissFinished()

    function requestDismiss() {
        panelWindow.dismissRequested();
        if (!Motion.motionEnabled) {
            // D-21's `off` collapse: no animation, straight to the end.
            panelWindow.dismissFinished();
            return;
        }
        if (panelWindow._dismissing)
            return;
        // Order matters: the flag is read by both Behaviors to pick the
        // mirrored easing at the moment the animation STARTS, so it must be
        // set before `opened` flips or the first exit runs the entrance
        // curve.
        panelWindow._dismissing = true;
        panelWindow.opened = false;
        exitHold.start();
    }

    // A timer rather than one Behavior's `onRunningChanged`: the slide and
    // the fade run on DIFFERENT tokens (spatial vs emphasized), so there is
    // no single animation whose end is the exit's end. The hold is the
    // longer of the two, read from the tokens so the motion-scale axis
    // still governs it.
    Timer {
        id: exitHold
        interval: Motion.motionEnabled ? Motion.spatialOutDuration : 0
        repeat: false
        onTriggered: panelWindow.dismissFinished()
    }

    // Esc routes through this rather than straight to requestDismiss() so a
    // later panel (15-05's wifi PSK row, D-15-14's two-stage Esc) can give
    // itself a first-press-collapses/second-press-dismisses behaviour by
    // overriding this one function instead of restructuring the frame's key
    // handling. Default body just dismisses.
    function handleEscape() {
        panelWindow.requestDismiss();
    }

    property Bar hostBar: null
    property Item paperButton: null
    property real homeAnchorX: screen?.width ?? 0
    property bool attached: false
    readonly property bool pacmanAttached: attached && !BarStyle.styled
    readonly property bool spineJoined: !!hostBar?.spine && hostBar.barRendered
    readonly property bool sideSpine: spineJoined && hostBar.vertical
    readonly property bool leftSpine: sideSpine && hostBar.onLeft
    readonly property int pacmanTopRadius: pacmanAttached ? 0 : Design.popoutCornerRadius
    readonly property int flareRadius: spineJoined ? hostBar.dimensions.radius : pacmanAttached ? Design.attachedCornerRadius : 0

    anchors.top: !sideSpine && !BarStyle.bottomBar
    anchors.bottom: BarStyle.bottomBar
    anchors.right: sideSpine ? !leftSpine : BarStyle.windows && !AppearanceStyle.homeComputer
    anchors.left: leftSpine || paperButton !== null || AppearanceStyle.homeComputer
    margins.left: AppearanceStyle.homeComputer ? HomeComputer.popoutLeft(homeAnchorX, implicitWidth, screen?.width ?? implicitWidth)
        : paperButton ? AppearanceStyle.paperPanelLeft(paperButton, implicitWidth, screen?.width ?? implicitWidth, true) : 0
    margins.bottom: AppearanceStyle.homeComputer ? HomeComputer.popoutGap : BarStyle.bottomBar ? BarStyle.bottomGap : 0
    property real taskbarInset: 10
    margins.right: BarStyle.windows ? Math.min(taskbarInset, Math.max(0, (screen?.width ?? 0) - panelWidth)) : 0
    margins.top: spineJoined || paperButton || BarStyle.bottomBar ? 0 : BarStyle.styled ? BarStyle.topMenuMargin(hostBar, spineJoined)
        : (pacmanAttached ? 0 : WindowInset.insetFor("top"))
    implicitWidth: panelWindow.panelWidth + (sideSpine ? 0 : 2 * panelWindow.flareRadius)
    implicitHeight: panelWindow.panelHeight + (sideSpine ? 2 * panelWindow.flareRadius : 0)
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-" + panelWindow.namespaceSuffix
    WlrLayershell.keyboardFocus: (AppearanceStyle.paper || Compositor.externalWorkspaces || BarStyle.bottomBar) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    color: "transparent"

    // ── Design-derived constants, re-declared exactly as Dashboard.qml's
    //    own D-06/UI-SPEC block so a panel body reads them off
    //    `panelWindow` the same way MediaTab.qml reads them off
    //    `dashboardWindow`. ─────────────────────────────────────────────
    readonly property int spacingXs: Design.spacingXs
    readonly property int spacingSm: Design.spacingSm
    readonly property int spacingMd: Design.spacingMd
    readonly property int spacingLg: Design.spacingLg
    readonly property int spacingXl: Design.spacingXl
    readonly property int panelPadding: Design.panelPadding
    readonly property int fontHeading: Design.fontHeading
    readonly property int fontBody: Design.fontBody
    readonly property int fontLabel: Design.fontLabel
    readonly property int weightEmphasis: Design.weightEmphasis
    readonly property int weightBody: Design.weightBody
    readonly property real lineHeightTight: 1.2
    readonly property real lineHeightNormal: 1.5
    readonly property int iconSizeMd: Design.iconSizeMd
    readonly property string symbolFontFamily: Design.symbolFontFamily

    // ── The panel proper (quick task 260825-pyf) ────────────────────────
    // Everything that used to fill the WINDOW now fills this, so the two
    // AttachedCorner flares have somewhere to draw: a concave corner cannot
    // be rendered by the background's own Rectangle and must paint outside
    // its bounds. The window is `2 * flareRadius` wider and the panel is
    // centred in it, so the compositor still centres the visible panel
    // exactly where it did before.
    //
    // POSITIONED, NOT TRANSFORMED — the flares are siblings anchored to this
    // item's edges, and anchors track real geometry while a transform does
    // not. Moving `panel.y` carries them; a Translate would slide the panel
    // out from under two flares left standing at the rail. Dashboard.qml's
    // own panel/flare pair is built this way for this reason.
    property bool opened: false
    property bool _dismissing: false

    SpineJoin {
        visible: panelWindow.spineJoined
        vertical: panelWindow.sideSpine
        onLeft: panelWindow.leftSpine
        radius: panelWindow.flareRadius
        x: onLeft ? 0 : panel.x
        y: vertical ? panel.y : 0
        width: vertical ? panel.width * panel.displayedProgress : panel.width
        height: vertical ? panel.height : panel.height * panel.displayedProgress
    }
    PaperScroll {
        id: panel
        edge: BarStyle.bottomBar ? Qt.BottomEdge : Qt.TopEdge
        width: panelWindow.panelWidth
        height: panelWindow.panelHeight
        x: panelWindow.sideSpine ? (panelWindow.leftSpine ? -1 : 1) * width * (1 - displayedProgress) : panelWindow.flareRadius
        property real revealProgress: panelWindow.opened ? 1 : 0
        readonly property real displayedProgress: Motion.panelProgress(revealProgress)
        progress: displayedProgress
        opacity: scrollEnabled ? 1 : displayedProgress
        Behavior on revealProgress {
            enabled: Motion.motionEnabled
            NumberAnimation {
                duration: panelWindow._dismissing ? Motion.spatialOutDuration : Motion.spatialInDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: panelWindow._dismissing ? Motion.spatialOutReverseEasing : Motion.spatialInEasing
            }
        }
        y: panelWindow.sideSpine ? panelWindow.flareRadius : panelWindow.spineJoined ? -height * (1 - displayedProgress) : scrollEnabled ? 0 : Motion.panelOffset(displayedProgress, BarStyle.bottomBar && !AppearanceStyle.pixel ? 1 : -1)
    }

    PaperFrame {
        parent: panel.page
        anchors.fill: parent
        visible: AppearanceStyle.paper
    }
    HomeBevel { anchors.fill: panel; visible: AppearanceStyle.homeComputer; opacity: panel.opacity }

    QuestFrame {
        anchors.fill: panel
        visible: AppearanceStyle.pixel
        accent: panelWindow.questAccent
        opacity: panel.opacity
    }

    Loader {
        anchors.fill: panel
        active: BarStyle.styled && !panelWindow.spineJoined && !AppearanceStyle.pixel
        sourceComponent: BarPlate {
            openEdge: panelWindow.spineJoined
        }
    }

    Rectangle {
        anchors.fill: panel
        visible: !AppearanceStyle.pixel && !AppearanceStyle.homeComputer && !AppearanceStyle.paper && !BarStyle.styled
        radius: Design.popoutCornerRadius
        topLeftRadius: panelWindow.pacmanTopRadius
        topRightRadius: panelWindow.pacmanTopRadius
        border.width: BarStyle.bottomBar ? 1 : 0
        border.color: Qt.alpha(Colours.onSurface, 0.22)
        color: BarRoles.popoutFill

        Behavior on color {
            enabled: Motion.motionEnabled
            ColorAnimation {
                duration: Motion.colourDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.colourEasing
            }
        }
    }

    Item {
        anchors.fill: panel
        anchors.topMargin: panelWindow.flareRadius
        visible: !AppearanceStyle.pixel && !AppearanceStyle.paper && !BarStyle.styled && !BarStyle.bottomBar
        clip: true

        GradientBorder {
            id: panelRim
            active: visible
            y: -panelWindow.flareRadius
            width: panel.width
            height: panel.height
            borderWidth: Design.borderWidth
            topLeftRadius: panelWindow.pacmanTopRadius
            topRightRadius: panelWindow.pacmanTopRadius
            bottomLeftRadius: Design.popoutCornerRadius
            bottomRightRadius: Design.popoutCornerRadius
        }
    }

    Repeater {
        model: panelWindow.pacmanAttached ? 2 : 0

        delegate: AttachedCorner {
            required property int index
            readonly property bool first: index === 0

            edge: "top"
            side: first ? "left" : "right"
            flareRadius: Design.attachedCornerRadius
            anchors.right: first ? panel.left : undefined
            anchors.left: first ? undefined : panel.right
            anchors.top: panel.top
            fillColour: BarRoles.popoutFill
            borderWidth: Design.borderWidth
            angle: panelRim.startAngle + panelRim.angle
            gradientCentre: Qt.point(panel.x + panel.width / 2 - x, panel.y + panel.height / 2 - y)
            gradientHalfDiagonal: Math.sqrt(panel.width * panel.width + panel.height * panel.height) / 2
        }
    }

    // ── Dismissal (D-15-20): HyprlandFocusGrab clears the drawer's own
    //    grab too if it happens to be open — a verified per-compositor
    //    platform constraint (11-QUICKSHELL-EVIDENCE Finding 2). ─────────
    SurfaceFocusGrab {
        requested: !BarStyle.windows
        surface: panelWindow
        companion: panelWindow.paperButton?.paperBar ?? null
        onDismissed: panelWindow.requestDismiss()
    }

    // ── D-15-08's entrance cascade — reuses D-21's existing stagger token,
    //    so motion.json does not grow and Phase 12's D-25 semantic-layer
    //    growth policy is not re-opened. ──────────────────────────────────
    readonly property Cascade entranceCascade: Cascade {}

    Component.onCompleted: {
        panelWindow.entranceCascade.bands = [headerIdentity, advancedButton].concat(panelWindow.bodyCascadeBands);
        panelWindow.entranceCascade.armed = true;
        if (!AppearanceStyle.pixel && !AppearanceStyle.homeComputer && !AppearanceStyle.paper)
            panelWindow.entranceCascade.run();
        // Deferred by one turn so the closed state is COMMITTED before the
        // open state is assigned — set in the same frame, the Behaviors see
        // no transition and the panel just appears with no entrance.
        //
        // NOTE this reads NOTHING the host assigns after construction. That
        // distinction shipped a bug earlier in this same task: SectionPopout
        // published its trigger anchor from `Component.onCompleted`, but the
        // loader assigns that property AFTER creating the item, so it
        // published a zero. Being built at summon time does not mean being
        // CONFIGURED at construction time.
        Qt.callLater(function () {
            panelWindow.opened = true;
        });
    }

    // ── Content root (Esc dismiss) ───────────────────────────────────────
    Item {
        id: content
        parent: AppearanceStyle.paper ? panel.page : panelWindow.contentItem
        anchors.fill: AppearanceStyle.paper ? parent : panel
        z: AppearanceStyle.paper ? 1 : 0
        opacity: AppearanceStyle.pixel ? panel.opacity : 1
        focus: true
        Keys.onEscapePressed: panelWindow.handleEscape()
        Component.onCompleted: content.forceActiveFocus()

        // ── Header band (PANEL-06) ───────────────────────────────────────
        Item {
            id: headerBand
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: panelWindow.headerHeight

            PaperTitle {
                visible: AppearanceStyle.paper
                anchors { top: parent.top; left: parent.left; right: advancedButton.left; margins: 9 }
                title: panelWindow.panelTitle
                onCloseRequested: panelWindow.handleEscape()
            }
            HomeTitle {
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 5 }
                visible: AppearanceStyle.homeComputer
                height: implicitHeight
                title: panelWindow.panelTitle
                glyph: panelWindow.panelGlyph
                closable: true
                onCloseRequested: panelWindow.handleEscape()
            }
            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                visible: AppearanceStyle.pixel
                color: AppearanceStyle.questHeader
                border.width: 1
                border.color: AppearanceStyle.questSeam
            }

            Row {
                id: headerIdentity
                visible: !AppearanceStyle.homeComputer && !AppearanceStyle.paper
                anchors.left: parent.left
                anchors.leftMargin: panelWindow.panelPadding
                anchors.verticalCenter: parent.verticalCenter
                spacing: panelWindow.spacingSm

                ShellText {
                    font.pixelSize: panelWindow.iconSizeMd
                    symbol: panelWindow.panelGlyph
                    color: AppearanceStyle.homeComputer ? Colours.onPrimary : AppearanceStyle.pixel ? panelWindow.questAccent : BarStyle.styled ? BarRoles.shapeAccent : Colours.onSurface
                }
                ShellText {
                    text: panelWindow.panelTitle
                    font.pixelSize: panelWindow.fontHeading
                    font.weight: panelWindow.weightEmphasis
                    color: AppearanceStyle.homeComputer ? Colours.onPrimary : Colours.onSurface
                }
            }

            AtlasButton {
                id: advancedButton
                visible: !!panelWindow.advancedPage
                anchors.right: parent.right
                anchors.rightMargin: panelWindow.panelPadding
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: AppearanceStyle.homeComputer ? 17 : 0
                height: AppearanceStyle.homeComputer ? 29 : 40
                horizontalPadding: panelWindow.spacingLg
                font.pixelSize: panelWindow.fontBody
                text: "Advanced"
                Accessible.name: "Open " + panelWindow.panelTitle + " settings"
                onClicked: panelWindow.advancedRequested(panelWindow.advancedPage)
            }
        }

        // ── Body slot (D-15-07's scroll exemption) ───────────────────────
        ShellTile {
            visible: AppearanceStyle.pixel
            anchors.fill: bodyFlick
            anchors.margins: -5
            color: AppearanceStyle.questWell
            accent: AppearanceStyle.questSeam
        }
        HomeBevel {
            anchors.fill: bodyFlick
            anchors.margins: -6
            visible: AppearanceStyle.homeComputer
            face: Colours.surface
            inset: true
        }
        Flickable {
            id: bodyFlick
            anchors.top: headerBand.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: panelWindow.panelPadding
            clip: true
            contentHeight: bodyContent.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: bodyContent
                width: bodyFlick.width
                spacing: panelWindow.spacingMd
            }
        }
        // Scroll indicator (quick task 260828-pol). Sibling of the view,
        // never a child: a Flickable/ListView appends Item children to its
        // scrolled contentItem, so a bar declared inside scrolls away.
        ThemedScrollBar {
            flickable: bodyFlick
        }

        // ── D-15-09 empty-state placeholder — the D-41/D-15-26 case 4
        //    "quiet Material Symbol plus one line" grammar, rendered only
        //    when `bodyState` is `"empty"`. Only `populated` and `empty`
        //    are exercised this plan; the audio panel's default is
        //    `populated`, so this stays invisible in Task 1/2's own
        //    render gate and is here purely as the shared mechanism
        //    15-04/05/06 render into when a panel's list is genuinely
        //    empty (wifi off, no paired devices, …). Anchored to the same
        //    region as `bodyFlick` rather than living inside `bodyContent`
        //    itself, since `bodyContent` is the panel-supplied `body` slot
        //    — this placeholder is the frame's own fallback, not content a
        //    panel file writes into. ─────────────────────────────────────
        Column {
            id: emptyStatePlaceholder
            anchors.centerIn: bodyFlick
            visible: panelWindow.bodyState === "empty"
            spacing: panelWindow.spacingSm

            ShellText {
                anchors.horizontalCenter: parent.horizontalCenter
                symbol: panelWindow.emptyStateGlyph
                font.pixelSize: panelWindow.iconSizeMd
                color: panelWindow.stateColour("empty")
            }
            ShellText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: panelWindow.emptyStateText
                font.pixelSize: panelWindow.fontBody
                color: panelWindow.stateColour("empty")
            }
        }
    }
}
