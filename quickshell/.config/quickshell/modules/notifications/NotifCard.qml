// Compact and expanded notification popup.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "../"
import "../dashboard"
import "../bar"

Item {
    id: card

    // The wrapped NotifData instance (never the raw Notification) — set
    // by NotifPopupStack.qml's ListView delegate, mirroring this repo's
    // own `delegate: StreamRow { node: modelData }` idiom
    // (AudioPanel.qml:832).
    property var notifData: null

    readonly property string summary: card.notifData ? card.notifData.summary : ""
    readonly property string body: card.notifData ? card.notifData.body : ""
    readonly property string appIcon: card.notifData ? card.notifData.appIcon : ""
    readonly property string image: card.notifData ? card.notifData.image : ""
    readonly property int urgency: card.notifData ? card.notifData.urgency : NotificationUrgency.Normal
    readonly property int notifId: card.notifData ? card.notifData.notifId : -1
    readonly property var _liveActions: card.notifData ? card.notifData.actions : []

    readonly property var labeledActions: Array.from(_liveActions).filter(action => action.text.trim().length > 0)

    readonly property bool _critical: card.urgency === NotificationUrgency.Critical
    readonly property bool _low: card.urgency === NotificationUrgency.Low

    readonly property color _fg: BarRoles.notifSurfaceFg

    property bool expanded: false

    width: Design.notifPopupWidth
    implicitHeight: Math.max(Design.notifImageSize, contentColumn.implicitHeight) + Design.spacingSm * 2
    height: card.implicitHeight

    NotifFrame {
        anchors.fill: parent
        accent: card._critical ? Colours.error : AppearanceStyle.questAccent("notifications")
    }
    HoverHandler { id: hover }
    // A completion can arrive minutes before the next input. Keep the
    // same card alive so resume never replays history or the sound.
    readonly property bool holding: hover.hovered || gestureArea.pressed
        || (NotifServer.desktopIdle && card.notifData?.notification?.hints["x-atlas-codex-completion"] === true)
    onHoldingChanged: holding ? _pauseDismissTimer() : _startDismissTimer()
    // ── The one card-level gesture hit area (Pattern 3) ──────────────────
    MouseArea {
        id: gestureArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        preventStealing: true

        property real _startY: 0
        property bool expandedByDrag: false

        drag.target: card
        drag.axis: Drag.XAxis

        onPressed: event => {
            gestureArea._startY = event.y;
            gestureArea.expandedByDrag = false;
            if (event.button === Qt.MiddleButton)
                NotifServer.dismiss(card.notifId);
        }
        onReleased: event => {
            if (Math.abs(card.x) < card.width * Design.notifDismissThresholdFraction)
                card.x = 0;
            else
                NotifServer.dismiss(card.notifId);
        }
        onCanceled: card.x = 0
        onPositionChanged: event => {
            if (gestureArea.pressed) {
                var diffY = event.y - gestureArea._startY;
                if (Math.abs(diffY) > Design.notifExpandThresholdPx) {
                    gestureArea.expandedByDrag = true;
                    card.expanded = diffY > 0;
                }
            }
        }
        onClicked: event => {
            if (event.button !== Qt.LeftButton || gestureArea.expandedByDrag)
                return;
            const action = Array.from(card._liveActions).find(action => action.identifier === "default");
            if (action) action.invoke();
            else card.expanded = !card.expanded;
        }
    }

    Item {
        id: contentArea
        anchors.fill: parent
        anchors.margins: Design.spacingSm

        Row {
            id: controls
            anchors.right: parent.right
            SurfaceAction { width: 26; height: 28; glyph: card.expanded ? "expand_less" : "expand_more"; hint: card.expanded ? "Collapse" : "Expand"; onClicked: card.expanded = !card.expanded }
            SurfaceAction { width: 26; height: 28; glyph: "close"; hint: "Dismiss"; onClicked: NotifServer.dismiss(card.notifId) }
        }
        // ── Icon slot — D-19-12's full four-tier fallback chain: image
        //    hint -> named app_icon via the icon theme -> desktop-entry
        //    icon (via the toolkit's own DesktopEntries resolver, never
        //    hand-rolled desktop-file parsing) -> generic Material Symbols
        //    bell glyph. Every tier renders inside the SAME
        //    notifImageSize slot, never a blank slot, never a card that
        //    changes width. ─────────────────────────────────────────────
        Item {
            id: iconSlot
            anchors.left: parent.left
            anchors.top: parent.top
            width: Design.notifImageSize
            height: Design.notifImageSize

            // ── GATE-02 gap-closure fix (missing-texture icon) ────────────
            // ROOT CAUSE: `Quickshell.iconPath(name, "")` was trusted to
            // return an empty string whenever `name` cannot be resolved.
            // Live-diagnosed: it does not always. `gaming-mode-toggle.sh`'s
            // own `notify-send -i input-gaming ...` sends an app_icon that
            // is not present in the installed icon theme, and Qt's own
            // icon-theme resolution machinery was observed (WARN in
            // ~/.cache/quickshell.log: "Could not load icon "input-gaming"
            // at size QSize(100, 100) from request") to still hand back
            // SOME resolvable path — very likely a generic "missing icon"
            // placeholder pixmap baked in by the theme/Qt's own fallback,
            // which then reports a perfectly normal `Image.status: Ready`
            // and renders as a literal broken-texture glyph, not a QML
            // load failure `visible: length > 0` could ever catch.
            // `Quickshell.hasThemeIcon(name)` (same API family, confirmed
            // present in this build's qmltypes) is the actual existence
            // check — resolution is now gated on THAT, not on whichever
            // string `iconPath()` happens to hand back for a name that
            // does not exist. This applies to both icon-theme tiers (2:
            // app_icon, 3: desktop-entry icon); tier 1 (the image hint,
            // always a raw file path, never an icon-theme lookup) instead
            // gates on the Image element's own `status`, since a missing
            // FILE genuinely does report `Image.Error` with nothing
            // rendered — no icon-theme fallback machinery is in that path
            // to disguise the failure.
            //
            // CORRECTED — the first version of this fix gated every
            // app_icon/desktop-entry-icon through `hasThemeIcon()`
            // unconditionally, which is itself a regression:
            // `app_icon` per the freedesktop spec can ALSO be a file path
            // or URI (this repo's own real example: kitty sets it to
            // `/usr/lib/kitty/logo/kitty.png`), which `hasThemeIcon()`
            // correctly reports `false` for since it is not a theme
            // lookup at all — the unconditional guard silently rejected a
            // perfectly valid icon. `_looksLikeThemeName()` is the
            // corrected trust boundary: only a bare name (no path
            // separator, no URI scheme) goes through `hasThemeIcon()`; a
            // path/URI-shaped value is trusted to `iconPath()` directly,
            // with the Image element's own `status` as the runtime
            // safety net. ─────────────────────────────────────────────
            function _looksLikeThemeName(name) {
                return name.indexOf("/") === -1 && name.indexOf("://") === -1;
            }
            readonly property string _appIconResolved: (card.appIcon.length > 0 && (!iconSlot._looksLikeThemeName(card.appIcon) || Quickshell.hasThemeIcon(card.appIcon))) ? Quickshell.iconPath(card.appIcon, "") : ""
            readonly property string _desktopEntryIconName: {
                var de = card.notifData && card.notifData.notification ? card.notifData.notification.desktopEntry : "";
                if (!de || de.length === 0)
                    return "";
                var entry = DesktopEntries.byId(de);
                return entry ? entry.icon : "";
            }
            readonly property string _desktopIconResolved: (iconSlot._desktopEntryIconName.length > 0 && (!iconSlot._looksLikeThemeName(iconSlot._desktopEntryIconName) || Quickshell.hasThemeIcon(iconSlot._desktopEntryIconName))) ? Quickshell.iconPath(iconSlot._desktopEntryIconName, "") : ""

            // GATE-02 gap-closure fix (round 5 — restored "picture"
            // feature, mirroring NotifGroup.qml's own identical round-5
            // treatment for the centre's rows). Tier 1 (the image hint,
            // `card.image`) is now shown large and rounded-square-cropped
            // via the SAME `MultiEffect`+mask-`Rectangle` technique already
            // proven in `dashboard/MediaTab.qml`'s circular album-art crop
            // (a rounded square here instead of a circle) — not a plain
            // `fillMode: PreserveAspectFit` render as before. `notifImage`
            // itself is now the invisible pixel source the mask reads from,
            // never painted directly (see MediaTab.qml's own note on why
            // painting it too would double-draw an unmasked square under
            // the masked one). Tiers 2-4 (app icon, desktop-entry icon,
            // generic glyph) are unchanged in size/position/order — this
            // is a presentation layer over the same resolve chain, not a
            // new fallback rule.
            // GATE-02 gap-closure (round 9 — "script notifications have
            // a missing texture for an icon"). `notify-send -i <name>`
            // does NOT populate `appIcon`: Quickshell surfaces a
            // themed icon hint through the `image` property as an
            // `image://icon/<name>` PROVIDER URI (confirmed against
            // the persisted history — every theme-apply/stress-test
            // entry records appIcon:"" and image:"image://icon/...").
            // Round 5's picture feature then treated that icon as a
            // Caelestia-style photo thumbnail: PreserveAspectCrop'd
            // and mask-cropped to a rounded square. An icon-theme SVG
            // carries transparent padding, so cropping it to a square
            // and scaling it up renders as a near-empty box — the
            // reported missing texture — and because appIcon and
            // desktopEntry are both empty for these senders, the
            // corner badge had no source either, so nothing else drew.
            // An `image://icon/` URI is an ICON, not a picture, and is
            // routed to the icon tier below (PreserveAspectFit,
            // unmasked, no badge). A real image hint — file path, data
            // URI, or the image-data pixmap — is untouched and still
            // gets the full picture treatment.
            readonly property bool _imageIsThemeIcon: card.image.startsWith("image://icon/")
            readonly property string _pictureSrc: (card.image.length > 0 && !iconSlot._imageIsThemeIcon) ? card.image : ""
            readonly property string _iconFromImageHint: iconSlot._imageIsThemeIcon ? card.image : ""
            // The icon tier now has a fourth source ahead of the glyph:
            // an explicit appIcon wins, then a desktop-entry icon, then
            // the themed hint rerouted out of the picture tier above.
            readonly property string _iconTierSrc: iconSlot._appIconResolved.length > 0 ? iconSlot._appIconResolved
                : (iconSlot._desktopIconResolved.length > 0 ? iconSlot._desktopIconResolved : iconSlot._iconFromImageHint)

            Image {
                id: appIconImage
                anchors.fill: parent
                visible: iconSlot._iconTierSrc.length > 0 && status !== Image.Error
                source: (iconSlot._iconTierSrc.length > 0) ? iconSlot._iconTierSrc : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
            Image {
                id: desktopIconImage
                anchors.fill: parent
                visible: !appIconImage.visible && iconSlot._desktopIconResolved.length > 0 && status !== Image.Error
                source: (!appIconImage.visible && iconSlot._desktopIconResolved.length > 0) ? iconSlot._desktopIconResolved : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
            // GATE-02 gap-closure fix (round 4, item 1) — the ONLY urgency-
            // dependent difference anywhere on this card now lives here:
            // the fallback glyph (shown only when none of the three real
            // tiers above resolved) is a danger/warning icon for critical
            // urgency instead of the generic bell, tinted BarRoles.danger
            // so it still reads as an urgency marker without touching the
            // card's own chrome. A real app-supplied icon/image for a
            // critical notification is left exactly as sent — this only
            // replaces what would otherwise be a blank "notifications"
            // bell, per the user's own "swap exactly there" instruction.
            ShellText {
                anchors.centerIn: parent
                visible: !appIconImage.visible && !desktopIconImage.visible
                symbol: card._critical ? "error" : "notifications"
                font.pixelSize: Design.iconSizeMd
                textFormat: Text.PlainText
                color: card._critical ? BarRoles.danger : card._fg
            }

            // ── Ring progress (D-19-09) — a `hints.value` notification
            //    draws a PathAngleArc ring over the icon slot. Track
            //    `BarRoles.capsuleTrack`, fill `BarRoles.accent`, stroke
            //    `notifRingStrokeWidth` — the exact Dial.qml mechanism
            //    ("Don't Hand-Roll": native Shape geometry, never a raster
            //    Canvas redrawn every frame), sized down to this card's
            //    icon slot instead of a dashboard dial's diameter.
            //    Sender-supplied and CLAMPED into 0..100 on the same
            //    binding chain as the sweep computation, before any
            //    geometry is computed — an unclamped huge number from an
            //    arbitrary session process is a resource-exhaustion path,
            //    not just a rendering artefact (T-19-12). ───────────────
            readonly property var _hints: card.notifData && card.notifData.notification ? card.notifData.notification.hints : ({})
            readonly property bool _hasProgress: iconSlot._hints && iconSlot._hints.value !== undefined && iconSlot._hints.value !== null
            readonly property real _rawProgress: iconSlot._hasProgress ? Number(iconSlot._hints.value) : 0
            readonly property real _clampedProgress: Math.max(0, Math.min(100, isNaN(iconSlot._rawProgress) ? 0 : iconSlot._rawProgress))

            Shape {
                id: ringShape
                anchors.fill: parent
                visible: iconSlot._hasProgress
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: Design.notifRingStrokeWidth
                    strokeColor: BarRoles.capsuleTrack
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: ringShape.width / 2
                        centerY: ringShape.height / 2
                        radiusX: (Design.notifImageSize - Design.notifRingStrokeWidth) / 2
                        radiusY: (Design.notifImageSize - Design.notifRingStrokeWidth) / 2
                        startAngle: 0
                        sweepAngle: 360
                        moveToStart: true
                    }
                }
                ShapePath {
                    strokeWidth: Design.notifRingStrokeWidth
                    strokeColor: BarRoles.accent
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: ringShape.width / 2
                        centerY: ringShape.height / 2
                        radiusX: (Design.notifImageSize - Design.notifRingStrokeWidth) / 2
                        radiusY: (Design.notifImageSize - Design.notifRingStrokeWidth) / 2
                        startAngle: -90
                        sweepAngle: 360 * (iconSlot._clampedProgress / 100)
                        moveToStart: true
                    }
                }
            }
        }

        Column {
            id: contentColumn
            anchors.left: iconSlot.right
            anchors.leftMargin: Design.spacingSm
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: Design.spacingXs

            ShellText {
                id: summaryText
                width: Math.max(1, parent.width - controls.width - Design.spacingXs)
                text: card.summary
                // T-19-01 — pinned plain text, sender-controlled string.
                // Titles never carry markdown in this design.
                textFormat: Text.PlainText
                elide: Text.ElideRight
                // GATE-02 gap-closure (round 7, item 2). Compact stays at
                // one elided line exactly as 19-UI-SPEC.md's N1/long-text
                // rule requires ("Summary elides right at one line
                // (compact)") — the spec deliberately says nothing about
                // the EXPANDED state, and a long title chopped mid-word
                // while the card is deliberately opened to show more is
                // the same "long content looks weird" complaint the body
                // clamp below answers. Two lines expanded, still elided
                // past that so a pathological title cannot grow the card.
                wrapMode: card.expanded ? Text.Wrap : Text.NoWrap
                maximumLineCount: card.expanded ? 2 : 1
                font.pixelSize: Design.fontBody
                heading: true
                font.weight: Design.weightEmphasis
                color: card._fg
            }
            Image {
                width: parent.width
                height: Math.min(132, implicitHeight)
                sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
                source: card.expanded ? iconSlot._pictureSrc : ""
                visible: status === Image.Ready
                asynchronous: true
                cache: false
                fillMode: Image.PreserveAspectFit
                horizontalAlignment: Image.AlignLeft
            }
            Flickable {
                width: parent.width
                visible: card.body.length > 0
                height: Math.min(bodyText.implicitHeight, Math.max(60, (card.Window.window?.screen?.height ?? 720) * .3))
                contentHeight: bodyText.implicitHeight
                clip: true
                interactive: card.expanded && contentHeight > height
                boundsBehavior: Flickable.StopAtBounds
                ShellText {
                    id: bodyText
                    width: contentColumn.width
                    visible: card.body.length > 0
                    // T-19-10 — the allowlist filter runs BEFORE MarkdownText
                    // ever sees the sender's string; only bold/italic/link
                    // constructs the filter re-permitted can render as
                    // anything other than literal escaped text.
                    // GATE-02 round 13 — long body text ran to the card's edge
                    // with no ellipsis. MEASURED off a grim capture of a live
                    // popup rather than eyeballed:
                    //   contentArea insets spacingMd (16) all round, so this
                    //   column's right edge sits at x=414 of the 430px card.
                    //   summary text ended at x=408 — inside its own bounds,
                    //   eliding correctly, 21px clear of the card edge.
                    //   body text ended at x=427 — THIRTEEN PIXELS PAST its own
                    //   right edge, overflowing into the card's margin and
                    //   stopping only where the card clipped it, 2px off the rim.
                    //
                    // The two differ in exactly one property: `textFormat`. Qt
                    // does not apply `elide` to rich text, so as MarkdownText
                    // this line ignored its width entirely and was merely
                    // clipped — which is why it had no "…" while the PlainText
                    // summary directly above it did.
                    //
                    // Compact renders the RAW body as PlainText: elide works,
                    // the ellipsis appears, and every character is shown
                    // literally — the same sender-controlled-string posture
                    // T-19-01 already pins the summary to, and strictly safer
                    // than markup interpretation. Markdown is not lost, it is
                    // deferred: the expanded state below still renders the
                    // allowlist-filtered MarkdownText with links and emphasis,
                    // which is the state that can actually show them. A
                    // one-line preview is no place for a hyperlink anyway.
                    text: card.expanded ? NotifMarkdown.filter(card.body) : card.body
                    textFormat: card.expanded ? Text.MarkdownText : Text.PlainText
                    wrapMode: card.expanded ? Text.Wrap : Text.NoWrap
                    elide: Text.ElideRight
                    maximumLineCount: card.expanded ? 2147483647 : 1
                    font.pixelSize: Design.fontBody
                    color: card._fg
                    linkColor: BarRoles.accent

                    onLinkActivated: link => {
                        card._pendingLinkUrl = link;
                        card._linkConfirmVisible = true;
                    }
                    // Drives the dwell timer directly off the signal's own
                    // value rather than a separate onChanged handler on
                    // `_hoveredLinkUrl` — `linkHovered` already carries an
                    // empty string the moment the pointer leaves a link, so
                    // there is exactly one place this state transitions.
                    onLinkHovered: link => {
                        card._hoveredLinkUrl = link;
                        if (link.length > 0) {
                            linkDwellTimer.restart();
                        } else {
                            linkDwellTimer.stop();
                            card._linkDwellElapsed = false;
                        }
                    }
                }

            }

            // ── D-19-40's link-open confirmation — "Open link?" plus a
            //    confirm/cancel pair in the existing capsule pill
            //    language, anchored under the body text carrying the
            //    link. Clicking a link never opens it immediately (T-19-11
            //    — any process on the session bus can send a notification,
            //    so an unconfirmed click is a one-click launcher for a
            //    sender-chosen URL). ─────────────────────────────────────
            Rectangle {
                id: linkConfirmPill
                visible: card._linkConfirmVisible
                width: parent.width
                radius: Design.barCapsuleRadius
                color: BarRoles.capsule
                implicitHeight: confirmRow.implicitHeight + Design.spacingXs * 2

                Row {
                    id: confirmRow
                    anchors.centerIn: parent
                    spacing: Design.spacingSm

                    ShellText {
                        text: qsTr("Open link?")
                        textFormat: Text.PlainText
                        font.pixelSize: Design.fontLabel
                        color: BarRoles.capsuleFg
                    }
                    ShellText {
                        text: qsTr("Yes")
                        textFormat: Text.PlainText
                        font.pixelSize: Design.fontLabel
                        font.weight: Design.weightEmphasis
                        color: BarRoles.accent

                        TapHandler {
                            onTapped: {
                                AppLaunch.openUrl(card._pendingLinkUrl);
                                card._linkConfirmVisible = false;
                            }
                        }
                    }
                    ShellText {
                        text: qsTr("Cancel")
                        textFormat: Text.PlainText
                        font.pixelSize: Design.fontLabel
                        color: BarRoles.capsuleFg

                        TapHandler {
                            onTapped: card._linkConfirmVisible = false;
                        }
                    }
                }
            }

            // ── D-19-05 expanded state — action buttons + the always-
            //    appended "copy body" action. Never shown compact. ───────
            Flow {
                id: actionsRow
                visible: card.expanded && (card.labeledActions.length > 0 || card.body.length > 0)
                width: parent.width
                spacing: Design.spacingSm

                Repeater {
                    model: card.labeledActions

                    Rectangle {
                        id: actionChip
                        required property var modelData
                        radius: Design.barCapsuleRadius
                        color: BarRoles.capsule
                        implicitWidth: Math.min(actionsRow.width, actionLabel.implicitWidth + Design.spacingSm * 2)
                        implicitHeight: actionLabel.implicitHeight + Design.spacingXs * 2

                        ShellText {
                            id: actionLabel
                            width: parent.width - Design.spacingSm * 2
                            elide: Text.ElideRight
                            anchors.centerIn: parent
                            text: actionChip.modelData.text
                            textFormat: Text.PlainText
                            font.pixelSize: Design.fontLabel
                            color: BarRoles.capsuleFg
                        }
                        TapHandler {
                            onTapped: actionChip.modelData.invoke()
                        }
                    }
                }

                Rectangle {
                    id: copyBodyChip
                    visible: card.body.length > 0
                    radius: Design.barCapsuleRadius
                    color: BarRoles.capsule
                    implicitWidth: copyLabel.implicitWidth + Design.spacingSm * 2
                    implicitHeight: copyLabel.implicitHeight + Design.spacingXs * 2

                    ShellText {
                        id: copyLabel
                        anchors.centerIn: parent
                        text: qsTr("Copy")
                        textFormat: Text.PlainText
                        font.pixelSize: Design.fontLabel
                        color: BarRoles.capsuleFg
                    }
                    TapHandler {
                        onTapped: copyBodyProcess.running = true
                    }
                }
            }
        }
    }

    Process {
        id: copyBodyProcess
        running: false
        command: ["wl-copy", card.body]
    }

    // ── D-19-04/D-19-06/D-19-08 dismiss timer state machine ──────────────
    // `_critical` (never starts, no exemption from the height clamp
    // elsewhere) excludes itself from `_fullDismissMs` here — the single
    // place the timer's own running condition is derived.
    // quick-260821-6z1 Task 9 (D-01 bundle 2/D-02): the two non-critical
    // windows are now Prefs-backed (Design.notifPopupTimeoutMs/
    // notifLowPriorityTimeoutMs), keeping 5000/3000 as their fallback
    // defaults. `-1` for critical stays a structural literal, never
    // Prefs-backed — it is a correctness guarantee (critical notifications
    // never auto-dismiss), not an operator preference, and the
    // NotificationsPage InfoRow beside the two timeout rows says so.
    readonly property int _fullDismissMs: {
        const timeout = card.notifData?.expireTimeout ?? -1;
        if (card._critical || timeout === 0) return 0;
        return timeout > 0 ? timeout
            : card._low ? Design.notifLowPriorityTimeoutMs : Design.notifPopupTimeoutMs;
    }

    property int _remainingMs: 0
    property real _resumeEpoch: 0

    Timer {
        id: dismissTimer
        onTriggered: {
            if (card._fullDismissMs > 0 && !card.holding)
                NotifServer.dismiss(card.notifId);
        }
    }

    function _startDismissTimer() {
        if (!card.notifData || !card.notifData.popup || card.holding || card._fullDismissMs <= 0) {
            dismissTimer.stop();
            return;
        }
        card._resumeEpoch = Date.now();
        dismissTimer.interval = Math.max(1, card._remainingMs);
        dismissTimer.restart();
    }
    function _pauseDismissTimer() {
        if (!dismissTimer.running) return;
        const elapsed = Math.max(0, Date.now() - card._resumeEpoch);
        card._remainingMs = Math.max(1, card._remainingMs - elapsed);
        dismissTimer.stop();
    }
    function _resetDismissTimer() {
        card._remainingMs = card._fullDismissMs;
        card._startDismissTimer();
    }

    onNotifDataChanged: Qt.callLater(card._resetDismissTimer)
    on_FullDismissMsChanged: Qt.callLater(card._resetDismissTimer)

    Connections {
        target: card.notifData
        function onPopupChanged() { if (!card.notifData.popup) dismissTimer.stop(); }
        function onSummaryChanged() { Qt.callLater(card._resetDismissTimer); }
        function onBodyChanged() { Qt.callLater(card._resetDismissTimer); }
        function onActionsChanged() { Qt.callLater(card._resetDismissTimer); }
    }

    // ── D-19-40 link hover tooltip — reuses `BarTooltip.qml`'s exact
    //    chrome directly (imported from `../bar`, instantiated here, never
    //    a new registered type — the acceptance criterion this satisfies
    //    is "no new tooltip type is added to any qmldir"). `vertical:
    //    true` pins it to the right edge at the link's own vertical
    //    position, matching how every notification surface already sits
    //    near the right edge; `hostClearance` reuses BarTooltipHost's own
    //    float-vs-reserve discriminator so it clears this floating
    //    window's own width rather than landing under the card. ─────────
    property string _hoveredLinkUrl: ""
    property bool _linkConfirmVisible: false
    property string _pendingLinkUrl: ""
    property real _linkPublishedY: 0
    property bool _linkDwellElapsed: false

    readonly property real _hostClearance: {
        var win = QsWindow.window;
        if (!win || !win.margins)
            return 0;
        if (win.exclusiveZone && win.exclusiveZone > 0)
            return 0;
        return win.margins.right + win.width;
    }

    Timer {
        id: linkDwellTimer
        interval: Design.tooltipDelayMs
        repeat: false
        onTriggered: {
            var win = QsWindow.window;
            var originY = (win && win.margins) ? win.margins.top : 0;
            var scenePos = bodyText.mapToItem(null, 0, bodyText.height / 2);
            card._linkPublishedY = scenePos.y + originY;
            card._linkDwellElapsed = true;
        }
    }

    LazyLoader {
        active: card._linkDwellElapsed && card._hoveredLinkUrl.length > 0

        BarTooltip {
            text: card._hoveredLinkUrl
            vertical: true
            triggerCentre: card._linkPublishedY
            hostClearance: card._hostClearance
            tipId: "notif-link-" + card.notifId
        }
    }
}
