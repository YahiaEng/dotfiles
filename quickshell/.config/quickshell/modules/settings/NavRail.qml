// modules/settings/NavRail.qml — scrollable Repeater over
// PageRegistry.pages (RESEARCH.md pattern #3, Caelestia's NavLocations).
// Group labels share the category boundaries used to shape the first and last rows.
//
// ── Search (quick-260821-6z1 Task 3, D-06/F-01/R-4) — a TextField pinned
//    above the page-list Flickable, backed by `sState.searchText`.
//    Two separate Columns share the Flickable's content area, toggled by
//    `visible` on whether `searchText` is empty — the page-list Column
//    (unchanged) and a search-results Column driven by
//    `sState.searchResults` (RowIndex.qml's matches). This achieves the
//    same "switch what the rail shows" behaviour the plan describes as a
//    model swap, without forcing one delegate to branch between two
//    entirely different data shapes (nav entries carry icon/category;
//    search rows carry pageIdx/section/keywords). A result delegate shows
//    the row's own label with its PAGE's label as secondary text, and
//    clicking it calls `sState.selectSearchResult(row)` — which sets the
//    jump key, clears the search text, and navigates, all in one place
//    (SettingsState.qml). The TextField is a QQC2 control in colour-lint's
//    blind spot (§6.1) — Q-1/Q-5 from <qqc2_contract> apply: background
//    and text colours are explicit `Colours.*`, never inherited from the
//    Qt style, and the background is never anchored to the Control's own
//    geometry.
import QtQuick
import QtQuick.Controls
import "../"
import "../dashboard"

