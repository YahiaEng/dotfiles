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
    signal dismissed()
    function clearSearch() { searchField.clear(); }
    Keys.onEscapePressed: root.dismissed()
    readonly property var folded: Prefs.getValue("settings.foldedGroups")
    property string temporarilyOpenGroup: ""
    function isFolded(category) {
        return category !== temporarilyOpenGroup && folded.includes(category);
    }
    function fold(category) {
        const next = folded.filter(key => key !== category);
        if (!isFolded(category))
            next.push(category);
        temporarilyOpenGroup = "";
        Prefs.setValue("settings.foldedGroups", next);
    }
    function movePage(delta) {
        const pages = PageRegistry.navigationPages.filter(page => page.pageIdx === sState.currentPageIdx || !isFolded(page.group));
        const index = pages.findIndex(page => page.pageIdx === sState.currentPageIdx);
        const next = pages[index + delta];
        if (next)
            sState.goToPage(next.pageIdx);
    }
    function revealCurrentPage() {
        if (sState.searchText.length > 0) return;
        const index = PageRegistry.navigationPages.findIndex(page => page.pageIdx === sState.currentPageIdx);
        const item = pageRows.itemAt(index);
        if (!item) return;
        if (item.y < flick.contentY)
            flick.contentY = item.y;
        else if (item.y + item.height > flick.contentY + flick.height)
            flick.contentY = item.y + item.height - flick.height;
    }
    property var searchOrigin: null
    function chooseResult(index) {
        const result = sState.searchResults[index];
        if (!result) return;
        InterfaceSounds.play("click");
        searchOrigin = {query: sState.searchText, index, page: sState.currentPageIdx, scroll: flick.contentY};
        sState.selectSearchResult(result);
        temporarilyOpenGroup = PageRegistry.groupFor(sState.currentPageIdx);
        destinationChosen();
    }
    function returnToResults() {
        const origin = searchOrigin;
        if (!origin) return;
        searchOrigin = null;
        sState.goToPage(origin.page);
        temporarilyOpenGroup = "";
        sState.searchText = origin.query;
        selectedResult = Math.min(origin.index, sState.searchResults.length - 1);
        focusSearch();
        Qt.callLater(() => flick.contentY = origin.scroll);
    }
    property int selectedResult: 0
    onSelectedResultChanged: {
        const item = resultRows.itemAt(selectedResult);
        if (!item || !searchField.activeFocus) return;
        if (item.y < flick.contentY) flick.contentY = item.y;
        else if (item.y + item.height > flick.contentY + flick.height)
            flick.contentY = item.y + item.height - flick.height;
    }
    function focusSearch() { searchField.forceActiveFocus(); searchField.selectAll(); }
    required property SettingsState sState

    readonly property bool glass: Prefs.getValue("appearance.windowMaterial") === "liquid-glass"
    readonly property int inset: width < 430 ? 11 : 16
    readonly property bool querying: sState.searchText.length > 0
    readonly property int matchCount: sState.searchResults.length
    readonly property int chromeHeight: 2 * inset + searchField.height + summary.height + 2 * railColumn.spacing
    required property int availableHeight
    readonly property int rowHeight: Math.max(56, Math.ceil(titleMetrics.height + detailMetrics.height) + 16)
    FontMetrics { id: titleMetrics; font.family: AppearanceStyle.bodyFamily; font.pixelSize: Design.settingsFontRow; font.weight: Font.DemiBold }
    FontMetrics { id: detailMetrics; font.family: AppearanceStyle.bodyFamily; font.pixelSize: Design.settingsFontSub }
    // Keep the field stationary and show whole rows, including on narrow outputs.
    implicitHeight: {
        const space = availableHeight - chromeHeight;
        if (!querying || !matchCount || space < rowHeight)
            return Math.min(availableHeight, chromeHeight + flick.contentHeight);
        const stride = rowHeight + searchColumn.spacing;
        return chromeHeight + Math.min(matchCount, Math.floor((space + searchColumn.spacing) / stride)) * stride - searchColumn.spacing;
    }

    MouseArea { anchors.fill: parent; onWheel: event => event.accepted = true }
    Rectangle {
        anchors.fill: parent
        radius: AppearanceStyle.controlRadius(20)
        color: Colours.surface
        border.color: Colours.outlineVariant
    }
    HomeBevel {
        anchors.fill: parent
        visible: AppearanceStyle.homeComputer
        face: Colours.surfaceContainerHigh
        inset: true
    }

    ShellTile {
        anchors.fill: parent
        visible: AppearanceStyle.pixel
        color: AppearanceStyle.questHeader
        accent: AppearanceStyle.questSeam
    }

    Column {
        id: railColumn
        anchors.fill: parent
        anchors.margins: root.inset
        spacing: 10
        AtlasTextField {
            id: searchField
            renderType: Text.NativeRendering
            font.hintingPreference: Font.PreferVerticalHinting
            width: parent.width
            height: Math.max(46, contentHeight + 16)
            placeholderText: "Search settings"
            onTextChanged: {
                root.selectedResult = 0;
                root.sState.searchText = text;
                flick.contentY = 0;
                if (!text) Qt.callLater(root.revealCurrentPage);
            }
            Keys.onDownPressed: {
                if (!text) root.movePage(1);
                else if (root.matchCount) root.selectedResult = Math.min(root.sState.searchResults.length - 1, root.selectedResult + 1);
            }
            Keys.onUpPressed: {
                if (!text) root.movePage(-1);
                else if (root.matchCount) root.selectedResult = Math.max(0, root.selectedResult - 1);
            }
            Keys.onEscapePressed: root.dismissed()
            onAccepted: root.querying ? root.chooseResult(root.selectedResult) : root.destinationChosen()
            font.pixelSize: Design.settingsFontRow
            color: Colours.onSurface
            leftPadding: 42
            rightPadding: 62
            verticalAlignment: TextInput.AlignVCenter
            background: Rectangle {
                radius: AppearanceStyle.controlRadius(11)
                color: AppearanceStyle.pixel ? AppearanceStyle.questWell : Colours.surfaceContainerHigh
                border.color: searchField.activeFocus ? SettingsInk.accent : Colours.outlineVariant
                HomeBevel {
                    anchors.fill: parent
                    visible: AppearanceStyle.homeComputer
                    face: Colours.surface
                    inset: true
                    focused: searchField.activeFocus
                }
            }
            ShellText {
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                symbol: "search"
                color: SettingsInk.accent
                font.pixelSize: 21
            }
            AtlasButton {
                id: escapeButton
                anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
                text: "Esc"
                Accessible.name: "Close search"
                font.pixelSize: 13
                onClicked: root.dismissed()
                background: Rectangle {
                    radius: AppearanceStyle.controlRadius(6)
                    border.color: escapeButton.visualFocus ? Colours.primary : Colours.outlineVariant
                    color: escapeButton.hovered ? Colours.surfaceContainerHighest : Colours.surface
                }
            }
        }
        Item {
            id: summary
            width: parent.width
            height: Math.max(20, countLabel.implicitHeight)
            ShellText {
                id: countLabel
                anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
                text: !root.querying ? "All pages" : root.matchCount === 1 ? "1 result" : root.matchCount + " results"
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: SettingsInk.accent
            }
            ShellText {
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                visible: root.querying && root.matchCount && width + countLabel.width + 20 < parent.width
                text: root.matchCount === 1 ? "Enter  Open" : "↑ ↓  Select      Enter  Open"
                font.pixelSize: 13
                color: Colours.onSurfaceVariant
            }
        }
        // Synchronize programmatic clears and Alt+Left after user edits.
        Connections {
            target: root.sState
            function onCurrentPageIdxChanged() {
                if (PageRegistry.groupFor(root.sState.currentPageIdx) !== root.temporarilyOpenGroup)
                    root.temporarilyOpenGroup = "";
                Qt.callLater(root.revealCurrentPage);
            }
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
            width: parent.width + (scroll.scrollable ? 0 : scroll.gutter)
            height: Math.max(0, root.height - root.chromeHeight)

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
                enabled: !root.querying && Motion.motionEnabled && !flick.dragging && !flick.flicking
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
                spacing: 1

                Repeater {
                    id: pageRows
                    model: PageRegistry.navigationPages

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

                        readonly property bool isCurrentPage: root.sState.currentPageIdx === modelData.pageIdx
                        readonly property bool isCategoryStart: index === 0 || PageRegistry.navigationPages[index - 1].group !== modelData.group
                        readonly property bool showGroup: isCategoryStart && modelData.group.length > 0
                        readonly property bool isCategoryEnd: index === PageRegistry.navigationPages.length - 1 || PageRegistry.navigationPages[index + 1].group !== modelData.group

                        width: pageColumn.width
                        height: (root.isFolded(modelData.group) ? 0 : navItem.height) + (showGroup ? groupLabel.implicitHeight + Design.spacingSm + 4 : 0)

                        AtlasButton {
                            id: groupLabel
                            visible: navSlot.showGroup
                            width: parent.width
                            implicitHeight: 26
                            anchors.top: parent.top
                            anchors.topMargin: Design.spacingSm
                            text: PageRegistry.categoryLabels[navSlot.modelData.group] || ""
                            Accessible.name: text
                            Accessible.expandable: true
                            Accessible.expanded: !root.isFolded(navSlot.modelData.group)
                            onClicked: root.fold(navSlot.modelData.group)
                            Keys.onReturnPressed: click()
                            contentItem: Row {
                                spacing: 4
                                ShellText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    symbol: root.isFolded(navSlot.modelData.group) ? "chevron_right" : "expand_more"
                                    font.pixelSize: 18
                                    color: Colours.onSurfaceVariant
                                }
                                ShellText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(0, parent.width - 22)
                                    text: groupLabel.text
                                    fontRole: "heading"
                                    elide: Text.ElideRight
                                    font.pixelSize: 13
                                    font.weight: Design.weightEmphasis
                                    color: Colours.onSurfaceVariant
                                }
                            }
                            background: Rectangle {
                                radius: AppearanceStyle.controlRadius(7)
                                color: groupLabel.hovered || groupLabel.visualFocus ? Colours.surfaceContainerHighest
                                    : AppearanceStyle.windows ? Colours.surfaceContainer : "transparent"
                                HomeBevel {
                                    anchors.fill: parent
                                    visible: AppearanceStyle.homeComputer
                                    face: Colours.surfaceContainerHighest
                                    inset: groupLabel.down
                                    focused: groupLabel.visualFocus
                                }
                                border.width: groupLabel.visualFocus ? 2 : 0
                                border.color: Colours.primary
                            }
                        }

                    Rectangle {
                        id: navItem
                        visible: !root.isFolded(navSlot.modelData.group)

                        readonly property bool isCurrentPage: navSlot.isCurrentPage
                        readonly property bool isCategoryStart: navSlot.isCategoryStart
                        readonly property bool isCategoryEnd: navSlot.isCategoryEnd
                        readonly property var modelData: navSlot.modelData

                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 33
                        // Was `Qt.alpha(Colours.secondaryContainer, 0)` for
                        // every unselected row — i.e. fully transparent, which
                        // is why the corner-radius grouping below has been
                        // invisible since it was written: a radius needs a fill
                        // to be seen. The tonal ladder that makes a real filled
                        // pill possible only arrived in quick task 260828-u0r.
                        color: isCurrentPage ? (AppearanceStyle.mac ? Colours.primary : AppearanceStyle.paper ? "transparent"
                            : Qt.alpha(Colours.secondaryContainer, root.glass ? 0.78 : 1))
                             : navMouseArea.containsMouse ? Colours.surfaceContainerHighest
                             : "transparent"

                        PaperFrame {
                            id: navFold
                            anchors.fill: parent
                            visible: AppearanceStyle.paper && navItem.isCurrentPage
                            folded: true
                            foldSize: 10
                            face: Colours.primary
                            edge: Colours.primary
                            textureOpacity: 0.22
                        }
                        GlassRim {
                            anchors.fill: parent
                            visible: root.glass && navItem.isCurrentPage && !AppearanceStyle.homeComputer
                            cornerRadius: parent.topLeftRadius
                            intensity: 0.72
                        }
                        HomeBevel {
                            anchors.fill: parent
                            visible: AppearanceStyle.homeComputer && (navItem.isCurrentPage || navMouseArea.containsMouse)
                            face: navItem.isCurrentPage ? Colours.secondaryContainer : Colours.surfaceContainerHighest
                            inset: navItem.isCurrentPage
                        }
                        readonly property color selectedInk: AppearanceStyle.paper || AppearanceStyle.mac ? Colours.onPrimary : Colours.onSecondaryContainer
                        topLeftRadius: AppearanceStyle.controlRadius(AppearanceStyle.mac ? 8 : root.glass ? height / 2 : 7)
                        topRightRadius: navItem.topLeftRadius
                        bottomLeftRadius: navItem.topLeftRadius
                        bottomRightRadius: navItem.bottomLeftRadius
                        Rectangle {
                            visible: AppearanceStyle.windows && navItem.isCurrentPage
                            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                            width: 3
                            height: 19
                            radius: 1
                            color: Colours.primary
                        }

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

                        Row {
                            id: navRow
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 8
                            anchors.rightMargin: navFold.visible ? Math.max(5, navFold.foldClearance) : 5
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 7

                            // Circular icon chip, matching Caelestia's
                            // NavLocations (a StyledRect at rounding.full
                            // filled m3primary when current, m3secondaryContainer
                            // otherwise). Gives the rail its second grouping
                            // cue and a much stronger selected state than a
                            // bare glyph colour change.
                            Rectangle {
                                id: navIconChip
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20
                                height: width
                                radius: AppearanceStyle.mac ? 5 : AppearanceStyle.controlRadius(width / 2)
                                color: AppearanceStyle.mac ? Colours.macSidebar[navItem.modelData.pageIdx % Colours.macSidebar.length] : "transparent"

                                Behavior on color {
                                    enabled: Motion.motionEnabled
                                    ColorAnimation {
                                        duration: Motion.colourDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Motion.colourEasing
                                    }
                                }

                                HomeIcon {
                                    anchors.fill: parent
                                    visible: AppearanceStyle.homeComputer
                                    glyph: navItem.modelData.icon
                                }
                                ShellText {
                                    id: navIcon
                                    visible: !AppearanceStyle.homeComputer
                                    anchors.centerIn: parent
                                    font.pixelSize: AppearanceStyle.mac ? 16 : 22
                                    symbol: navItem.modelData.icon
                                    color: AppearanceStyle.mac ? Colours.highlightWhite : navItem.isCurrentPage ? navItem.selectedInk : Colours.onSurfaceVariant
                                }
                            }
                            ShellText {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(0, navRow.width - navIconChip.width - navRow.spacing)
                                text: navItem.modelData.label
                                font.pixelSize: Design.settingsFontRow
                                font.weight: navItem.isCurrentPage ? Design.weightEmphasis : Design.weightBody
                                color: navItem.isCurrentPage ? navItem.selectedInk : Colours.onSurface
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: navMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: { InterfaceSounds.play("click"); root.sState.goToPage(navSlot.modelData.pageIdx); root.destinationChosen(); }
                        }

                    }
                    }
                }
            }

            Column {
                id: searchColumn
                visible: root.querying
                width: flick.width
                spacing: 3
                Repeater {
                    id: resultRows
                    model: root.sState.searchResults
                    delegate: Rectangle {
                        id: resultItem
                        required property int index
                        required property var modelData
                        readonly property bool selected: index === root.selectedResult
                        readonly property var page: PageRegistry.pages[modelData.pageIdx]
                        width: searchColumn.width
                        height: root.rowHeight
                        radius: AppearanceStyle.controlRadius(10)
                        color: selected ? SettingsInk.selection : resultHover.containsMouse
                            ? Colours.surfaceContainerHigh : "transparent"
                        ShellText {
                            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                            symbol: resultItem.page.icon
                            font.pixelSize: 21
                            color: resultItem.selected ? SettingsInk.selectedText : Colours.onSurfaceVariant
                        }
                        ShellText {
                            visible: resultItem.selected
                            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            symbol: "keyboard_return"
                            font.pixelSize: 19
                            color: SettingsInk.selectedText
                        }
                        Column {
                            id: labels
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 45
                            anchors.rightMargin: 40
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            ShellText {
                                text: resultItem.modelData.label
                                font.pixelSize: Design.settingsFontRow
                                font.weight: Font.DemiBold
                                color: resultItem.selected ? SettingsInk.selectedText : Colours.onSurface
                                elide: Text.ElideRight
                                width: parent.width
                            }
                            ShellText {
                                text: resultItem.modelData.destination
                                    ? PageRegistry.categoryLabels[PageRegistry.groupFor(resultItem.modelData.pageIdx)] || "Settings"
                                    : resultItem.page.label + (resultItem.modelData.section && resultItem.modelData.section !== resultItem.page.label ? " · " + resultItem.modelData.section : "")
                                font.pixelSize: Design.settingsFontSub
                                color: resultItem.selected ? SettingsInk.readable(Colours.onSurface, SettingsInk.selection) : Colours.onSurfaceVariant
                                elide: Text.ElideRight
                                width: parent.width
                            }
                        }

                        MouseArea {
                            id: resultHover
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.chooseResult(resultItem.index)
                        }
                    }
                }

                ShellText {
                    visible: !root.matchCount
                    text: "Try a shorter name or a different keyword."
                    font.pixelSize: Design.settingsFontRow
                    color: Colours.onSurfaceVariant
                    width: searchColumn.width
                    height: implicitHeight + 26
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
        ThemedScrollBar {
            id: scroll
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