Item {
    id: root

    signal destinationChosen()
    property int selectedResult: 0
    function focusSearch() { searchField.forceActiveFocus(); searchField.selectAll(); }
    required property SettingsState sState

    Rectangle {
        anchors.fill: parent
        color: Colours.surface
    }

    Column {
        id: railColumn
        anchors.fill: parent
        anchors.margins: Design.spacingSm
        spacing: Design.spacingSm

        TextField {
            renderType: Design.shellTextRenderType
            id: searchField
            width: parent.width
            placeholderText: "Search settings"
            onTextChanged: { root.selectedResult = 0; root.sState.searchText = text; }
            Keys.onDownPressed: event => {
                event.accepted = !!text && root.sState.searchResults.length > 0;
                if (event.accepted) root.selectedResult = Math.min(root.sState.searchResults.length - 1, root.selectedResult + 1);
            }
            Keys.onUpPressed: event => {
                event.accepted = !!text && root.sState.searchResults.length > 0;
                if (event.accepted) root.selectedResult = Math.max(0, root.selectedResult - 1);
            }
            onAccepted: {
                const result = root.sState.searchResults[root.selectedResult];
                if (result) { root.sState.selectSearchResult(result); root.destinationChosen(); }
            }
            font.pixelSize: Design.settingsFontRow
            color: Colours.onSurface
            placeholderTextColor: Colours.onSurfaceVariant
            leftPadding: Design.spacingMd
            rightPadding: Design.spacingMd
            topPadding: Design.spacingSm
            bottomPadding: Design.spacingSm

            // Q-1 — explicit background, never inherited from the Qt
            // style. Q-5 — the background is sized from the Control's
            // own `implicitWidth`/`implicitHeight` via padding, never
            // anchored against `searchField`'s own geometry.
            background: Rectangle {
                implicitHeight: 48
                radius: 12
                color: Colours.surfaceVariant
                border.width: 1
                border.color: Colours.outline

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

        // ── Fix WR-01 (quick-260821-6z1 code review) — the field used to
        //    be `text: root.sState.searchText` PLUS the write-back above,
        //    a one-way binding + manual write-back combo. Per QML binding
        //    semantics, `TextInput`'s own internal `setText()` on the
        //    user's FIRST keystroke is itself a property WRITE, and any
        //    write to a property currently holding a declarative binding
        //    destroys that binding — from that point on `searchField.text`
        //    was a plain unbound property that never tracked
        //    `sState.searchText` again. `SettingsState.selectSearchResult()`
        //    clears `searchText` to close the result list after a click,
        //    and every OTHER consumer (`pageColumn.visible`,
        //    `flick.contentHeight`, `searchColumn`) is a genuine live
        //    binding and correctly reverted — only this field's own
        //    displayed text stayed stale. Fixed by driving the field
        //    IMPERATIVELY from `sState.searchText` changes instead of a
        //    declarative `text:` binding: `onTextChanged` above still
        //    propagates the user's own typing up to `sState` exactly as
        //    before, and this `Connections` block propagates DOWN
        //    whenever `sState.searchText` changes for a reason other than
        //    this field's own typing (a search-result click, or any
        //    future non-typing writer). The `!==` guard makes the two
        //    directions idempotent — no infinite ping-pong, since setting
        //    a QML property to its own current value never re-fires the
        //    change signal.
        Connections {
            target: root.sState
            function onSearchTextChanged() {
                if (searchField.text !== root.sState.searchText)
                    searchField.text = root.sState.searchText;
            }
        }

        // QML anchors resolve only against a parent or a SIBLING. The bar
        // therefore cannot live at rail level and anchor to a Flickable
        // nested inside this Column — measured, not assumed: that shape
        // logged "Cannot anchor to an item that isn't a parent or sibling"
        // and rendered nothing. This host Item exists purely to give the bar
        // and the Flickable a common parent. The bar must also stay OUT of
        // the Flickable itself, whose default property appends Item children
        // to the scrolled contentItem.
        Item {
            id: flickHost
            width: parent.width
            height: parent.height - searchField.height - railColumn.spacing

        Flickable {
            id: flick
            anchors.fill: parent
            contentHeight: root.sState.searchText.length > 0 ? searchColumn.implicitHeight : pageColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // A bare Flickable takes the wheel through its own default
            // handling, which moves in coarse content-relative jumps and is
            // what made this rail feel steppy. A WheelHandler with an explicit
            // pixel step and a Behavior on contentY turns each notch into a
            // fixed, animated glide instead.
            flickDeceleration: 4000
            maximumFlickVelocity: 3500

            Behavior on contentY {
                enabled: Motion.motionEnabled && !flick.dragging && !flick.flicking
                NumberAnimation {
                    duration: Motion.standardDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Motion.standardEasing
                }
            }

            Column {
                id: pageColumn
                visible: root.sState.searchText.length === 0
                width: flick.width
                spacing: Design.spacingXs

                Repeater {
                    model: PageRegistry.pages

                    // ROLE-01/260828-nav: the delegate is an Item WRAPPER, not
                    // the row Rectangle itself, purely so a category boundary
                    // can add top margin. A Column gives every child the same
                    // `spacing`; the extra gap that separates one category
                    // from the next has to come from the item's own height,
                    // with the visible row anchored to its bottom.
                    delegate: Item {
                        id: navSlot

                        required property var modelData
                        required property int index

                        readonly property bool isCurrentPage: root.sState.currentPageIdx === index
                        readonly property bool isCategoryStart: index === 0 || PageRegistry.pages[index - 1].category !== modelData.category
                        readonly property bool isCategoryEnd: index === PageRegistry.pages.length - 1 || PageRegistry.pages[index + 1].category !== modelData.category

                        width: pageColumn.width
                        height: navItem.height + (isCategoryStart ? groupLabel.implicitHeight + 2 * Design.spacingSm : 0)

                        ShellText {
                            id: groupLabel
                            visible: navSlot.isCategoryStart
                            anchors.left: parent.left
                            anchors.leftMargin: Design.spacingMd
                            anchors.bottom: navItem.top
                            anchors.bottomMargin: Design.spacingSm
                            text: PageRegistry.categoryLabels[navSlot.modelData.category]
                            font.pixelSize: Design.settingsFontSub
                            font.weight: Design.weightEmphasis
                            color: Colours.onSurfaceVariant
                            Accessible.role: Accessible.Heading
                        }

                    Rectangle {
                        id: navItem

                        readonly property bool isCurrentPage: navSlot.isCurrentPage
                        readonly property bool isCategoryStart: navSlot.isCategoryStart
                        readonly property bool isCategoryEnd: navSlot.isCategoryEnd
                        readonly property var modelData: navSlot.modelData

                        anchors.bottom: parent.bottom
                        width: parent.width
                        // 56 -> 72: the row carries two lines of text now
                        // (label + description) at the settings scale, where
                        // it used to carry one at the shell scale.
                        height: 72
                        // Was `Qt.alpha(Colours.secondaryContainer, 0)` for
                        // every unselected row — i.e. fully transparent, which
                        // is why the corner-radius grouping below has been
                        // invisible since it was written: a radius needs a fill
                        // to be seen. The tonal ladder that makes a real filled
                        // pill possible only arrived in quick task 260828-u0r.
                        color: isCurrentPage ? Colours.secondaryContainer
                             : navMouseArea.containsMouse ? Colours.surfaceContainerHighest
                             : Colours.surfaceContainerHigh

                        topLeftRadius: isCurrentPage ? 20 : (isCategoryStart ? 16 : 4)
                        topRightRadius: navItem.topLeftRadius
                        bottomLeftRadius: isCurrentPage ? 20 : (isCategoryEnd ? 16 : 4)
                        bottomRightRadius: navItem.bottomLeftRadius

                        // quick-260821-swp (R-2): corner radius is spatial
                        // (shape) — retargeted onto spatial-move.
                        Behavior on topLeftRadius {
                            enabled: Motion.motionEnabled
                            NumberAnimation {
                                duration: Motion.spatialMoveDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Motion.spatialMoveEasing
                            }
                        }
                        Behavior on bottomLeftRadius {
                            enabled: Motion.motionEnabled
                            NumberAnimation {
                                duration: Motion.spatialMoveDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Motion.spatialMoveEasing
                            }
                        }
                        Behavior on color {
                            enabled: Motion.motionEnabled
                            ColorAnimation {
                                duration: Motion.colourDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Motion.colourEasing
                            }
                        }

                        // ── icon + label + description (quick task
                        //    260825-v3u round 4) ─────────────────────────
                        // `description` has been in PageRegistry since the
                        // window was built, but it only ever surfaced as a
                        // HOVER TOOLTIP. Caelestia's nav row shows it inline
                        // under the label (navpane/NavLocations.qml), and at
                        // a 597px rail carrying one short label per row there
                        // was a lot of nothing to the right of "Audio". The
                        // tooltip that used to carry this text is removed
                        // rather than kept alongside — the same string in two
                        // places, one of which you have to hover to find.
                        Row {
                            id: navRow
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: Design.spacingMd
                            anchors.rightMargin: Design.spacingMd
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Design.spacingMd

                            // Circular icon chip, matching Caelestia's
                            // NavLocations (a StyledRect at rounding.full
                            // filled m3primary when current, m3secondaryContainer
                            // otherwise). Gives the rail its second grouping
                            // cue and a much stronger selected state than a
                            // bare glyph colour change.
                            Rectangle {
                                id: navIconChip
                                anchors.verticalCenter: parent.verticalCenter
                                width: Design.settingsIconSize * 2
                                height: width
                                radius: width / 2
                                color: navItem.isCurrentPage ? Colours.primary : Colours.secondaryContainer

                                Behavior on color {
                                    enabled: Motion.motionEnabled
                                    ColorAnimation {
                                        duration: Motion.colourDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Motion.colourEasing
                                    }
                                }

                                ShellText {
                                    id: navIcon
                                    anchors.centerIn: parent
                                    font.family: Design.symbolFontFamily
                                    font.pixelSize: Design.settingsIconSize
                                    text: navItem.modelData.icon
                                    color: navItem.isCurrentPage ? Colours.onPrimary : Colours.onSecondaryContainer
                                }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                // Explicit width so both lines can elide: a
                                // Row gives its children their implicit width,
                                // under which `elide` never fires and a long
                                // description would push past the rail edge.
                                width: Math.max(0, navRow.width - navIconChip.width - navRow.spacing)
                                spacing: 0

                                ShellText {
                                    text: navItem.modelData.label
                                    font.pixelSize: Design.settingsFontRow
                                    font.weight: navItem.isCurrentPage ? Design.weightEmphasis : Design.weightBody
                                    color: navItem.isCurrentPage ? Colours.onSecondaryContainer : Colours.onSurface
                                    elide: Text.ElideRight
                                    width: parent.width
                                }
                                ShellText {
                                    text: navItem.modelData.description
                                    font.pixelSize: Design.settingsFontSub
                                    color: navItem.isCurrentPage ? Colours.onSecondaryContainer : Colours.onSurfaceVariant
                                    elide: Text.ElideRight
                                    width: parent.width
                                }
                            }
                        }

                        MouseArea {
                            id: navMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: { root.sState.goToPage(navSlot.index); root.destinationChosen(); }
                        }

                    }
                    }
                }
            }

            Column {
                id: searchColumn
                visible: root.sState.searchText.length > 0
                width: flick.width
                spacing: Design.spacingXs

                Repeater {
                    model: root.sState.searchResults

                    delegate: Rectangle {
                        id: resultItem
                        required property int index

                        required property var modelData

                        width: searchColumn.width
                        height: 56
                        radius: 12
                        color: "transparent"
                        border.width: 2
                        border.color: resultHover.containsMouse || (searchField.activeFocus && index === root.selectedResult) ? Colours.primary : Qt.alpha(Colours.primary, 0)

                        Behavior on border.color {
                            enabled: Motion.motionEnabled
                            ColorAnimation {
                                duration: Motion.colourDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Motion.colourEasing
                            }
                        }

                        Column {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: Design.spacingMd
                            anchors.rightMargin: Design.spacingMd
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            ShellText {
                                text: resultItem.modelData.label
                                font.pixelSize: Design.settingsFontRow
                                color: Colours.onSurface
                                elide: Text.ElideRight
                                width: parent.width
                            }
                            ShellText {
                                text: (PageRegistry.pages[resultItem.modelData.pageIdx] ? PageRegistry.pages[resultItem.modelData.pageIdx].label : "")
                                font.pixelSize: Design.settingsFontSub
                                color: Colours.onSurfaceVariant
                                elide: Text.ElideRight
                                width: parent.width
                            }
                        }

                        MouseArea {
                            id: resultHover
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: { root.sState.selectSearchResult(resultItem.modelData); root.destinationChosen(); }
                        }
                    }
                }

                ShellText {
                    visible: root.sState.searchResults.length === 0
                    text: "No matches"
                    font.pixelSize: Design.settingsFontRow
                    color: Colours.onSurfaceVariant
                    width: searchColumn.width
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        // Siblings of `flick` inside flickHost — see flickHost's comment.
        ThemedScrollBar {
            flickable: flick
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                const step = 120;
                const delta = event.angleDelta.y / 120 * step;
                const maxY = Math.max(0, flick.contentHeight - flick.height);
                flick.contentY = Math.max(0, Math.min(maxY, flick.contentY - delta));
            }
        }
        }
    }
}
